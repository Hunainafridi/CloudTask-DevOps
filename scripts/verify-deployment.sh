#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

echo "========================================"
echo " CLOUDTASK DEPLOYMENT VERIFICATION"
echo "========================================"

echo "Date: $(date)"
echo "Hostname: $(hostname)"

echo
echo "[1/7] Container status"

docker compose --env-file .env \
    --env-file .deploy.env ps

echo
echo "[2/7] Application health"

curl -fsS --max-time 10 \
    http://localhost/health

echo
echo "[3/7] Deployed Docker image"

docker inspect cloudtask-backend \
    --format '{{.Config.Image}}'

echo
echo "[4/7] Database connectivity"

docker exec cloudtask-db sh -c \
    'pg_isready -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"'

echo
echo "[5/7] Task API verification"

curl -fsS --max-time 10 \
    http://localhost/api/tasks > /dev/null

echo "Task API: OK"

echo
echo "[6/7] Docker resource usage"

docker stats --no-stream

echo
echo "[7/7] Server resources"

free -h
df -h /
uptime

echo
echo "========================================"
echo " DEPLOYMENT VERIFICATION PASSED"
echo "========================================"
