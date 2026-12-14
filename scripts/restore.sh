#!/bin/bash

set -euo pipefail

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <backup-file.sql.gz>"
    exit 1
fi

BACKUP_FILE="$1"

if [ ! -f "$BACKUP_FILE" ]; then
    echo "ERROR: Backup file not found."
    exit 1
fi

gzip -t "$BACKUP_FILE"

RESTORE_DB="cloudtask_restore_$(date +%Y%m%d_%H%M%S)"

echo "Creating recovery database: $RESTORE_DB"

docker exec cloudtask-db sh -c \
    'createdb -U "$POSTGRES_USER" "$1"' \
    sh "$RESTORE_DB"

echo "Restoring database..."

gzip -dc "$BACKUP_FILE" | \
    docker exec -i cloudtask-db sh -c \
    'psql -X -v ON_ERROR_STOP=1 --single-transaction -U "$POSTGRES_USER" -d "$1"' \
    sh "$RESTORE_DB"

echo "Restore completed successfully."
echo "Recovery database: $RESTORE_DB"
