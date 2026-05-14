**离散数学在线学习 APP 接口设计清单**

最终统一版

# 一、统一口径

| 项目 | 取值 |
| --- | --- |
| 接口前缀 | `/api` |
| 认证方式 | `Authorization: Bearer <token>` |
| 响应格式 | `Result<T>` |
| 正式角色 | `STUDENT / TEACHER` |
| 题型枚举 | `SINGLE / JUDGE` |
| 帖子类型 | `STUDY / HELP / EXAM / EXPERIENCE` |

# 二、登录与账户接口

## 2.1 账号规则

- 学生可注册
- 教师账号预置
- 学生注册时必须选择班级

## 2.2 接口清单

| 方法 | 路径 | 角色 | 说明 |
| --- | --- | --- | --- |
| POST | `/api/auth/login` | 游客 | 登录 |
| POST | `/api/auth/register` | 游客 | 学生注册 |
| GET | `/api/auth/register/classes` | 游客 | 注册页班级选项 |
| GET | `/api/auth/me` | 学生/教师 | 获取当前登录用户 |
| PUT | `/api/auth/me` | 学生/教师 | 修改当前用户资料 |
| PUT | `/api/auth/password` | 学生/教师 | 修改密码 |

注册字段：

- `username`
- `password`
- `realName`
- `phone`
- `email`
- `classId`

资料字段：

- `realName`
- `phone`
- `email`

# 三、学生端接口

## 3.1 章节学习

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/student/chapters` | 章节列表 |
| GET | `/api/student/chapters/{id}` | 章节详情 |

返回章节数据时包含 `resources` 字段，用于保存当前章节下的多个视频资源。学生端播放页根据该列表横向展示视频卡片，并支持点击切换播放。

## 3.2 作业中心

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/student/assignments` | 作业列表 |
| GET | `/api/student/assignments/{id}` | 作业详情 |
| POST | `/api/student/assignments/{id}/submit` | 提交作业 |
| POST | `/api/student/assignments/upload-image` | 上传作业图片 |
| GET | `/api/student/assignments/{id}/my-submission` | 查看个人提交与批改结果 |

## 3.3 在线测试

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/student/papers` | 可参加试卷列表 |
| GET | `/api/student/papers/{paperId}` | 试卷详情 |
| POST | `/api/student/exams/submit` | 提交试卷 |
| GET | `/api/student/exams/records` | 我的考试记录 |
| GET | `/api/student/exams/records/{recordId}` | 我的答题详情 |

## 3.4 视频学习进度

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/student/videos/{resourceId}/progress` | 获取某个视频的观看进度 |
| GET | `/api/student/videos/recent-progress` | 获取最近观看的视频与进度（续播） |
| POST | `/api/student/videos/{resourceId}/progress` | 上报或更新视频观看进度 |

上报进度字段：

- `chapterId`
- `currentSeconds`
- `durationSeconds`

系统根据 `currentSeconds` 和 `durationSeconds` 计算进度百分比，当进度超过 90% 时自动标记视频为已完成。

# 四、教师端接口

## 4.1 班级管理

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/teacher/classes` | 班级分页列表 |
| POST | `/api/teacher/classes` | 创建班级 |
| GET | `/api/teacher/classes/{id}` | 班级详情 |
| PUT | `/api/teacher/classes/{id}` | 修改班级 |
| DELETE | `/api/teacher/classes/{id}` | 删除班级 |
| GET | `/api/teacher/classes/{classId}/members` | 班级成员列表 |
| POST | `/api/teacher/classes/{classId}/students/{studentId}` | 添加学生 |
| DELETE | `/api/teacher/classes/{classId}/students/{studentId}` | 移除学生 |

## 4.2 章节管理

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/teacher/chapters` | 章节列表 |
| GET | `/api/teacher/chapters/{id}` | 章节详情 |
| POST | `/api/teacher/chapters` | 创建章节 |
| PUT | `/api/teacher/chapters/{id}` | 修改章节 |
| DELETE | `/api/teacher/chapters/{id}` | 删除章节 |
| POST | `/api/teacher/chapters/upload-video` | 上传章节视频到阿里云 OSS |

