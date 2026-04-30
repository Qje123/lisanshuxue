**基于 HarmonyOS 的《离散数学》课程在线学习 APP**

数据库设计文档（最终修正版）

# 一、修订说明

本文档根据当前最终冻结方案重新生成。系统采用“学生 HarmonyOS App + 教师 Web 管理后台 + Spring Boot + MySQL”的前后端分离架构；数据库继续围绕章节、作业、题库、试卷、考试结果、论坛和私信等核心模块设计。题库仅支持单选题和判断题；作业分数与考试成绩分开存储；考试结果管理仅针对试卷考试成绩。

# 二、数据库设计原则

- 只围绕当前毕业设计要求建表，不为暂不实现的功能预留复杂表结构。

- 系统只面向《离散数学》单课程，不单独设计课程表。

- 学生和教师统一存放在用户表，通过 role 字段区分角色；正式业务只使用 STUDENT 和 TEACHER。

- 作业采用文本提交与教师人工批改方式。

- 试卷只包含单选题和判断题，提交后由系统自动判分。

- 论坛只支持帖子和一级回复，不设计点赞、收藏、举报和楼中楼。

# 三、数据表总览

| **序号** | **表名**          | **中文名称**   | **对应功能**             |
|----------|-------------------|----------------|--------------------------|
| 1        | sys_user          | 用户表         | 登录、角色区分、基础用户信息 |
| 2        | class_info        | 班级表         | 教师创建和管理班级           |
| 3        | class_member      | 班级成员表     | 学生加入班级、教师维护成员   |
| 4        | chapter           | 章节表         | 章节管理、章节学习       |
| 5        | assignment        | 作业表         | 教师发布作业             |
| 6        | assignment_submit | 作业提交表     | 学生提交作业、教师批改   |
| 7        | question          | 题库表         | 单选题、判断题管理       |
| 8        | paper             | 试卷表         | 试卷管理、练习考试       |
| 9        | paper_question    | 试卷题目关联表 | 手动选题组卷             |
| 10       | exam_record       | 考试记录表     | 考试成绩记录             |
| 11       | exam_answer       | 学生答题表     | 每道题作答和得分         |
| 12       | forum_post        | 论坛帖子表     | 论坛发帖                 |
| 13       | forum_reply       | 论坛回复表     | 论坛回复                 |
| 14       | message_session   | 私信会话表     | 私信会话列表             |
| 15       | private_message   | 私信消息表     | 私信收发内容             |

# 四、各表字段设计

## 1. sys_user 用户表

用于保存学生、教师账号及基础信息。

| **字段名**  | **类型**     | **说明**                        |
|-------------|--------------|---------------------------------|
| id          | BIGINT       | 主键                            |
| username    | VARCHAR(50)  | 登录账号，唯一                  |
| password    | VARCHAR(100) | 登录密码                        |
| real_name   | VARCHAR(50)  | 真实姓名                        |
| role        | VARCHAR(20)  | 角色：STUDENT / TEACHER         |
| phone       | VARCHAR(20)  | 手机号，可为空                  |
| status      | TINYINT      | 状态：1 启用，0 禁用            |
| create_time | DATETIME     | 创建时间                        |

## 2. class_info 班级表

用于保存班级信息，并指定班级授课教师。学生注册时选择班级后，会在 class_member 中建立关联关系。

| **字段名**  | **类型**     | **说明**                      |
|-------------|--------------|-------------------------------|
| id          | BIGINT       | 主键                          |
| class_name  | VARCHAR(100) | 班级名称                      |
| teacher_id  | BIGINT       | 授课教师 ID，对应 sys_user.id |
| create_time | DATETIME     | 创建时间                      |

## 3. class_member 班级成员表

用于记录学生与班级的对应关系。

| **字段名** | **类型** | **说明**                    |
|------------|----------|-----------------------------|
| id         | BIGINT   | 主键                        |
| class_id   | BIGINT   | 班级 ID，对应 class_info.id |
| student_id | BIGINT   | 学生 ID，对应 sys_user.id   |
| join_time  | DATETIME | 加入时间                    |

## 4. chapter 章节表

用于保存《离散数学》课程章节内容。

