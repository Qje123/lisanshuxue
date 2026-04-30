<template>
  <div class="dashboard-page">
    <section class="hero-panel">
      <div class="hero-content">
        <div class="hero-badge">教师工作台</div>
        <h2>欢迎您，{{ authStore.displayName }} 老师！</h2>
      </div>
    </section>

    <section class="section-block">
      <div class="section-header">
        <div>
          <h3>待办提醒</h3>
          <p>根据当前已接入的作业、试卷和私信数据生成提醒。</p>
        </div>
      </div>

      <el-row :gutter="16">
        <el-col v-for="item in todoItems" :key="item.title" :xs="24" :md="12">
          <el-card shadow="hover" class="todo-card" @click="goTodo(item.route)">
            <div class="todo-header">
              <span class="todo-title">{{ item.title }}</span>
              <span class="todo-count">{{ item.count }}</span>
            </div>
            <div class="todo-desc">{{ item.desc }}</div>
            <div class="todo-link">{{ item.actionText }}</div>
          </el-card>
        </el-col>
      </el-row>
    </section>

    <section class="section-block">
      <div class="section-header">
        <div>
          <h3>核心统计</h3>
          <p>基于当前教师后台已接入的真实列表接口统计模块数量。</p>
        </div>
        <el-button :icon="Refresh" @click="loadDashboardData">刷新首页数据</el-button>
      </div>

      <el-row :gutter="16">
        <el-col v-for="card in statCards" :key="card.title" :xs="24" :sm="12" :md="8">
          <el-card shadow="hover" class="stat-card">
            <div class="stat-title">{{ card.title }}</div>
            <div class="stat-value">{{ card.value }}</div>
            <div class="stat-desc">{{ card.desc }}</div>
          </el-card>
        </el-col>
      </el-row>
    </section>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import {
  Refresh,
} from '@element-plus/icons-vue'
import request from '../utils/request'
import { useAuthStore } from '../stores/auth'
import type { ApiResponse } from '../types/auth'
import type { RawMessageListItem } from '../types/message'

interface RawTeacherClassPageResult {
  total?: number | string
}

interface RawTeacherChapterItem {
  id: string | number
}

interface RawTeacherAssignmentItem {
  id: string | number
  endTime?: string | null
  submissionCount?: number | string | null
}

interface RawTeacherQuestionItem {
  id: string | number
}

interface RawTeacherPaperItem {
  id: string | number
  status?: string | null
  startTime?: string | null
}

interface RawForumPostListItem {
  postId: string | number
}

const authStore = useAuthStore()
const router = useRouter()

const classCount = ref(0)
const chapterCount = ref(0)
const assignmentCount = ref(0)
const questionCount = ref(0)
const paperCount = ref(0)
const forumPostCount = ref(0)
const pendingAssignmentCount = ref(0)
const unreadMessageCount = ref(0)
const publishedPaperCount = ref(0)
const dueSoonAssignmentCount = ref(0)

const statCards = computed(() => [
  { title: '班级数', value: classCount.value, desc: '当前教师已创建并管理的班级数量' },
  { title: '章节数', value: chapterCount.value, desc: '当前课程已维护的章节数量' },
  { title: '作业数', value: assignmentCount.value, desc: '已发布或保存的作业总数' },
  { title: '题目数', value: questionCount.value, desc: '题库中可用于组卷的客观题数量' },
  { title: '试卷数', value: paperCount.value, desc: '练习卷与考试卷总数' },
  { title: '帖子数', value: forumPostCount.value, desc: '论坛交流区当前帖子数量' },
])

const todoItems = computed(() => [
  {
    title: '待关注作业',
    count: pendingAssignmentCount.value,
    desc: pendingAssignmentCount.value > 0 ? '已有学生提交，建议尽快进入作业管理查看。' : '当前没有收到新的作业提交。',
    actionText: '前往作业管理',
    route: '/assignments',
  },
  {
    title: '即将截止作业',
    count: dueSoonAssignmentCount.value,
    desc: dueSoonAssignmentCount.value > 0 ? '24 小时内截止的作业需要重点关注。' : '当前没有即将截止的作业。',
    actionText: '查看作业列表',
    route: '/assignments',
  },
  {
    title: '未读私信',
    count: unreadMessageCount.value,
    desc: unreadMessageCount.value > 0 ? '存在学生或教师发来的未读消息。' : '当前没有未读私信。',
    actionText: '进入私信交流',
    route: '/messages',
  },
  {
    title: '已发布试卷',
    count: publishedPaperCount.value,
    desc: publishedPaperCount.value > 0 ? '已发布试卷可继续查看结果或执行撤回。' : '当前还没有已发布试卷。',
    actionText: '进入试卷管理',
    route: '/papers',
  },
])

function toTimestamp(value?: string | null): number {
  if (!value) {
    return 0
  }
  const timestamp = Date.parse(value.replace(' ', 'T'))
  return Number.isNaN(timestamp) ? 0 : timestamp
}

