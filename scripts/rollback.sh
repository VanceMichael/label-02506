#!/bin/bash

set -e

ENV=${1:-prod}
BACKUP_FILE=$2

case $ENV in
  dev)
    COMPOSE_FILE="docker-compose.dev.yml"
    DB_CONTAINER="clinic-mysql-dev"
    DB_NAME="clinic_db_dev"
    IMAGE_TAG="develop"
    ;;
  staging)
    COMPOSE_FILE="docker-compose.staging.yml"
    DB_CONTAINER="clinic-mysql-staging"
    DB_NAME="clinic_db_staging"
    IMAGE_TAG="release"
    ;;
  prod)
    COMPOSE_FILE="docker-compose.prod.yml"
    DB_CONTAINER="clinic-mysql-prod"
    DB_NAME="clinic_db_prod"
    IMAGE_TAG="latest"
    ;;
  *)
    echo "Invalid environment: $ENV"
    echo "Usage: $0 [dev|staging|prod] [backup_file]"
    exit 1
    ;;
esac

echo "Rolling back $ENV environment..."

# 获取当前镜像ID
CURRENT_IMAGE=$(docker images --format "{{.ID}}" ghcr.io/${REGISTRY_IMAGE}:$IMAGE_TAG)

# 获取上一个镜像ID
PREVIOUS_IMAGE=$(docker images --format "{{.ID}}" ghcr.io/${REGISTRY_IMAGE} | grep -v "$CURRENT_IMAGE" | head -n 1)

if [ -z "$PREVIOUS_IMAGE" ]; then
    echo "No previous image found!"
    exit 1
fi

echo "Current image: $CURRENT_IMAGE"
echo "Previous image: $PREVIOUS_IMAGE"

# 回滚数据库（如果提供了备份文件）
if [ -n "$BACKUP_FILE" ]; then
    if [ ! -f "$BACKUP_FILE" ]; then
        echo "Backup file not found: $BACKUP_FILE"
        exit 1
    fi
    
    echo "Restoring database from backup: $BACKUP_FILE"
    
    # 解压如果是 gzip 文件
    if echo "$BACKUP_FILE" | grep -q '\.gz$'; then
        gunzip -c "$BACKUP_FILE" | docker exec -i $DB_CONTAINER mysql -uroot -p"$MYSQL_ROOT_PASSWORD" $DB_NAME
    else
        docker exec -i $DB_CONTAINER mysql -uroot -p"$MYSQL_ROOT_PASSWORD" $DB_NAME < "$BACKUP_FILE"
    fi
    
    echo "Database restored successfully"
fi

# 回滚应用镜像
echo "Rolling back application..."
docker tag $PREVIOUS_IMAGE ghcr.io/${REGISTRY_IMAGE}:$IMAGE_TAG
docker-compose -f $COMPOSE_FILE up -d --force-recreate backend

echo "Rollback completed successfully"
