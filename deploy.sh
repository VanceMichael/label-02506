#!/bin/bash

# 部署脚本
# 使用方法: ./deploy.sh <environment> <image_tag>
# 环境可选: dev, test, prod

ENV=$1
IMAGE_TAG=$2

if [ -z "$ENV" ] || [ -z "$IMAGE_TAG" ]; then
    echo "Usage: $0 <environment> <image_tag>"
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
        # 生产环境备份当前版本
        docker tag $REGISTRY/$IMAGE_NAME:latest $REGISTRY/$IMAGE_NAME:backup
        ;;
    *)
        echo "Invalid environment: $ENV"
        exit 1
        ;;
esac

export IMAGE_TAG=$IMAGE_TAG
FULL_IMAGE_NAME="$REGISTRY/$IMAGE_NAME:$IMAGE_TAG"

echo "Deploying $FULL_IMAGE_NAME to $ENV environment..."

# 检查镜像是否存在
echo "Checking if image $FULL_IMAGE_NAME exists..."
if ! docker pull $FULL_IMAGE_NAME > /dev/null 2>&1; then
    echo "Error: Image $FULL_IMAGE_NAME not found in registry!"
    exit 1
fi

echo "Image found, proceeding with deployment..."

# 拉取最新镜像
docker-compose pull backend

# 启动服务
docker-compose up -d backend

echo "Deployment completed successfully!"
echo "Service is running at: $(docker-compose port backend 8080)"
