# Docker 服务打包与部署教学说明

> 说明：本教程只演示容器化打包与部署的通用方法，不包含任何业务代码。Java 服务只用一个"占位 Jar 包"演示通用的JDK 环境配置与启动方式。
> 构建原则：中间件直接使用官方镜像，不做定制构建。只有 Java 必须自建镜像（需要把 Jar 包复制进去）。

***

## 一、整体流程概览

```text
① 环境准备：安装 Docker 与 Docker Compose，确认命令可用
        ↓
② 准备项目目录：放置 docker-compose.yml、Dockerfile、配置文件与 .env
        ↓
③ 准备 Jar 包：项目已自带占位 Jar 包 java/app/app.jar，无需操作
        ↓
④ 构建镜像：执行 Java 的 Dockerfile，产出 1 个镜像
   （MySQL、Redis、Kafka、ClickHouse、Flink 直接拉取官方镜像，无需构建）
        ↓
⑤ 启动编排：docker compose up 按依赖顺序启动 8 个容器，等待健康检查通过
        ↓
⑥ 部署验证：检查容器状态、端口连通性、服务可用性
        ↓
⑦ 停止与清理：停止容器，按需保留或删除数据
```

每一步的**目的**和**命令**在下文对应章节中说明。也可以直接执行 `bash scripts/start.sh` 一次完成 ②③④⑤⑥。

***

## 二、Docker 基础环境准备

### 1. 安装 Docker

本教程以 **Linux 服务器**为操作环境，全部使用命令行完成。

| 操作系统       | 安装方式                                 | 说明                                     |
| ---------- | ------------------------------------ | -------------------------------------- |
| Linux（本教程） | 安装 Docker Engine 与 docker compose 插件 | 无桌面界面，全部使用命令行                          |
| Windows    | Docker Desktop（需开启 WSL2）             | 自带 `docker compose` 命令和 Git Bash 可用的终端 |
| macOS      | Docker Desktop                       | 同上                                     |

Linux 安装命令：

```bash
# 目的：使用 Docker 官方脚本安装 Docker Engine 和 docker compose 插件
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# 目的：启动 Docker，并设置为开机自动启动
sudo systemctl enable --now docker
```

安装要点：

- **权限**：Linux 上只有 root 用户能直接执行 `docker` 命令。普通用户执行时报 `permission denied` 时，执行 `sudo usermod -aG docker $USER` 把当前用户加入 docker 组，然后**重新登录**后生效。
- 给 Docker 分配的资源建议：**CPU 不少于 4 核、内存不少于 8 GB**。本教程 8 个容器同时运行，内存不足会导致容器被系统强制终止。

### 2. 验证安装

```bash
# 目的：确认 Docker 客户端与守护进程通信正常。输出版本号即表示安装成功
docker version

# 目的：确认 Docker Compose 已安装（本教程依赖它做容器编排）
docker compose version

# 目的：验证 Docker 可以正常拉取镜像并运行容器，输出 Hello from Docker! 即成功
docker run --rm hello-world
```

如果 `docker compose version` 报错而 `docker-compose version` 正常，说明安装的是旧版 Compose。本文档的脚本只使用新版 `docker compose` 命令，建议按上一节的安装命令重新安装。

### 3. 配置镜像加速（可选）

国内网络拉取镜像较慢或超时，可以配置镜像加速地址。推荐先使用下面的 DaoCloud 地址，它不需要注册账号。

Linux 上的配置文件是 `/etc/docker/daemon.json`（文件不存在时新建），写入以下内容：

```json
{
  "registry-mirrors": [
    "https://docker.m.daocloud.io"
  ]
}
```

修改配置文件后，重启 Docker 使配置生效：

```bash
# 目的：重启 Docker 并确认它处于运行状态
sudo systemctl restart docker && systemctl is-active docker
```

如果重启失败，通常是 `daemon.json` 的 JSON 格式写错（例如多了逗号），执行 `journalctl -u docker --no-pager | tail -n 20` 查看原因。

***

## 三、核心概念

