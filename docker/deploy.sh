#!/bin/bash

# 确保脚本遇到错误即刻退出
set -e

# 获取脚本所在的当前目录绝对路径，保证不管在哪执行都能找到正确位置
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROJECT_DIR=$(dirname "$SCRIPT_DIR")

echo "=============================================================="
echo "    🚀 开始基于 Docker 容器环境打包和部署 RuoYi-Vue 项目"
echo "    全程使用 Docker 以隔离环境检查、下载并编译依赖"
echo "    系统宿主机无需安装 Node.js 和 Maven 即可完成项目部署"
echo "=============================================================="

# ------------------------------------------------------------------
# 1. 启动 Node 临时容器来作为前端构建流程
# ------------------------------------------------------------------
echo -e "\n---> 【1/3】正在拉起 Node 环境下载依赖并打包前端文件..."
echo "     目标目录: $PROJECT_DIR/ruoyi-ui"

# 使用 node:14 (更兼容 Vue 2) 镜像，防范打包工具在更高版本 Node 下出现路径引用错误
# 关键修复：使用具名卷 node_modules_cache 实现持久化依赖，第二次运行将免去重复下载，速度大幅提升
docker run --rm -it \
  -v "$PROJECT_DIR/ruoyi-ui":/app \
  -v node_modules_cache:/app/node_modules \
  -w /app \
  node:14-buster \
  sh -c "echo '-- 正在检查/下载 npm 依赖...'; npm install --registry=https://registry.npmmirror.com --legacy-peer-deps; echo '-- 正在执行前端构建...'; npm run build:prod"

echo "[前端] npm 依赖下载与打包完成！"

# ------------------------------------------------------------------
# 2. 启动 Maven 临时容器来作为后端打包构建流程
# ------------------------------------------------------------------
echo -e "\n---> 【2/3】正在拉起 Maven 环境下载 Java 依赖并打包后端 jar..."
echo "     目标目录: $PROJECT_DIR"
# 为 Maven 创建本地缓存映射目录，避免每次打包都要重新下载一遍 jar 包
mkdir -p "$SCRIPT_DIR/maven_cache"

docker run --rm -i \
  -v "$PROJECT_DIR":/app \
  -v "$SCRIPT_DIR/maven_cache":/root/.m2 \
  -w /app \
  maven:3.8.6-eclipse-temurin-17 \
  mvn clean package -Dmaven.test.skip=true

echo "[后端] Maven 依赖清理与 jar 包构建完成！"

# ------------------------------------------------------------------
# 3. 数据初始化与拉起完整服务
# ------------------------------------------------------------------
echo -e "\n---> 【3/3】准备拉起 Nginx、后端、MySQL、Redis 服务集群..."
cd "$SCRIPT_DIR"

echo "     正在尝试拷贝 SQL 数据库初始化脚本..."
mkdir -p mysql/init
# 检查项目中是否有官方包含的 sql 进行挂载初始化（兼容部分可能没有 sql 文件夹的情况）
if ls "$PROJECT_DIR/sql/"*.sql 1> /dev/null 2>&1; then
    # 拷贝所有 sql 脚本进初始化文件夹，首次创建 mysql 容器时自动被执行
    cp "$PROJECT_DIR/sql/"*.sql mysql/init/
    echo "     成功获取 SQL 脚本，已复制至 mysql/init/ 进行挂载初始化！"
else
    echo "     ⚠️ 未找到 $PROJECT_DIR/sql/ 下的 SQL 导入脚本。如需初始化数据结构请自行导入。"
fi

echo -e "\n🚀 所有检查编译已就绪，启动服务中..."
# 使用后台模式构建镜像并启动 docker compose 编排的所有服务
docker compose up -d --build

echo "=============================================================="
echo "    ✅ 部署成功！相关容器的详细状态请使用 docker ps 查看。"
echo "    后端服务 [ruoyi-admin]   ---> 端口：8080"
echo "    前端服务 [ruoyi-nginx]   ---> 端口：80"
echo "    源数据库 [ruoyi-mysql]   ---> 端口：3306"
echo "    缓存服务 [ruoyi-redis]   ---> 端口：6379"
echo "    "
echo "    ✨ 请访问 http://localhost 或 http://您的服务器IP 检查部署效果"
echo "=============================================================="
