#!/usr/bin/env bash

set -uo pipefail
umask 077

export PATH="/usr/local/bin:/usr/bin:/bin:/snap/bin:$PATH"

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPORT="$PROJECT_DIR/logs/infrastructure-audit.log"

mkdir -p "$PROJECT_DIR/logs"
cd "$PROJECT_DIR"

FAILED=0

check() {
    local name="$1"
    shift

    if "$@" >/dev/null 2>&1; then
        printf '[PASS] %s\n' "$name"
    else
        printf '[FAIL] %s\n' "$name"
        FAILED=$((FAILED + 1))
    fi
}

{
    echo "========================================"
    echo " CLOUDTASK INFRASTRUCTURE AUDIT"
    echo " Author: Hunain Afridi"
    echo " Date: $(date -u)"
    echo " Host: $(hostname)"
    echo "========================================"

    echo
    echo "[1] SYSTEM RESOURCES"
    uptime
    free -h
    df -h /
    swapon --show

    echo
    echo "[2] INFRASTRUCTURE SERVICES"

    check "Docker service" systemctl is-active --quiet docker
    check "Cron service" systemctl is-active --quiet cron
    check "Docker Compose" docker compose version
    check "AWS CLI" aws --version

    echo
    echo "[3] APPLICATION HEALTH"

    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

    check "Application HTTP health" \
        curl -fsS --max-time 10 http://localhost/health

    check "PostgreSQL readiness" \
        docker exec cloudtask-db sh -c \
        'pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB"'

    echo
    echo "[4] DOCKER INFRASTRUCTURE"

    check "Application network" \
        docker network inspect cloudtask-network

    check "Persistent database volume" \
        docker volume inspect cloudtask-postgres-data

    docker stats --no-stream

    echo
    echo "[5] BACKUP INFRASTRUCTURE"

    check "Local backup script" test -x scripts/backup.sh
    check "Local restore script" test -x scripts/restore.sh
    check "S3 backup script" test -x scripts/s3-backup.sh

    check "S3 bucket access" \
        aws s3 ls s3://cloudtask-backups-hunain-2026/ \
        --region eu-north-1

    LATEST_BACKUP=$(find backups -maxdepth 1 \
        -type f -name 'cloudtask_*.sql.gz' \
        | sort | tail -n 1)

    if [[ -n "$LATEST_BACKUP" ]]; then
        check "Latest backup integrity" gzip -t "$LATEST_BACKUP"
    else
        echo "[FAIL] No local database backup"
        FAILED=$((FAILED + 1))
    fi

    echo
    echo "[6] DEPLOYMENT SECURITY"

    check "Deployment script syntax" bash -n scripts/deploy.sh
    check "Environment file ignored by Git" git check-ignore -q .env
    check "Deployment environment ignored" git check-ignore -q .deploy.env

    if [[ -f .env && "$(stat -c '%a' .env)" == "600" ]]; then
        echo "[PASS] Environment file permissions"
    else
        echo "[FAIL] Environment file permissions"
        FAILED=$((FAILED + 1))
    fi

    echo
    echo "[7] NETWORK EXPOSURE"
    ss -tuln

    echo
    echo "[8] SCHEDULED AUTOMATION"
    crontab -l

    echo
    echo "========================================"
    echo " Failed checks: $FAILED"

    if [[ "$FAILED" -eq 0 ]]; then
        echo " AUDIT RESULT: PASSED"
    else
        echo " AUDIT RESULT: ATTENTION REQUIRED"
    fi

    echo "========================================"

    if [[ "$FAILED" -ne 0 ]]; then
        exit 1
    fi

} 2>&1 | tee "$REPORT"