| 概念             | 说明                         | 类比          |
| -------------- | -------------------------- | ----------- |
| 镜像（Image）      | 只读的模板，包含程序和运行环境            | 安装包         |
| 容器（Container）  | 镜像运行起来的实例，可以启动、停止、删除       | 已安装并正在运行的程序 |
| Dockerfile     | 描述"如何构建镜像"的文本文件            | 安装包的制作说明书   |
| 数据卷（Volume）    | 由 Docker 管理的存储空间，容器删除后数据仍在 | 外置硬盘        |
| Docker Compose | 用一个 YAML 文件声明多个容器如何一起运行    | 一键安装脚本      |
| 宿主机            | 运行 Docker 的那台机器本身          | 你的电脑        |

***

## 四、项目目录结构

所有文件都放在一个项目目录中，**每个文件的存放路径如下**（本项目目录名为 `docker-deploy-lab`）：

```text
docker-deploy-lab/                 # 项目根目录
├── docker-compose.yml             # 全局编排文件（根目录）
├── .env                           # 环境变量：密码、端口等（根目录）
├── README.md                      # 本教学文档
├── scripts/                       # 辅助脚本
│   ├── start.sh                   #   一键启动：构建镜像、启动服务、等待就绪
│   ├── stop.sh                    #   停止 / 清理
│   └── healthcheck.sh             #   健康检查：容器状态、端口连通性、服务可用性
├── java/                          # Java 应用（唯一需要自建镜像的服务）
│   ├── Dockerfile                 #   参与部署：把 Jar 包打包进镜像
│   ├── app/                       #   存放 Jar 包的目录
│   │   ├── app.jar                #     预先编译好的占位 Jar 包（会被打包进镜像）
│   │   └── .gitkeep               #     目录说明文件
│   └── src/PlaceholderApp.java    #   占位程序源码（app.jar 由它编译而来）
├── mysql/                         # MySQL
│   ├── Dockerfile                 #   参考写法，不参与部署
│   ├── conf/my.cnf                #   参考配置，不参与部署
│   └── initdb/01-init.sql         #   初始化 SQL（挂载到容器内，首次启动时执行）
├── redis/                         # Redis
│   ├── Dockerfile                 #   参考写法，不参与部署
│   └── conf/redis.conf            #   参考配置，不参与部署
├── kafka/                         # Kafka
│   └── Dockerfile                 #   参考写法，不参与部署
├── clickhouse/                    # ClickHouse
│   └── Dockerfile                 #   参考写法，不参与部署
├── flink/                         # Flink
│   ├── Dockerfile                 #   参考写法，不参与部署
│   └── conf/flink-conf.yaml       #   参考配置，不参与部署
└── nginx/                         # 前端（由 Nginx 提供静态页面）
    ├── Dockerfile                 #   参考写法，不参与部署
    └── html/                      #   前端构建产物目录（挂载为 Nginx 网站根目录）
        └── index.html             #     占位首页，替换为前端 dist 目录的内容即可
```

`mysql/`、`redis/`、`kafka/`、`clickhouse/`、`flink/`、`nginx/` 六个目录下保留了"基于官方镜像编写 Dockerfile"的参考写法。**这些 Dockerfile 和配置文件不参与部署**：`docker-compose.yml` 直接使用官方镜像启动所有中间件。`mysql/` 目录中实际用到的只有 `initdb/01-init.sql`。

中间件的配置全部写在 `docker-compose.yml` 里，不需要各自的配置文件：

| 组件         | 使用的官方镜像                             | 配置方式                                                        |
| ---------- | ----------------------------------- | ----------------------------------------------------------- |
| MySQL      | `mysql:8.0`                         | `environment` 设置密码和库名；`command` 追加启动参数；`initdb/` 目录挂载为初始化脚本 |
| Redis      | `redis:7.2`                         | `command` 追加启动参数（持久化、密码）                                    |
| Kafka      | `apache/kafka:3.7.0`                | `environment` 设置 `KAFKA_` 开头的变量                             |
| ClickHouse | `clickhouse/clickhouse-server:24.8` | `environment` 设置用户名、密码和库名                                   |
| Flink      | `flink:1.17-scala_2.12-java11`      | `environment` 设置 `FLINK_PROPERTIES`，`command` 指定节点角色        |
| 前端（Nginx）  | `nginx:1.26-alpine`                 | `volumes` 把 `nginx/html` 目录挂载为网站根目录                         |

**数据卷与配置文件的处理方式**：

