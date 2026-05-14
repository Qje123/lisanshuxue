<template>
  <div class="page-card">
    <el-card shadow="never" class="query-card">
      <template #header>
        <div class="query-header">
          <div>
            <div class="panel-title">试卷筛选</div>
            <div class="panel-subtitle"></div>
          </div>
          <el-button :icon="Refresh" @click="loadPaperOptions">刷新试卷</el-button>
        </div>
      </template>
      <div class="toolbar">
        <el-select
          v-model="selectedPaperId"
          filterable
          placeholder="请选择试卷"
          class="paper-select"
          @change="handlePaperChange"
        >
          <el-option
            v-for="item in paperOptions"
            :key="item.id"
            :label="`${item.title}（${item.className}）`"
            :value="item.id"
          />
        </el-select>
        <el-button type="primary" :disabled="!selectedPaperId" @click="loadResultData">查询结果</el-button>
      </div>
    </el-card>

    <el-card v-if="currentPaper" shadow="never" class="summary-card">
      <div class="summary-main">
        <div>
          <div class="summary-title">{{ currentPaper.title }}</div>
          <div class="summary-meta">
            <span>班级：{{ currentPaper.className }}</span>
            <span>状态：{{ paperStatusText(currentPaper.status) }}</span>
            <span>时长：{{ currentPaper.durationMinutes }} 分钟</span>
            <span>题数：{{ currentPaper.questionCount }}</span>
          </div>
        </div>
        <el-tag :type="paperStatusTagType(currentPaper.status)" effect="light">
          {{ paperStatusText(currentPaper.status) }}
        </el-tag>
      </div>
    </el-card>

    <div v-if="selectedPaperId" class="stats-grid">
      <el-card shadow="never" class="stat-card">
        <div class="stat-label">参加人数</div>
        <div class="stat-value">{{ statistics.submitCount }}</div>
      </el-card>
      <el-card shadow="never" class="stat-card">
        <div class="stat-label">已完成</div>
        <div class="stat-value">{{ statistics.gradedCount }}</div>
      </el-card>
      <el-card shadow="never" class="stat-card">
        <div class="stat-label">待批改</div>
        <div class="stat-value">{{ statistics.pendingCount }}</div>
      </el-card>
      <el-card shadow="never" class="stat-card">
        <div class="stat-label">平均分（已完成）</div>
        <div class="stat-value">{{ statistics.averageScore }}</div>
      </el-card>
      <el-card shadow="never" class="stat-card">
        <div class="stat-label">最高分（已完成）</div>
        <div class="stat-value">{{ statistics.maxScore }}</div>
      </el-card>
      <el-card shadow="never" class="stat-card">
        <div class="stat-label">最低分（已完成）</div>
        <div class="stat-value">{{ statistics.minScore }}</div>
      </el-card>
    </div>

    <el-card shadow="never" class="result-card">
      <template #header>
        <div class="result-header">
          <div>
            <div class="panel-title">{{ currentPaperTitle || '学生成绩列表' }}</div>
            <div class="panel-subtitle">仅显示当前试卷已有提交的学生记录</div>
          </div>
          <span v-if="recordList.length > 0" class="result-subtitle">共 {{ recordList.length }} 条</span>
        </div>
      </template>

      <el-table v-if="recordList.length > 0" v-loading="loading" :data="pagedRecordList" border>
        <el-table-column prop="studentName" label="学生姓名" min-width="140" />
        <el-table-column prop="totalScore" label="得分" width="100" align="center" />
        <el-table-column prop="paperTotalScore" label="总分" width="100" align="center" />
        <el-table-column label="阅卷状态" width="110" align="center">
          <template #default="{ row }">
            <el-tag :type="row.status === 'GRADED' ? 'success' : 'warning'">
              {{ row.status === 'GRADED' ? '已完成' : '待批改' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="得分率" width="110" align="center">
          <template #default="{ row }">
            {{ calcScoreRate(row.totalScore, row.paperTotalScore) }}
          </template>
        </el-table-column>
        <el-table-column label="提交时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.submitTime) }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="140" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="goDetail(row)">答题详情</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div v-if="selectedPaperId && recordList.length === 0 && !loading" class="empty-wrap">
        <el-empty description="当前试卷还没有学生提交记录" />
      </div>
      <div v-if="!selectedPaperId" class="empty-wrap empty-wrap--light">
        <el-empty description="请先选择一张试卷" />
      </div>

      <div v-if="recordList.length > 0" class="pagination-wrap">
        <el-pagination
          background
          layout="total, sizes, prev, pager, next"
          :current-page="page"
          :page-size="size"
          :page-sizes="[5, 10, 20]"
          :total="recordList.length"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { TeacherPaperItem } from '../types/paper'
import type { TeacherExamRecordItem, TeacherExamStatisticsItem } from '../types/exam-result'
import { formatDateTime } from '../utils/format'

interface RawTeacherPaperItem {
  id: string | number
  classId?: string | number
  className?: string | null
  teacherId?: string | number
  title?: string | null
  durationMinutes?: number | string | null
  totalScore?: string | number | null
  status?: string | null
  startTime?: string | null
  endTime?: string | null
  createTime?: string | null
  questionCount?: number | string | null
  hasExamRecord?: boolean | null
}

interface RawTeacherExamStatisticsItem {
  paperId: string | number
  paperTitle?: string | null
  submitCount?: number | null
  gradedCount?: number | null
  pendingCount?: number | null
  averageScore?: string | number | null
  maxScore?: string | number | null
  minScore?: string | number | null
}

interface RawTeacherExamRecordItem {
  recordId: string | number
  studentId?: string | number
  studentName?: string | null
  totalScore?: string | number | null
  paperTotalScore?: string | number | null
  submitTime?: string | null
  status?: string | null
}

const route = useRoute()
const router = useRouter()
const loading = ref(false)
const paperOptions = ref<TeacherPaperItem[]>([])
const recordList = ref<TeacherExamRecordItem[]>([])
const selectedPaperId = ref('')
const page = ref(1)
const size = ref(10)
const statistics = ref<TeacherExamStatisticsItem>({
  paperId: '',
  paperTitle: '',
  submitCount: 0,
  gradedCount: 0,
  pendingCount: 0,
  averageScore: '0',
  maxScore: '0',
  minScore: '0',
})

const currentPaperTitle = computed(() => {
  return paperOptions.value.find((item) => item.id === selectedPaperId.value)?.title || statistics.value.paperTitle
})

const currentPaper = computed(() => {
  return paperOptions.value.find((item) => item.id === selectedPaperId.value)
})

const pagedRecordList = computed(() => {
  const start = (page.value - 1) * size.value
  return recordList.value.slice(start, start + size.value)
})

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) return ''
  return value.replace('T', ' ')
}

