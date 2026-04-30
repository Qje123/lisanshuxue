import { createRouter, createWebHistory } from 'vue-router'
import TeacherLayout from '../layout/TeacherLayout.vue'
import AssignmentGradePage from '../views/AssignmentGradePage.vue'
import AssignmentManagePage from '../views/AssignmentManagePage.vue'
import AssignmentSubmissionPage from '../views/AssignmentSubmissionPage.vue'
import ClassManagePage from '../views/ClassManagePage.vue'
import ClassMemberPage from '../views/ClassMemberPage.vue'
import ChapterManagePage from '../views/ChapterManagePage.vue'
import DashboardPage from '../views/DashboardPage.vue'
import ExamAnswerDetailPage from '../views/ExamAnswerDetailPage.vue'
import ExamResultPage from '../views/ExamResultPage.vue'
import ForumDetailPage from '../views/ForumDetailPage.vue'
import ForumManagePage from '../views/ForumManagePage.vue'
import LoginPage from '../views/LoginPage.vue'
import MessageChatPage from '../views/MessageChatPage.vue'
import MessageContactPage from '../views/MessageContactPage.vue'
import MessageSessionPage from '../views/MessageSessionPage.vue'
import PaperComposePage from '../views/PaperComposePage.vue'
import PaperManagePage from '../views/PaperManagePage.vue'
import ProfilePage from '../views/ProfilePage.vue'
import QuestionManagePage from '../views/QuestionManagePage.vue'
import { getStoredUser, getToken } from '../utils/token'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    {
      path: '/login',
      name: 'login',
      component: LoginPage,
      meta: {
        public: true,
        title: '教师后台登录',
      },
    },
    {
      path: '/',
      component: TeacherLayout,
      redirect: '/dashboard',
      children: [
        {
          path: 'dashboard',
          name: 'dashboard',
          component: DashboardPage,
          meta: { title: '教师首页' },
        },
        {
          path: 'classes',
          name: 'classes',
          component: ClassManagePage,
          meta: { title: '班级成员管理', description: '教师创建班级、查看班级并进入成员管理。' },
        },
        {
          path: 'classes/:id/members',
          name: 'class-members',
          component: ClassMemberPage,
          meta: { title: '班级成员详情', description: '查看班级成员并移除错误学生。' },
        },
        {
          path: 'chapters',
          name: 'chapters',
          component: ChapterManagePage,
          meta: { title: '章节管理', description: '教师新增、编辑、删除章节并查看章节列表。' },
        },
        {
          path: 'assignments',
          name: 'assignments',
          component: AssignmentManagePage,
          meta: { title: '作业管理', description: '教师发布作业、查看作业列表和进入提交批改。' },
        },
        {
          path: 'assignments/:id/submissions',
          name: 'assignment-submissions',
          component: AssignmentSubmissionPage,
          meta: { title: '作业提交列表', description: '查看学生作业提交情况。' },
        },
        {
          path: 'assignment-submissions/:submissionId/grade',
          name: 'assignment-grade',
          component: AssignmentGradePage,
          meta: { title: '作业批改', description: '查看学生答案并填写批改结果。' },
        },
        {
          path: 'questions',
          name: 'questions',
          component: QuestionManagePage,
          meta: { title: '题库管理', description: '教师维护单选题和判断题。' },
        },
        {
          path: 'papers',
          name: 'papers',
          component: PaperManagePage,
          meta: { title: '试卷管理', description: '教师创建试卷、发布、撤回、作废并进入手动组卷。' },
        },
        {
          path: 'papers/:id/compose',
          name: 'paper-compose',
          component: PaperComposePage,
          meta: { title: '手动组卷', description: '为试卷手动选择单选题和判断题。' },
        },
        {
          path: 'exam-results',
          name: 'exam-results',
          component: ExamResultPage,
          meta: { title: '考试结果管理', description: '按试卷查看学生成绩和分数统计。' },
        },
        {
          path: 'exam-results/:recordId',
          name: 'exam-answer-detail',
          component: ExamAnswerDetailPage,
          meta: { title: '答题详情', description: '查看学生每道题的答题结果。' },
        },
        {
          path: 'forum',
          name: 'forum',
          component: ForumManagePage,
          meta: { title: '论坛管理', description: '教师查看帖子、回复帖子并删除不当内容。' },
        },
        {
          path: 'forum/:postId',
          name: 'forum-detail',
          component: ForumDetailPage,
          meta: { title: '论坛帖子详情', description: '查看帖子正文、回复列表并进行管理。' },
        },
        {
          path: 'messages',
          name: 'messages',
          component: MessageSessionPage,
          meta: { title: '私信交流', description: '查看私信会话列表并进入聊天详情。' },
        },
        {
          path: 'messages/contacts',
          name: 'message-contacts',
          component: MessageContactPage,
          meta: { title: '联系人搜索', description: '搜索任意已启用用户并发起私信。' },
        },
        {
          path: 'messages/chat/:counterpartId',
          name: 'message-chat',
          component: MessageChatPage,
          meta: { title: '私信详情', description: '查看与指定联系人的私信记录并发送消息。' },
        },
        {
          path: 'profile',
          name: 'profile',
          component: ProfilePage,
          meta: { title: '个人中心', description: '查看教师个人信息并修改登录密码。' },
        },
      ],
    },
  ],
})

router.beforeEach((to) => {
  const token = getToken()
  const user = getStoredUser()
  const isPublicPage = Boolean(to.meta.public)

  if (isPublicPage) {
    if (token && user?.role === 'TEACHER') {
      return '/dashboard'
    }
    return true
  }

  if (!token || user?.role !== 'TEACHER') {
    return '/login'
  }

  return true
})

export default router