| 方式    | 用在哪里                               | 写法                                              | 原因                                             |
| ----- | ---------------------------------- | ----------------------------------------------- | ---------------------------------------------- |
| 目录挂载  | MySQL 的 `initdb/` 目录               | `./mysql/initdb:/docker-entrypoint-initdb.d:ro` | 修改本机文件后重新创建容器即可生效，不需要重新构建镜像                    |
| 命名数据卷 | MySQL、Redis、Kafka、ClickHouse 的数据目录 | `volumes: mysql-data:/var/lib/mysql`            | 数据与容器分离，容器删除后数据不丢失；命名卷由 Docker 统一管理，不依赖项目目录的位置 |

***

## 五、第一步：配置环境变量（.env）

**目的**：把密码、端口这类"因环境而异"的内容从编排文件中抽离，修改时不必改动 `docker-compose.yml`。

**文件**：`docker-deploy-lab/.env`

```dotenv
MYSQL_ROOT_PASSWORD=Root@123456   # MySQL root 密码
MYSQL_DATABASE=demo_db            # 首次启动自动创建的数据库
MYSQL_USER=demo_user              # 首次启动自动创建的普通用户
MYSQL_PASSWORD=User@123456        # 普通用户密码
MYSQL_PORT=3306                   # 宿主机端口
REDIS_PASSWORD=Redis@123456       # Redis 密码
REDIS_PORT=6379
KAFKA_PORT=9094
FLINK_PORT=8081
CLICKHOUSE_USER=default           # ClickHouse 管理员用户名
CLICKHOUSE_PASSWORD=Click@123456  # ClickHouse 管理员密码
CLICKHOUSE_DB=demo_db             # 首次启动自动创建的数据库
CLICKHOUSE_PORT=8123              # ClickHouse HTTP 接口的宿主机端口
JAVA_OPTS=-Xms256m -Xmx512m       # JVM 参数
JAVA_PORT=8080
NGINX_PORT=80                     # 前端页面的宿主机端口
```

注意：

- Compose 只在**启动时**读取 `.env`，修改后要重新执行 `docker compose up -d`。
- 如果本机已经安装了 MySQL、Redis 等软件，对应端口会冲突，只需修改这里的宿主机端口（例如 `MYSQL_PORT=33060`）。
- 这里的密码只供教学，实际项目必须更换。

***

## 六、第二步：准备 Jar 包

**目的**：Java 镜像的 Dockerfile 需要把 `java/app/*.jar` 复制进镜像，该目录为空时构建会失败。

**本教程不需要任何操作。** 项目里已经放入一个预先编译好的占位 Jar 包 `java/app/app.jar`，它只提供一个健康检查接口，不含任何业务逻辑。

**原则：编译和打包分开进行。** Jar 包总是先在本机或持续集成工具上编译好，再由 Docker 打进镜像。镜像构建只负责"打包"，不负责"编译"，这也是实际项目的通用流程：

```text
编写代码 → Maven / Gradle 编译，得到 Jar 包 → 把 Jar 包复制进镜像 → 启动容器
```

占位 Jar 包的生成过程如下，仅供了解。它由 `java/src/PlaceholderApp.java` 编译而来，**需要 JDK 17 或更高版本**：

```bash
# 目的：编译源码。--release 17 表示生成可在 Java 17 上运行的程序，与镜像内的运行环境一致
#       -encoding UTF-8 表示源码使用 UTF-8 编码（源码中有中文注释）
javac --release 17 -encoding UTF-8 -d build java/src/PlaceholderApp.java

# 目的：把编译结果打包成 Jar 包。--main-class 指定程序入口类
jar --create --file java/app/app.jar --main-class PlaceholderApp -C build .

# 目的：删除编译产生的临时目录
rm -rf build
```

实际项目中，用你们自己构建好的业务 Jar 包替换 `java/app/app.jar` 即可，Dockerfile 不需要修改。

***

## 七、第三步：理解各组件 Dockerfile

### 通用 Dockerfile 指令速查

