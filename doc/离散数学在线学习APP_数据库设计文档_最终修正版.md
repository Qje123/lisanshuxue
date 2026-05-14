**基于 HarmonyOS 的《离散数学》课程在线学习 APP**

数据库设计文档

# 一、设计原则

- 以当前后端实体类和业务实现为准
- 正式业务角色为 `STUDENT` 和 `TEACHER`
- 围绕章节、作业、题库、试卷、考试、论坛、私信构建数据结构

# 二、数据表总览

当前正式落地 13 张核心表：

| 序号 | 表名 | 中文名称 | 说明 |
| --- | --- | --- | --- |
| 1 | `sys_user` | 用户表 | 登录、角色区分、基础资料 |
| 2 | `class_info` | 班级表 | 教师创建和维护班级 |
| 3 | `chapter` | 章节表 | 章节正文与排序信息 |
| 4 | `chapter_resource` | 章节资源表 | 保存章节下的多个视频资源 |
| 5 | `assignment` | 作业表 | 教师发布作业 |
| 6 | `assignment_submit` | 作业提交表 | 学生提交与教师批改 |
| 7 | `question` | 题库表 | 单选题、判断题、填空题和主观题 |
| 8 | `paper` | 试卷表 | 在线测试基本信息 |
| 9 | `paper_question` | 试卷题目关联表 | 手动组卷结果 |
| 10 | `exam_record` | 考试记录表 | 学生测试总成绩与批改状态 |
| 11 | `exam_answer` | 学生答题表 | 每题作答情况与主观题批改结果 |
| 12 | `private_message` | 私信消息表 | 私信收发与已读删除 |
| 13 | `forum_post` | 论坛帖子/回复表 | 发帖信息与一级回复信息 |

# 三、各表字段设计

## 3.1 `sys_user`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `username` | VARCHAR(50) | 登录账号，唯一 |
| `password` | VARCHAR(100) | 加密密码 |
| `real_name` | VARCHAR(50) | 真实姓名 |
| `role` | ENUM | `STUDENT / TEACHER` |
| `phone` | VARCHAR(20) | 手机号 |
| `email` | VARCHAR(100) | 邮箱 |
| `class_id` | BIGINT | 学生所属班级 ID，教师为空 |
| `class_join_time` | DATETIME | 学生加入班级时间 |
| `create_time` | DATETIME | 创建时间 |

## 3.2 `class_info`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `class_name` | VARCHAR(100) | 班级名称 |
| `teacher_id` | BIGINT | 授课教师 ID |
| `create_time` | DATETIME | 创建时间 |

## 3.3 `chapter`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `title` | VARCHAR(100) | 章节标题 |
| `content` | TEXT | 章节正文 |
| `sort_no` | INT | 排序号 |
| `teacher_id` | BIGINT | 所属教师 |
| `video_title` | VARCHAR(100) | 视频标题 |
| `video_url` | VARCHAR(500) | 视频链接 |
| `video_desc` | VARCHAR(255) | 视频说明 |
| `create_time` | DATETIME | 创建时间 |
| `update_time` | DATETIME | 更新时间 |

说明：`video_title`、`video_url` 和 `video_desc` 为早期单视频字段，当前系统主要通过 `chapter_resource` 表保存章节下的多个视频资源，保留该字段用于兼容旧数据。

## 3.4 `chapter_resource`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `chapter_id` | BIGINT | 所属章节 ID |
| `resource_type` | VARCHAR(20) | 资源类型，当前主要为 `VIDEO` |
| `title` | VARCHAR(100) | 资源标题 |
| `resource_url` | VARCHAR(500) | 资源访问地址，保存阿里云 OSS 返回的 URL |
| `resource_desc` | VARCHAR(255) | 资源说明 |
| `sort_no` | INT | 资源排序号 |
| `create_time` | DATETIME | 创建时间 |
| `update_time` | DATETIME | 更新时间 |

## 3.5 `assignment`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `class_id` | BIGINT | 发布班级 |
| `chapter_id` | BIGINT | 所属章节 |
| `teacher_id` | BIGINT | 教师 ID |
| `title` | VARCHAR(100) | 作业标题 |
| `content` | TEXT | 作业内容 |
| `start_time` | DATETIME | 开始时间 |
| `end_time` | DATETIME | 截止时间 |
| `status` | ENUM | `DRAFT / PUBLISHED / CANCELLED` |
| `create_time` | DATETIME | 创建时间 |

## 3.6 `assignment_submit`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `assignment_id` | BIGINT | 作业 ID |
| `student_id` | BIGINT | 学生 ID |
| `answer_content` | TEXT | 学生答案 |
| `image_urls` | JSON | 作业附图列表 |
| `submit_time` | DATETIME | 提交时间 |
| `score` | DECIMAL(5,2) | 作业分数 |
| `comment` | TEXT | 教师评语 |
| `graded_by` | BIGINT | 批改教师 |
| `graded_time` | DATETIME | 批改时间 |
| `status` | ENUM | `SUBMITTED / GRADED` |

