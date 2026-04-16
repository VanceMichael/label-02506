#!/bin/bash

set -e

ENV=${1:-dev}

case $ENV in
  dev)
    COMPOSE_FILE="docker-compose.dev.yml"
    IMAGE_TAG="develop"
    ;;
  staging)
    COMPOSE_FILE="docker-compose.staging.yml"
    IMAGE_TAG="release"
    ;;
  prod)
    COMPOSE_FILE="docker-compose.prod.yml"
    IMAGE_TAG="latest"
    ;;
  *)
    echo "Invalid environment: $ENV"
    echo "Usage: $0 [dev|staging|prod]"
    exit 1
    ;;
esac

echo "Deploying to $ENV environment..."

# 加载环境变量
if [ -f .env.$ENV ]; then
    export $(cat .env.$ENV | grep -v '^#' | xargs)
fi

# 拉取最新镜像
echo "Pulling latest image..."
docker pull ghcr.io/${REGISTRY_IMAGE}:$IMAGE_TAG

# 备份（生产环境
if [ "$ENV" = "prod" ]; then
    ./scripts/backup.sh
fi

# 部署
echo "Starting deployment..."
docker-compose -f $COMPOSE_FILE up -d --force-recreate

# 清理旧镜像
docker image prune -f

echo "Deployment to $ENV completed successfully"
