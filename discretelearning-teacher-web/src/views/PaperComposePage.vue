<template>
  <div class="page-card">
    <div class="page-header">
      <div class="page-header-main">
        <div class="title-row">
          <el-button class="back-link" link type="primary" @click="goBack">返回试卷管理</el-button>
          <div class="title-center">
            <h2>{{ paperDetail.title || paperTitle }}</h2>
          </div>
        </div>
        
      </div>
      <div class="page-actions">
        <el-button :icon="Refresh" @click="loadPageData">刷新</el-button>
        <el-button type="primary" :loading="saving" :disabled="!isDraftPaper" @click="handleSaveQuestions">保存组卷</el-button>
        <el-button type="success" :loading="syncing" :disabled="!isDraftPaper" @click="handleSyncBatch">同步到同批试卷</el-button>
        <el-button
          type="warning"
          :loading="publishingBatch"
          :disabled="!isDraftPaper"
          @click="handleSyncAndPublishBatch"
        >
          同步并批量发布
        </el-button>
      </div>
    </div>

    <el-row :gutter="16">
      <el-col :span="7">
        <el-card shadow="never" class="sticky-card">
          <template #header>试卷信息</template>
          <div class="detail-item"><span>班级：</span>{{ paperDetail.className || '-' }}</div>
          <div class="detail-item"><span>时长：</span>{{ paperDetail.durationMinutes }} 分钟</div>
          <div class="detail-item"><span>状态：</span>{{ statusText(paperDetail.status) }}</div>
          <div v-if="!isDraftPaper" class="readonly-tip">当前试卷不是草稿状态，组卷内容仅可查看，不能再修改。</div>
          <div class="detail-item"><span>开始时间：</span>{{ formatDateTime(paperDetail.startTime) }}</div>
          <div class="detail-item"><span>截止时间：</span>{{ formatDateTime(paperDetail.endTime) }}</div>
          <div class="detail-item"><span>已选题数：</span>{{ selectedQuestions.length }}</div>
          <div class="detail-item"><span>当前总分：</span>{{ totalScore }}</div>
        </el-card>

        <el-card shadow="never" class="sticky-card">
          <template #header>已选题目</template>
          <div v-if="selectedQuestions.length === 0" class="empty-tip">当前还没有选择题目</div>
          <div v-else class="selected-list">
            <div v-for="item in selectedQuestions" :key="item.questionId" class="selected-item">
              <div class="selected-text">{{ item.sortNo }}. {{ item.stem }}</div>
              <el-button link type="danger" @click="removeSelectedQuestion(item.questionId)">移除</el-button>
            </div>
          </div>
        </el-card>
      </el-col>

      <el-col :span="17">
        <el-card shadow="never">
          <div class="toolbar">
            <el-select v-model="filters.chapterId" clearable placeholder="按章节筛选" class="toolbar-select">
              <el-option v-for="item in chapterOptions" :key="item.id" :label="item.title" :value="item.id" />
            </el-select>
            <el-select v-model="filters.questionType" clearable placeholder="按题型筛选" class="toolbar-select">
              <el-option label="单选题" value="SINGLE" />
              <el-option label="判断题" value="JUDGE" />
            </el-select>
            <el-input
              v-model="filters.keyword"
              placeholder="按题干关键字搜索"
              clearable
              class="search-input"
              @keyup.enter="handleSearch"
              @clear="handleSearch"
            />
            <el-button type="primary" @click="handleSearch">查询</el-button>
          </div>

          <el-table v-loading="loadingQuestions" :data="pagedAvailableQuestions" border>
            <el-table-column label="题型" width="90" align="center">
              <template #default="{ row }">
                {{ row.questionType === 'JUDGE' ? '判断题' : '单选题' }}
              </template>
            </el-table-column>
            <el-table-column label="章节" min-width="160">
              <template #default="{ row }">
                {{ getChapterTitle(row.chapterId) }}
              </template>
            </el-table-column>
            <el-table-column prop="stem" label="题干" min-width="280" />
            <el-table-column prop="score" label="分值" width="80" align="center" />
            <el-table-column label="正确答案" width="100" align="center">
              <template #default="{ row }">
                {{ getAnswerText(row) }}
              </template>
            </el-table-column>
            <el-table-column label="操作" width="120" fixed="right">
              <template #default="{ row }">
                <el-button
                  v-if="!isSelected(row.id)"
                  link
                  type="primary"
                  :disabled="!isDraftPaper"
                  @click="addQuestion(row)"
                >
                  加入试卷
                </el-button>
                <el-button
                  v-else
                  link
                  type="danger"
                  :disabled="!isDraftPaper"
                  @click="removeSelectedQuestion(row.id)"
                >
                  移除
                </el-button>
              </template>
            </el-table-column>
          </el-table>

          <div class="pagination-wrap">
            <el-pagination
              background
              layout="total, sizes, prev, pager, next"
              :current-page="page"
              :page-size="size"
              :page-sizes="[5, 10, 20]"
              :total="availableQuestions.length"
              @current-change="handlePageChange"
              @size-change="handleSizeChange"
            />
          </div>
        </el-card>
      </el-col>
    </el-row>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { TeacherChapterItem } from '../types/chapter'