创建和修改章节时可提交 `resources` 列表，每个资源包含 `resourceType`、`title`、`resourceUrl`、`resourceDesc` 和 `sortNo`。教师上传视频后，后端返回 OSS 访问地址，前端将其作为 `resourceUrl` 保存到章节资源列表中。

## 4.3 作业管理

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/teacher/assignments` | 作业列表 |
| GET | `/api/teacher/assignments/{id}` | 作业详情 |
| POST | `/api/teacher/assignments` | 创建作业 |
| PUT | `/api/teacher/assignments/{id}` | 修改作业 |
| DELETE | `/api/teacher/assignments/{id}` | 删除作业 |
| GET | `/api/teacher/assignments/{id}/submissions` | 作业提交列表 |
| GET | `/api/teacher/assignment-submissions/{submissionId}` | 提交详情 |
| PUT | `/api/teacher/assignment-submissions/{submissionId}/grade` | 批改作业 |

## 4.4 题库管理

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/teacher/questions` | 题目列表 |
| GET | `/api/teacher/questions/{id}` | 题目详情 |
| POST | `/api/teacher/questions` | 创建题目 |
| PUT | `/api/teacher/questions/{id}` | 修改题目 |
| DELETE | `/api/teacher/questions/{id}` | 删除题目 |
| GET | `/api/teacher/questions/import-template` | 下载导入模板 |
| POST | `/api/teacher/questions/import` | 批量导入题目 |

## 4.5 试卷管理

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/teacher/papers` | 试卷列表 |
| GET | `/api/teacher/papers/{id}` | 试卷详情 |
| POST | `/api/teacher/papers` | 创建试卷 |
| PUT | `/api/teacher/papers/{id}` | 修改试卷 |
| DELETE | `/api/teacher/papers/{id}` | 删除试卷 |
| GET | `/api/teacher/papers/{id}/questions` | 已选题目列表 |
| PUT | `/api/teacher/papers/{id}/questions` | 保存组卷 |
| PUT | `/api/teacher/papers/{id}/sync-batch` | 同步题目到同批试卷 |
| PUT | `/api/teacher/papers/{id}/sync-and-publish-batch` | 同步题目并批量发布 |
| PUT | `/api/teacher/papers/{id}/publish` | 发布试卷 |
| PUT | `/api/teacher/papers/{id}/withdraw` | 撤回试卷 |
| PUT | `/api/teacher/papers/{id}/cancel` | 作废试卷 |

## 4.6 考试结果

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/teacher/papers/{paperId}/exam-results` | 某试卷考试结果 |
| GET | `/api/teacher/papers/{paperId}/statistics` | 某试卷统计信息 |
| GET | `/api/teacher/exam-results/{recordId}` | 学生答题详情 |

# 五、论坛接口

| 方法 | 路径 | 角色 | 说明 |
| --- | --- | --- | --- |
| GET | `/api/forum/posts` | 学生/教师 | 帖子列表 |
| GET | `/api/forum/posts/{id}` | 学生/教师 | 帖子详情 |
| POST | `/api/forum/posts` | 学生/教师 | 发布帖子 |
| DELETE | `/api/forum/posts/{id}` | 发帖人/教师 | 删除帖子 |
| GET | `/api/forum/posts/{postId}/replies` | 学生/教师 | 回复列表 |
| POST | `/api/forum/posts/{postId}/replies` | 学生/教师 | 发布回复 |
| DELETE | `/api/forum/replies/{replyId}` | 回复人/教师 | 删除回复 |

发帖字段：

- `title`
- `postType`
- `content`

# 六、私信接口

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/messages/contacts` | 联系人列表 |
| POST | `/api/messages` | 发送私信 |
| GET | `/api/messages/inbox` | 收件箱 |
| GET | `/api/messages/outbox` | 发件箱 |
| GET | `/api/messages/{id}` | 私信详情 |
| PUT | `/api/messages/{id}/read` | 标记已读 |
| DELETE | `/api/messages/{id}` | 删除私信 |

# 七、答辩账号

- 教师：
  - `teacher01 / 123456`
  - `teacher02 / 123456`
- 学生：
  - `2200580120 / 123456`
  - `2200580121 / 123456`
  - `2200580122 / 123456`
  - `2200580123 / 123456`
  - `2200580124 / 123456`
  - `2200580125 / 123456`
- 预留现场注册：
  - `2200580126`
