**离散数学在线学习 APP 接口设计清单**

最终冻结版

项目名称：基于 HarmonyOS 的《离散数学》课程在线学习 APP 设计与实现

接口风格：RESTful API

适用范围：学生端 HarmonyOS App、教师端 Web 管理后台、论坛、私信、登录注册

## 1. 冻结结论

系统最终采用“学生 HarmonyOS App + 教师 Web 管理后台 + Spring Boot + MySQL”的前后端分离架构，只保留两类正式业务角色：

- `STUDENT`：学生
- `TEACHER`：教师

系统不再设置独立管理员端，原管理员承担的班级管理、班级成员分配、论坛监管等职责，统一并入教师 Web 后台。

## 2. 统一规范

| 项目 | 取值 |
|---|---|
| 接口前缀 | `/api` |
| 认证方式 | `Authorization: Bearer <token>` |
| 数据格式 | `application/json` |
| 时间格式 | `yyyy-MM-dd HH:mm:ss` |
| 角色枚举 | `STUDENT / TEACHER` |
| 题型枚举 | `SINGLE / JUDGE` |
| 试卷类型 | `PRACTICE / EXAM` |
| 分页参数 | `page, size` |

统一响应格式：

```json
{
  "code": 200,
  "message": "success",
  "data": {}
}
```

## 3. 接口分组

接口清单最终只分为 5 组：

1. 登录注册接口
2. 学生端接口
3. 教师端接口
4. 论坛接口
5. 私信接口

删除“管理员接口”分组。

## 4. 登录注册接口

账号规则冻结为：

- 学生可自行注册
- 教师账号由系统预置，如 `teacher01`
- 不做教师注册审核
- 学生注册时必须选择班级，注册成功后自动加入该班级
- 登录后学生进入 HarmonyOS App 学生首页，教师进入 Web 管理后台首页

| 方法 | 路径 | 角色 | 功能 |
|---|---|---|---|
| POST | `/api/auth/login` | 游客 | 登录 |
| POST | `/api/auth/register` | 游客 | 学生注册 |
| GET | `/api/auth/register/classes` | 游客 | 注册页班级列表 |
| GET | `/api/auth/me` | 学生/教师 | 获取当前登录用户 |
| PUT | `/api/auth/password` | 学生/教师 | 修改密码 |

说明：

- 演示主账号仅使用 `teacher01`、`student01`、`student02`、`student03`
- `admin` 可保留在数据库中，但不再作为答辩主账号
- 注册字段为 `username`、`password`、`realName`、`phone`、`classId`
- 注册成功后先写入 `sys_user`，再写入 `class_member`

## 5. 学生端接口

本组接口由 HarmonyOS App 调用。

### 5.1 章节学习

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/student/chapters` | 章节列表 |
| GET | `/api/student/chapters/{id}` | 章节详情 |

### 5.2 作业中心

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/student/assignments` | 作业列表 |
| GET | `/api/student/assignments/{id}` | 作业详情 |
| POST | `/api/student/assignments/{id}/submit` | 提交作业 |
| GET | `/api/student/assignment-submits` | 查看批改结果 |

### 5.3 练习考试与答题详情

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/student/papers` | 可参加试卷列表 |
| GET | `/api/student/papers/{id}` | 试卷详情 |
| POST | `/api/student/papers/{id}/submit` | 提交试卷 |
| GET | `/api/student/exams/records` | 我的考试记录 |
| GET | `/api/student/exams/records/{recordId}` | 答题详情 |

## 6. 教师端接口

本组接口由教师 Web 管理后台调用。

教师端负责：班级成员管理、章节管理、作业发布与批改、题库管理、试卷管理、考试结果管理、论坛管理、私信交流。

### 6.1 教师查看学生

原“用户管理接口”收口为轻量查看，不再保留完整教师用户后台。

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/teacher/students` | 查看学生列表 |
| GET | `/api/teacher/students/{id}` | 查看学生详情 |

### 6.2 教师班级管理

原 `/api/admin/classes/**` 迁移为教师端接口。`class_info.teacher_id` 自动绑定当前登录教师 ID。

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/teacher/classes` | 班级列表 |
| POST | `/api/teacher/classes` | 创建班级 |
| GET | `/api/teacher/classes/{id}` | 班级详情 |
| PUT | `/api/teacher/classes/{id}` | 修改班级 |
| DELETE | `/api/teacher/classes/{id}` | 删除班级 |
| GET | `/api/teacher/classes/{classId}/members` | 班级成员列表 |
| POST | `/api/teacher/classes/{classId}/students/{studentId}` | 添加学生 |
| DELETE | `/api/teacher/classes/{classId}/students/{studentId}` | 移除学生 |
| GET | `/api/teacher/classes/options` | 教师班级选项 |

### 6.3 章节管理

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/teacher/chapters` | 章节列表 |
| GET | `/api/teacher/chapters/{id}` | 章节详情 |
| POST | `/api/teacher/chapters` | 新增章节 |
| PUT | `/api/teacher/chapters/{id}` | 修改章节 |
| DELETE | `/api/teacher/chapters/{id}` | 删除章节 |