## 3.7 `question`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `chapter_id` | BIGINT | 所属章节 |
| `teacher_id` | BIGINT | 创建教师 |
| `question_type` | ENUM | `SINGLE / JUDGE / BLANK / SUBJECTIVE` |
| `stem` | TEXT | 题干 |
| `option_a` | VARCHAR(255) | 选项 A |
| `option_b` | VARCHAR(255) | 选项 B |
| `option_c` | VARCHAR(255) | 选项 C |
| `option_d` | VARCHAR(255) | 选项 D |
| `correct_answer` | TEXT | 正确答案或参考答案 |
| `analysis` | TEXT | 解析 |
| `score` | DECIMAL(5,2) | 分值 |
| `create_time` | DATETIME | 创建时间 |
| `update_time` | DATETIME | 更新时间 |

## 3.8 `paper`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `class_id` | BIGINT | 所属班级 |
| `teacher_id` | BIGINT | 创建教师 |
| `title` | VARCHAR(100) | 试卷标题 |
| `duration_minutes` | INT | 时长（分钟） |
| `total_score` | DECIMAL(6,2) | 总分 |
| `status` | ENUM | `DRAFT / PUBLISHED / CANCELLED` |
| `start_time` | DATETIME | 开始时间 |
| `end_time` | DATETIME | 结束时间 |
| `create_time` | DATETIME | 创建时间 |

## 3.9 `paper_question`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `paper_id` | BIGINT | 试卷 ID |
| `question_id` | BIGINT | 题目 ID |
| `sort_no` | INT | 题目顺序 |

## 3.10 `exam_record`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `paper_id` | BIGINT | 试卷 ID |
| `student_id` | BIGINT | 学生 ID |
| `total_score` | DECIMAL(6,2) | 总分 |
| `start_time` | DATETIME | 开始作答时间 |
| `deadline_time` | DATETIME | 截止提交时间 |
| `submit_time` | DATETIME | 提交时间 |
| `status` | ENUM | `IN_PROGRESS / SUBMITTED / GRADED` |

## 3.11 `exam_answer`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `record_id` | BIGINT | 考试记录 ID |
| `question_id` | BIGINT | 题目 ID |
| `student_answer` | TEXT | 学生答案 |
| `image_urls` | TEXT | 主观题作答图片地址，JSON 字符串 |
| `is_correct` | TINYINT | 是否正确 |
| `score` | DECIMAL(5,2) | 本题得分 |
| `comment` | TEXT | 主观题批改评语，当前可为空 |
| `graded_by` | BIGINT | 批改教师 ID |
| `graded_time` | DATETIME | 批改时间 |

## 3.12 `private_message`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `sender_id` | BIGINT | 发送方 |
| `receiver_id` | BIGINT | 接收方 |
| `title` | VARCHAR(100) | 私信标题 |
| `content` | TEXT | 私信内容 |
| `send_time` | DATETIME | 发送时间 |
| `is_read` | TINYINT | 是否已读 |
| `sender_deleted` | TINYINT | 发送方是否删除 |
| `receiver_deleted` | TINYINT | 接收方是否删除 |

## 3.13 `forum_post`

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| `id` | BIGINT | 主键 |
| `parent_id` | BIGINT | 父帖子 ID，主帖为空，回复指向主帖 |
| `user_id` | BIGINT | 发帖用户 |
| `title` | VARCHAR(100) | 帖子标题，回复可为空 |
| `post_type` | ENUM | `STUDY / HELP / EXAM / EXPERIENCE`，回复继承主帖类型 |
| `content` | TEXT | 正文 |
| `create_time` | DATETIME | 创建时间 |
| `update_time` | DATETIME | 更新时间 |
| `is_deleted` | TINYINT | 是否逻辑删除 |

# 四、表关系说明

1. `sys_user` 与 `class_info`：一个教师可创建多个班级
2. `class_info` 与 `sys_user`：一个班级包含多个学生，学生通过 `sys_user.class_id` 归属班级
3. `chapter` 与 `chapter_resource`：一个章节可以包含多个视频资源，学生端播放页可横向切换同章节视频
4. `chapter` 与 `assignment`：作业可关联章节
5. `chapter` 与 `question`：题目归属章节，题型支持单选题、判断题、填空题和主观题
6. `paper` 与 `paper_question`：试卷包含多道题，支持将主观题加入试卷
7. `paper` 与 `exam_record`：学生与试卷形成考试记录，试卷含主观题时记录可处于待批改状态
8. `exam_record` 与 `exam_answer`：考试记录对应答题明细，主观题答题明细保存图片、批改教师和批改时间
9. `forum_post` 自关联：`parent_id` 为空表示主帖，非空表示回复
10. `sys_user` 与 `private_message`：用户参与私信收发

# 五、初始化脚本

- `schema.sql`：正式建表基线
- `chapter-resource-migration.sql`：已有数据库升级脚本，用于创建章节资源表并迁移旧单视频数据
- `test-data.sql`：测试数据
- `defense-init.sql`：答辩演示数据
