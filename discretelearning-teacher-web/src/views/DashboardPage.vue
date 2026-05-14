<template>
  <div class="dashboard-page">
    <section class="hero-panel">
      <div class="hero-content">
        <div class="hero-badge">离散数学教学工作台</div>
        <h2>{{ authStore.displayName }} 老师，今天有 {{ todayTodoCount }} 项教学任务需要关注</h2>
        <p>{{ heroSummary }}</p>
      </div>
      <div class="hero-focus">
        <div class="hero-focus-label">今日重点</div>
        <div class="hero-focus-title">{{ heroFocus.title }}</div>
        <div class="hero-focus-desc">{{ heroFocus.desc }}</div>
        <button class="hero-focus-action" type="button" @click="goTodo(heroFocus.route)">
          {{ heroFocus.actionText }}
        </button>
      </div>
    </section>

    <section class="section-block">
      <div class="section-header">
        <div>
          <h3>教学待办</h3>
          
        </div>
        <el-button :icon="Refresh" @click="loadDashboardData">刷新数据</el-button>
      </div>

      <div class="todo-grid">
        <button v-for="item in todoItems" :key="item.title" class="todo-card" type="button" @click="goTodo(item.route)">
          <span class="todo-icon" :style="{ background: item.iconBg, color: item.iconColor }">
            <component :is="item.icon" />
          </span>
          <span class="todo-main">
            <span class="todo-title">{{ item.title }}</span>
            <span class="todo-desc">{{ item.desc }}</span>
            <span class="todo-link">{{ item.actionText }}</span>
          </span>
          <span class="todo-count">{{ item.count }}</span>
        </button>
      </div>
    </section>

    <section class="section-block">
      <div class="section-header">
        <div>
          <h3>课程运行概览</h3>
          
        </div>
      </div>

      <div class="stat-grid">
        <div v-for="card in statCards" :key="card.title" class="stat-card">
          <div class="stat-title">{{ card.title }}</div>
          <div class="stat-value">{{ card.value }}</div>
          <div class="stat-desc">{{ card.desc }}</div>
        </div>
      </div>
    </section>

    <section class="content-grid">
      <div class="section-block">
        <div class="section-header">
          <div>
            <h3>班级学情</h3>
            
          </div>
        </div>

        <el-table :data="classInsights" border class="insight-table" empty-text="暂无班级学情数据">
          <el-table-column prop="className" label="班级" min-width="150" />
          <el-table-column prop="studentCount" label="学生数" width="90" align="center" />
          <el-table-column label="作业提交率" width="120" align="center">
            <template #default="{ row }">{{ row.assignmentSubmitRate }}</template>
          </el-table-column>
          <el-table-column label="测试参与率" width="120" align="center">
            <template #default="{ row }">{{ row.examSubmitRate }}</template>
          </el-table-column>
          <el-table-column label="最近均分" width="110" align="center">
            <template #default="{ row }">{{ row.averageScore }}</template>
          </el-table-column>
          <el-table-column label="待批改" width="90" align="center">
            <template #default="{ row }">
              <el-tag :type="row.pendingCount > 0 ? 'warning' : 'success'" effect="light">{{ row.pendingCount }}</el-tag>
            </template>
          </el-table-column>
        </el-table>
      </div>

      <div class="section-block">
        <div class="section-header">
          <div>
            <h3>近期动态</h3>
            
          </div>
        </div>

        <div class="activity-list">
          <button
            v-for="item in recentActivities"
            :key="item.id"
            class="activity-item"
            type="button"
            @click="goTodo(item.route)"
          >
            <span class="activity-dot" :class="`activity-dot--${item.type}`"></span>
            <span class="activity-content">
              <span class="activity-title">{{ item.title }}</span>
              <span class="activity-desc">{{ item.desc }}</span>
            </span>
            <span class="activity-time">{{ item.timeText }}</span>
          </button>
          <el-empty v-if="recentActivities.length === 0" description="暂无近期动态" />
        </div>
      </div>
    </section>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import {
  EditPen,
  Message,
  Reading,
  Refresh,
  Timer,
} from '@element-plus/icons-vue'
import request from '../utils/request'
import { useAuthStore } from '../stores/auth'
import type { ApiResponse } from '../types/auth'
import type { RawMessageListItem } from '../types/message'