| 指令                   | 作用                                           |
| -------------------- | -------------------------------------------- |
| `FROM`               | 指定基础镜像，后面的指令都在它的基础上执行                        |
| `LABEL`              | 添加镜像的描述信息                                    |
| `ENV`                | 设置环境变量，构建时和容器运行时都有效                          |
| `WORKDIR`            | 设置工作目录                                       |
| `RUN`                | 构建镜像时执行的命令                                   |
| `COPY`               | 把构建上下文中的文件复制到镜像里                             |
| `USER`               | 切换运行用户                                       |
| `EXPOSE`             | 声明容器监听的端口（仅作说明）                              |
| `CMD` / `ENTRYPOINT` | 设置容器启动命令，`ENTRYPOINT` 不会被 `docker run` 的参数覆盖 |

参与部署的 Dockerfile 只有 Java 一个，文件内部有逐行注释，下面说明它的要点和单独构建命令。Nginx 与其他中间件一样直接使用官方镜像，前端页面通过目录挂载提供，详见第四节的配置方式表格。

### 1. Java：`java/Dockerfile`

| 内容      | 做法                                       | 原因                           |
| ------- | ---------------------------------------- | ---------------------------- |
| 基础镜像    | `eclipse-temurin:17-jre`                 | 只含 Java 运行环境，镜像小             |
| 环境变量    | `JAVA_OPTS`、`APP_PORT`                   | JVM 参数和端口可在运行时覆盖             |
| Jar 包占位 | `COPY app/*.jar /app/app.jar`            | 目录里有哪个 Jar 就打包哪个             |
| 安全      | 创建 `app` 用户并以它运行                         | 避免以 root 身份运行应用              |
| 启动入口    | `exec java $JAVA_OPTS -jar /app/app.jar` | `exec` 让 Java 进程能接收停止信号，正常关闭 |

```bash
# 目的：单独构建 Java 镜像（需先完成第二步，确认 java/app/app.jar 存在）
docker build -t lab/java-app:1.0 ./java
```

### 2. MySQL：直接使用官方镜像

MySQL 不需要 Dockerfile，在 `docker-compose.yml` 中用下面几行即可完成部署：

```yaml
image: mysql:8.0                                      # 直接使用官方镜像
environment:                                          # 密码和库名（首次启动时生效）
  MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
  MYSQL_DATABASE: ${MYSQL_DATABASE}
command:                                             # 启动参数
  - mysqld
  - --character-set-server=utf8mb4                   #   默认字符集
  - --collation-server=utf8mb4_general_ci            #   排序规则
  - --innodb-buffer-pool-size=256M                   #   缓冲池大小
volumes:
  - mysql-data:/var/lib/mysql                         # 数据卷：保存数据
  - ./mysql/initdb:/docker-entrypoint-initdb.d:ro     # 初始化 SQL 所在目录
```

初始化 SQL **只在数据目录为空时执行一次**。修改 `01-init.sql` 后不会自动重新执行，需要先删除数据卷（见第十节）。

初始化 SQL 的执行顺序是**先建库、再切换到该库、最后建表**：

```sql
-- 第 1 步：建库。IF NOT EXISTS 保证库已存在时跳过
CREATE DATABASE IF NOT EXISTS demo_db DEFAULT CHARACTER SET utf8mb4;
-- 第 2 步：切换数据库，之后的建表语句都创建在 demo_db 中
USE demo_db;
-- 第 3 步：建表
CREATE TABLE IF NOT EXISTS t_demo (...);
```

说明：官方镜像会先根据 `MYSQL_DATABASE` 环境变量建库，再执行 `initdb/` 目录下的脚本，所以严格来说脚本里的 `CREATE DATABASE` 不是必需的。但脚本中自己写上建库语句有两个好处：一是不依赖 `.env` 中的库名，库名改了脚本也不会因为找不到库而报错；二是学生能看到完整的"建库 → 建表"过程。

### 3. Redis、Kafka、ClickHouse、Flink：直接使用官方镜像

这些中间件都没有参与部署的 Dockerfile。以 Redis 为例，`docker-compose.yml` 中只有下面几行就完成了部署：

```yaml
image: redis:7.2                                      # 直接使用官方镜像
command: ["redis-server", "--appendonly", "yes",      # 启动参数：开启持久化
          "--requirepass", "${REDIS_PASSWORD}"]        #            设置密码
volumes:
  - redis-data:/data                                  # 数据卷：保存持久化文件
```

结论：官方镜像已经把安装和启动逻辑做好了，一般不需要自己构建。只有在下面两种情况下才需要为中间件编写 Dockerfile：

