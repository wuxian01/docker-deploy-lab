# =============================================================================
# 文件：Dockerfile
# 存放路径：java/Dockerfile
#
# 作用：构建"通用 Java 应用"镜像。只包含 JDK 环境、Jar 包占位声明和启动命令，
#       不包含任何业务代码。使用时把 Jar 包放到 java/app/ 目录下即可。
# 构建：docker build -t lab/java-app:1.0 ./java
# =============================================================================

# ---------- 1. 基础镜像 ----------
# eclipse-temurin：Eclipse 维护的开源 JDK 发行版，'17' 为 Java 版本，
# 'jre' 表示只含运行环境（不含编译器），体积比完整 jdk 小，适合运行 Jar 包。
FROM eclipse-temurin:17-jre

# ---------- 2. 镜像元信息 ----------
# LABEL：给镜像附加描述信息，便于 docker inspect 查看。多个 LABEL 用 \ 续行合并书写。
LABEL maintainer="docker-deploy-lab" \
      description="通用 Java 应用运行镜像（教学示例）" \
      app.type="java"

# ---------- 3. 环境变量 ----------
# ENV：在镜像内设置环境变量，容器运行期间一直有效，可在运行时被 docker run -e 覆盖。
#   LANG       字符集，避免中文日志乱码
#   APP_PORT   应用监听端口（供程序读取，仅为约定，不会自动打开端口）
#   JAVA_OPTS  JVM 参数（堆内存大小、随机数来源等），启动命令中引用
ENV LANG=C.UTF-8 \
    APP_PORT=8080 \
    JAVA_OPTS="-Xms256m -Xmx512m -Djava.security.egd=file:/dev/./urandom"

# ---------- 4. 工作目录 ----------
# WORKDIR：后续指令（COPY、RUN）以及容器启动后的默认目录都在 /app。
WORKDIR /app

# ---------- 5. 创建运行用户 ----------
# 出于安全考虑，不建议以 root 身份运行应用。
#   groupadd 创建一个系统组 app；useradd 创建系统用户 app 并加入该组。
RUN groupadd --system app \
    && useradd --system --gid app --no-create-home --home-dir /app app

# ---------- 6. Jar 包占位声明 ----------
# COPY：把构建上下文（./java 目录）下的 app/*.jar 复制到镜像内的 /app/app.jar。
#   --chown=app:app  把文件归属设为普通用户，保证其可读
#   注意：java/app/ 目录下必须存在一个 .jar 文件，否则构建会报
#         "no source files were specified"。项目已自带占位 Jar 包 java/app/app.jar。
COPY --chown=app:app app/*.jar /app/app.jar

# ---------- 7. 切换到普通用户 ----------
# USER：之后创建的容器进程都以 app 用户身份运行，降低安全风险。
USER app

# ---------- 8. 端口声明 ----------
# EXPOSE：声明容器监听的端口，仅作为文档说明，不会自动映射到宿主机；
#         真正的端口映射需要在 docker run -p 或 docker-compose.yml 的 ports 中配置。
EXPOSE 8080

# ---------- 9. 启动入口 ----------
# ENTRYPOINT：容器启动时执行的命令。exec 形式（JSON 数组）不经过 shell 解析，
#   这里需要读取 $JAVA_OPTS 变量，所以通过 sh -c 间接执行。
#   开头的 exec 使 java 进程替换 sh 成为 1 号进程，能正确接收 docker stop 的停止信号。
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /app/app.jar"]