| **字段名**  | **类型**     | **说明**    |
|-------------|--------------|-------------|
| id          | BIGINT       | 主键        |
| title       | VARCHAR(100) | 章节标题    |
| content     | TEXT         | 章节内容    |
| sort_no     | INT          | 排序号      |
| teacher_id  | BIGINT       | 创建教师 ID |
| create_time | DATETIME     | 创建时间    |
| update_time | DATETIME     | 更新时间    |

## 5. assignment 作业表

用于教师向班级发布文本作业。

| **字段名**  | **类型**     | **说明**                |
|-------------|--------------|-------------------------|
| id          | BIGINT       | 主键                    |
| class_id    | BIGINT       | 班级 ID                 |
| chapter_id  | BIGINT       | 所属章节 ID，可为空     |
| teacher_id  | BIGINT       | 发布教师 ID             |
| title       | VARCHAR(100) | 作业标题                |
| content     | TEXT         | 作业内容                |
| start_time  | DATETIME     | 开始时间                |
| end_time    | DATETIME     | 截止时间                |
| status      | VARCHAR(20)  | 状态：DRAFT / PUBLISHED |
| create_time | DATETIME     | 创建时间                |

## 6. assignment_submit 作业提交表

用于保存学生提交内容、作业分数和教师评语。

| **字段名**     | **类型**     | **说明**                 |
|----------------|--------------|--------------------------|
| id             | BIGINT       | 主键                     |
| assignment_id  | BIGINT       | 作业 ID                  |
| student_id     | BIGINT       | 学生 ID                  |
| answer_content | TEXT         | 学生提交内容             |
| submit_time    | DATETIME     | 提交时间                 |
| score          | DECIMAL(5,2) | 作业分数                 |
| comment        | TEXT         | 教师评语                 |
| graded_by      | BIGINT       | 批改教师 ID              |
| graded_time    | DATETIME     | 批改时间                 |
| status         | VARCHAR(20)  | 状态：SUBMITTED / GRADED |

## 7. question 题库表

用于保存单选题和判断题。当前版本不包含简答题、填空题和多选题。

| **字段名**     | **类型**     | **说明**             |
|----------------|--------------|----------------------|
| id             | BIGINT       | 主键                 |
| chapter_id     | BIGINT       | 所属章节 ID          |
| teacher_id     | BIGINT       | 创建教师 ID          |
| question_type  | VARCHAR(20)  | 题型：SINGLE / JUDGE |
| stem           | TEXT         | 题干                 |
| option_a       | VARCHAR(255) | 选项 A，判断题可为空 |
| option_b       | VARCHAR(255) | 选项 B，判断题可为空 |
| option_c       | VARCHAR(255) | 选项 C，判断题可为空 |
| option_d       | VARCHAR(255) | 选项 D，判断题可为空 |
| correct_answer | TEXT         | 正确答案             |
| analysis       | TEXT         | 答案解析             |
| score          | DECIMAL(5,2) | 分值                 |
| create_time    | DATETIME     | 创建时间             |
| update_time    | DATETIME     | 更新时间             |

## 8. paper 试卷表

用于保存练习或考试试卷的基本信息。

| **字段名**  | **类型**     | **说明**                |
|-------------|--------------|-------------------------|
| id          | BIGINT       | 主键                    |
| class_id    | BIGINT       | 发布班级 ID             |
| teacher_id  | BIGINT       | 创建教师 ID             |
| title       | VARCHAR(100) | 试卷标题                |
| paper_type  | VARCHAR(20)  | 类型：PRACTICE / EXAM   |
| total_score | DECIMAL(6,2) | 试卷总分                |
| status      | VARCHAR(20)  | 状态：DRAFT / PUBLISHED |
| start_time  | DATETIME     | 开始时间                |
| end_time    | DATETIME     | 结束时间                |
| create_time | DATETIME     | 创建时间                |

## 9. paper_question 试卷题目关联表

用于保存试卷与题目的对应关系。

| **字段名**  | **类型** | **说明** |
|-------------|----------|----------|
| id          | BIGINT   | 主键     |
| paper_id    | BIGINT   | 试卷 ID  |
| question_id | BIGINT   | 题目 ID  |
| sort_no     | INT      | 题目顺序 |

## 10. exam_record 考试记录表

用于保存学生提交试卷后生成的考试总分。

