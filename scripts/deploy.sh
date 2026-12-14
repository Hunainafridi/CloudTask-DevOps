#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REGISTRY="ghcr.io/hunainafridi/cloudtask-devops"
VERSION="${1:-}"

cd "$PROJECT_DIR"

if [[ ! "$VERSION" =~ ^[a-f0-9]{40}$ ]]; then
    echo "Usage: $0 <git-commit-sha>"
    exit 1
fi

exec 9>.deploy.lock
flock -n 9 || {
    echo "Another deployment is running."
    exit 1
}

IMAGE="$REGISTRY:$VERSION"
ROLLBACK_IMAGE="cloudtask-backend:rollback"

unset CLOUDTASK_IMAGE

compose() {
    docker compose \
        --env-file .env \
        --env-file .deploy.env "$@"
}

save_image() {
    printf 'CLOUDTASK_IMAGE=%s\n' "$1" > .deploy.env.tmp
    mv .deploy.env.tmp .deploy.env
}

check_health() {
    curl -fsS \
        --max-time 10 \
        --retry 5 \
        --retry-all-errors \
        --retry-delay 3 \
        http://localhost/health
}

echo "======================================"
echo " CLOUDTASK AUTOMATED DEPLOYMENT"
echo "======================================"
echo "Version: $VERSION"
echo "Date: $(date)"

echo "[1/6] Saving previous image..."

PREVIOUS_IMAGE=$(docker inspect \
    --format '{{.Image}}' cloudtask-backend)

docker tag "$PREVIOUS_IMAGE" "$ROLLBACK_IMAGE"

echo "[2/6] Pulling new image..."
docker pull "$IMAGE"

rollback() {
    echo "Deployment failed. Starting rollback..."

    save_image "$ROLLBACK_IMAGE"

    if compose up -d --no-build --no-deps \
        --wait --wait-timeout 120 backend \
        && compose restart nginx \
        && check_health; then

        echo "Rollback successful."
    else
        echo "ERROR: Rollback failed. Manual recovery required."
    fi

    exit 1
}

echo "[3/6] Updating deployment configuration..."
save_image "$IMAGE"

compose config --quiet || rollback

echo "[4/6] Deploying backend..."

compose up -d \
    --no-build \
    --no-deps \
    --wait \
    --wait-timeout 120 backend || rollback

echo "[5/6] Restarting Nginx..."
compose restart nginx || rollback

echo "[6/6] Checking application health..."
check_health || rollback

echo
echo "Deployment completed successfully."
compose ps
