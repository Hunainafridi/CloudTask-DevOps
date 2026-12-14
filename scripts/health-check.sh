#!/bin/bash

set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="$PROJECT_DIR/logs"
LOG_FILE="$LOG_DIR/health-check.log"

mkdir -p "$LOG_DIR"

FAILED=0

{
    echo "========================================"
    echo " CLOUDTASK INFRASTRUCTURE HEALTH REPORT"
    echo " Author: Hunain Afridi"
    echo "========================================"
    echo "Date: $(date)"
    echo "Hostname: $(hostname)"
    echo

    echo "[CONTAINER STATUS]"

    for CONTAINER in cloudtask-db cloudtask-backend cloudtask-nginx
    do
        STATUS=$(docker inspect \
            --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' \
            "$CONTAINER" 2>/dev/null || echo "missing")

        case "$STATUS" in
            healthy|running)
                echo "[OK] $CONTAINER: $STATUS"
                ;;
            *)
                echo "[ERROR] $CONTAINER: $STATUS"
                FAILED=1
                ;;
        esac
    done

    echo
    echo "[APPLICATION HEALTH]"

    if curl -fsS --max-time 10 http://localhost/health; then
        echo
        echo "[OK] Application is responding"
    else
        echo "[ERROR] Application unavailable"
        FAILED=1
    fi

    echo
    echo "[MEMORY USAGE]"
    free -h

    echo
    echo "[DISK USAGE]"
    df -h /

    echo
    echo "[CPU LOAD]"
    uptime

    echo
    echo "[DOCKER RESOURCE USAGE]"
    docker stats --no-stream || FAILED=1

    echo "========================================"

    exit "$FAILED"

} 2>&1 | tee -a "$LOG_FILE"
