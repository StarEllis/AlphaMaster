#!/bin/sh
set -eu

cd "$(dirname "$0")"

if ! command -v docker >/dev/null 2>&1; then
    echo "错误：未安装 Docker。请先安装 Docker Engine。" >&2
    exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
    echo "错误：未安装 Docker Compose 插件。" >&2
    exit 1
fi

export ALPHAMASTER_PORT="${ALPHAMASTER_PORT:-8765}"

echo "正在构建并启动 AlphaMaster..."
docker compose up -d --build

container_id="$(docker compose ps -q alphamaster)"
if [ -z "$container_id" ]; then
    echo "错误：AlphaMaster 容器未创建。" >&2
    exit 1
fi

echo "等待服务健康检查..."
attempt=0
while [ "$attempt" -lt 30 ]; do
    status="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$container_id")"
    if [ "$status" = "healthy" ]; then
        echo "AlphaMaster 已启动：http://服务器IP:${ALPHAMASTER_PORT}"
        exit 0
    fi
    if [ "$status" = "unhealthy" ] || [ "$status" = "exited" ]; then
        echo "启动失败，最近日志如下：" >&2
        docker compose logs --tail=100 alphamaster >&2
        exit 1
    fi
    attempt=$((attempt + 1))
    sleep 2
done

echo "服务仍在启动，请运行 docker compose ps 和 docker compose logs -f alphamaster 查看状态。"