### 6.4 作业发布与批改

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/teacher/assignments` | 作业列表 |
| POST | `/api/teacher/assignments` | 发布作业 |
| PUT | `/api/teacher/assignments/{id}` | 修改作业 |
| DELETE | `/api/teacher/assignments/{id}` | 删除作业 |
| GET | `/api/teacher/assignments/{id}/submits` | 提交列表 |
| GET | `/api/teacher/assignment-submits/{submitId}` | 提交详情 |
| PUT | `/api/teacher/assignment-submits/{submitId}/grade` | 批改作业 |

### 6.5 题库管理

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/teacher/questions` | 题目列表 |
| GET | `/api/teacher/questions/{id}` | 题目详情 |
| POST | `/api/teacher/questions` | 新增题目 |
| PUT | `/api/teacher/questions/{id}` | 修改题目 |
| DELETE | `/api/teacher/questions/{id}` | 删除题目 |

### 6.6 试卷管理

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/teacher/papers` | 试卷列表 |
| GET | `/api/teacher/papers/{id}` | 试卷详情 |
| POST | `/api/teacher/papers` | 创建试卷 |
| PUT | `/api/teacher/papers/{id}` | 修改试卷 |
| DELETE | `/api/teacher/papers/{id}` | 删除试卷 |
| GET | `/api/teacher/papers/{id}/questions` | 已选题目 |
| PUT | `/api/teacher/papers/{id}/questions` | 保存组卷 |
| PUT | `/api/teacher/papers/{id}/publish` | 发布试卷 |
| PUT | `/api/teacher/papers/{id}/withdraw` | 撤回试卷 |
| PUT | `/api/teacher/papers/{id}/cancel` | 作废试卷 |

### 6.7 考试结果管理

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/teacher/papers/{paperId}/exam-results` | 某试卷考试结果 |
| GET | `/api/teacher/papers/{paperId}/statistics` | 统计信息 |
| GET | `/api/teacher/exam-results/{recordId}` | 学生答题详情 |

## 7. 论坛接口

论坛为独立分组，但学生端 HarmonyOS App 和教师端 Web 管理后台都会调用；教师承担论坛监管职责。

| 方法 | 路径 | 角色 | 功能 |
|---|---|---|---|
| GET | `/api/forum/posts` | 学生/教师 | 帖子列表 |
| GET | `/api/forum/posts/{id}` | 学生/教师 | 帖子详情 |
| POST | `/api/forum/posts` | 学生/教师 | 发布帖子 |
| DELETE | `/api/forum/posts/{id}` | 教师/发帖人 | 删除帖子 |
| POST | `/api/forum/posts/{id}/replies` | 学生/教师 | 回复帖子 |
| DELETE | `/api/forum/replies/{replyId}` | 教师/回复人 | 删除回复 |

## 8. 私信接口

私信模块保留独立分组，支持学生端 HarmonyOS App 与教师端 Web 管理后台收发消息。

| 方法 | 路径 | 功能 |
|---|---|---|
| GET | `/api/messages/contacts` | 联系人列表 |
| GET | `/api/messages/inbox` | 收件箱 |
| GET | `/api/messages/outbox` | 发件箱 |
| GET | `/api/messages/{id}` | 私信详情 |
| POST | `/api/messages` | 发送私信 |

## 9. 接口迁移说明

原管理员相关接口迁移如下：

| 原接口分组 | 新接口分组 |
|---|---|
| 用户管理接口 | 学生注册 + 教师查看学生 |
| 班级管理接口 | 教师班级管理 |
| 班级成员分配接口 | 教师班级成员管理 |
| 论坛监管接口 | 教师论坛管理 |

说明：

- 原 `/api/admin/**` 不再作为正式业务接口清单的一部分
- 文档、论文附录、联调说明中不再出现“管理员接口”章节

## 10. 数据库对应关系

数据库结构暂不大改，继续保留以下主要表：

- `sys_user`
- `class_info`
- `class_member`
- `chapter`
- `assignment`
- `assignment_submit`
- `question`
- `paper`
- `paper_question`
- `exam_record`
- `exam_answer`
- `forum_post`
- `forum_reply`
- `message_session`
- `private_message`

职责调整：

| 表 | 双角色口径 |
|---|---|
| `sys_user` | 学生可注册，教师账号预置 |
| `class_info` | 教师创建和管理班级 |
| `class_member` | 教师添加和移除学生 |
| `forum_post/forum_reply` | 教师监管 |
| `message_session/private_message` | 学生与教师私信 |

## 11. 架构口径

统一论文和文档表述如下：

本系统采用 HarmonyOS App 与 Web 管理后台相结合的前后端分离架构。学生用户通过 HarmonyOS App 完成章节学习、作业提交、在线考试、论坛交流和私信交流等学习活动；教师用户通过 Web 管理后台完成班级成员管理、章节管理、作业发布与批改、题库管理、试卷管理、考试结果管理、论坛管理和私信交流等教学管理活动。

## 12. 开发阶段口径

后续开发阶段统一为：

1. 后端基础、登录注册、学生注册、教师预置账号
2. 前端基础框架、学生/教师角色跳转
3. 章节管理
4. 作业发布与批改
5. 题库管理
6. 试卷管理
7. 练习与考试
8. 考试结果管理
9. 论坛交流
10. 私信收发
11. 全流程测试和截图

不再设置管理员阶段。