- 需要固定携带一批文件（例如 MySQL 的初始化 SQL）。
- 需要修改镜像内部的内容（例如安装额外工具）。

`mysql/Dockerfile`、`redis/Dockerfile`、`kafka/Dockerfile`、`clickhouse/Dockerfile`、`flink/Dockerfile`、`nginx/Dockerfile` 六个参考文件演示了这种情况下的写法，可以作为课后阅读。

***

## 八、第四步：理解 docker-compose.yml

**文件**：`docker-deploy-lab/docker-compose.yml`。文件中已逐段注释，下面按五个方面说明其作用。

### 1. 服务声明（services）

每个服务对应一个容器。本编排共声明 8 个服务：

| 服务名                 | 角色               | 镜像来源                 | 是否有健康检查  |
| ------------------- | ---------------- | -------------------- | -------- |
| `mysql`             | MySQL 数据库        | 官方镜像（`image`）        | 是        |
| `redis`             | Redis 缓存         | 官方镜像（`image`）        | 是        |
| `kafka`             | Kafka 消息队列       | 官方镜像（`image`）        | 是        |
| `clickhouse`        | ClickHouse 列式数据库 | 官方镜像（`image`）        | 是        |
| `flink-jobmanager`  | Flink 主节点        | 官方镜像（`image`）        | 是        |
| `flink-taskmanager` | Flink 工作节点       | 官方镜像（`image`），与主节点相同 | 否（依赖主节点） |
| `java-app`          | Java 应用占位服务      | 自建（`build`）          | 是        |
| `nginx`             | 前端静态页面服务         | 官方镜像（`image`）        | 是        |

声明镜像有两种写法：

```yaml
build:              # 写法一：自建镜像，执行 Dockerfile
  context: ./java
image: lab/java-app:1.0

image: redis:7.2    # 写法二：直接使用官方镜像，启动时自动拉取
```

### 2. 网络配置（networks）

```yaml
networks:
  backend:
    driver: bridge
```

所有服务都加入 `backend` 桥接网络后，容器之间可以直接用**服务名**作为主机名互相访问，例如 Java 服务连接 MySQL 的地址是 `mysql:3306`，不需要知道容器的 IP。

### 3. 数据卷挂载（volumes）

```yaml
volumes:
  mysql-data:        # 声明命名卷
```

| 数据卷               | 挂载到                   | 保存的内容             |
| ----------------- | --------------------- | ----------------- |
| `mysql-data`      | `/var/lib/mysql`      | MySQL 数据          |
| `redis-data`      | `/data`               | Redis 的 AOF 持久化文件 |
| `kafka-data`      | `/var/lib/kafka/data` | Kafka 消息日志        |
| `clickhouse-data` | `/var/lib/clickhouse` | ClickHouse 数据文件   |

执行 `docker compose down` 不会删除数据卷，只有 `docker compose down -v` 才会删除。

Flink 不挂载数据卷：本教程没有提交任何计算任务，没有需要保存的状态数据。

### 4. 端口映射（ports）

```yaml
ports:
  - "${MYSQL_PORT:-3306}:3306"    # 宿主机端口:容器端口
```

只有做了映射的端口才能从宿主机访问。例如 Flink 的 Web UI 通过 `8081:8081` 映射后，在浏览器访问 `http://localhost:8081` 即可打开。

### 5. 依赖关系配置（depends\_on）

```yaml
depends_on:
  mysql:
    condition: service_healthy     # 等 MySQL 健康检查通过
```

`depends_on` 有两种写法：

- 只写服务名：只保证**启动顺序**，不保证服务已可用。
- 加 `condition: service_healthy`：等依赖服务的**健康检查通过**后才启动。

本编排采用第二种写法，最终启动顺序为：

```text
第一批：mysql、redis、kafka、clickhouse、flink-jobmanager   （互不依赖，同时启动）
        ↓
第二批：flink-taskmanager   （等待 flink-jobmanager 健康）
        java-app            （等待 mysql、redis、kafka、clickhouse、flink-jobmanager 全部健康）
        注意：这两者互不等待，满足各自条件后就会启动，可能同时启动
        ↓
收尾：  nginx               （等待 java-app 健康）
```