import type { TeacherQuestionItem } from '../types/question'
import type { TeacherPaperDetailItem, TeacherPaperItem, TeacherPaperQuestionItem } from '../types/paper'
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
  questionCount?: string | number | null
  hasExamRecord?: boolean | null
  questions?: RawPaperQuestionItem[]
}

interface RawPaperQuestionItem {
  paperQuestionId?: string | number
  sortNo?: number | null
  questionId?: string | number
  chapterId?: string | number
  questionType?: string | null
  stem?: string | null
  optionA?: string | null
  optionB?: string | null
  optionC?: string | null
  optionD?: string | null
  correctAnswer?: string | null
  analysis?: string | null
  score?: string | number | null
}

interface RawTeacherQuestionItem {
  id: string | number
  chapterId?: string | number
  teacherId?: string | number
  questionType?: string | null
  stem?: string | null
  optionA?: string | null
  optionB?: string | null
  optionC?: string | null
  optionD?: string | null
  correctAnswer?: string | null
  analysis?: string | null
  score?: string | number | null
  createTime?: string | null
  updateTime?: string | null
}

const route = useRoute()
const router = useRouter()
const loadingQuestions = ref(false)
const saving = ref(false)
const syncing = ref(false)
const publishingBatch = ref(false)
const availableQuestions = ref<TeacherQuestionItem[]>([])
const chapterOptions = ref<TeacherChapterItem[]>([])
const selectedQuestions = ref<TeacherPaperQuestionItem[]>([])
const page = ref(1)
const size = ref(10)

const filters = reactive({
  chapterId: '',
  questionType: '',
  keyword: '',
})

const paperId = computed(() => String(route.params.id ?? ''))
const paperTitle = computed(() => {
  const title = route.query.title
  return typeof title === 'string' ? title : '试卷组卷'
})

const paperDetail = reactive<TeacherPaperDetailItem>({
  id: '',
  classId: '',
  className: '',
  teacherId: '',
  title: '',
  durationMinutes: 60,
  totalScore: '0',
  status: 'DRAFT',
  startTime: '',
  endTime: '',
  createTime: '',
  questionCount: 0,
  hasExamRecord: false,
  questions: [],
})

const totalScore = computed(() =>
  selectedQuestions.value.reduce((sum, item) => sum + Number(item.score || 0), 0).toFixed(2),
)
const isDraftPaper = computed(() => paperDetail.status === 'DRAFT')
const pagedAvailableQuestions = computed(() => {
  const start = (page.value - 1) * size.value
  return availableQuestions.value.slice(start, start + size.value)
})

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) return ''
  return value.replace('T', ' ')
}

function normalizeTeacherQuestion(item: RawTeacherQuestionItem): TeacherQuestionItem {
  return {
    id: String(item.id),
    chapterId: item.chapterId == null ? '' : String(item.chapterId),
    teacherId: item.teacherId == null ? '' : String(item.teacherId),
    questionType: item.questionType === 'JUDGE' ? 'JUDGE' : 'SINGLE',
    stem: item.stem ?? '',
    optionA: item.optionA ?? '',
    optionB: item.optionB ?? '',
    optionC: item.optionC ?? '',
    optionD: item.optionD ?? '',
    correctAnswer: item.correctAnswer ?? '',
    analysis: item.analysis ?? '',
    score: item.score == null ? '' : String(item.score),
    createTime: item.createTime ?? '',
    updateTime: item.updateTime ?? '',
  }
}

