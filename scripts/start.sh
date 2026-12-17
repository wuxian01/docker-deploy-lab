#!/usr/bin/env bash
# =============================================================================
# 文件：start.sh
# 存放路径：scripts/start.sh
# 用法：bash scripts/start.sh
# 作用：一键启动整套环境（构建镜像 → 启动并等待就绪 → 检查服务）
# =============================================================================

# set -e：任何一条命令出错，脚本立即停止
set -e

# 进入项目根目录（docker compose 必须在 docker-compose.yml 所在目录执行）
cd "$(dirname "$0")/.."

# 构建 Java 镜像（会把 java/app/app.jar 打包进去）。
# 中间件都使用官方镜像，不需要构建，会在下一步启动时自动拉取。
docker compose build

# 后台启动全部服务，并等待所有服务的健康检查通过（最多等 300 秒）
docker compose up -d --wait --wait-timeout 300

# 逐项检查各服务是否正常
bash scripts/healthcheck.sh