说明：`flink-jobmanager` 不依赖其他服务，所以与基础组件同时启动；`java-app` 是唯一需要等待所有基础组件的服务。

健康检查通过 Compose 的 `healthcheck` 实现：每隔 `interval` 秒执行一次 `test` 命令，返回值为 0 视为健康。`start_period` 是启动宽限期，期间的失败不计入重试次数。

***

## 九、第五步：启动整套服务

**方式一：使用脚本（推荐）**

```bash
# 目的：构建镜像 → 启动并等待就绪 → 健康检查
bash scripts/start.sh
```

**方式二：手动执行命令**

```bash
# 目的：校验编排文件语法，并把与 .env 合并后的最终配置打印出来（-q 表示只校验不输出）
docker compose config -q

# 目的：构建 Java 镜像（首次执行会拉取基础镜像，耗时较长）
#       中间件都使用官方镜像，会在下一步启动时自动拉取
docker compose build

# 目的：后台启动全部服务，并等待所有健康检查通过（最多 300 秒）
docker compose up -d --wait --wait-timeout 300

# 目的：查看各服务状态，STATUS 列应全部为 Up (healthy)，flink-taskmanager 为 Up
docker compose ps
```

### 关于容器时间

本项目没有为容器设置时区，所有容器都使用 **UTC 时间**，比北京时间慢 8 小时。

- 表现：`docker logs` 输出的时间戳、MySQL 中 `NOW()` 返回的时间，都是 UTC 时间。
- 影响：不影响服务功能，查看日志时需要自己加 8 小时。
- 如需改用北京时间：在 `docker-compose.yml` 对应服务的 `environment` 下加一行 `TZ=Asia/Shanghai`，然后重新启动。

***

## 十、停止与清理

```bash
bash scripts/stop.sh            # 停止容器，容器和数据都保留
bash scripts/stop.sh down       # 停止并删除容器和网络，数据保留
bash scripts/stop.sh down -v    # 停止并删除容器、网络、数据卷（数据清空，需输入 yes 确认）
```

对应的 Compose 命令分别是 `docker compose stop`、`docker compose down`、`docker compose down -v`。

***

## 十一、部署验证步骤

部署完成后，按以下三步逐一检查。也可以执行 `bash scripts/healthcheck.sh` 自动完成全部检查。

### 1. 检查容器运行状态

```bash
# 目的：查看所有容器状态
docker compose ps
```

预期结果：

| 容器                    | Status             |
| --------------------- | ------------------ |
| lab-mysql             | `Up ... (healthy)` |
| lab-redis             | `Up ... (healthy)` |
| lab-kafka             | `Up ... (healthy)` |
| lab-clickhouse        | `Up ... (healthy)` |
| lab-flink-jobmanager  | `Up ... (healthy)` |
| lab-flink-taskmanager | `Up ...`           |
| lab-java-app          | `Up ... (healthy)` |
| lab-nginx             | `Up ... (healthy)` |

查看日志：

```bash
docker compose logs --tail=100 <服务名>    # 目的：查看某个服务最近 100 行日志
docker compose logs -f <服务名>            # 目的：持续跟踪日志，Ctrl+C 退出
```

### 2. 检查端口连通性

```bash
# Linux：输出 succeeded 表示端口可连通（其余端口替换端口号即可）
timeout 3 bash -c 'exec 3<>/dev/tcp/127.0.0.1/3306' && echo succeeded   # MySQL（3306）
timeout 3 bash -c 'exec 3<>/dev/tcp/127.0.0.1/6379' && echo succeeded   # Redis（6379）
timeout 3 bash -c 'exec 3<>/dev/tcp/127.0.0.1/9094' && echo succeeded   # Kafka（9094）
timeout 3 bash -c 'exec 3<>/dev/tcp/127.0.0.1/8123' && echo succeeded   # ClickHouse（8123）
timeout 3 bash -c 'exec 3<>/dev/tcp/127.0.0.1/8081' && echo succeeded   # Flink（8081）
timeout 3 bash -c 'exec 3<>/dev/tcp/127.0.0.1/8080' && echo succeeded   # Java（8080）
timeout 3 bash -c 'exec 3<>/dev/tcp/127.0.0.1/80'   && echo succeeded   # 前端（80）
```

### 3. 检查服务可用性

逐个服务执行以下命令：

