#!/bin/bash

set -euo pipefail
umask 077

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BACKUP_DIR="$PROJECT_DIR/backups"
TIMESTAMP=$(date +%Y-%m-%d_%H-%M-%S)
BACKUP_FILE="$BACKUP_DIR/cloudtask_$TIMESTAMP.sql.gz"

mkdir -p "$BACKUP_DIR"

trap 'rm -f "$BACKUP_FILE.tmp"' EXIT

echo "Starting PostgreSQL backup..."

docker exec cloudtask-db sh -c \
    'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB"' \
    | gzip > "$BACKUP_FILE.tmp"

gzip -t "$BACKUP_FILE.tmp"

mv "$BACKUP_FILE.tmp" "$BACKUP_FILE"

echo "Backup completed successfully."
echo "Backup file: $BACKUP_FILE"

du -h "$BACKUP_FILE"

find "$BACKUP_DIR" -type f \
    -name "cloudtask_*.sql.gz" -mtime +7 -delete

echo "Backup cleanup completed."
