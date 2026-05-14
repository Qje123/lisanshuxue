<template>
  <div class="page-card">
    <section class="paper-summary">
      <div class="summary-top">
        <div class="summary-title-block">
          <el-button class="back-link" link type="primary" @click="goBack">返回试卷管理</el-button>
          <div class="summary-heading">
            <h2>{{ paperDetail.title || paperTitle }}</h2>
            <el-tag :type="paperDetail.status === 'DRAFT' ? 'info' : paperDetail.status === 'PUBLISHED' ? 'success' : 'warning'">
              {{ statusText(paperDetail.status) }}
            </el-tag>
          </div>
        </div>
        <el-button :icon="Refresh" @click="loadPageData">刷新</el-button>
      </div>

      <div class="summary-grid">
        <div class="summary-item">
          <span>班级</span>
          <strong>{{ paperDetail.className || '-' }}</strong>
        </div>
        <div class="summary-item">
          <span>考试时长</span>
          <strong>{{ paperDetail.durationMinutes }} 分钟</strong>
        </div>
        <div class="summary-item summary-time">
          <span>考试时间</span>
          <strong>{{ formatDateTime(paperDetail.startTime) }} ~ {{ formatDateTime(paperDetail.endTime) }}</strong>
        </div>
        <div class="summary-item">
          <span>已选</span>
          <strong>{{ selectedQuestions.length }} 题</strong>
        </div>
        <div class="summary-item">
          <span>总分</span>
          <strong>{{ totalScore }}</strong>
        </div>
      </div>
      <div v-if="!isDraftPaper" class="readonly-tip">当前试卷不是草稿状态，组卷内容仅可查看，不能再修改。</div>
    </section>

    <div class="compose-layout">
      <el-card shadow="never" class="question-bank-panel">
        <template #header>题库列表</template>
        <div class="toolbar">
          <el-select v-model="filters.chapterId" clearable placeholder="按章节筛选" class="toolbar-select">
            <el-option v-for="item in chapterOptions" :key="item.id" :label="item.title" :value="item.id" />
          </el-select>
          <el-select v-model="filters.questionType" clearable placeholder="按题型筛选" class="toolbar-select">
            <el-option label="单选题" value="SINGLE" />
            <el-option label="判断题" value="JUDGE" />
            <el-option label="填空题" value="BLANK" />
            <el-option label="主观题" value="SUBJECTIVE" />
          </el-select>
          <el-select v-model="filters.difficulty" clearable placeholder="按难度筛选" class="toolbar-select">
            <el-option label="简单" value="EASY" />
            <el-option label="中等" value="MEDIUM" />
            <el-option label="困难" value="HARD" />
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
              {{ getQuestionTypeText(row.questionType) }}
            </template>
          </el-table-column>
          <el-table-column label="难度" width="90" align="center">
            <template #default="{ row }">
              {{ getDifficultyText(row.difficulty) }}
            </template>
          </el-table-column>
          <el-table-column label="章节" min-width="150">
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

      <aside class="selected-sidebar">
        <div class="selected-header">
          <div>
            <h3>已选试题</h3>
            <p>总题数：{{ selectedQuestions.length }}　总分：{{ totalScore }}</p>
          </div>
        </div>

        <div class="selected-scroll">
          <div v-if="selectedQuestions.length === 0" class="empty-tip">当前还没有选择题目</div>
          <el-collapse v-else v-model="selectedGroupNames" class="selected-collapse">
            <el-collapse-item v-for="group in selectedQuestionGroups" :key="group.type" :name="group.type">
              <template #title>
                <div class="group-title">
                  <span>{{ group.label }}</span>
                  <span>{{ group.questions.length }}题</span>
                </div>
              </template>
              <div v-if="group.questions.length === 0" class="group-empty">暂无该题型</div>
              <div v-else class="selected-list">
                <div v-for="item in group.questions" :key="item.questionId" class="selected-item">
                  <div class="selected-main">
                    <div class="selected-line">
                      <span class="selected-index">{{ item.sortNo }}.</span>
                      <el-tag size="small" effect="plain">{{ getQuestionTypeText(item.questionType) }}</el-tag>
                      <span class="selected-score">{{ item.score || 0 }}分</span>
                    </div>
                    <div class="selected-text" :title="item.stem">{{ item.stem }}</div>
                  </div>
                  <el-button link type="danger" :disabled="!isDraftPaper" @click="removeSelectedQuestion(item.questionId)">移除</el-button>
                </div>
              </div>
            </el-collapse-item>
          </el-collapse>
        </div>

        <div class="selected-actions">
          <el-button type="primary" :loading="saving" :disabled="!isDraftPaper" @click="handleSaveQuestions">保存组卷</el-button>
          <el-button type="success" :loading="syncing" :disabled="!isDraftPaper" @click="handleSyncBatch">同步</el-button>
          <el-button
            type="warning"
            :loading="publishingBatch"
            :disabled="!isDraftPaper"
            @click="handleSyncAndPublishBatch"
          >
            发布同批
          </el-button>
        </div>
      </aside>
    </div>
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
import type { QuestionType, TeacherQuestionItem } from '../types/question'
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
  difficulty?: string | null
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
  difficulty?: string | null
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

