#!/usr/bin/env bash
set -euo pipefail

CONTAINER_NAME="rikkei-course-service"
IMAGE_NAME="nginxdemos/hello"
HOST_PORT="8081"
CONTAINER_PORT="80"

if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: Docker CLI chua duoc cai dat hoac khong nam trong PATH." >&2
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "ERROR: Khong the ket noi Docker daemon. Hay mo Docker Desktop va bat WSL integration (neu dung WSL)." >&2
    exit 1
fi

if docker container inspect "$CONTAINER_NAME" >/dev/null 2>&1; then
    echo "Container '$CONTAINER_NAME' da ton tai."
    echo "Kiem tra image va port mapping..."
    ACTUAL_IMAGE="$(docker inspect --format '{{.Config.Image}}' "$CONTAINER_NAME")"
    ACTUAL_PORT="$(docker port "$CONTAINER_NAME" "${CONTAINER_PORT}/tcp" 2>/dev/null || true)"
    if [[ "$ACTUAL_IMAGE" != "$IMAGE_NAME" ]] || [[ "$ACTUAL_PORT" != *":${HOST_PORT}"* ]]; then
        echo "ERROR: Container cung ten dang co image hoac port mapping khac." >&2
        echo "Hay kiem tra bang: docker inspect $CONTAINER_NAME" >&2
        echo "Neu muon tao lai, hay chay: docker rm -f $CONTAINER_NAME" >&2
        exit 1
    fi
    if [[ "$(docker inspect --format '{{.State.Running}}' "$CONTAINER_NAME")" == "true" ]]; then
        echo "Container dang chay; khong can khoi tao lai."
    else
        echo "Khoi dong lai container cu..."
        docker start "$CONTAINER_NAME"
    fi
else
    echo "[1/3] Tai image $IMAGE_NAME (neu chua co) va khoi chay container..."
    docker run -d \
        --name "$CONTAINER_NAME" \
        -p "${HOST_PORT}:${CONTAINER_PORT}" \
        "$IMAGE_NAME"
fi

echo
echo "[2/3] Kiem tra container dang hoat dong:"
docker ps --filter "name=^/${CONTAINER_NAME}$"

echo
echo "[3/3] Kiem tra HTTP tai http://localhost:${HOST_PORT}:"
if command -v curl >/dev/null 2>&1; then
    curl --retry 5 --retry-delay 1 --retry-connrefused -fsSI "http://localhost:${HOST_PORT}/"
    echo "SUCCESS: Nginx mock da tra loi qua cong ${HOST_PORT}."
else
    echo "Chua cai curl. Co the thu bang trinh duyet: http://localhost:${HOST_PORT}"
fi

echo "Mo trinh duyet: http://localhost:${HOST_PORT}"