```bash
# 目的：MySQL —— 登录并执行查询，输出 1 表示可用
docker compose exec mysql mysql -uroot -pRoot@123456 -N -e "SELECT 1"

# 目的：MySQL —— 确认初始化 SQL 已执行，能看到 demo_db 和 t_demo
docker compose exec mysql mysql -uroot -pRoot@123456 -e "SHOW DATABASES; USE demo_db; SHOW TABLES;"

# 目的：Redis —— 执行 PING，输出 PONG 表示可用
docker compose exec redis redis-cli -a Redis@123456 --no-auth-warning ping

# 目的：Kafka —— 列出主题，能正常返回（即使为空）表示 broker 可用
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list

# 目的：Kafka —— 创建一个测试主题，验证读写入口可用
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --create --topic demo-topic --partitions 1 --replication-factor 1

# 目的：ClickHouse —— 登录并执行查询，输出 1 表示可用
docker compose exec clickhouse clickhouse-client --user default --password Click@123456 --query "SELECT 1"

# 目的：ClickHouse —— 确认自动创建的数据库存在
docker compose exec clickhouse clickhouse-client --user default --password Click@123456 --query "SHOW DATABASES"
```

前端、Flink 与 Java 通过浏览器验证：

| 组件           | 访问地址                           | 预期结果                                                     |
| ------------ | ------------------------------ | -------------------------------------------------------- |
| 前端页面         | `http://localhost`             | 显示"前端页面部署成功"                                             |
| Flink Web UI | `http://localhost:8081`        | 页面显示 Available Task Slots 为 2；左侧 Task Managers 页面有 1 个节点 |
| Java 占位服务    | `http://localhost:8080/health` | 页面显示 `OK`                                                |
| Java 占位服务    | `http://localhost:8080/`       | 显示容器内读取到的环境变量                                            |

也可以用命令行：

```bash
# 目的：调用 Flink REST 接口，返回的 JSON 中 "taskmanagers":1 表示工作节点已注册
curl http://localhost:8081/overview

# 目的：请求 Java 健康接口，输出 OK 表示可用
curl http://localhost:8080/health
```

### 4. 检查数据持久化

```bash
# 目的：在 Redis 中写入一条数据
docker compose exec redis redis-cli -a Redis@123456 --no-auth-warning set name student

# 目的：删除并重新创建容器（不加 -v，数据卷保留）
docker compose down
docker compose up -d --wait

# 目的：重新读取数据，仍输出 student，说明数据已持久化
docker compose exec redis redis-cli -a Redis@123456 --no-auth-warning get name
```

***

## 十二、常见部署报错排查指引

