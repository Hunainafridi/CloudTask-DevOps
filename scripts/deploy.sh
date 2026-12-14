#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REGISTRY="ghcr.io/hunainafridi/cloudtask-devops"
VERSION="${1:-}"

cd "$PROJECT_DIR"

if [[ ! "$VERSION" =~ ^[a-f0-9]{40}$ ]]; then
    echo "Usage: $0 <git-commit-sha>"
    exit 1
fi

IMAGE="$REGISTRY:$VERSION"

echo "======================================"
echo " CLOUDTASK AUTOMATED DEPLOYMENT"
echo "======================================"
echo "Image: $IMAGE"
echo "Date: $(date)"

PREVIOUS_IMAGE=$(docker inspect \
    --format '{{.Image}}' cloudtask-backend)

ROLLBACK_IMAGE="cloudtask-backend:rollback"

docker tag "$PREVIOUS_IMAGE" "$ROLLBACK_IMAGE"

echo "[1/5] Pulling Docker image..."
docker pull "$IMAGE"

echo "[2/5] Validating configuration..."
export CLOUDTASK_IMAGE="$IMAGE"
docker compose config --quiet

rollback() {
    echo "Deployment failed. Rolling back..."

    export CLOUDTASK_IMAGE="$ROLLBACK_IMAGE"

    docker compose up -d \
        --no-build --no-deps --wait backend

    docker compose restart nginx

    curl -fsS --retry 5 --retry-delay 3 \
        http://localhost/health

    echo "Previous application restored."
    exit 1
}

echo "[3/5] Deploying backend..."

docker compose up -d \
    --no-build --no-deps --wait backend || rollback

echo "[4/5] Restarting Nginx..."
docker compose restart nginx || rollback

echo "[5/5] Checking application health..."

curl -fsS --retry 5 --retry-delay 3 \
    http://localhost/health || rollback

echo
echo "Deployment successful!"
docker compose ps

