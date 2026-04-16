#!/bin/bash

set -e

BACKUP_DIR="./backup"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
DB_CONTAINER="clinic-mysql-prod"
DB_NAME="clinic_db_prod"
DB_PASSWORD=${MYSQL_ROOT_PASSWORD}

mkdir -p "$BACKUP_DIR"

echo "Starting database backup..."
docker exec $DB_CONTAINER mysqldump -uroot -p"$DB_PASSWORD" "$DB_NAME" > "$BACKUP_DIR/backup_$TIMESTAMP.sql"

gzip "$BACKUP_DIR/backup_$TIMESTAMP.sql"

echo "Backup completed: $BACKUP_DIR/backup_$TIMESTAMP.sql.gz"

# 保留最近 7 天的备份
find "$BACKUP_DIR" -name "backup_*.sql.gz" -mtime +7 -delete

echo "Old backups cleaned up"