| 现象                                                                      | 可能原因                                               | 排查与解决                                                                                                                      |
| ----------------------------------------------------------------------- | -------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `Cannot connect to the Docker daemon`                                   | Docker 服务未启动                                       | 执行 `sudo systemctl start docker`，再执行 `docker info` 确认                                                                      |
| `permission denied while trying to connect to the Docker daemon socket` | 当前用户没有操作 Docker 的权限                                | 执行 `sudo usermod -aG docker $USER` 后重新登录；或临时在命令前加 `sudo`                                                                   |
| `port is already allocated` 或 `address already in use`                  | 宿主机端口被占用                                           | 执行 `ss -lntp \| grep 3306` 找到占用进程；或修改 `.env` 中的端口后重新启动                                                                     |
| 拉取镜像超时（`i/o timeout`、`TLS handshake timeout`）                           | 网络问题                                               | 配置镜像加速地址（第二节），或重复执行命令                                                                                                      |
| 执行脚本报 `$'\r': command not found`                                        | 脚本是 Windows 换行符（CRLF），通常是文件经过 Windows 编辑器保存后产生的    | 执行 `sed -i 's/\r$//' scripts/*.sh` 转换换行符                                                                                   |
| 执行脚本报 `Permission denied`                                               | 脚本没有执行权限                                           | 用 `bash scripts/xxx.sh` 方式执行，或执行 `chmod +x scripts/*.sh`                                                                   |
| `COPY app/*.jar: no source files were specified`                        | `java/app/` 下没有 Jar 包                              | 确认 `java/app/app.jar` 存在，或放入你自己的 Jar 包                                                                                     |
| 服务状态为 `Restarting`                                                      | 容器启动后崩溃                                            | 执行 `docker compose logs --tail=100 <服务名>` 查看报错                                                                             |
| 服务状态长时间为 `starting` 后变为 `unhealthy`                                     | 健康检查未通过                                            | 查看该服务日志；确认端口、密码等配置是否正确                                                                                                     |
| `dependency failed to start: container X is unhealthy`                  | 被依赖的服务未就绪，后续服务没有启动                                 | 先按上一行排查服务 X                                                                                                                |
| 修改 `.env` 中的 MySQL 密码后无法登录                                              | 密码只在数据目录为空时初始化，之后修改不生效                             | 如需重置，执行 `docker compose down -v` 后重新启动（会清空数据）                                                                              |
| 修改 `01-init.sql` 后没有生效                                                  | 初始化 SQL 只在首次启动执行                                   | 同上，删除数据卷后重新启动                                                                                                              |
| Kafka 客户端连接后提示 `Connection refused`，地址是 `localhost:9092`                | 客户端使用了错误的监听地址                                      | 宿主机上的客户端用 `localhost:9094`；容器内的服务用 `kafka:9092`                                                                            |
| Flink Web UI 的 Task Managers 为 0                                        | TaskManager 未注册到 JobManager                        | 查看 `flink-taskmanager` 日志；确认 `docker-compose.yml` 中 `FLINK_PROPERTIES` 的 `jobmanager.rpc.address` 为 `flink-jobmanager`     |
| Kafka 容器反复重启，日志中出现 `Permission denied`                                  | 官方镜像以非 root 用户运行，对数据目录 `/var/lib/kafka/data` 没有写权限 | 删除 `docker-compose.yml` 中 kafka 服务的 `volumes` 配置及底部的 `kafka-data` 声明，然后执行 `docker compose down -v` 重新启动。代价是 Kafka 的消息不再持久化 |
| 前端访问报 403 或 404                                                         | `nginx/html` 目录下没有 `index.html`                    | 确认构建产物（`dist` 下的内容，而不是 `dist` 目录本身）已放入 `nginx/html`                                                                        |
| 浏览器打开 `http://localhost` 失败，`docker compose ps` 中 nginx 却是 healthy      | 宿主机的 80 端口被其他程序占用，或端口已改过                           | 在 `.env` 中把 `NGINX_PORT` 改为 `8088`，执行 `docker compose up -d`，然后访问 `http://localhost:8088`                                  |
| 容器被自动关闭，日志中有 `Killed` 或 `OOMKilled`                                     | 服务器可用内存不足                                          | 执行 `free -h` 查看内存使用情况；关闭不必要的程序，或升级服务器内存                                                                                    |
| 浏览器无法打开 `localhost:8081`，但容器状态正常                                        | 端口未映射或被修改                                          | 检查 `docker-compose.yml` 中的 `ports` 和 `.env` 中的 `FLINK_PORT`                                                                |
| 磁盘空间不足（`no space left on device`）                                       | 镜像和构建缓存过多                                          | 执行 `docker image prune` 与 `docker builder prune` 清理无用镜像和缓存                                                                 |

排查通用思路：先看状态 `docker compose ps`，再看日志 `docker compose logs <服务名>`，再进入容器检查 `docker compose exec <服务名> bash`。

***

## 十三、小结

| 步骤       | 用到的文件                     | 核心命令                          |
| -------- | ------------------------- | ----------------------------- |
| 配置环境变量   | `.env`                    | 无                             |
| 准备 Jar 包 | `java/app/app.jar`（已预先生成） | 无需操作                          |
| 构建镜像     | `java/Dockerfile`         | `docker compose build`        |
| 启动编排     | `docker-compose.yml`      | `docker compose up -d --wait` |
| 部署验证     | `scripts/healthcheck.sh`  | `bash scripts/healthcheck.sh` |
| 停止清理     | `scripts/stop.sh`         | `bash scripts/stop.sh`        |

掌握本教程后，可以尝试以下练习：

1. 把一个真实的 Spring Boot Jar 包放入 `java/app/`，重新构建并启动。
2. 在 `docker-compose.yml` 中增加一个组件（例如 Minio）。
3. 在 Linux 服务器上把命名数据卷改为挂载本机目录。
