# =============================================================================
# 文件：Dockerfile
# 存放路径：flink/Dockerfile
#
# 作用：基于官方 Flink 镜像，加入自定义集群配置，生成教学用镜像。
#       JobManager 与 TaskManager 共用本镜像，仅启动参数不同（见 docker-compose.yml）。
# 构建：docker build -t lab/flink:1.0 ./flink
# =============================================================================

# ---------- 1. 基础镜像 ----------
# flink：Apache Flink 官方镜像。标签含义：1.17 为版本，
# scala_2.12 为 Scala 版本，java11 为镜像内置的 JDK 版本。
FROM flink:1.17-scala_2.12-java11

# ---------- 2. 镜像元信息 ----------
LABEL maintainer="docker-deploy-lab" \
      description="Apache Flink 1.17 教学镜像（含自定义集群配置）" \
      app.type="flink"

# ---------- 3. 数据目录 ----------
# 预先创建 checkpoint / savepoint 的存放目录，并修正归属为 flink 用户。
#   FLINK_HOME 是基础镜像已定义的环境变量（值为 /opt/flink），COPY/RUN 中可以直接引用。
RUN mkdir -p ${FLINK_HOME}/data \
    && chown flink:flink ${FLINK_HOME}/data

# ---------- 5. 复制自定义集群配置 ----------
# 把 conf/flink-conf.yaml 复制到镜像的配置目录，覆盖官方默认配置。
#   --chown=flink:flink：文件归属设为 flink 用户，保证其可读。
COPY --chown=flink:flink conf/flink-conf.yaml ${FLINK_HOME}/conf/flink-conf.yaml

# ---------- 6. 端口声明 ----------
# 6123：JobManager 与 TaskManager 之间的 RPC 通信端口；8081：Web UI 端口
EXPOSE 6123 8081

# ---------- 7. 启动入口 ----------
# 不写 CMD / ENTRYPOINT，继承官方镜像的入口脚本。
# docker-compose.yml 中通过 command: jobmanager / taskmanager 指定节点角色。
