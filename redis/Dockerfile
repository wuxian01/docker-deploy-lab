# =============================================================================
# 文件：Dockerfile
# 存放路径：redis/Dockerfile
#
# 作用：基于官方 Redis 镜像，加入自定义配置文件，生成教学用镜像。
# 构建：docker build -t lab/redis:1.0 ./redis
# =============================================================================

# ---------- 1. 基础镜像 ----------
# redis：Docker Hub 官方镜像；7.2 为稳定的大版本。
FROM redis:7.2

# ---------- 2. 镜像元信息 ----------
LABEL maintainer="docker-deploy-lab" \
      description="Redis 7.2 教学镜像（含自定义配置）" \
      app.type="redis"

# ---------- 3. 复制自定义配置文件 ----------
# 把 conf/redis.conf 复制到镜像内的 /usr/local/etc/redis/ 目录。
#   官方镜像的入口脚本规定：如果启动命令是 "redis-server <配置文件路径>"，
#   会先以 root 身份修正 /data 目录权限，再切换为 redis 用户启动服务。
#   使用 COPY 固化进镜像后，配置随镜像版本一起管理，便于在多台机器上保持一致。
COPY conf/redis.conf /usr/local/etc/redis/redis.conf

# ---------- 5. 端口声明 ----------
# 声明 Redis 监听 6379 端口；宿主机访问需要在 docker-compose.yml 的 ports 中做映射。
EXPOSE 6379

# ---------- 6. 启动命令 ----------
# CMD：容器默认启动命令，指定用刚才复制进去的配置文件启动 redis-server。
#   docker-compose.yml 中的 command 会覆盖本指令，并在后面追加 --requirepass 参数。
#   需要使用配置文件时必须显式写出路径，否则 redis-server 会以默认配置启动。
CMD ["redis-server", "/usr/local/etc/redis/redis.conf"]
