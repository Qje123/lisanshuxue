**基于 HarmonyOS 的《离散数学》课程在线学习 APP**

前端页面结构与开发规范文档

# 一、前端架构

- 学生端：HarmonyOS App
- 教师端：Web 管理后台

# 二、页面风格

## 2.1 学生端

- 轻量、清晰、卡片化
- 主模块页头统一为“图标 + 居中标题”
- 主内容区顶部开始排、左上对齐
- 首页采用“首页 / 消息 / 我的”三栏结构

## 2.2 教师端

- 标准后台管理布局
- 左侧菜单承载模块入口
- 列表页使用筛选区、表格区、分页区
- 表单页使用弹窗或独立详情页

# 三、学生端页面清单

以 `main_pages.json` 为准：

- `Index`
- `LoginPage`
- `MessageSessionPage`
- `MessageChatPage`
- `MessageContactPage`
- `StudentHomePage`
- `StudentChapterPage`
- `StudentChapterDetailPage`
- `StudentChapterVideoPage`
- `StudentAssignmentPage`
- `StudentAssignmentDetailPage`
- `StudentExamPage`
- `StudentExamAnswerPage`
- `StudentExamDetailPage`
- `StudentForumPage`
- `StudentProfilePage`
- `StudentChangePasswordPage`
- `StudentAboutPage`

# 四、教师端页面清单

以 `router/index.ts` 为准：

- `LoginPage.vue`
- `DashboardPage.vue`
- `ClassManagePage.vue`
- `ClassMemberPage.vue`
- `ChapterManagePage.vue`
- `AssignmentManagePage.vue`
- `AssignmentSubmissionPage.vue`
- `AssignmentGradePage.vue`
- `QuestionManagePage.vue`
- `PaperManagePage.vue`
- `PaperComposePage.vue`
- `ExamResultPage.vue`
- `ExamAnswerDetailPage.vue`
- `ForumManagePage.vue`
- `ForumDetailPage.vue`
- `MessageSessionPage.vue`
- `MessageContactPage.vue`
- `MessageChatPage.vue`
- `ProfilePage.vue`

# 五、页面职责

## 5.1 `LoginPage`

- 登录 / 注册切换
- 登录表单包含账号和密码
- 注册表单包含账号、密码、姓名、手机号、邮箱、班级

## 5.2 `StudentHomePage`

- 学生端主入口
- 首页 / 消息 / 我的三栏导航

## 5.3 `StudentChapterPage`

- 查看章节列表
- 按真实 `sortNo` 展示编号

## 5.4 `StudentChapterDetailPage`

- 展示章节正文
- 提供视频跳转入口

## 5.5 `StudentChapterVideoPage`

- 播放章节视频

## 5.6 `StudentAssignmentPage`

- 查看作业列表
- 进入详情提交答案

## 5.7 `StudentAssignmentDetailPage`

- 展示作业详情
- 提交文本答案与图片
- 查看个人提交与批改结果

## 5.8 `StudentExamPage`

- 查看在线测试列表

## 5.9 `StudentExamAnswerPage`

- 在线答题
- 倒计时提交

## 5.10 `StudentExamDetailPage`

- 查看个人考试结果和题目详情

## 5.11 `StudentForumPage`

- 查看帖子列表
- 按帖子类型筛选
- 发帖、回帖、看详情

## 5.12 `StudentProfilePage`

- 查看并修改姓名、手机号、邮箱
- 修改密码

## 5.13 `DashboardPage`

- 教师首页
- 展示统计和待办提醒

## 5.14 `ClassManagePage`

- 班级分页列表
- 创建、编辑、删除班级

## 5.15 `ClassMemberPage`

- 查看班级成员
- 展示账号、姓名、手机号、邮箱
- 添加学生、移除学生

## 5.16 `ChapterManagePage`

- 教师维护章节
- 维护视频标题、视频链接、视频说明

## 5.17 `AssignmentManagePage`

- 发布、修改、删除作业
- 进入提交列表

## 5.18 `AssignmentSubmissionPage`

- 查看作业提交列表

## 5.19 `AssignmentGradePage`

- 批改作业

## 5.20 `QuestionManagePage`

- 维护题库
- 下载模板与批量导入

## 5.21 `PaperManagePage`

- 创建试卷
- 多班级批量创建
- 发布、撤回、作废
- 进入组卷

## 5.22 `PaperComposePage`

- 手动组卷
- 同批试卷同步题目
- 同步并批量发布

## 5.23 `ExamResultPage`

- 查看试卷考试结果和统计

## 5.24 `ExamAnswerDetailPage`

- 查看学生答题详情

## 5.25 `ForumManagePage`

- 查看论坛帖子
- 按帖子类型筛选
- 删除内容

## 5.26 `ForumDetailPage`

- 查看帖子详情和回复列表

## 5.27 `MessageSessionPage`

- 查看私信列表

## 5.28 `MessageContactPage`

- 搜索联系人并发起私信

## 5.29 `MessageChatPage`

- 查看私信详情
- 发送消息

## 5.30 `ProfilePage`

- 教师个人中心
- 修改姓名、手机号、邮箱
- 修改密码
