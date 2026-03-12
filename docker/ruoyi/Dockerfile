# 基础镜像
FROM openjdk:17-jdk-alpine
# 标签信息
LABEL maintainer="ruoyi"

# 设置当前工作目录
WORKDIR /app

# 将maven打出来的jar包复制到容器内的app目录
COPY ruoyi-admin/target/ruoyi-admin.jar /app/ruoyi-admin.jar

# 声明服务运行在8080端口
EXPOSE 8080

# 运行 jar 文件
# --spring.profiles.active=druid 指定激活的配置文件
ENTRYPOINT ["java", "-jar", "ruoyi-admin.jar", "--spring.profiles.active=druid"]
