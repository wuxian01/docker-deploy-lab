# =============================================================================
# 文件：Dockerfile
# 存放路径：mysql/Dockerfile
#
# 作用：基于官方 MySQL 镜像，加入自定义配置文件和初始化 SQL。
#       本文件是"如何基于官方镜像编写 Dockerfile"的参考写法，不参与实际部署：
#       docker-compose.yml 直接使用官方镜像 mysql:8.0，配置通过 command 参数和目录挂载完成。
# 构建（仅供练习）：docker build -t lab/mysql:1.0 ./mysql
# =============================================================================

# ---------- 1. 基础镜像 ----------
# FROM：指定基础镜像。mysql 是 Docker Hub 官方镜像名，8.0 是版本号。
#       基础镜像已内置 mysqld，以及"首次启动时初始化数据目录、创建用户"的入口脚本。
FROM mysql:8.0

# ---------- 2. 镜像元信息 ----------
# LABEL：给镜像添加描述信息，可通过 docker inspect 查看。多行用 \ 续行。
LABEL maintainer="docker-deploy-lab" \
      description="MySQL 8.0 教学镜像（含自定义配置与初始化脚本）"

# ---------- 3. 复制自定义配置文件 ----------
# COPY：把构建上下文（./mysql 目录）下的文件复制到镜像中。
#   官方镜像会自动加载 /etc/mysql/conf.d/ 目录下的所有 .cnf 文件；
#   文件名以 zz- 开头，保证排在官方配置之后读取，从而覆盖默认值。
COPY conf/my.cnf /etc/mysql/conf.d/zz-lab.cnf

# ---------- 4. 复制初始化 SQL ----------
# /docker-entrypoint-initdb.d/ 是官方镜像约定的初始化目录。
#   仅在数据目录为空（第一次启动）时，入口脚本会按文件名顺序执行其中的 .sql 文件。
COPY initdb/ /docker-entrypoint-initdb.d/

# ---------- 5. 端口声明 ----------
# EXPOSE：声明容器监听的端口，仅作为说明，不会自动映射到宿主机；
#         真正的端口映射需要在 docker-compose.yml 的 ports 中配置。
EXPOSE 3306

# ---------- 6. 启动入口 ----------
# 本文件不写 CMD / ENTRYPOINT，直接继承基础镜像的启动入口，
# 这样官方的"初始化数据目录、设置 root 密码、执行初始化 SQL"等逻辑才能保留。
