#!/usr/bin/env bash
set -euo pipefail

GPU=${1:-openblas}
APPIMAGE="dist/appimage/meetily_0.3.0_amd64.AppImage"
CONTAINER_NAME="meetily-backend"

if [ ! -f "$APPIMAGE" ]; then
    echo "AppImage not found at $APPIMAGE — run ./build.sh first"
    exit 1
fi

if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "Backend already running"
else
    if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        echo "Starting stopped backend container..."
        docker start "$CONTAINER_NAME"
    else
        echo "Creating backend container (GPU=$GPU)..."
        run_args=(-d --name "$CONTAINER_NAME" -p 5167:5167 -p 8178:8178
            -v meetily-models:/app/whisper/models
            -v meetily-data:/app/data)
        if [ "$GPU" = "cuda" ]; then
            run_args+=(--gpus all)
        fi
        docker run "${run_args[@]}" "meetily:$GPU"
    fi

    echo "Waiting for backend..."
    for i in $(seq 1 30); do
        if curl -sf http://127.0.0.1:5167/get-meetings >/dev/null 2>&1; then
            echo "Backend ready"
            break
        fi
        if [ "$i" -eq 30 ]; then
            echo "Backend failed to start — check: docker logs $CONTAINER_NAME"
            exit 1
        fi
        sleep 2
    done
fi

echo "Starting Meetily..."
exec "$APPIMAGE"