interface RawTeacherClassPageResult {
  total?: number | string
  records?: RawTeacherClassItem[]
}

interface RawTeacherClassItem {
  id: string | number
  className?: string | null
  studentCount?: number | string | null
}

interface RawTeacherChapterItem {
  id: string | number
}

interface RawTeacherAssignmentItem {
  id: string | number
  classId?: string | number | null
  className?: string | null
  title?: string | null
  endTime?: string | null
  createTime?: string | null
  submissionCount?: number | string | null
}

interface RawTeacherAssignmentSubmissionItem {
  status?: string | null
  submitTime?: string | null
}

interface RawTeacherQuestionItem {
  id: string | number
}

interface RawTeacherPaperItem {
  id: string | number
  classId?: string | number | null
  className?: string | null
  title?: string | null
  status?: string | null
  startTime?: string | null
  endTime?: string | null
  createTime?: string | null
}

interface RawTeacherExamStatisticsItem {
  submitCount?: number | null
  gradedCount?: number | null
  pendingCount?: number | null
  averageScore?: string | number | null
}

interface RawForumPostListItem {
  postId: string | number
  title?: string | null
  userName?: string | null
  createTime?: string | null
}

interface ClassInsightItem {
  classId: string
  className: string
  studentCount: number
  assignmentSubmitRate: string
  examSubmitRate: string
  averageScore: string
  pendingCount: number
}

interface ActivityItem {
  id: string
  type: 'assignment' | 'paper' | 'forum' | 'message'
  title: string
  desc: string
  timeText: string
  timestamp: number
  route: string
}

const authStore = useAuthStore()
const router = useRouter()

const classList = ref<RawTeacherClassItem[]>([])
const classCount = ref(0)
const studentCount = ref(0)
const chapterCount = ref(0)
const assignmentCount = ref(0)
const questionCount = ref(0)
const paperCount = ref(0)
const publishedPaperCount = ref(0)
const forumPostCount = ref(0)
const pendingAssignmentGradeCount = ref(0)
const pendingExamGradeCount = ref(0)
const unreadMessageCount = ref(0)
const dueSoonTaskCount = ref(0)
const assignmentSubmitRate = ref('0%')
const latestExamAverageScore = ref('--')
const classInsights = ref<ClassInsightItem[]>([])
const recentActivities = ref<ActivityItem[]>([])

const todayTodoCount = computed(() => {
  return pendingAssignmentGradeCount.value + pendingExamGradeCount.value + unreadMessageCount.value + dueSoonTaskCount.value
})

const heroSummary = computed(() => {
  if (todayTodoCount.value === 0) {
    return '当前教学任务运行平稳，可以继续维护章节资源、题库和试卷内容。'
  }
  return `待批改作业 ${pendingAssignmentGradeCount.value} 项，待批改试卷 ${pendingExamGradeCount.value} 项，未读私信 ${unreadMessageCount.value} 条。`
})

