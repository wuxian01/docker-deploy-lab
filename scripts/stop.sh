#!/usr/bin/env bash
# =============================================================================
# 文件：stop.sh
# 存放路径：scripts/stop.sh
# 用法：
#   bash scripts/stop.sh            停止容器，数据保留
#   bash scripts/stop.sh down       停止并删除容器，数据保留
#   bash scripts/stop.sh down -v    停止并删除容器和数据卷，数据全部清空
# =============================================================================

set -e

# 进入项目根目录
cd "$(dirname "$0")/.."

# 根据第一个参数决定执行哪种操作，不写参数时默认为 stop
case "${1:-stop}" in
    stop)
        docker compose stop
        ;;
    down)
        # 第二个参数是 -v 时表示要删除数据，删除前必须人工确认
        if [ "${2:-}" = "-v" ]; then
            read -r -p "该操作会删除全部数据且无法恢复，确认请输入 yes：" answer
            if [ "$answer" != "yes" ]; then
                echo "已取消操作。"
                exit 0
            fi
        fi
        docker compose down ${2:-}
        ;;
    *)
        echo "用法：bash scripts/stop.sh [stop | down | down -v]"
        exit 1
        ;;
esac

echo "操作完成。"
