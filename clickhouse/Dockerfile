# =============================================================================
# 文件：Dockerfile
# 存放路径：clickhouse/Dockerfile
#
# 作用：基于官方 ClickHouse 镜像编写 Dockerfile 的参考写法，不参与实际部署。
#       docker-compose.yml 直接使用官方镜像，用户名、密码、库名通过 environment 注入，
#       数据通过命名卷保存，因此不需要定制镜像。
# 构建（仅供练习）：docker build -t lab/clickhouse:1.0 ./clickhouse
# =============================================================================

# ---------- 1. 基础镜像 ----------
# clickhouse/clickhouse-server：ClickHouse 官方镜像，24.8 为版本号。
FROM clickhouse/clickhouse-server:24.8

# ---------- 2. 镜像元信息 ----------
# LABEL：给镜像添加描述信息，可通过 docker inspect 查看。
LABEL maintainer="docker-deploy-lab" \
      description="ClickHouse 24.8 参考镜像"

# ---------- 3. 端口声明 ----------
# EXPOSE：声明容器监听的端口，仅作为说明，不会自动映射到宿主机。
#   8123：HTTP 接口，浏览器和客户端工具通过它访问
#   9000：原生 TCP 协议端口
EXPOSE 8123 9000

# ---------- 4. 启动入口 ----------
# 不写 CMD / ENTRYPOINT，直接继承官方镜像的启动入口。
# 用户名、密码、库名由运行时的环境变量 CLICKHOUSE_USER、CLICKHOUSE_PASSWORD、CLICKHOUSE_DB 指定。
