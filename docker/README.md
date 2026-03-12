# RuoYi-Vue 项目打包与 Docker 部署说明

本文档介绍了如何进行 RuoYi-Vue 的前后端打包，以及如何通过 Docker Compose 配置和启动 Java 后端、Redis 缓存和 MySQL 数据库。

## 1. 项目打包

### 1.1 后端打包 (Java)
后端基于 Spring Boot，使用 Maven 进行依赖管理和打包。

**打包步骤：**
1. 确保已安装 JDK (推荐 JDK 8 或 11) 和 Maven。
2. 在项目根目录（`e:\Java\RuoYi-Vue`）下，或者在 `bin` 目录中运行打包脚本。
   或者直接打开命令行运行以下命令：
   ```bash
   mvn clean package -Dmaven.test.skip=true
   ```
3. 编译打包成功后，会在 `ruoyi-admin/target/` 目录下生成 `ruoyi-admin.jar`，这个 JAR 包就是后端的可运行程序。

### 1.2 前端打包 (Vue)
前端基于 Vue，使用 npm 或 yarn 进行管理和打包。

**打包步骤：**
1. 确保已安装 Node.js (推荐 v12 或以上版本)。
2. 进入前端代码目录 `ruoyi-ui`：
   ```bash
   cd ruoyi-ui
   ```
3. 安装依赖（如果尚未安装）：
   ```bash
   npm install
   # 强烈建议使用淘宝镜像提高下载速度
   # npm install --registry=https://registry.npmmirror.com
   ```
4. 执行生产环境打包构建：
   ```bash
   npm run build:prod
   ```
5. 打包成功后，会在 `ruoyi-ui` 目录下生成 `dist` 文件夹，该文件夹包含前端所有的静态资源，可直接部署到 Nginx 中。

---

## 2. Docker 启动配置 (MySQL, Redis, Java)

在 `docker` 文件夹中，我们编写了完整的启动配置。你可以直接使用 `docker-compose` 来一键启动整个环境。

### 2.1 修改配置文件映射 (或者使用环境变量)
项目默认的 `application-druid.yml` 和 `application.yml` 中，数据库和 Redis 的主机名都是 `localhost`，密码和端口分别是:
- **MySQL**: 用户名 `root`，密码 `password`，数据库 `ry-vue`
- **Redis**: 无密码

在 Docker 环境中，我们通过传递环境变量的方式（`SPRING_DATASOURCE_DRUID_MASTER_URL` 和 `SPRING_REDIS_HOST`）覆盖了配置文件中的 localhost，因此**你不需要修改项目内原本的代码配置**即可部署。

### 2.2 部署文件结构
当前 `docker` 目录包含以下核心配置：
- `docker-compose.yml`: 用于编排 MySQL, Redis, Java后端 和 Nginx前端。
- `ruoyi/Dockerfile`: 用于将 Java 的 jar 包打包进镜像的 Dockerfile。
- `nginx/nginx.conf`: Nginx 代理配置文件。

### 2.3 启动步骤
1. **准备数据库脚本**: 将项目原 `sql` 文件夹中的 `ry_202x.sql` 和 `quartz.sql` 等数据库初始化脚本，拷贝到 `docker/mysql/init/` 目录下（如果需要 MySQL 容器自动初始化数据）。
2. **进行前后端打包**: 按照上面【项目打包】的步骤，先通过 `mvn` 和 `npm` 完成打包，确保生成了 `jar` 和 `dist`。
3. **启动容器**: 在 `docker` 目录下打开命令行，执行以下命令构建并启动容器组：
   ```bash
   docker-compose up -d --build
   ```
4. **服务访问**:
   - 访问 http://localhost (Nginx) 即可看到前端页面。
   - 默认 Nginx 会代理 `/prod-api/` 到后端服务 `ruoyi-admin:8080`。

### 2.4 各组件配置说明
- **MySQL (`ruoyi-mysql`)**:
  包含在 `docker-compose.yml`，映射端口 `3306`，挂载了 `/var/lib/mysql` 以持久化数据。启动时自动创建 `ry-vue` 数据库，密码设为 `password`。
- **Redis (`ruoyi-redis`)**:
  映射端口 `6379`，并挂载数据目录，实现数据持久化。
- **Java (`ruoyi-admin`)**:
  使用 `docker/ruoyi/Dockerfile` 将上一级编译出的 `ruoyi-admin/target/ruoyi-admin.jar` 进行打镜像运行。依赖于数据库和Redis的启动。
- **Nginx (`ruoyi-nginx`)**:
  直接挂载打包出的前端 `../ruoyi-ui/dist` 文件夹，映射端口 `80`。

至此，前后端的打包以及 MySQL、Redis 和 Java 后端在 Docker 中的启动配置已设置完毕。