interface SelectedQuestionGroup {
  type: QuestionType
  label: string
  questions: TeacherPaperQuestionItem[]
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
const selectedGroupNames = ref<QuestionType[]>(['SINGLE', 'JUDGE', 'BLANK', 'SUBJECTIVE'])
const page = ref(1)
const size = ref(10)

const filters = reactive({
  chapterId: '',
  questionType: '',
  difficulty: '',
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
const selectedQuestionGroups = computed<SelectedQuestionGroup[]>(() => [
  {
    type: 'SINGLE',
    label: '一、单选题',
    questions: selectedQuestions.value.filter((item) => item.questionType === 'SINGLE'),
  },
  {
    type: 'JUDGE',
    label: '二、判断题',
    questions: selectedQuestions.value.filter((item) => item.questionType === 'JUDGE'),
  },
  {
    type: 'BLANK',
    label: '三、填空题',
    questions: selectedQuestions.value.filter((item) => item.questionType === 'BLANK'),
  },
  {
    type: 'SUBJECTIVE',
    label: '四、主观题',
    questions: selectedQuestions.value.filter((item) => item.questionType === 'SUBJECTIVE'),
  },
])

function questionTypeOrder(questionType: TeacherQuestionItem['questionType']): number {
  if (questionType === 'SINGLE') return 1
  if (questionType === 'JUDGE') return 2
  if (questionType === 'BLANK') return 3
  if (questionType === 'SUBJECTIVE') return 4
  return 99
}

function normalizeSelectedOrder(): void {
  selectedQuestions.value = selectedQuestions.value
    .map((item, index) => ({ ...item, originalIndex: index }))
    .sort((left, right) => {
      const typeCompare = questionTypeOrder(left.questionType) - questionTypeOrder(right.questionType)
      return typeCompare !== 0 ? typeCompare : left.originalIndex - right.originalIndex
    })
    .map((item, index) => {
      const { originalIndex: _originalIndex, ...question } = item
      return { ...question, sortNo: index + 1 }
    })
}

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) return ''
  return value.replace('T', ' ')
}

function normalizeTeacherQuestion(item: RawTeacherQuestionItem): TeacherQuestionItem {
  const rawQuestionType =
    item.questionType === 'JUDGE' || item.questionType === 'BLANK' || item.questionType === 'SUBJECTIVE'
      ? item.questionType
      : 'SINGLE'
  const rawDifficulty =
    item.difficulty === 'EASY' || item.difficulty === 'HARD'
      ? item.difficulty
      : 'MEDIUM'
  return {
    id: String(item.id),
    chapterId: item.chapterId == null ? '' : String(item.chapterId),
    teacherId: item.teacherId == null ? '' : String(item.teacherId),
    questionType: rawQuestionType,
    difficulty: rawDifficulty,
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
  const rawQuestionType =
    item.questionType === 'JUDGE' || item.questionType === 'BLANK' || item.questionType === 'SUBJECTIVE'
      ? item.questionType
      : 'SINGLE'
  const rawDifficulty =
    item.difficulty === 'EASY' || item.difficulty === 'HARD'
      ? item.difficulty
      : 'MEDIUM'
  return {
    paperQuestionId: item.paperQuestionId == null ? '' : String(item.paperQuestionId),
    sortNo: Number(item.sortNo ?? 0),
    questionId: item.questionId == null ? '' : String(item.questionId),
    chapterId: item.chapterId == null ? '' : String(item.chapterId),
    questionType: rawQuestionType,
    difficulty: rawDifficulty,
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
  if (row.questionType === 'SUBJECTIVE') {
    return row.correctAnswer ? '参考答案已填写' : '-'
  }
  return row.correctAnswer
}

function getQuestionTypeText(questionType: TeacherQuestionItem['questionType']): string {
  if (questionType === 'JUDGE') {
    return '判断题'
  }
  if (questionType === 'BLANK') {
    return '填空题'
  }
  if (questionType === 'SUBJECTIVE') {
    return '主观题'
  }
  return '单选题'
}

function getDifficultyText(difficulty: TeacherQuestionItem['difficulty']): string {
  if (difficulty === 'EASY') {
    return '简单'
  }
  if (difficulty === 'HARD') {
    return '困难'
  }
  return '中等'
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
    difficulty: row.difficulty,
    stem: row.stem,
    optionA: row.optionA,
    optionB: row.optionB,
    optionC: row.optionC,
    optionD: row.optionD,
    correctAnswer: row.correctAnswer,
    analysis: row.analysis,
    score: row.score,
  })
  normalizeSelectedOrder()
}

function removeSelectedQuestion(questionId: string): void {
  selectedQuestions.value = selectedQuestions.value
    .filter((item) => item.questionId !== questionId)
  normalizeSelectedOrder()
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
  normalizeSelectedOrder()
}

async function loadAvailableQuestions(): Promise<void> {
  loadingQuestions.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherQuestionItem[]>>('/api/teacher/questions', {
      params: {
        chapterId: filters.chapterId || undefined,
        questionType: filters.questionType || undefined,
        difficulty: filters.difficulty || undefined,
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

.paper-summary {
  padding: 16px 18px;
  border: 1px solid #e5e7eb;
  border-radius: 6px;
  background: #fff;
}

.summary-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
}

.summary-title-block {
  display: flex;
  align-items: center;
  gap: 18px;
  flex: 1;
  min-width: 0;
}

.back-link {
  flex: 0 0 auto;
}

.summary-heading {
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 0;
}

.summary-heading h2 {
  margin: 0;
  overflow: hidden;
  color: #1f2937;
  font-size: 22px;
  font-weight: 700;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.summary-grid {
  display: grid;
  grid-template-columns: minmax(120px, 1fr) minmax(120px, 1fr) minmax(320px, 2.2fr) minmax(100px, 0.8fr) minmax(100px, 0.8fr);
  gap: 12px;
  margin-top: 14px;
}

.summary-item {
  display: flex;
  flex-direction: column;
  gap: 4px;
  min-width: 0;
  padding: 10px 12px;
  border: 1px solid #edf0f5;
  border-radius: 4px;
  background: #f8fafc;
}

.summary-item span {
  color: #6b7280;
  font-size: 12px;
}

.summary-item strong {
  overflow: hidden;
  color: #1f2937;
  font-size: 14px;
  font-weight: 600;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.summary-time {
  min-width: 0;
}

.toolbar {
  display: flex;
  gap: 12px;
  margin-bottom: 16px;
  flex-wrap: wrap;
}

.toolbar-select {
  width: 180px;
}

.search-input {
  width: 280px;
}

.compose-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 360px;
  gap: 16px;
  align-items: start;
}

.question-bank-panel {
  min-width: 0;
}

.selected-sidebar {
  position: sticky;
  top: 16px;
  display: flex;
  flex-direction: column;
  max-height: calc(100vh - 32px);
  min-height: 520px;
  border: 1px solid #e5e7eb;
  border-radius: 6px;
  background: #fff;
}

.readonly-tip {
  margin-top: 12px;
  color: #d97706;
  line-height: 1.6;
}

.selected-header {
  padding: 16px 16px 12px;
  border-bottom: 1px solid #eef0f4;
}

.selected-header h3 {
  margin: 0 0 6px;
  color: #111827;
  font-size: 18px;
}

.selected-header p {
  margin: 0;
  color: #4b5563;
  font-size: 13px;
}

.selected-scroll {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  padding: 6px 12px 12px;
}

.empty-tip {
  padding: 20px 4px;
  color: #9ca3af;
  text-align: center;
}

.selected-collapse {
  border-top: 0;
  border-bottom: 0;
}

.selected-collapse :deep(.el-collapse-item__header) {
  height: 42px;
  border-bottom-color: #eef0f4;
}

.selected-collapse :deep(.el-collapse-item__content) {
  padding-bottom: 12px;
}

.group-title {
  display: flex;
  align-items: center;
  justify-content: space-between;
  width: 100%;
  padding-right: 8px;
  color: #374151;
  font-weight: 700;
}

.group-empty {
  padding: 8px 0;
  color: #9ca3af;
  font-size: 13px;
}

.selected-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.selected-item {
  display: flex;
  justify-content: space-between;
  gap: 8px;
  align-items: flex-start;
  padding: 9px 8px;
  border: 1px solid #edf0f5;
  border-radius: 4px;
  background: #fbfcfe;
}

.selected-main {
  min-width: 0;
  flex: 1;
}

.selected-line {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-bottom: 6px;
}

.selected-index {
  color: #111827;
  font-weight: 700;
}

.selected-score {
  color: #6b7280;
  font-size: 12px;
}

.selected-text {
  display: -webkit-box;
  overflow: hidden;
  color: #374151;
  font-size: 13px;
  line-height: 1.5;
  text-overflow: ellipsis;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
}

.selected-actions {
  position: sticky;
  bottom: 0;
  display: grid;
  grid-template-columns: 1fr 0.8fr 0.9fr;
  gap: 8px;
  padding: 12px;
  border-top: 1px solid #eef0f4;
  background: #fff;
}

.selected-actions .el-button {
  min-width: 0;
  margin-left: 0;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}

@media (max-width: 1360px) {
  .compose-layout {
    grid-template-columns: minmax(0, 1fr) 330px;
  }

  .summary-grid {
    grid-template-columns: repeat(2, minmax(160px, 1fr));
  }

  .summary-time {
    grid-column: span 2;
  }
}
</style>