function normalizePaperQuestion(item: RawPaperQuestionItem): TeacherPaperQuestionItem {
  return {
    paperQuestionId: item.paperQuestionId == null ? '' : String(item.paperQuestionId),
    sortNo: Number(item.sortNo ?? 0),
    questionId: item.questionId == null ? '' : String(item.questionId),
    chapterId: item.chapterId == null ? '' : String(item.chapterId),
    questionType: item.questionType === 'JUDGE' ? 'JUDGE' : 'SINGLE',
    stem: item.stem ?? '',
    optionA: item.optionA ?? '',
    optionB: item.optionB ?? '',
    optionC: item.optionC ?? '',
    optionD: item.optionD ?? '',
    correctAnswer: item.correctAnswer ?? '',
    analysis: item.analysis ?? '',
    score: item.score == null ? '' : String(item.score),
  }
}

function fillPaperDetail(item: RawTeacherPaperItem): void {
  paperDetail.id = String(item.id)
  paperDetail.classId = item.classId == null ? '' : String(item.classId)
  paperDetail.className = item.className ?? ''
  paperDetail.teacherId = item.teacherId == null ? '' : String(item.teacherId)
  paperDetail.title = item.title ?? ''
  paperDetail.durationMinutes = Number(item.durationMinutes ?? 60)
  paperDetail.totalScore = item.totalScore == null ? '0' : String(item.totalScore)
  paperDetail.status = item.status === 'PUBLISHED' || item.status === 'CANCELLED' ? item.status : 'DRAFT'
  paperDetail.startTime = normalizeDateTimeForForm(item.startTime)
  paperDetail.endTime = normalizeDateTimeForForm(item.endTime)
  paperDetail.createTime = item.createTime ?? ''
  paperDetail.questionCount = Number(item.questionCount ?? 0)
  paperDetail.hasExamRecord = item.hasExamRecord === true
  paperDetail.questions = Array.isArray(item.questions) ? item.questions.map(normalizePaperQuestion) : []
}

function statusText(status: TeacherPaperItem['status']): string {
  if (status === 'PUBLISHED') return '已发布'
  if (status === 'CANCELLED') return '已作废'
  return '草稿'
}

function getChapterTitle(chapterId: string): string {
  return chapterOptions.value.find((item) => String(item.id) === chapterId)?.title ?? '-'
}

function getAnswerText(row: TeacherQuestionItem | TeacherPaperQuestionItem): string {
  if (row.questionType === 'JUDGE') {
    return row.correctAnswer === 'A' ? '正确' : '错误'
  }
  return row.correctAnswer
}

function isSelected(questionId: string): boolean {
  return selectedQuestions.value.some((item) => item.questionId === questionId)
}

function addQuestion(row: TeacherQuestionItem): void {
  if (isSelected(row.id)) return
  selectedQuestions.value.push({
    paperQuestionId: '',
    sortNo: selectedQuestions.value.length + 1,
    questionId: row.id,
    chapterId: row.chapterId,
    questionType: row.questionType,
    stem: row.stem,
    optionA: row.optionA,
    optionB: row.optionB,
    optionC: row.optionC,
    optionD: row.optionD,
    correctAnswer: row.correctAnswer,
    analysis: row.analysis,
    score: row.score,
  })
}

function removeSelectedQuestion(questionId: string): void {
  selectedQuestions.value = selectedQuestions.value
    .filter((item) => item.questionId !== questionId)
    .map((item, index) => ({ ...item, sortNo: index + 1 }))
}

function handleSearch(): void {
  page.value = 1
  void loadAvailableQuestions()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

async function loadChapterOptions(): Promise<void> {
  const response = await request.get<never, ApiResponse<TeacherChapterItem[]>>('/api/teacher/chapters')
  chapterOptions.value = Array.isArray(response.data) ? response.data : []
}

async function loadPaperDetail(): Promise<void> {
  const response = await request.get<never, ApiResponse<RawTeacherPaperItem>>(`/api/teacher/papers/${paperId.value}`)
  fillPaperDetail(response.data)
  selectedQuestions.value = [...paperDetail.questions].sort((a, b) => a.sortNo - b.sortNo)
}

async function loadAvailableQuestions(): Promise<void> {
  loadingQuestions.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherQuestionItem[]>>('/api/teacher/questions', {
      params: {
        chapterId: filters.chapterId || undefined,
        questionType: filters.questionType || undefined,
        keyword: filters.keyword.trim() || undefined,
      },
    })
    availableQuestions.value = Array.isArray(response.data) ? response.data.map(normalizeTeacherQuestion) : []
    if ((page.value - 1) * size.value >= availableQuestions.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(availableQuestions.value.length / size.value))
    }
  } catch (_error) {
    availableQuestions.value = []
    page.value = 1
  } finally {
    loadingQuestions.value = false
  }
}

