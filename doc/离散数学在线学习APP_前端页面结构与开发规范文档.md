**基于 HarmonyOS 的《离散数学》课程在线学习 APP  
前端页面结构与开发规范文档**

冻结版

## 1. 冻结结论

前端最终按“学生 HarmonyOS App + 教师 Web 管理后台”收口：

- 学生端：HarmonyOS App
- 教师端：Web 管理后台

删除独立管理员端，不再保留管理员首页、管理员用户管理页、管理员班级管理页；也不再继续扩展教师端 HarmonyOS 页面。

## 2. 页面风格

- 学生端 HarmonyOS App：首页使用底部导航，围绕学习、私信、我的信息展开
- 学生端页面：统一卡片化、列表化和简洁表单
- 教师端 Web 后台：采用后台管理布局，左侧菜单或顶部导航承载模块入口
- 教师端表单与列表：以表格、筛选、分页、详情抽屉或独立详情页为主

## 3. 首页结构冻结

### 3.1 学生端首页

学生端首页最终模块为：

- 章节学习
- 作业中心
- 练习考试
- 论坛交流
- 私信
- 我的信息

说明：

- `私信` 可作为底部导航页或跳转页保留
- `我的信息` 直接展示个人资料，并包含修改密码

### 3.2 教师端 Web 后台

教师端后台最终模块为：

- 班级成员管理
- 章节管理
- 作业管理
- 题库管理
- 试卷管理
- 考试结果
- 论坛管理
- 私信

## 4. 最终页面清单

### 4.1 登录页

- `LoginPage`

### 4.2 学生端

- `StudentHomePage`
- `StudentChapterPage`
- `StudentAssignmentPage`
- `StudentExamPage`
- `StudentForumPage`
- `StudentProfilePage`

### 4.3 教师端 Web 页面规划

- `TeacherWebLoginPage`
- `TeacherDashboardPage`
- `TeacherClassPage`
- `TeacherChapterPage`
- `TeacherAssignmentPage`
- `TeacherQuestionPage`
- `TeacherPaperPage`
- `TeacherExamResultPage`
- `TeacherForumPage`
- `TeacherMessagePage`

### 4.4 私信页

- `MessageSessionPage`
- `MessageChatPage`
- `MessageContactPage`

## 5. 删除与新增说明

### 5.1 删除页面

- `AdminHomePage`
- `AdminUserPage`
- `AdminClassPage`

### 5.2 新增或保留页面

- `TeacherClassPage`
- `MessageSessionPage`
- `MessageChatPage`
- `MessageContactPage`

说明：

- 原“管理员端”的班级管理与成员分配，改由教师 Web 后台中的 `TeacherClassPage` 承接
- 原论坛监管职责，改由教师 Web 后台中的 `TeacherForumPage` 承接
- 现有 `Teacher*.ets` 页面属于历史过渡实现，不再作为最终前端结构文档的目标形态

## 6. 页面职责说明

### 6.1 LoginPage

- 顶部提供“登录 / 注册”切换
- 登录表单包含账号和密码
- 注册表单包含账号、密码、姓名、手机号、选择班级
- 登录成功后只按两类角色跳转：
  - `STUDENT -> StudentHomePage`
  - `TEACHER -> 教师 Web 管理后台首页`
- 学生注册成功后自动建立班级归属关系

### 6.2 StudentHomePage

- 首页框架：轮播区 + 功能区 + 底部导航
- 底部导航建议保留：
  - 首页
  - 消息
  - 我的

### 6.3 StudentChapterPage

- 查看章节列表
- 进入章节详情
- 仅查看，不提供增删改

### 6.4 StudentAssignmentPage

- 查看作业
- 提交作业
- 查看批改结果

### 6.5 StudentExamPage

- 查看可参加试卷
- 在线答题
- 查看答题详情或结果入口

### 6.6 StudentForumPage

- 帖子列表
- 点击整张帖子卡片进入详情
- 列表态与详情态分离

### 6.7 StudentProfilePage

- 展示姓名、账号、手机号、班级、角色
- 提供修改密码
- 提供退出登录

### 6.8 TeacherDashboardPage

- 作为教师 Web 后台功能总入口
- 后台模块固定为八项：
  - 班级成员管理
  - 章节管理
  - 作业管理
  - 题库管理
  - 试卷管理
  - 考试结果
  - 论坛管理
  - 私信

### 6.9 TeacherClassPage

- 班级列表
- 新增班级
- 修改班级名称
- 删除班级
- 查看班级成员
- 添加学生到班级
- 将学生移出班级

业务规则：

- 班级归属当前登录教师
- 不再提供教师侧完整用户管理后台

### 6.10 TeacherForumPage

- 教师查看帖子列表
- 点击帖子进入详情
- 删除不当帖子与回复

### 6.11 TeacherMessagePage

- 会话列表
- 聊天详情
- 联系人搜索
- 学生与教师私信回复

### 6.12 学生端私信相关页面

- `MessageSessionPage`：会话列表
- `MessageChatPage`：聊天详情
- `MessageContactPage`：联系人选择

## 7. 推荐目录结构

```text
student-app
├─ Index.ets
├─ LoginPage.ets
├─ StudentHomePage.ets
├─ MessageSessionPage.ets
├─ MessageChatPage.ets
├─ MessageContactPage.ets
└─ Student
   ├─ StudentChapterPage.ets
   ├─ StudentAssignmentPage.ets
   ├─ StudentExamPage.ets
   ├─ StudentForumPage.ets
   └─ StudentProfilePage.ets

teacher-web
├─ TeacherWebLoginPage
├─ TeacherDashboardPage
├─ TeacherClassPage
├─ TeacherChapterPage
├─ TeacherAssignmentPage
├─ TeacherQuestionPage
├─ TeacherPaperPage
├─ TeacherExamResultPage
├─ TeacherForumPage
└─ TeacherMessagePage
```

## 8. 开发阶段口径

前端开发阶段统一为：

1. 登录页与双角色跳转
2. 学生端 HarmonyOS App 基础框架
3. 教师端 Web 后台基础框架
4. 章节管理与学习
5. 作业发布、提交、批改
6. 题库管理
7. 试卷管理
8. 学生考试与答题详情
9. 考试结果
10. 论坛交流
11. 私信收发
12. 全流程测试和截图

不再设置管理员页面阶段。

## 9. 答辩展示建议

最终演示流程统一采用双角色主线：

1. 学生在 HarmonyOS App 注册 `student01`、`student02`
2. 教师 `teacher01` 登录 Web 管理后台
3. 教师创建班级并维护学生成员
4. 教师创建章节、作业、题目、试卷
5. 学生在 HarmonyOS App 学习、提交作业、参加考试
6. 学生发帖并发送私信
7. 教师在 Web 后台批改作业、查看考试结果、回复论坛和私信

## 10. 最终说明

本项目前端页面结构最终以“学生 HarmonyOS App 页面 + 教师 Web 后台页面规划”组成，不再出现管理员页面，也不再继续扩展教师端 HarmonyOS 页面。后续除修复问题和微调样式外，不再恢复三角色结构。