const heroFocus = computed(() => {
  if (pendingAssignmentGradeCount.value > 0) {
    return {
      title: `${pendingAssignmentGradeCount.value} 份作业待批改`,
      desc: '优先完成评分与反馈，学生端会同步看到批改结果。',
      actionText: '处理作业',
      route: '/assignments',
    }
  }
  if (pendingExamGradeCount.value > 0) {
    return {
      title: `${pendingExamGradeCount.value} 份试卷待批改`,
      desc: '含主观题的试卷需要教师确认后才能形成完整成绩。',
      actionText: '批改试卷',
      route: '/exam-results',
    }
  }
  if (unreadMessageCount.value > 0) {
    return {
      title: `${unreadMessageCount.value} 条私信未读`,
      desc: '及时回复学生问题，避免学习任务卡在沟通环节。',
      actionText: '查看私信',
      route: '/messages',
    }
  }
  if (dueSoonTaskCount.value > 0) {
    return {
      title: `${dueSoonTaskCount.value} 个任务即将截止`,
      desc: '检查作业和试卷安排，必要时提醒学生按时完成。',
      actionText: '查看安排',
      route: '/assignments',
    }
  }
  return {
    title: '教学运行平稳',
    desc: '可以继续完善章节资源、题库题目和后续测试安排。',
    actionText: '维护章节',
    route: '/chapters',
  }
})

const todoItems = computed(() => [
  {
    title: '待批改作业',
    count: pendingAssignmentGradeCount.value,
    desc: pendingAssignmentGradeCount.value > 0 ? '学生已提交作业，建议尽快完成评分和评语反馈。' : '当前没有待批改作业。',
    actionText: '进入作业管理',
    route: '/assignments',
    icon: EditPen,
    iconBg: '#FFF3E6',
    iconColor: '#D97706',
  },
  {
    title: '待批改试卷',
    count: pendingExamGradeCount.value,
    desc: pendingExamGradeCount.value > 0 ? '存在含主观题的试卷记录尚未完成批改。' : '当前没有待批改试卷。',
    actionText: '查看考试结果',
    route: '/exam-results',
    icon: Reading,
    iconBg: '#EEF4FF',
    iconColor: '#2563EB',
  },
  {
    title: '未读私信',
    count: unreadMessageCount.value,
    desc: unreadMessageCount.value > 0 ? '有学生或教师发来的消息等待回复。' : '当前没有未读私信。',
    actionText: '进入私信交流',
    route: '/messages',
    icon: Message,
    iconBg: '#F0FDF4',
    iconColor: '#16A34A',
  },
  {
    title: '即将截止任务',
    count: dueSoonTaskCount.value,
    desc: dueSoonTaskCount.value > 0 ? '24 小时内有作业或试卷即将截止。' : '当前没有即将截止的任务。',
    actionText: '查看任务安排',
    route: '/assignments',
    icon: Timer,
    iconBg: '#FEF2F2',
    iconColor: '#DC2626',
  },
])

const statCards = computed(() => [
  { title: '班级人数', value: studentCount.value, desc: `覆盖 ${classCount.value} 个教学班级` },
  { title: '课程章节', value: chapterCount.value, desc: '已维护的离散数学课程章节' },
  { title: '作业提交率', value: assignmentSubmitRate.value, desc: '按当前作业与班级人数估算' },
  { title: '最近测试均分', value: latestExamAverageScore.value, desc: '来自最近有成绩的已发布试卷' },
  { title: '题库题目', value: questionCount.value, desc: '可用于手动组卷和在线测试' },
  { title: '已发布试卷', value: publishedPaperCount.value, desc: `共维护 ${paperCount.value} 张试卷` },
])

function toTimestamp(value?: string | null): number {
  if (!value) {
    return 0
  }
  const timestamp = Date.parse(value.replace(' ', 'T'))
  return Number.isNaN(timestamp) ? 0 : timestamp
}

function formatShortTime(value?: string | null): string {
  if (!value) {
    return ''
  }
  const normalized = value.replace('T', ' ')
  return normalized.length > 16 ? normalized.slice(5, 16) : normalized
}

function formatPercent(value: number): string {
  if (!Number.isFinite(value) || value <= 0) {
    return '0%'
  }
  return `${Math.min(value, 100).toFixed(0)}%`
}

function goTodo(path: string): void {
  void router.push(path)
}

