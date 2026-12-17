# =============================================================================
# 文件：Dockerfile
# 存放路径：kafka/Dockerfile
#
# 作用：基于 Apache 官方 Kafka 镜像，生成教学用镜像。
#       Kafka 的具体参数（监听地址、端口等）会随部署环境变化，
#       因此不写死在镜像中，而是由 docker-compose.yml 的 environment 在运行时注入。
# 构建：docker build -t lab/kafka:1.0 ./kafka
# =============================================================================

# ---------- 1. 基础镜像 ----------
# apache/kafka：Apache Kafka 官方镜像。3.7.0 版本已内置 KRaft 模式，
# 不再需要单独部署 ZooKeeper，适合演示单节点部署。
FROM apache/kafka:3.7.0

# ---------- 2. 镜像元信息 ----------
LABEL maintainer="docker-deploy-lab" \
      description="Apache Kafka 3.7 教学镜像（KRaft 模式）" \
      app.type="kafka"

# ---------- 3. 环境变量 ----------
# KAFKA_LOG_DIRS：消息日志（Kafka 中称为 log）的存放目录。
#   docker-compose.yml 中把 kafka-data 数据卷挂载到该目录以实现持久化。
#   以 KAFKA_ 开头的环境变量会被官方镜像自动转换为 server.properties 中的同名配置项
#   （例如 KAFKA_LOG_DIRS → log.dirs）。
ENV KAFKA_LOG_DIRS=/var/lib/kafka/data

# ---------- 4. 数据目录权限 ----------
# 官方镜像默认以非 root 用户 appuser 运行，创建系统目录前必须先切换为 root。
USER root
# RUN：在构建镜像时执行命令。预先创建数据目录并修正归属，保证运行时有权写入。
#   && 把两条命令合并在同一层中执行，可以减少镜像层数。
RUN mkdir -p /var/lib/kafka/data \
    && chown appuser:appuser /var/lib/kafka/data
# 操作完成后切回官方默认的非 root 用户，避免以 root 身份运行服务。
USER appuser

# ---------- 5. 端口声明 ----------
# 9092：容器网络内部通信端口；9093：KRaft controller 内部端口；9094：宿主机访问端口
EXPOSE 9092 9093 9094

# ---------- 6. 启动入口 ----------
# 不写 CMD / ENTRYPOINT，继承官方镜像的启动入口。
# 官方入口脚本会读取 KAFKA_* 环境变量并生成 broker 配置，然后启动 Kafka。