function normalizePaper(item: RawTeacherPaperItem): TeacherPaperItem {
  return {
    id: String(item.id),
    classId: item.classId == null ? '' : String(item.classId),
    className: item.className ?? '-',
    teacherId: item.teacherId == null ? '' : String(item.teacherId),
    title: item.title ?? '',
    durationMinutes: Number(item.durationMinutes ?? 60),
    totalScore: item.totalScore == null ? '0' : String(item.totalScore),
    status: item.status === 'PUBLISHED' || item.status === 'CANCELLED' ? item.status : 'DRAFT',
    startTime: normalizeDateTimeForForm(item.startTime),
    endTime: normalizeDateTimeForForm(item.endTime),
    createTime: item.createTime ?? '',
    questionCount: Number(item.questionCount ?? 0),
    hasExamRecord: item.hasExamRecord === true,
  }
}

function paperStatusText(status: TeacherPaperItem['status']): string {
  if (status === 'PUBLISHED') return '已发布'
  if (status === 'CANCELLED') return '已作废'
  return '草稿'
}

function paperStatusTagType(status: TeacherPaperItem['status']): 'success' | 'danger' | 'info' {
  if (status === 'PUBLISHED') return 'success'
  if (status === 'CANCELLED') return 'danger'
  return 'info'
}

function normalizeStatistics(item: RawTeacherExamStatisticsItem): TeacherExamStatisticsItem {
  return {
    paperId: String(item.paperId),
    paperTitle: item.paperTitle ?? '',
    submitCount: Number(item.submitCount ?? 0),
    gradedCount: Number(item.gradedCount ?? 0),
    pendingCount: Number(item.pendingCount ?? 0),
    averageScore: item.averageScore == null ? '0' : String(item.averageScore),
    maxScore: item.maxScore == null ? '0' : String(item.maxScore),
    minScore: item.minScore == null ? '0' : String(item.minScore),
  }
}

