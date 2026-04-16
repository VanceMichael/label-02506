# CI/CD 流水线配置说明

## 一、概述
本项目使用 GitHub Actions 实现完整的 CI/CD 流水线，支持开发、测试、生产三个环境的自动化部署。

## 二、流水线流程

### CI 流程（代码提交/PR 触发）
1. **自动构建**：代码提交后自动拉取代码并使用 Maven 构建
2. **单元测试**：运行所有单元测试，使用 H2 内存数据库
3. **代码质量检查**：SonarQube 代码扫描（仅 PR 和 main 分支触发）
4. **镜像构建**：构建 Docker 镜像并推送到 GitHub Container Registry

### CD 流程（分支合并触发）
1. **开发环境**：代码合并到 `develop` 分支后自动部署到开发环境
2. **测试环境**：代码合并到 `release/*` 分支后自动部署到测试环境
3. **生产环境**：代码合并到 `main` 分支后需要手动审批才能部署到生产环境

## 三、需要配置的 GitHub Secrets

### 通用配置
| Secret 名称 | 说明 | 示例值 |
|-----------|------|-------|
| `GITHUB_TOKEN` | 自动生成，无需手动配置 | - |
| `SONAR_PROJECT_KEY` | SonarQube 项目 Key | `clinic-management` |
| `SONAR_ORGANIZATION` | SonarQube 组织名称 | `your-org` |
| `SONAR_TOKEN` | SonarQube 访问 Token | `xxxxxx` |

### 开发环境配置
| Secret 名称 | 说明 | 示例值 |
|-----------|------|-------|
| `DEV_ENV_URL` | 开发环境访问地址 | `https://dev.clinic.example.com` |
| `DEV_SSH_HOST` | 开发环境服务器地址 | `192.168.1.10` |
| `DEV_SSH_PORT` | 开发环境 SSH 端口 | `22` |
| `DEV_SSH_USER` | 开发环境 SSH 用户名 | `root` |
| `DEV_SSH_PRIVATE_KEY` | 开发环境 SSH 私钥 | `-----BEGIN RSA PRIVATE KEY-----...` |
| `DEV_DB_URL` | 开发环境数据库连接地址 | `jdbc:mysql://dev-db:3306/clinic_dev` |
| `DEV_DB_USERNAME` | 开发环境数据库用户名 | `clinic_dev` |
| `DEV_DB_PASSWORD` | 开发环境数据库密码 | `xxxxxx` |

### 测试环境配置
| Secret 名称 | 说明 | 示例值 |
|-----------|------|-------|
| `TEST_ENV_URL` | 测试环境访问地址 | `https://test.clinic.example.com` |
| `TEST_SSH_HOST` | 测试环境服务器地址 | `192.168.1.20` |
| `TEST_SSH_PORT` | 测试环境 SSH 端口 | `22` |
| `TEST_SSH_USER` | 测试环境 SSH 用户名 | `root` |
| `TEST_SSH_PRIVATE_KEY` | 测试环境 SSH 私钥 | `-----BEGIN RSA PRIVATE KEY-----...` |
| `TEST_DB_URL` | 测试环境数据库连接地址 | `jdbc:mysql://test-db:3306/clinic_test` |
| `TEST_DB_USERNAME` | 测试环境数据库用户名 | `clinic_test` |
| `TEST_DB_PASSWORD` | 测试环境数据库密码 | `xxxxxx` |

### 生产环境配置
| Secret 名称 | 说明 | 示例值 |
|-----------|------|-------|
| `PROD_ENV_URL` | 生产环境访问地址 | `https://clinic.example.com` |
| `PROD_SSH_HOST` | 生产环境服务器地址 | `192.168.1.30` |
| `PROD_SSH_PORT` | 生产环境 SSH 端口 | `22` |
| `PROD_SSH_USER` | 生产环境 SSH 用户名 | `root` |
| `PROD_SSH_PRIVATE_KEY` | 生产环境 SSH 私钥 | `-----BEGIN RSA PRIVATE KEY-----...` |
| `PROD_DB_URL` | 生产环境数据库连接地址 | `jdbc:mysql://prod-db:3306/clinic_prod` |
| `PROD_DB_USERNAME` | 生产环境数据库用户名 | `clinic_prod` |
| `PROD_DB_PASSWORD` | 生产环境数据库密码 | `xxxxxx` |

## 四、GitHub Environments 配置
需要在 GitHub 仓库中创建三个环境：
1. **development**：开发环境，无需审批
2. **testing**：测试环境，无需审批
3. **production**：生产环境，开启审批功能，添加需要审批的人员

## 五、部署流程

### 开发环境部署
1. 功能开发完成后提交 PR 到 `develop` 分支
2. CI 流程自动运行，构建、测试通过后合并代码
3. 自动部署到开发环境

### 测试环境部署
1. 开发完成后从 `develop` 分支创建 `release/vx.x.x` 分支
2. 测试人员在测试环境进行测试
3. 修复 bug 直接提交到 `release/vx.x.x` 分支，自动部署到测试环境

### 生产环境部署
1. 测试通过后，将 `release/vx.x.x` 分支合并到 `main` 分支
2. 触发生产环境部署审批流程
3. 审批通过后自动部署到生产环境
4. 部署前自动备份当前版本，支持回滚

## 六、回滚操作

### 手动回滚（GitHub Actions 界面）
1. 进入项目 GitHub Actions 页面
2. 找到 `CI/CD Pipeline` 工作流
3. 点击 `Run workflow`
4. 选择 `main` 分支，勾选 `Rollback production`
5. 点击运行，完成生产环境回滚

### 服务器上手动回滚
```bash
# 登录到对应环境服务器
cd /opt/clinic-management

# 回滚到上一个版本
./rollback.sh <environment>

# 示例：回滚生产环境
./rollback.sh prod
```

## 七、本地开发调试

### 本地启动服务
```bash
# 使用默认配置启动（本地数据库）
docker-compose up -d
```

### 指定镜像版本启动
```bash
# 拉取指定版本镜像
export IMAGE_TAG=abc123def
docker-compose pull backend
docker-compose up -d backend
```

## 八、目录结构说明
```
.github/
└── workflows/
    └── ci-cd.yml          # CI/CD 流水线配置
deploy.sh                  # 通用部署脚本
rollback.sh                # 回滚脚本
docker-compose.yml         # Docker Compose 配置（支持环境变量）
backend/
└── Dockerfile             # 后端服务镜像构建配置
```

## 九、注意事项
1. 所有敏感信息必须通过 GitHub Secrets 管理，禁止硬编码到代码中
2. 生产环境部署需要严格审批，避免误操作
3. 每次生产部署都会自动备份上一个版本，保留至少一个版本的备份
4. 镜像标签使用 Git Commit SHA，保证版本可追溯
5. 测试环境和开发环境数据库定期备份，避免数据丢失