| **字段名**  | **类型**     | **说明**        |
|-------------|--------------|-----------------|
| id          | BIGINT       | 主键            |
| paper_id    | BIGINT       | 试卷 ID         |
| student_id  | BIGINT       | 学生 ID         |
| total_score | DECIMAL(6,2) | 考试总分        |
| submit_time | DATETIME     | 提交时间        |
| status      | VARCHAR(20)  | 状态：SUBMITTED |

## 11. exam_answer 学生答题表

用于保存学生每道题的答案、对错和得分。

| **字段名**     | **类型**     | **说明**                 |
|----------------|--------------|--------------------------|
| id             | BIGINT       | 主键                     |
| record_id      | BIGINT       | 考试记录 ID              |
| question_id    | BIGINT       | 题目 ID                  |
| student_answer | TEXT         | 学生答案                 |
| is_correct     | TINYINT      | 是否正确：1 正确，0 错误 |
| score          | DECIMAL(5,2) | 本题得分                 |

## 12. forum_post 论坛帖子表

用于保存论坛帖子。

| **字段名**  | **类型**     | **说明**                 |
|-------------|--------------|--------------------------|
| id          | BIGINT       | 主键                     |
| user_id     | BIGINT       | 发帖用户 ID              |
| title       | VARCHAR(100) | 帖子标题                 |
| content     | TEXT         | 帖子内容                 |
| create_time | DATETIME     | 发布时间                 |
| update_time | DATETIME     | 更新时间                 |
| is_deleted  | TINYINT      | 是否删除：0 正常，1 删除 |

## 13. forum_reply 论坛回复表

用于保存帖子下的一级回复。

| **字段名**  | **类型** | **说明**                 |
|-------------|----------|--------------------------|
| id          | BIGINT   | 主键                     |
| post_id     | BIGINT   | 帖子 ID                  |
| user_id     | BIGINT   | 回复用户 ID              |
| content     | TEXT     | 回复内容                 |
| create_time | DATETIME | 回复时间                 |
| is_deleted  | TINYINT  | 是否删除：0 正常，1 删除 |

## 14. message_session 私信会话表

用于保存用户之间的会话关系和最后一条消息摘要。

| **字段名**     | **类型**     | **说明**                 |
|----------------|--------------|--------------------------|
| id             | BIGINT       | 主键                     |
| user_a_id      | BIGINT       | 会话一方用户 ID          |
| user_b_id      | BIGINT       | 会话另一方用户 ID        |
| last_message   | VARCHAR(255) | 最后一条消息摘要         |
| last_time      | DATETIME     | 最后沟通时间             |
| create_time    | DATETIME     | 创建时间                 |

## 15. private_message 私信消息表

用于保存学生与教师之间的私信内容。

| **字段名**  | **类型**     | **说明**                         |
|-------------|--------------|----------------------------------|
| id          | BIGINT       | 主键                             |
| session_id  | BIGINT       | 所属会话 ID                      |
| sender_id   | BIGINT       | 发送方用户 ID                    |
| receiver_id | BIGINT       | 接收方用户 ID                    |
| content     | TEXT         | 消息内容                         |
| send_time   | DATETIME     | 发送时间                         |
| read_flag   | TINYINT      | 是否已读：0 未读，1 已读         |

# 五、唯一约束建议

| **数据表**        | **建议约束**                    | **说明**                             |
|-------------------|---------------------------------|--------------------------------------|
| sys_user          | username 唯一                   | 保证账号不重复                       |
| class_member      | class_id + student_id 唯一      | 一个学生在同一班级只出现一次         |
| assignment_submit | assignment_id + student_id 唯一 | 一个学生对一个作业只保留一条提交记录 |
| paper_question    | paper_id + question_id 唯一     | 一张试卷中同一道题不重复出现         |
| exam_record       | paper_id + student_id 唯一      | 一个学生一张试卷只提交一次           |
| message_session   | user_a_id + user_b_id 唯一      | 同一对用户只保留一个会话             |

# 六、模块与数据表对应关系

| **功能模块**       | **使用的数据表**                                          |
|--------------------|-----------------------------------------------------------|
| 登录注册与权限控制 | sys_user、class_member、class_info                         |
| 章节管理模块       | chapter                                                   |
| 作业发布与批改模块 | assignment、assignment_submit                             |
| 题库管理模块       | question                                                  |
| 班级成员管理模块   | class_info、class_member、sys_user                        |
| 练习与考试模块     | paper、paper_question、question、exam_record、exam_answer |
| 试卷管理模块       | paper、paper_question、question                           |
| 考试结果管理模块   | exam_record、exam_answer、paper、question、sys_user       |
| 论坛交流模块       | forum_post、forum_reply、sys_user                         |
| 私信交流模块       | message_session、private_message、sys_user                |

