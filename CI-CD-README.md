# CI/CD 流水线配置说明

## 概述

本项目使用 GitHub Actions 实现完整的 CI/CD 流水线，支持开发、测试、生产三个环境的自动化部署。

## 分支策略

- `develop` - 开发环境分支，代码合并后自动部署
- `release` - 测试环境分支，代码合并后自动部署
- `main` - 生产环境分支，代码合并后需要手动审批才能部署
- `feature/*` - 功能开发分支，仅运行 CI 检查
- `bugfix/*` - Bug 修复分支，仅运行 CI 检查

## GitHub Secrets 配置

需要在 GitHub 仓库的 Settings > Secrets and variables > Actions 中配置以下 Secrets：

### 通用配置

| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `GITHUB_TOKEN` | GitHub 自动生成的 token，用于推送镜像 | （自动生成，无需手动配置） |
| `SONAR_TOKEN` | SonarQube 认证令牌 | `sqp_xxxxxxxxxxxxxxxxxxxx` |
| `SONAR_HOST_URL` | SonarQube 服务器地址 | `https://sonarqube.example.com` |

### 开发环境配置

| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `DEV_SERVER_HOST` | 开发服务器 IP 或域名 | `dev.example.com` |
| `DEV_SERVER_USER` | 开发服务器 SSH 用户名 | `ubuntu` |
| `DEV_SERVER_SSH_KEY` | 开发服务器 SSH 私钥 | `-----BEGIN RSA PRIVATE KEY-----...` |
| `DEV_DB_PASSWORD` | 开发环境数据库密码 | `secure_password` |

### 测试环境配置

| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `STAGING_SERVER_HOST` | 测试服务器 IP 或域名 | `staging.example.com` |
| `STAGING_SERVER_USER` | 测试服务器 SSH 用户名 | `ubuntu` |
| `STAGING_SERVER_SSH_KEY` | 测试服务器 SSH 私钥 | `-----BEGIN RSA PRIVATE KEY-----...` |
| `STAGING_DB_PASSWORD` | 测试环境数据库密码 | `secure_password` |

### 生产环境配置

| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `PROD_SERVER_HOST` | 生产服务器 IP 或域名 | `prod.example.com` |
| `PROD_SERVER_USER` | 生产服务器 SSH 用户名 | `ubuntu` |
| `PROD_SERVER_SSH_KEY` | 生产服务器 SSH 私钥 | `-----BEGIN RSA PRIVATE KEY-----...` |
| `PROD_DB_PASSWORD` | 生产环境数据库密码 | `very_secure_password` |

## GitHub Environments 配置

需要创建以下 Environments：

1. **development** - 开发环境（无需审批）
2. **staging** - 测试环境（无需审批）
3. **production** - 生产环境（需要审批）

### 生产环境审批配置

1. 进入仓库 Settings > Environments > production
2. 勾选 "Required reviewers"
3. 添加审批人员
4. 可选：配置等待计时器

## 流水线阶段说明

### 1. CI 阶段（持续集成）

触发条件：所有分支的 push 和 pull_request 事件

#### 1.1 构建与测试 (build-and-test)

- 检出代码
- 设置 JDK 21 环境
- 缓存 Maven 依赖
- 编译代码
- 运行单元测试
- 运行集成测试
- 上传测试报告

#### 1.2 代码质量检查 (code-quality)

- SonarQube 代码扫描
- 检查代码覆盖率
- 检查代码异味
- 检查安全漏洞

#### 1.3 Docker 镜像构建 (build-docker-image)

触发条件：develop、release、main 分支的 push 事件

- 设置 Docker Buildx
- 登录 GitHub Container Registry (ghcr.io)
- 构建 Docker 镜像
- 推送镜像到 ghcr.io

### 2. CD 阶段（持续部署）

#### 2.1 开发环境部署 (deploy-dev)

触发条件：develop 分支 push 且 CI 阶段成功

- 自动部署到开发服务器
- 无需审批

#### 2.2 测试环境部署 (deploy-staging)

触发条件：release 分支 push 且 CI 阶段成功

- 自动部署到测试服务器
- 无需审批

#### 2.3 生产环境部署 (deploy-production)

触发条件：main 分支 push 且 CI 阶段成功

- 需要手动审批
- 审批通过后部署到生产服务器

#### 2.4 回滚 (rollback)

触发条件：手动触发 (workflow_dispatch)

- 支持回滚到指定版本
- 支持快速回滚到上一个版本

## 服务器准备

### 系统要求

- Ubuntu 20.04+ 或 CentOS 7+
- Docker 20.10+
- Docker Compose 2.0+
- 至少 2GB 内存
- 至少 20GB 磁盘空间

### 服务器初始化

```bash
# 安装 Docker
curl -fsSL https://get.docker.com | bash

# 启动 Docker
sudo systemctl start docker
sudo systemctl enable docker

# 创建应用目录
sudo mkdir -p /opt/clinic-management
sudo chown $USER:$USER /opt/clinic-management

# 配置 SSH 访问（将公钥添加到 authorized_keys）
mkdir -p ~/.ssh
chmod 700 ~/.ssh
echo "your_public_key" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### 项目文件部署

在每个服务器的 `/opt/clinic-management` 目录下需要以下文件：

```
/opt/clinic-management/
├── docker-compose.dev.yml     # 或 docker-compose.staging.yml / docker-compose.prod.yml
├── .env                       # 环境变量配置
├── sql/
│   └── clinic_db.sql          # 数据库初始化脚本
└── nginx/                     # 仅生产环境
    ├── conf.d/
    │   └── clinic.conf
    └── ssl/                   # SSL 证书目录
