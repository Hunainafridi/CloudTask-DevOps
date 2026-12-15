#!/usr/bin/env bash

set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG_FILE="$PROJECT_DIR/logs/resource-monitor.log"

mkdir -p "$PROJECT_DIR/logs"

FAILED=0

check_resource() {
    local name="$1"
    local usage="$2"

    if (( usage >= 90 )); then
        echo "[CRITICAL] $name: ${usage}%"
        FAILED=1
    elif (( usage >= 75 )); then
        echo "[WARNING] $name: ${usage}%"
    else
        echo "[OK] $name: ${usage}%"
    fi
}

{
    echo "======================================"
    echo " CLOUDTASK RESOURCE MONITOR"
    echo " Author: Hunain Afridi"
    echo " Date: $(date -u)"
    echo "======================================"

    RAM=$(awk '
        /MemTotal:/ {total=$2}
        /MemAvailable:/ {available=$2}
        END {printf "%d", (total-available)*100/total}
    ' /proc/meminfo)

    DISK=$(df -P / | awk 'NR==2 {
        gsub(/%/,"",$5); print $5
    }')

    check_resource "RAM" "$RAM"
    check_resource "Root disk" "$DISK"

    for CONTAINER in cloudtask-backend cloudtask-db cloudtask-nginx
    do
        if USAGE=$(docker stats --no-stream \
            --format '{{.MemPerc}}' "$CONTAINER"); then

            USAGE=${USAGE%\%}
            USAGE=${USAGE%%.*}

            if [[ "$USAGE" =~ ^[0-9]+$ ]]; then
                check_resource "$CONTAINER memory" "$USAGE"
            else
                echo "[ERROR] Invalid container metrics"
                FAILED=1
            fi
        else
            echo "[ERROR] $CONTAINER unavailable"
            FAILED=1
        fi
    done

    echo "======================================"

    exit "$FAILED"

} 2>&1 | tee -a "$LOG_FILE"
