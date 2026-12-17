# =============================================================================
# 文件：Dockerfile
# 存放路径：nginx/Dockerfile
#
# 作用：基于官方 Nginx 镜像编写 Dockerfile 的参考写法，不参与实际部署。
#       docker-compose.yml 直接使用官方镜像，并把 nginx/html 目录挂载为网站根目录。
#       如果希望静态文件固化在镜像里（镜像自带页面），可以参考下面的写法。
# 构建（仅供练习）：docker build -t lab/nginx:1.0 ./nginx
# =============================================================================

# ---------- 1. 基础镜像 ----------
# nginx：Docker Hub 官方镜像；1.26 为版本号；alpine 表示基于 Alpine Linux，体积小。
FROM nginx:1.26-alpine

# ---------- 2. 镜像元信息 ----------
# LABEL：给镜像添加描述信息，可通过 docker inspect 查看。
LABEL maintainer="docker-deploy-lab" \
      description="Nginx 前端静态页面参考镜像"

# ---------- 3. 复制前端静态文件 ----------
# COPY：把构建上下文（./nginx 目录）下的 html 目录内容复制到 Nginx 的网站根目录。
#   官方镜像的默认配置会直接提供 /usr/share/nginx/html 目录下的静态文件。
#   与目录挂载的区别：COPY 把文件固化进镜像，修改页面后需要重新构建镜像；
#   目录挂载修改后刷新页面即可生效。
COPY html/ /usr/share/nginx/html/

# ---------- 4. 端口声明 ----------
# EXPOSE：声明容器监听的端口，仅作为说明，不会自动映射到宿主机。
EXPOSE 80

# ---------- 5. 启动入口 ----------
# 不写 CMD / ENTRYPOINT，直接继承官方镜像的启动入口（启动 Nginx）。
