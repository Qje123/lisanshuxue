# 项目部署与初始化 SQL 说明

# 一、项目组成

- `discrete-learning-backend`：Spring Boot 后端
- `discretelearning-teacher-web`：教师 Web 后台
- `discrete_learning_app`：学生 HarmonyOS App

# 二、数据库脚本

SQL 文件目录：

`discrete-learning-backend/src/main/resources/sql`

## 2.1 `schema.sql`

- 正式建库建表基线

## 2.2 `test-data.sql`

- 测试数据

## 2.3 `defense-init.sql`

- 答辩演示数据脚本
- 清理业务数据后重新导入演示数据

## 2.4 `chapter-resource-migration.sql`

- 已有数据库升级脚本
- 创建 `chapter_resource` 章节资源表
- 将旧 `chapter` 表中的单视频字段迁移为章节资源数据

# 三、推荐执行顺序

## 3.1 从零开始

1. 执行 `schema.sql`
2. 执行 `defense-init.sql`

## 3.2 已有数据库

1. 执行 `chapter-resource-migration.sql`
2. 如需重置答辩数据，再执行 `defense-init.sql`

# 四、答辩账号

## 4.1 教师账号

- `teacher01 / 123456`
- `teacher02 / 123456`

## 4.2 学生账号

- `2200580120 / 123456`
- `2200580121 / 123456`
- `2200580122 / 123456`
- `2200580123 / 123456`
- `2200580124 / 123456`
- `2200580125 / 123456`

## 4.3 现场注册账号

- `2200580126`

# 五、文件与视频资源

系统当前使用阿里云 OSS 保存上传文件，后端通过环境变量读取 AccessKey：

- `ALIYUN_OSS_ACCESS_KEY_ID`
- `ALIYUN_OSS_ACCESS_KEY_SECRET`

当前 Bucket 为 `lisanshuxue`，地域为华北 2 北京，视频对象前缀为 `chapter-videos/`。数据库中不保存视频二进制文件，只保存 OSS 返回的访问 URL。

# 六、地址配置

## 6.1 后端

- 默认端口：`8080`

## 6.2 教师 Web

配置文件：

- `discretelearning-teacher-web/src/utils/request.ts`

当前默认地址：

- `http://127.0.0.1:8080`

## 6.3 学生 App

配置文件：

- `discrete_learning_app/entry/src/main/ets/common/ApiConfig.ets`

当前默认地址：

- `http://192.168.124.2:8080`

# 七、答辩前准备

1. 执行 `defense-init.sql`
2. 重启后端
3. 检查 Web 和 App 地址
4. 检查 OSS 环境变量和视频可访问
5. 检查论坛、作业、试卷、私信数据
6. 准备教师账号和学生账号
