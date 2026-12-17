#!/usr/bin/env bash
# =============================================================================
# 文件：healthcheck.sh
# 存放路径：scripts/healthcheck.sh
# 用法：bash scripts/healthcheck.sh
# 作用：检查三件事：容器状态、端口是否连通、服务是否可用。任何一项失败，最后返回失败。
# =============================================================================

# 不使用 set -e：某一项检查失败后，继续检查剩余项目
set -u

# 进入项目根目录
cd "$(dirname "$0")/.."

# 失败标记：0 表示全部通过，1 表示有失败项
FAIL=0

# 读取 .env 中某个变量的值
env_value() {
    grep "^$1=" .env | cut -d= -f2 | tr -d '\r'
}

# 检查端口：用法 port 名称 端口号
port() {
    # bash 的 /dev/tcp/地址/端口 可以直接测试端口是否连通，不需要 telnet
    if timeout 3 bash -c "exec 3<>/dev/tcp/127.0.0.1/$2" 2>/dev/null; then
        echo "  [通过] $1（端口 $2）"
    else
        echo "  [失败] $1（端口 $2）"
        FAIL=1
    fi
}

# 检查服务：用法 svc 名称 服务名 命令...
# 在指定服务的容器内执行命令，有输出即视为服务可用
svc() {
    local name="$1" service="$2"
    local output
    # ${@:3} 表示第 3 个参数开始的所有参数，即要执行的命令
    if output="$(docker compose exec -T "$service" "${@:3}" 2>/dev/null)" && [ -n "$output" ]; then
        echo "  [通过] $name：$output"
    else
        echo "  [失败] $name，请执行 docker compose logs $service 查看日志"
        FAIL=1
    fi
}

echo "===== ① 容器状态 ====="
# STATUS 列：除 flink-taskmanager 为 Up 外，其余容器都应为 Up (healthy)
docker compose ps

echo "===== ② 端口连通性 ====="
port "MySQL" "$(env_value MYSQL_PORT)"
port "Redis" "$(env_value REDIS_PORT)"
port "Kafka" "$(env_value KAFKA_PORT)"
port "ClickHouse" "$(env_value CLICKHOUSE_PORT)"
port "Flink" "$(env_value FLINK_PORT)"
port "Java"  "$(env_value JAVA_PORT)"
port "Nginx" "$(env_value NGINX_PORT)"

echo "===== ③ 服务可用性 ====="
# MySQL：执行一条查询，返回 1 说明可以登录
svc "MySQL 查询" mysql mysql -uroot -p"$(env_value MYSQL_ROOT_PASSWORD)" -N -e "SELECT 1"
# Redis：执行 PING，返回 PONG 说明服务可用
svc "Redis PING" redis redis-cli -a "$(env_value REDIS_PASSWORD)" --no-auth-warning ping
# Kafka：列出主题，成功时输出 BROKER_OK
svc "Kafka 连接" kafka bash -c \
    "/opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list >/dev/null 2>&1 && echo BROKER_OK"
# ClickHouse：执行一条查询，返回 1 说明可以登录
svc "ClickHouse 查询" clickhouse clickhouse-client \
    --user "$(env_value CLICKHOUSE_USER)" --password "$(env_value CLICKHOUSE_PASSWORD)" --query "SELECT 1"
# Flink：请求 Web 接口，返回内容中包含 taskmanagers 的数量
# 说明：镜像里不一定有 curl，所以用 bash 自带的 /dev/tcp 直接发送 HTTP 请求
svc "Flink 接口" flink-jobmanager bash -c \
    "exec 3<>/dev/tcp/localhost/8081; printf 'GET /overview HTTP/1.0\r\n\r\n' >&3; cat <&3 | grep -o '\"taskmanagers\":[0-9]*'"
# Java：请求健康接口，返回 OK
svc "Java 健康接口" java-app bash -c \
    "exec 3<>/dev/tcp/localhost/8080; printf 'GET /health HTTP/1.0\r\n\r\n' >&3; cat <&3 | tail -n 1"
# Nginx：请求前端首页，返回页面的标题（alpine 镜像没有 bash，所以用 sh）
svc "Nginx 首页" nginx sh -c "wget -q -O - http://127.0.0.1/ | grep -o '<title>[^<]*</title>'"

echo "===== 检查结果 ====="
if [ "$FAIL" -eq 0 ]; then
    echo "全部检查通过。"
else
    echo "存在未通过的检查项，请对照教学文档的排查指引处理。"
    exit 1
fi