async function loadAssignmentPendingCount(assignments: RawTeacherAssignmentItem[]): Promise<number> {
  const targetAssignments = assignments.filter((item) => Number(item.submissionCount ?? 0) > 0)
  const submissionResponses = await Promise.all(
    targetAssignments.map(async (assignment) => {
      try {
        const response = await request.get<never, ApiResponse<RawTeacherAssignmentSubmissionItem[]>>(
          `/api/teacher/assignments/${assignment.id}/submissions`,
        )
        return Array.isArray(response.data) ? response.data : []
      } catch (_error) {
        return []
      }
    }),
  )
  return submissionResponses.flat().filter((item) => item.status !== 'GRADED').length
}

async function loadPaperStatistics(papers: RawTeacherPaperItem[]): Promise<Map<string, RawTeacherExamStatisticsItem>> {
  const resultMap = new Map<string, RawTeacherExamStatisticsItem>()
  const resultList = await Promise.all(
    papers
      .filter((paper) => paper.status === 'PUBLISHED' || paper.status === 'CANCELLED')
      .map(async (paper) => {
        try {
          const response = await request.get<never, ApiResponse<RawTeacherExamStatisticsItem>>(
            `/api/teacher/papers/${paper.id}/statistics`,
          )
          return { paperId: String(paper.id), statistics: response.data }
        } catch (_error) {
          return { paperId: String(paper.id), statistics: null }
        }
      }),
  )
  resultList.forEach((item) => {
    if (item.statistics) {
      resultMap.set(item.paperId, item.statistics)
    }
  })
  return resultMap
}

function buildClassInsights(
  classes: RawTeacherClassItem[],
  assignments: RawTeacherAssignmentItem[],
  papers: RawTeacherPaperItem[],
  statisticsMap: Map<string, RawTeacherExamStatisticsItem>,
): ClassInsightItem[] {
  return classes.slice(0, 6).map((classItem) => {
    const classId = String(classItem.id)
    const classStudentCount = Number(classItem.studentCount ?? 0)
    const classAssignments = assignments.filter((item) => String(item.classId ?? '') === classId)
    const classPapers = papers.filter((item) => String(item.classId ?? '') === classId && item.status === 'PUBLISHED')
    const assignmentSubmitted = classAssignments.reduce((sum, item) => sum + Number(item.submissionCount ?? 0), 0)
    const assignmentExpected = classStudentCount * classAssignments.length
    const paperStats = classPapers.map((item) => statisticsMap.get(String(item.id))).filter(Boolean) as RawTeacherExamStatisticsItem[]
    const examSubmitted = paperStats.reduce((sum, item) => sum + Number(item.submitCount ?? 0), 0)
    const examExpected = classStudentCount * classPapers.length
    const pendingCount = paperStats.reduce((sum, item) => sum + Number(item.pendingCount ?? 0), 0)
    const scoreList = paperStats
      .map((item) => Number(item.averageScore ?? 0))
      .filter((score) => Number.isFinite(score) && score > 0)
    const averageScore = scoreList.length > 0
      ? (scoreList.reduce((sum, score) => sum + score, 0) / scoreList.length).toFixed(1)
      : '--'

    return {
      classId,
      className: classItem.className ?? '未命名班级',
      studentCount: classStudentCount,
      assignmentSubmitRate: assignmentExpected > 0 ? formatPercent((assignmentSubmitted / assignmentExpected) * 100) : '--',
      examSubmitRate: examExpected > 0 ? formatPercent((examSubmitted / examExpected) * 100) : '--',
      averageScore,
      pendingCount,
    }
  })
}

