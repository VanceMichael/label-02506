#!/bin/bash

# 回滚脚本
# 使用方法: ./rollback.sh <environment>
# 环境可选: dev, test, prod

ENV=$1

if [ -z "$ENV" ]; then
    echo "Usage: $0 <environment>"
    echo "Environments: dev, test, prod"
    exit 1
fi

# 加载环境变量
case $ENV in
    dev)
        export DB_URL=$DEV_DB_URL
        export DB_USERNAME=$DEV_DB_USERNAME
        export DB_PASSWORD=$DEV_DB_PASSWORD
        export REGISTRY="ghcr.io"
        export IMAGE_NAME="clinic-management/clinic-backend"
        ;;
    test)
        export DB_URL=$TEST_DB_URL
        export DB_USERNAME=$TEST_DB_USERNAME
        export DB_PASSWORD=$TEST_DB_PASSWORD
        export REGISTRY="ghcr.io"
        export IMAGE_NAME="clinic-management/clinic-backend"
        ;;
    prod)
        export DB_URL=$PROD_DB_URL
        export DB_USERNAME=$PROD_DB_USERNAME
        export DB_PASSWORD=$PROD_DB_PASSWORD
        export REGISTRY="ghcr.io"
        export IMAGE_NAME="clinic-management/clinic-backend"
        ;;
    *)
        echo "Invalid environment: $ENV"
        exit 1
        ;;
esac

BACKUP_IMAGE="$REGISTRY/$IMAGE_NAME:backup"
LATEST_IMAGE="$REGISTRY/$IMAGE_NAME:latest"

echo "Rolling back $ENV environment to previous version..."

# 检查备份镜像是否存在
echo "Checking if backup image $BACKUP_IMAGE exists..."
if ! docker image inspect $BACKUP_IMAGE > /dev/null 2>&1; then
    echo "Error: Backup image $BACKUP_IMAGE not found. Cannot rollback."
    exit 1
fi

# 验证备份镜像完整性
echo "Verifying backup image integrity..."
if ! docker inspect $BACKUP_IMAGE --format='{{.Id}}' > /dev/null 2>&1; then
    echo "Error: Backup image $BACKUP_IMAGE is corrupted."
    exit 1
fi

# 将备份镜像标记为最新
docker tag $REGISTRY/$IMAGE_NAME:backup $REGISTRY/$IMAGE_NAME:latest

# 重启服务
docker-compose up -d backend

echo "Rollback completed successfully!"
echo "Service is running at: $(docker-compose port backend 8080)"