async function handleSaveQuestions(): Promise<void> {
  await persistSelectedQuestions('组卷保存成功')
}

async function persistSelectedQuestions(successMessage?: string): Promise<boolean> {
  if (!isDraftPaper.value) {
    ElMessage.warning('当前试卷不是草稿状态，不能修改组卷内容')
    return false
  }
  saving.value = true
  try {
    const response = await request.put<never, ApiResponse<null>>(`/api/teacher/papers/${paperId.value}/questions`, {
      questionIds: selectedQuestions.value.map((item) => item.questionId),
    })
    if (response.code !== 200) {
      ElMessage.error(response.message || '保存组卷失败')
      return false
    }
    if (successMessage) {
      ElMessage.success(successMessage)
    }
    await loadPaperDetail()
    return true
  } catch (_error) {
    return false
  } finally {
    saving.value = false
  }
}

async function handleSyncBatch(): Promise<void> {
  const saved = await persistSelectedQuestions()
  if (!saved) {
    return
  }
  syncing.value = true
  try {
    const response = await request.put<never, ApiResponse<number>>(`/api/teacher/papers/${paperId.value}/sync-batch`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '同步同批试卷失败')
      return
    }
    const syncedCount = Number(response.data ?? 0)
    if (syncedCount > 0) {
      ElMessage.success(`已同步到 ${syncedCount} 张同批草稿试卷`)
    } else {
      ElMessage.success('当前没有其他同批草稿试卷需要同步')
    }
    await loadPaperDetail()
  } catch (_error) {
    // handled by interceptor
  } finally {
    syncing.value = false
  }
}

async function handleSyncAndPublishBatch(): Promise<void> {
  const saved = await persistSelectedQuestions()
  if (!saved) {
    return
  }
  publishingBatch.value = true
  try {
    const response = await request.put<never, ApiResponse<number>>(`/api/teacher/papers/${paperId.value}/sync-and-publish-batch`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '批量发布失败')
      return
    }
    const publishedCount = Number(response.data ?? 0)
    ElMessage.success(`已发布 ${publishedCount} 张同批试卷`)
    await loadPaperDetail()
  } catch (_error) {
    // handled by interceptor
  } finally {
    publishingBatch.value = false
  }
}

async function loadPageData(): Promise<void> {
  await Promise.all([loadChapterOptions(), loadPaperDetail(), loadAvailableQuestions()])
}

function goBack(): void {
  void router.push('/papers')
}

onMounted(() => {
  void loadPageData()
})
</script>

<style scoped>
.page-card {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.page-header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 16px;
}

.page-header-main {
  flex: 1;
  min-width: 0;
}

.title-row {
  position: relative;
  min-height: 40px;
}

.back-link {
  position: absolute;
  left: 0;
  top: 50%;
  padding-left: 0;
  transform: translateY(-50%);
}

.title-center {
  display: flex;
  align-items: center;
  justify-content: center;
  min-height: 40px;
  padding: 0 120px;
}

.page-header h2 {
  margin: 0;
  font-size: 24px;
  color: #1f2937;
  text-align: center;
}

.page-header p {
  margin: 8px 0 0;
  color: #6b7280;
}

.page-actions,
.toolbar {
  display: flex;
  gap: 12px;
}

.toolbar {
  margin-bottom: 16px;
  flex-wrap: wrap;
}

.toolbar-select {
  width: 180px;
}

.search-input {
  width: 280px;
}

.sticky-card {
  margin-bottom: 16px;
}

.detail-item {
  margin-bottom: 10px;
  color: #374151;
}

.detail-item span {
  color: #6b7280;
}

.readonly-tip {
  margin-bottom: 10px;
  color: #d97706;
  line-height: 1.6;
}

.empty-tip {
  color: #9ca3af;
}

.selected-list {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.selected-item {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  align-items: flex-start;
}

.selected-text {
  flex: 1;
  color: #374151;
  line-height: 1.6;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}
</style>