function buildActivities(
  assignments: RawTeacherAssignmentItem[],
  papers: RawTeacherPaperItem[],
  posts: RawForumPostListItem[],
  messages: RawMessageListItem[],
): ActivityItem[] {
  const assignmentActivities = assignments.slice(0, 6).map((item) => ({
    id: `assignment-${item.id}`,
    type: 'assignment' as const,
    title: `作业：${item.title ?? '未命名作业'}`,
    desc: `${item.className ?? '班级'} 已收到 ${Number(item.submissionCount ?? 0)} 份提交`,
    timeText: formatShortTime(item.createTime || item.endTime),
    timestamp: toTimestamp(item.createTime || item.endTime),
    route: '/assignments',
  }))
  const paperActivities = papers
    .filter((item) => item.status === 'PUBLISHED')
    .slice(0, 6)
    .map((item) => ({
      id: `paper-${item.id}`,
      type: 'paper' as const,
      title: `试卷：${item.title ?? '未命名试卷'}`,
      desc: `${item.className ?? '班级'} 在线测试已发布`,
      timeText: formatShortTime(item.startTime || item.createTime),
      timestamp: toTimestamp(item.startTime || item.createTime),
      route: '/papers',
    }))
  const forumActivities = posts.slice(0, 6).map((item) => ({
    id: `forum-${item.postId}`,
    type: 'forum' as const,
    title: `论坛：${item.title ?? '未命名帖子'}`,
    desc: `${item.userName ?? '用户'} 发布了课程交流内容`,
    timeText: formatShortTime(item.createTime),
    timestamp: toTimestamp(item.createTime),
    route: '/forum',
  }))
  const messageActivities = messages.slice(0, 6).map((item) => ({
    id: `message-${item.id}`,
    type: 'message' as const,
    title: `私信：${item.title ?? '新消息'}`,
    desc: `${item.senderRealName ?? '用户'} 发来消息`,
    timeText: formatShortTime(item.sendTime),
    timestamp: toTimestamp(item.sendTime),
    route: '/messages',
  }))

  return [...assignmentActivities, ...paperActivities, ...forumActivities, ...messageActivities]
    .sort((left, right) => right.timestamp - left.timestamp)
    .slice(0, 6)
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
        params: { page: 1, size: 100 },
      }),
      request.get<never, ApiResponse<RawTeacherChapterItem[]>>('/api/teacher/chapters'),
      request.get<never, ApiResponse<RawTeacherAssignmentItem[]>>('/api/teacher/assignments'),
      request.get<never, ApiResponse<RawTeacherQuestionItem[]>>('/api/teacher/questions'),
      request.get<never, ApiResponse<RawTeacherPaperItem[]>>('/api/teacher/papers'),
      request.get<never, ApiResponse<RawForumPostListItem[]>>('/api/forum/posts'),
      request.get<never, ApiResponse<RawMessageListItem[]>>('/api/messages/inbox'),
    ])

    const classes = Array.isArray(classResponse.data?.records) ? classResponse.data.records : []
    const chapters = Array.isArray(chapterResponse.data) ? chapterResponse.data : []
    const assignments = Array.isArray(assignmentResponse.data) ? assignmentResponse.data : []
    const questions = Array.isArray(questionResponse.data) ? questionResponse.data : []
    const papers = Array.isArray(paperResponse.data) ? paperResponse.data : []
    const posts = Array.isArray(postResponse.data) ? postResponse.data : []
    const messages = Array.isArray(inboxResponse.data) ? inboxResponse.data : []
    const now = Date.now()
    const next24Hours = now + 24 * 60 * 60 * 1000
    const statisticsMap = await loadPaperStatistics(papers)
    const pendingAssignmentCount = await loadAssignmentPendingCount(assignments)

    classList.value = classes
    classCount.value = Number(classResponse.data?.total ?? classes.length)
    studentCount.value = classes.reduce((sum, item) => sum + Number(item.studentCount ?? 0), 0)
    chapterCount.value = chapters.length
    assignmentCount.value = assignments.length
    questionCount.value = questions.length
    paperCount.value = papers.length
    publishedPaperCount.value = papers.filter((item) => item.status === 'PUBLISHED').length
    forumPostCount.value = posts.length
    pendingAssignmentGradeCount.value = pendingAssignmentCount
    pendingExamGradeCount.value = [...statisticsMap.values()].reduce((sum, item) => sum + Number(item.pendingCount ?? 0), 0)
    unreadMessageCount.value = messages.filter((item) => Number(item.isRead ?? 0) !== 1).length
    dueSoonTaskCount.value = [
      ...assignments.map((item) => item.endTime),
      ...papers.filter((item) => item.status === 'PUBLISHED').map((item) => item.endTime),
    ].filter((time) => {
      const deadline = toTimestamp(time)
      return deadline > now && deadline <= next24Hours
    }).length

    const expectedAssignmentSubmissions = assignments.reduce((sum, item) => {
      const classStudents = classes.find((classItem) => String(classItem.id) === String(item.classId ?? ''))?.studentCount ?? 0
      return sum + Number(classStudents)
    }, 0)
    const actualAssignmentSubmissions = assignments.reduce((sum, item) => sum + Number(item.submissionCount ?? 0), 0)
    assignmentSubmitRate.value = expectedAssignmentSubmissions > 0
      ? formatPercent((actualAssignmentSubmissions / expectedAssignmentSubmissions) * 100)
      : '0%'

    const latestScoredPaper = papers
      .filter((paper) => statisticsMap.has(String(paper.id)) && Number(statisticsMap.get(String(paper.id))?.gradedCount ?? 0) > 0)
      .sort((left, right) => toTimestamp(right.startTime || right.createTime) - toTimestamp(left.startTime || left.createTime))[0]
    latestExamAverageScore.value = latestScoredPaper
      ? String(statisticsMap.get(String(latestScoredPaper.id))?.averageScore ?? '--')
      : '--'

    classInsights.value = buildClassInsights(classes, assignments, papers, statisticsMap)
    recentActivities.value = buildActivities(assignments, papers, posts, messages)
  } catch (_error) {
    classList.value = []
    classCount.value = 0
    studentCount.value = 0
    chapterCount.value = 0
    assignmentCount.value = 0
    questionCount.value = 0
    paperCount.value = 0
    publishedPaperCount.value = 0
    forumPostCount.value = 0
    pendingAssignmentGradeCount.value = 0
    pendingExamGradeCount.value = 0
    unreadMessageCount.value = 0
    dueSoonTaskCount.value = 0
    assignmentSubmitRate.value = '0%'
    latestExamAverageScore.value = '--'
    classInsights.value = []
    recentActivities.value = []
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
  gap: 24px;
}