function normalizeRecord(item: RawTeacherExamRecordItem): TeacherExamRecordItem {
  return {
    recordId: String(item.recordId),
    studentId: item.studentId == null ? '' : String(item.studentId),
    studentName: item.studentName ?? '-',
    totalScore: item.totalScore == null ? '0' : String(item.totalScore),
    paperTotalScore: item.paperTotalScore == null ? '0' : String(item.paperTotalScore),
    submitTime: normalizeDateTimeForForm(item.submitTime),
    status: item.status === 'GRADED' ? 'GRADED' : 'SUBMITTED',
  }
}

async function loadPaperOptions(): Promise<void> {
  const response = await request.get<never, ApiResponse<RawTeacherPaperItem[]>>('/api/teacher/papers', {
    params: {
      keyword: undefined,
    },
  })
  const list = Array.isArray(response.data) ? response.data.map(normalizePaper) : []
  paperOptions.value = list.filter((item) => item.status === 'PUBLISHED' || item.status === 'CANCELLED')

  const queryPaperId = route.query.paperId
  if (!selectedPaperId.value && typeof queryPaperId === 'string' && paperOptions.value.some((item) => item.id === queryPaperId)) {
    selectedPaperId.value = queryPaperId
  }
}

async function loadResultData(): Promise<void> {
  if (!selectedPaperId.value) return
  loading.value = true
  try {
    const [statsResponse, recordsResponse] = await Promise.all([
      request.get<never, ApiResponse<RawTeacherExamStatisticsItem>>(
        `/api/teacher/papers/${selectedPaperId.value}/statistics`,
      ),
      request.get<never, ApiResponse<RawTeacherExamRecordItem[]>>(
        `/api/teacher/papers/${selectedPaperId.value}/exam-results`,
      ),
    ])

    statistics.value = normalizeStatistics(statsResponse.data)
    recordList.value = Array.isArray(recordsResponse.data) ? recordsResponse.data.map(normalizeRecord) : []
    if ((page.value - 1) * size.value >= recordList.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(recordList.value.length / size.value))
    }
  } catch (_error) {
    recordList.value = []
    page.value = 1
  } finally {
    loading.value = false
  }
}

function handlePaperChange(): void {
  page.value = 1
  void router.replace({
    path: '/exam-results',
    query: selectedPaperId.value ? { paperId: selectedPaperId.value } : {},
  })
  void loadResultData()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

function calcScoreRate(score: string, total: string): string {
  const scoreNum = Number(score)
  const totalNum = Number(total)
  if (!totalNum) return '0%'
  return `${((scoreNum / totalNum) * 100).toFixed(1)}%`
}

function goDetail(row: TeacherExamRecordItem): void {
  void router.push({
    name: 'exam-answer-detail',
    params: { recordId: row.recordId },
    query: {
      paperId: selectedPaperId.value,
      title: currentPaperTitle.value,
    },
  })
}

onMounted(async () => {
  await loadPaperOptions()
  if (selectedPaperId.value) {
    await loadResultData()
  }
})
</script>

<style scoped>
.page-card {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.query-header,
.result-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
}

.panel-title {
  margin: 0;
  font-size: 16px;
  font-weight: 600;
  color: #1f2937;
}

.panel-subtitle,
.result-subtitle {
  margin-top: 6px;
  font-size: 13px;
  color: #6b7280;
}

.toolbar {
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
}

.paper-select {
  width: 420px;
}

.query-card,
.summary-card,
.result-card,
.stat-card {
  border: 1px solid #ebeef5;
}

.summary-main {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
}

.summary-title {
  font-size: 18px;
  font-weight: 600;
  color: #1f2937;
}

.summary-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 18px;
  margin-top: 10px;
  font-size: 13px;
  color: #6b7280;
}

.stats-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 16px;
}

.stat-card {
  background: linear-gradient(180deg, #ffffff 0%, #fafcff 100%);
}

.stat-label {
  font-size: 14px;
  color: #6b7280;
}

.stat-value {
  margin-top: 10px;
  font-size: 28px;
  font-weight: 700;
  color: #111827;
}

.empty-wrap {
  padding: 24px 0 8px;
}

.empty-wrap--light {
  padding: 36px 0 18px;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}

@media (max-width: 1200px) {
  .stats-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

@media (max-width: 768px) {
  .query-header,
  .result-header,
  .summary-main {
    align-items: flex-start;
    flex-direction: column;
  }

  .paper-select {
    width: 100%;
  }

  .stats-grid {
    grid-template-columns: 1fr;
  }
}
</style>
