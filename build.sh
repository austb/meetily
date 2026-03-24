#!/usr/bin/env bash
set -euo pipefail

GPU=${1:-openblas}

case "$GPU" in
  cpu|openblas|cuda) ;;
  *) echo "Usage: $0 [cpu|openblas|cuda]"; exit 1 ;;
esac

echo "=== Building backend (GPU=$GPU) ==="
docker build -f Dockerfile.linux --build-arg GPU="$GPU" -t "meetily:$GPU" backend/

echo "=== Building frontend (AppImage + deb) ==="
docker build -f Dockerfile.appimage -t meetily-appimage .

echo "=== Extracting artifacts to dist/ ==="
mkdir -p dist
container=$(docker create meetily-appimage)
docker cp "$container:/output/appimage/" dist/
docker cp "$container:/output/deb/" dist/
docker rm "$container" >/dev/null

echo "=== Done ==="
ls -lh dist/appimage/ dist/deb/
