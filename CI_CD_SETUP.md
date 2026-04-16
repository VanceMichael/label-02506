# CI/CD 流水线配置指南

## 概述

本项目使用 GitHub Actions 实现完整的 CI/CD 流水线，支持开发、测试、生产三个环境的自动化部署。

## 目录

- [CI 流程](#ci-流程)
- [CD 流程](#cd-流程)
- [GitHub Secrets 配置](#github-secrets-配置)
- [环境配置](#环境配置)
- [部署步骤](#部署步骤)
- [回滚操作](#回滚操作)
- [代码质量检查](#代码质量检查)

## CI 流程

### 触发条件
- **代码提交触发**：所有分支的 push 事件
- **PR 触发**：所有 PR 事件

### CI 步骤
1. **代码检出** - 从 GitHub 检出最新代码
2. **环境准备** - 配置 JDK 21 和 Maven 缓存
3. **启动测试数据库** - MySQL 8.0 服务容器
4. **运行测试** - 执行单元测试和集成测试
5. **代码质量扫描** - SonarQube 代码质量分析
6. **构建 Docker 镜像** - 构建并推送到 GitHub Container Registry

## CD 流程

### 开发环境 (develop 分支)
- **触发条件**：代码合并到 develop 分支
- **部署方式**：自动部署
- **访问地址**：http://dev.clinic.example.com:8081

### 测试环境 (release 分支)
- **触发条件**：代码合并到 release 分支
- **部署方式**：自动部署
- **访问地址**：http://staging.clinic.example.com:8082

### 生产环境 (main 分支)
- **触发条件**：代码合并到 main 分支
- **部署方式**：需要手动审批
- **访问地址**：https://clinic.example.com

## GitHub Secrets 配置

在 GitHub 项目 Settings → Secrets and variables → Actions 中配置以下 Secrets：

### 容器注册表配置
| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `GITHUB_TOKEN` | GitHub 自动生成，无需手动配置 | (自动生成) |

### SonarQube 配置 (可选)
| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `SONAR_TOKEN` | SonarCloud 访问令牌 | `squ_xxxxxxxxxxxxxxxx` |

### 开发环境服务器配置
| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `DEV_SERVER_HOST` | 开发服务器地址 | `dev.example.com` |
| `DEV_SERVER_USER` | SSH 用户名 | `root` |
| `DEV_SERVER_PORT` | SSH 端口 | `22` |
| `DEV_SSH_PRIVATE_KEY` | SSH 私钥内容 | `-----BEGIN RSA PRIVATE KEY-----...` |

### 测试环境服务器配置
| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `STAGING_SERVER_HOST` | 测试服务器地址 | `staging.example.com` |
| `STAGING_SERVER_USER` | SSH 用户名 | `root` |
| `STAGING_SERVER_PORT` | SSH 端口 | `22` |
| `STAGING_SSH_PRIVATE_KEY` | SSH 私钥内容 | `-----BEGIN RSA PRIVATE KEY-----...` |

### 生产环境服务器配置
| Secret 名称 | 说明 | 示例值 |
|------------|------|--------|
| `PROD_SERVER_HOST` | 生产服务器地址 | `prod.example.com` |
| `PROD_SERVER_USER` | SSH 用户名 | `root` |
| `PROD_SERVER_PORT` | SSH 端口 | `22` |
| `PROD_SSH_PRIVATE_KEY` | SSH 私钥内容 | `-----BEGIN RSA PRIVATE KEY-----...` |

## 环境配置

### 服务器环境准备

在各环境服务器上执行以下准备工作：

```bash
# 1. 安装 Docker 和 Docker Compose
curl -fsSL https://get.docker.com | bash
systemctl start docker
systemctl enable docker

# 2. 创建项目目录
mkdir -p /opt/clinic/{dev,staging,prod}
cd /opt/clinic

# 3. 配置环境变量文件 (各环境分别配置)
cp .env.example .env.dev
cp .env.example .env.staging
cp .env.example .env.prod

# 4. 修改对应环境的配置文件，设置正确的密码和配置
vim .env.dev
```

### 目录结构

```
/opt/clinic/
├── dev/
│   ├── docker-compose.dev.yml
│   ├── .env.dev
│   ├── scripts/
│   └── backup/
├── staging/
│   ├── docker-compose.staging.yml
│   ├── .env.staging
│   ├── scripts/
│   └── backup/
└── prod/
    ├── docker-compose.prod.yml
    ├── .env.prod
    ├── scripts/
    └── backup/
```

## 部署步骤

### 1. 配置 GitHub Environments

在 GitHub 项目 Settings → Environments 中创建三个环境：

- **development** - 开发环境（无需审批）
- **staging** - 测试环境（无需审批）
- **production** - 生产环境（需要审批）

为 production 环境配置审批规则：
- 勾选 "Required reviewers"
- 添加审批人员
- 可选：配置部署分支保护规则

### 2. 配置 GitHub Secrets

按照 [GitHub Secrets 配置](#github-secrets-配置) 章节添加所有必要的 Secrets。

### 3. 首次部署

```bash
# 克隆代码到服务器
git clone <repository-url>
cd <project-directory>

# 配置环境变量
cp .env.example .env.prod
vim .env.prod  # 修改配置

# 赋予脚本执行权限
chmod +x scripts/*.sh

# 手动执行首次部署
./scripts/deploy.sh prod
```

### 4. 自动部署

配置完成后，后续部署将自动触发：

- **开发环境**：推送代码到 develop 分支 → 自动构建测试 → 自动部署
- **测试环境**：推送代码到 release 分支 → 自动构建测试 → 自动部署
- **生产环境**：推送代码到 main 分支 → 自动构建测试 → 等待审批 → 审批通过后部署

## 回滚操作

### 应用回滚

```bash
# 回滚到上一个版本（不恢复数据库）
./scripts/rollback.sh prod

# 回滚并恢复指定的数据库备份
./scripts/rollback.sh prod ./backup/backup_20240115_103000.sql.gz
```

### 支持的环境

- `dev` - 开发环境
- `staging` - 测试环境
- `prod` - 生产环境

### 手动回滚步骤

如果自动化回滚脚本失败，可以手动执行：

```bash
# 1. 查看可用镜像
docker images ghcr.io/your-username/clinic-backend

# 2. 标记上一个版本为 latest
docker tag <previous-image-id> ghcr.io/your-username/clinic-backend:latest

# 3. 重新部署
docker-compose -f docker-compose.prod.yml up -d --force-recreate backend

# 4. 如需恢复数据库
gunzip -c backup/backup_20240115_103000.sql.gz | docker exec -i clinic-mysql-prod mysql -uroot -p<密码> clinic_db_prod
```

## 代码质量检查

### SonarQube 集成

项目已配置 SonarQube 代码质量扫描，需要：

1. 在 [SonarCloud](https://sonarcloud.io/) 注册账号
2. 创建项目并获取项目密钥
3. 在 GitHub Secrets 中添加 `SONAR_TOKEN`
4. 修改 CI 配置文件中的 `sonar.projectKey` 和 `sonar.organization`

### 本地运行代码检查

```bash
cd backend
mvn sonar:sonar \
  -Dsonar.projectKey=clinic-management \
  -Dsonar.organization=your-org \
  -Dsonar.host.url=https://sonarcloud.io \
  -Dsonar.login=your-token
```

## 监控和日志

### 查看应用日志

```bash
# 开发环境
docker logs -f clinic-backend-dev

# 测试环境
docker logs -f clinic-backend-staging

# 生产环境
docker logs -f clinic-backend-prod
```

### 查看数据库日志

```bash
docker logs -f clinic-mysql-prod
```

## 常见问题

### 1. GitHub Actions 构建失败

检查：
- 测试是否通过
- Docker 镜像构建是否成功
- Secrets 配置是否正确

### 2. 部署失败

检查：
- 服务器 SSH 连接是否正常
- 服务器磁盘空间是否充足
- Docker 服务是否正常运行
- 环境变量配置是否正确

### 3. 镜像拉取失败

检查：
- GitHub Token 是否有正确的权限
- 是否已经登录到 ghcr.io
- 镜像名称和标签是否正确

## 维护建议

1. **定期备份**：确认生产环境的自动备份正常运行
2. **监控告警**：配置服务器和应用的监控告警
3. **安全更新**：定期更新基础镜像和依赖包
4. **日志轮转**：确认日志文件正常轮转，避免磁盘占满
5. **权限审计**：定期审计部署密钥和访问权限