# 七、主要表关系

> sys_user 1 —— N class_info：一个教师可以负责多个班级  
> class_info 1 —— N class_member：一个班级包含多个学生  
> sys_user 1 —— N class_member：一个学生可以加入班级  
> chapter 1 —— N question：一个章节下有多道题目  
> chapter 1 —— N assignment：一个章节下可以发布多个作业  
> assignment 1 —— N assignment_submit：一个作业有多个学生提交  
> paper 1 —— N paper_question：一张试卷包含多个题目  
> question 1 —— N paper_question：一道题可以被多张试卷引用  
> paper 1 —— N exam_record：一张试卷有多个学生考试记录  
> exam_record 1 —— N exam_answer：一次考试记录包含多道题答案  
> forum_post 1 —— N forum_reply：一个帖子有多个回复

# 八、枚举值说明

| **字段**                         | **取值**  | **含义** |
|----------------------------------|-----------|----------|
| sys_user.role                    | STUDENT   | 学生     |
| sys_user.role                    | TEACHER   | 教师     |
| question.question_type           | SINGLE    | 单选题   |
| question.question_type           | JUDGE     | 判断题   |
| paper.paper_type                 | PRACTICE  | 练习     |
| paper.paper_type                 | EXAM      | 考试     |
| assignment.status / paper.status | DRAFT     | 草稿     |
| assignment.status / paper.status | PUBLISHED | 已发布   |
| assignment_submit.status         | SUBMITTED | 已提交   |
| assignment_submit.status         | GRADED    | 已批改   |
| exam_record.status               | SUBMITTED | 已提交   |

# 九、作业分数与考试成绩说明

| **字段**                  | **含义**   | **所属模块**                  |
|---------------------------|------------|-------------------------------|
| assignment_submit.score   | 作业分数   | 作业发布与批改模块            |
| assignment_submit.comment | 教师评语   | 作业发布与批改模块            |
| exam_record.total_score   | 考试总分   | 练习与考试 / 考试结果管理模块 |
| exam_answer.score         | 每道题得分 | 练习与考试 / 考试结果管理模块 |

作业模块产生作业批改结果；考试模块产生考试成绩；考试结果管理模块只管理考试成绩，不管理作业分数。

# 十、不纳入当前数据库设计的表

| **不设计的表**                  | **原因**                                       |
|---------------------------------|------------------------------------------------|
| course                          | 当前系统仅面向《离散数学》单课程               |
| video                           | 当前版本不做视频上传和视频学习                 |
| file_resource                   | 当前版本不做文件资源和文件作业上传             |
| message                         | 会话与消息已拆分为 message_session 和 private_message |
| ai_grade_record                 | 当前版本不做 AI 智能批改                       |
| subjective_grade                | 当前版本不做主观题考试和试卷人工批改           |
| notice                          | 导师要求中没有公告模块                         |
| favorite / like_record / report | 当前版本不做收藏、点赞、举报                   |
| exam_monitor                    | 当前版本不做复杂防作弊监控                     |
| question_option                 | 选项直接存放在 question 表中，减少表数量       |
| role_permission                 | 角色固定为学生、教师，不做复杂权限系统         |

# 十一、建表顺序

1.  sys_user

2.  class_info

3.  class_member

4.  chapter

5.  assignment

6.  assignment_submit

7.  question

8.  paper

9.  paper_question

10. exam_record

11. exam_answer

12. forum_post

13. forum_reply

14. message_session

15. private_message

# 十二、论文可用表述

本系统数据库围绕学生端 HarmonyOS App 和教师端 Web 管理后台的业务需求进行设计。系统正式业务角色只包括学生和教师两类用户，共设计用户表、班级表、班级成员表、章节表、作业表、作业提交表、题库表、试卷表、试卷题目关联表、考试记录表、学生答题表、论坛帖子表、论坛回复表、私信会话表和私信消息表 15 张数据表。题库仅支持单选题和判断题，学生提交试卷后系统自动判分生成考试成绩；作业采用文本提交方式，由教师人工批改并形成作业分数和评语。