.hero-panel {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 280px;
  gap: 24px;
  align-items: center;
  padding: 28px 32px;
  border-radius: 8px;
  background: linear-gradient(135deg, #155eef 0%, #4f46e5 100%);
  color: #ffffff;
}

.hero-content h2 {
  margin: 14px 0 10px;
  font-size: 30px;
  line-height: 1.3;
}

.hero-content p {
  margin: 0;
  color: rgba(255, 255, 255, 0.88);
  font-size: 15px;
}

.hero-badge {
  display: inline-flex;
  align-items: center;
  padding: 6px 12px;
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.16);
  font-size: 13px;
}

.hero-focus {
  min-height: 142px;
  padding: 18px;
  border: 1px solid rgba(255, 255, 255, 0.18);
  border-radius: 8px;
  background: rgba(255, 255, 255, 0.12);
  backdrop-filter: blur(8px);
}

.hero-focus-label {
  color: rgba(255, 255, 255, 0.72);
  font-size: 13px;
}

.hero-focus-title {
  margin-top: 10px;
  color: #ffffff;
  font-size: 20px;
  font-weight: 800;
  line-height: 1.35;
}

.hero-focus-desc {
  margin-top: 8px;
  min-height: 40px;
  color: rgba(255, 255, 255, 0.78);
  font-size: 13px;
  line-height: 1.55;
}

