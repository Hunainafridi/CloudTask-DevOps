#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

export PATH="/usr/local/bin:/usr/bin:/bin:/snap/bin:$PATH"

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BACKUP_DIR="$PROJECT_DIR/backups"
S3_BUCKET="cloudtask-backups-hunain-2026"
AWS_REGION="eu-north-1"

cd "$PROJECT_DIR"

echo "======================================"
echo "     CLOUDTASK AWS S3 BACKUP"
echo "======================================"
echo "Date: $(date)"

echo "[1/5] Checking S3 bucket access..."

aws s3 ls "s3://$S3_BUCKET/" \
    --region "$AWS_REGION" > /dev/null

echo "[2/5] Creating PostgreSQL backup..."

"$PROJECT_DIR/scripts/backup.sh"

echo "[3/5] Verifying local backup..."

LATEST_BACKUP=$(find "$BACKUP_DIR" \
    -maxdepth 1 \
    -type f \
    -name 'cloudtask_*.sql.gz' \
    | sort | tail -n 1)

if [[ -z "$LATEST_BACKUP" ]]; then
    echo "ERROR: No backup file found."
    exit 1
fi

gzip -t "$LATEST_BACKUP"

BACKUP_NAME=$(basename "$LATEST_BACKUP")

echo "[4/5] Uploading backup to AWS S3..."

aws s3 cp "$LATEST_BACKUP" \
    "s3://$S3_BUCKET/backups/$BACKUP_NAME" \
    --region "$AWS_REGION" \
    --only-show-errors

echo "[5/5] Verifying remote backup..."

aws s3api head-object \
    --bucket "$S3_BUCKET" \
    --key "backups/$BACKUP_NAME" \
    --region "$AWS_REGION" \
    --query '{Size:ContentLength,Encryption:ServerSideEncryption}'

echo "======================================"
echo " S3 BACKUP COMPLETED SUCCESSFULLY"
echo "======================================"
echo "Backup: $BACKUP_NAME"