function goTodo(path: string): void {
  void router.push(path)
}

async function loadDashboardData(): Promise<void> {
  try {
    const [
      classResponse,
      chapterResponse,
      assignmentResponse,
      questionResponse,
      paperResponse,
      postResponse,
      inboxResponse,
    ] = await Promise.all([
      request.get<never, ApiResponse<RawTeacherClassPageResult>>('/api/teacher/classes', {
        params: { page: 1, size: 1 },
      }),
      request.get<never, ApiResponse<RawTeacherChapterItem[]>>('/api/teacher/chapters'),
      request.get<never, ApiResponse<RawTeacherAssignmentItem[]>>('/api/teacher/assignments'),
      request.get<never, ApiResponse<RawTeacherQuestionItem[]>>('/api/teacher/questions'),
      request.get<never, ApiResponse<RawTeacherPaperItem[]>>('/api/teacher/papers'),
      request.get<never, ApiResponse<RawForumPostListItem[]>>('/api/forum/posts'),
      request.get<never, ApiResponse<RawMessageListItem[]>>('/api/messages/inbox'),
    ])

    const chapterList = Array.isArray(chapterResponse.data) ? chapterResponse.data : []
    const assignmentList = Array.isArray(assignmentResponse.data) ? assignmentResponse.data : []
    const questionList = Array.isArray(questionResponse.data) ? questionResponse.data : []
    const paperList = Array.isArray(paperResponse.data) ? paperResponse.data : []
    const postList = Array.isArray(postResponse.data) ? postResponse.data : []
    const inboxList = Array.isArray(inboxResponse.data) ? inboxResponse.data : []
    const now = Date.now()
    const next24Hours = now + 24 * 60 * 60 * 1000

    classCount.value = Number(classResponse.data?.total ?? 0)
    chapterCount.value = chapterList.length
    assignmentCount.value = assignmentList.length
    questionCount.value = questionList.length
    paperCount.value = paperList.length
    forumPostCount.value = postList.length
    pendingAssignmentCount.value = assignmentList.filter((item) => Number(item.submissionCount ?? 0) > 0).length
    dueSoonAssignmentCount.value = assignmentList.filter((item) => {
      const deadline = toTimestamp(item.endTime)
      return deadline > now && deadline <= next24Hours
    }).length
    publishedPaperCount.value = paperList.filter((item) => item.status === 'PUBLISHED').length
    unreadMessageCount.value = inboxList.filter((item) => Number(item.isRead ?? 0) !== 1).length
  } catch (_error) {
    classCount.value = 0
    chapterCount.value = 0
    assignmentCount.value = 0
    questionCount.value = 0
    paperCount.value = 0
    forumPostCount.value = 0
    pendingAssignmentCount.value = 0
    dueSoonAssignmentCount.value = 0
    publishedPaperCount.value = 0
    unreadMessageCount.value = 0
  }
}

onMounted(() => {
  void loadDashboardData()
})
</script>

<style scoped>
.dashboard-page {
  display: flex;
  flex-direction: column;
  gap: 20px;
}

.hero-panel {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
  padding: 24px 28px;
  border-radius: 20px;
  background: linear-gradient(135deg, #1677ff 0%, #4f46e5 100%);
  color: #ffffff;
}

.hero-content h2 {
  margin: 10px 0 12px;
  font-size: 30px;
}

.hero-content p {
  margin: 0;
  max-width: 900px;
  line-height: 1.8;
  color: rgba(255, 255, 255, 0.9);
}

.hero-badge {
  display: inline-flex;
  align-items: center;
  padding: 6px 12px;
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.16);
  font-size: 13px;
}

.section-block {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.section-header {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 16px;
}

.section-header h3 {
  margin: 0;
  font-size: 22px;
  color: #1f2937;
}

.section-header p {
  margin: 8px 0 0;
  color: #6b7280;
}

.todo-card {
  margin-bottom: 16px;
  cursor: pointer;
  transition: transform 0.2s ease, box-shadow 0.2s ease;
}

.todo-card:hover {
  transform: translateY(-2px);
}

.todo-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
}

.todo-title {
  font-size: 16px;
  font-weight: 600;
  color: #1f2937;
}

.todo-count {
  min-width: 36px;
  height: 36px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  border-radius: 999px;
  background: #eef4ff;
  color: #1677ff;
  font-size: 18px;
  font-weight: 700;
}

.todo-desc {
  margin-top: 14px;
  color: #6b7280;
  line-height: 1.7;
  font-size: 14px;
}

.todo-link {
  margin-top: 14px;
  color: #1677ff;
  font-size: 13px;
  font-weight: 600;
}

.stat-card {
  margin-bottom: 16px;
}

.stat-title {
  color: #6b7280;
  font-size: 14px;
}

.stat-value {
  margin: 12px 0 8px;
  color: #1677ff;
  font-size: 28px;
  font-weight: 700;
}

.stat-desc {
  color: #909399;
  font-size: 13px;
  line-height: 1.6;
}

</style>