.hero-focus-action {
  margin-top: 16px;
  width: 100%;
  height: 36px;
  border: 0;
  border-radius: 6px;
  background: #ffffff;
  color: #155eef;
  font-size: 14px;
  font-weight: 700;
  cursor: pointer;
  transition: background 0.2s ease, transform 0.2s ease;
}

.hero-focus-action:hover {
  background: #eef4ff;
  transform: translateY(-1px);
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

.todo-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 16px;
}

.todo-card {
  display: grid;
  grid-template-columns: 44px minmax(0, 1fr) auto;
  gap: 14px;
  align-items: start;
  min-height: 154px;
  padding: 18px;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  background: #ffffff;
  text-align: left;
  cursor: pointer;
  box-shadow: 0 8px 22px rgba(15, 23, 42, 0.04);
  transition: transform 0.2s ease, box-shadow 0.2s ease;
}

.todo-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 14px 28px rgba(15, 23, 42, 0.08);
}

.todo-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 44px;
  height: 44px;
  border-radius: 8px;
  font-size: 20px;
}

.todo-main {
  display: flex;
  flex-direction: column;
  min-width: 0;
}

.todo-title {
  color: #111827;
  font-size: 16px;
  font-weight: 700;
}

.todo-desc {
  margin-top: 10px;
  color: #6b7280;
  font-size: 13px;
  line-height: 1.6;
}

.todo-link {
  margin-top: auto;
  padding-top: 14px;
  color: #155eef;
  font-size: 13px;
  font-weight: 600;
}

.todo-count {
  min-width: 36px;
  height: 36px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  border-radius: 999px;
  background: #eef4ff;
  color: #155eef;
  font-size: 18px;
  font-weight: 800;
}

.stat-grid {
  display: grid;
  grid-template-columns: repeat(6, minmax(0, 1fr));
  gap: 16px;
}

.stat-card {
  min-height: 132px;
  padding: 20px;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  background: #ffffff;
}

.stat-title {
  color: #6b7280;
  font-size: 14px;
}

.stat-value {
  margin: 14px 0 8px;
  color: #155eef;
  font-size: 30px;
  font-weight: 800;
  line-height: 1;
}

.stat-desc {
  color: #909399;
  font-size: 13px;
  line-height: 1.6;
}

.content-grid {
  display: grid;
  grid-template-columns: minmax(0, 1.35fr) minmax(360px, 0.65fr);
  gap: 20px;
  align-items: start;
}

.insight-table {
  border-radius: 8px;
  overflow: hidden;
}

.activity-list {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.activity-item {
  display: grid;
  grid-template-columns: 10px minmax(0, 1fr) auto;
  gap: 12px;
  align-items: center;
  padding: 14px;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  background: #ffffff;
  text-align: left;
  cursor: pointer;
}

.activity-dot {
  width: 10px;
  height: 10px;
  border-radius: 999px;
}

.activity-dot--assignment {
  background: #d97706;
}

.activity-dot--paper {
  background: #2563eb;
}

.activity-dot--forum {
  background: #7c3aed;
}

.activity-dot--message {
  background: #16a34a;
}

.activity-content {
  display: flex;
  flex-direction: column;
  min-width: 0;
}

.activity-title {
  overflow: hidden;
  color: #111827;
  font-size: 14px;
  font-weight: 700;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.activity-desc {
  overflow: hidden;
  margin-top: 6px;
  color: #6b7280;
  font-size: 13px;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.activity-time {
  color: #8a93a6;
  font-size: 12px;
  white-space: nowrap;
}

@media (max-width: 1440px) {
  .todo-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .stat-grid {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }
}

@media (max-width: 960px) {
  .hero-panel,
  .content-grid {
    grid-template-columns: 1fr;
  }

  .hero-actions {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .stat-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

@media (max-width: 640px) {
  .todo-grid,
  .stat-grid {
    grid-template-columns: 1fr;
  }

  .hero-content h2 {
    font-size: 24px;
  }

  .section-header {
    flex-direction: column;
  }
}
</style>