```

## 环境配置说明

### 开发环境 (dev)

- 端口：8081
- 数据库端口：3307
- 数据库名：clinic_db_dev
- 特性：
  - 显示 SQL 日志
  - Thymeleaf 缓存关闭
  - Debug 级别日志
  - Hibernate 自动更新表结构

### 测试环境 (staging)

- 端口：8082
- 数据库端口：3308
- 数据库名：clinic_db_staging
- 特性：
  - 不显示 SQL 日志
  - Thymeleaf 缓存开启
  - Info 级别日志
  - Hibernate 验证表结构

### 生产环境 (prod)

- 端口：80/443 (Nginx 反向代理)
- 数据库端口：3309（仅本地访问）
- 数据库名：clinic_db_prod
- 特性：
  - Nginx 反向代理
  - 支持 HTTPS
  - Warn 级别日志
  - 日志文件持久化
  - Hibernate 不自动修改表结构
  - 数据库端口绑定到 127.0.0.1

## 手动部署

### 开发环境

```bash
cd /opt/clinic-management
export IMAGE_TAG=latest
export DB_PASSWORD=your_password
docker compose -f docker-compose.dev.yml up -d
```

### 测试环境

```bash
cd /opt/clinic-management
export IMAGE_TAG=latest
export DB_PASSWORD=your_password
docker compose -f docker-compose.staging.yml up -d
```

### 生产环境

```bash
cd /opt/clinic-management
export IMAGE_TAG=latest
export DB_PASSWORD=your_password
docker compose -f docker-compose.prod.yml up -d
```

## 回滚操作

### 方法 1：通过 GitHub Actions 手动触发

1. 进入仓库 Actions 页面
2. 选择 "CI/CD Pipeline" workflow
3. 点击 "Run workflow"
4. 选择 "Rollback to Previous Version"
5. 选择环境和版本
6. 点击 "Run workflow"

### 方法 2：在服务器上手动回滚

```bash
cd /opt/clinic-management

# 查看可用镜像版本
docker images | grep clinic-management

# 回滚到指定版本
export IMAGE_TAG=sha-xxxxxx
docker compose -f docker-compose.prod.yml up -d

# 查看日志确认
docker compose -f docker-compose.prod.yml logs -f
```

## 数据库备份与恢复

### 备份

```bash
# 开发环境
docker exec clinic-mysql-dev mysqldump -uroot -p${DB_PASSWORD} clinic_db_dev > backup_dev_$(date +%Y%m%d).sql

# 生产环境
docker exec clinic-mysql-prod mysqldump -uroot -p${DB_PASSWORD} clinic_db_prod > backup_prod_$(date +%Y%m%d).sql
```

### 恢复

```bash
# 开发环境
docker exec -i clinic-mysql-dev mysql -uroot -p${DB_PASSWORD} clinic_db_dev < backup_dev_20240101.sql
```

## 监控与日志

### 查看应用日志

```bash
# 开发环境
docker logs -f clinic-backend-dev

# 生产环境
docker logs -f clinic-backend-prod
```

### 查看数据库日志

```bash
docker logs -f clinic-mysql-prod
```

### 查看 Nginx 日志（生产环境）

```bash
docker logs -f clinic-nginx-prod
```

## 常见问题

### 1. GitHub Actions 无法连接到服务器

- 检查服务器防火墙是否开放 SSH 端口（22）
- 确认 SSH 私钥格式正确（包含 -----BEGIN RSA PRIVATE KEY----- 和 -----END RSA PRIVATE KEY-----）
- 确认服务器用户具有 sudo 权限或 Docker 权限

### 2. Docker 镜像拉取失败

- 确认 GitHub Packages 访问权限设置正确
- 检查服务器是否能访问 ghcr.io
- 确认镜像路径和标签正确

### 3. 应用启动失败

- 检查数据库连接配置
- 查看应用日志：`docker logs clinic-backend-dev`
- 确认数据库已正常启动并可访问

### 4. SonarQube 扫描失败

- 确认 SONAR_TOKEN 和 SONAR_HOST_URL 配置正确
- 检查 SonarQube 服务器是否可访问
- 确认项目在 SonarQube 中已创建

## 安全建议

1. **定期轮换 Secrets**：建议每 90 天轮换一次所有 Secrets
2. **限制 SSH 访问**：在服务器防火墙上只允许 GitHub Actions IP 范围访问 SSH
3. **数据库安全**：生产环境数据库不要对外暴露端口
4. **HTTPS**：生产环境务必配置 SSL 证书
5. **日志审计**：定期审查部署日志和访问日志
6. **最小权限原则**：服务器 SSH 用户只授予必要的权限

## 联系与支持

如有问题，请联系 DevOps 团队或查看 GitHub Actions 运行日志。
