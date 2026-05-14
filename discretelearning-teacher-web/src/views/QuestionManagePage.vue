<template>
  <div class="page-card">
    <div class="page-header">
      <div></div>
      <div class="page-actions">
        <el-button :icon="Refresh" @click="loadQuestions">刷新</el-button>
        <el-dropdown @command="handleTemplateCommand">
          <el-button>下载模板</el-button>
          <template #dropdown>
            <el-dropdown-menu>
              <el-dropdown-item command="csv">CSV 模板</el-dropdown-item>
              <el-dropdown-item command="xlsx">Excel 模板</el-dropdown-item>
            </el-dropdown-menu>
          </template>
        </el-dropdown>
        <el-button @click="openImportDialog">批量导入</el-button>
        <el-button type="primary" :icon="Plus" @click="openCreateDialog">新增题目</el-button>
      </div>
    </div>

    <el-card shadow="never">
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

      <el-table v-loading="loading" :data="pagedQuestionList" border>
        <el-table-column label="题型" width="100" align="center">
          <template #default="{ row }">
            <el-tag :type="getQuestionTypeTagType(row.questionType)">
              {{ getQuestionTypeText(row.questionType) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="难度" width="90" align="center">
          <template #default="{ row }">
            <el-tag :type="getDifficultyTagType(row.difficulty)">
              {{ getDifficultyText(row.difficulty) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="stem" label="题干" min-width="260" />
        <el-table-column label="所属章节" min-width="180">
          <template #default="{ row }">
            {{ getChapterTitle(row.chapterId) }}
          </template>
        </el-table-column>
        <el-table-column label="正确答案" min-width="150" show-overflow-tooltip>
          <template #default="{ row }">
            {{ getAnswerText(row) }}
          </template>
        </el-table-column>
        <el-table-column prop="score" label="分值" width="90" align="center" />
        <el-table-column label="更新时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.updateTime || row.createTime) }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="220" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEditDialog(row)">编辑</el-button>
            <el-popconfirm title="确认删除该题目吗？" @confirm="handleDelete(row)">
              <template #reference>
                <el-button link type="danger" :loading="deletingId === row.id">删除</el-button>
              </template>
            </el-popconfirm>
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
          :total="questionList.length"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>

    <el-dialog
      v-model="dialogVisible"
      :title="editingQuestionId ? '编辑题目' : '新增题目'"
      width="820px"
      @closed="resetForm"
    >
      <el-form :model="form" label-position="top">
        <div class="form-grid">
          <el-form-item label="所属章节" required>
            <el-select v-model="form.chapterId" placeholder="请选择章节">
              <el-option v-for="item in chapterOptions" :key="item.id" :label="item.title" :value="item.id" />
            </el-select>
          </el-form-item>
          <el-form-item label="题型" required>
            <el-radio-group v-model="form.questionType" @change="handleQuestionTypeChange">
              <el-radio value="SINGLE">单选题</el-radio>
              <el-radio value="JUDGE">判断题</el-radio>
              <el-radio value="BLANK">填空题</el-radio>
              <el-radio value="SUBJECTIVE">主观题</el-radio>
            </el-radio-group>
          </el-form-item>
        </div>

        <el-form-item label="题干" required>
          <el-input
            v-model="form.stem"
            type="textarea"
            :rows="4"
            maxlength="2000"
            show-word-limit
            placeholder="请输入题干"
          />
        </el-form-item>

        <div v-if="form.questionType === 'SINGLE' || form.questionType === 'JUDGE'" class="option-grid">
          <el-form-item label="选项 A" required>
            <el-input v-model="form.optionA" :disabled="form.questionType === 'JUDGE'" placeholder="请输入选项 A" />
          </el-form-item>
          <el-form-item label="选项 B" required>
            <el-input v-model="form.optionB" :disabled="form.questionType === 'JUDGE'" placeholder="请输入选项 B" />
          </el-form-item>
          <el-form-item v-if="form.questionType === 'SINGLE'" label="选项 C" required>
            <el-input v-model="form.optionC" placeholder="请输入选项 C" />
          </el-form-item>
          <el-form-item v-if="form.questionType === 'SINGLE'" label="选项 D" required>
            <el-input v-model="form.optionD" placeholder="请输入选项 D" />
          </el-form-item>
        </div>

        <div class="form-grid">
          <el-form-item label="正确答案" required>
            <el-input
              v-if="form.questionType === 'BLANK' || form.questionType === 'SUBJECTIVE'"
              v-model="form.correctAnswer"
              :placeholder="form.questionType === 'SUBJECTIVE' ? '请输入主观题参考答案' : '请输入填空题正确答案'"
            />
            <el-select v-else v-model="form.correctAnswer" placeholder="请选择正确答案">
              <el-option v-for="item in answerOptions" :key="item.value" :label="item.label" :value="item.value" />
            </el-select>
          </el-form-item>
          <el-form-item label="难度" required>
            <el-select v-model="form.difficulty" placeholder="请选择难度">
              <el-option label="简单" value="EASY" />
              <el-option label="中等" value="MEDIUM" />
              <el-option label="困难" value="HARD" />
            </el-select>
          </el-form-item>
        </div>

        <el-form-item label="答案解析" required>
          <el-input
            v-model="form.analysis"
            type="textarea"
            :rows="5"
            maxlength="3000"
            show-word-limit
            placeholder="请输入解析"
          />
        </el-form-item>
      </el-form>

      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSubmit">
          {{ editingQuestionId ? '保存修改' : '确定新增' }}
        </el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="importDialogVisible" title="批量导入题目" width="560px" @closed="resetImportForm">
      <el-form label-position="top">
        <div class="import-help">
          <div>支持 `CSV`、`Excel xlsx`，模板第一列为 `章节标题`。</div>
          <div>系统会按章节标题自动匹配章节；难度支持 `EASY/MEDIUM/HARD` 或 `简单/中等/困难`。</div>
          <div>判断题固定为 `A=正确`、`B=错误`。</div>
          <div>填空题无需填写选项列，正确答案直接写在 `正确答案` 列。</div>
          <div>主观题题型填写 `SUBJECTIVE` 或 `主观题`，选项列留空，参考答案写在 `正确答案` 列。</div>
        </div>
        <el-form-item label="Excel/CSV 文件" required>
          <input
            ref="importFileInputRef"
            class="import-file-input"
            type="file"
            accept=".csv,.xlsx,text/csv,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
            @change="handleImportFileChange"
          />
          <div class="import-file-tip">模板列顺序：章节标题、题型、难度、题干、选项A、选项B、选项C、选项D、正确答案、解析</div>
          <div v-if="importFileName" class="import-file-name">已选择：{{ importFileName }}</div>
        </el-form-item>
        <div v-if="importResult" class="import-result">
          <div class="import-result-summary" :class="{ 'is-error': importResult.failureCount > 0 }">
            导入结果：共 {{ importResult.totalCount }} 条，成功 {{ importResult.successCount }} 条，失败 {{ importResult.failureCount }} 条
          </div>
          <div v-if="importResult.failureMessages.length > 0" class="import-error-list">
            <div v-for="message in importResult.failureMessages" :key="message" class="import-error-item">
              {{ message }}
            </div>
          </div>
        </div>
      </el-form>

      <template #footer>
        <el-button @click="importDialogVisible = false">关闭</el-button>
        <el-button type="primary" :loading="importing" @click="submitImport">开始导入</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { Plus, Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import { getToken } from '../utils/token'
import type { ApiResponse } from '../types/auth'
import type { TeacherChapterItem } from '../types/chapter'
import type { TeacherQuestionImportResult, TeacherQuestionItem, TeacherQuestionPayload } from '../types/question'
import { formatDateTime } from '../utils/format'

interface AnswerOption {
  label: string
  value: string
}

interface QuestionFilters {
  chapterId: string
  questionType: '' | 'SINGLE' | 'JUDGE' | 'BLANK' | 'SUBJECTIVE'
  difficulty: '' | 'EASY' | 'MEDIUM' | 'HARD'
  keyword: string
}

interface QuestionFormState {
  chapterId: string
  questionType: 'SINGLE' | 'JUDGE' | 'BLANK' | 'SUBJECTIVE'
  difficulty: 'EASY' | 'MEDIUM' | 'HARD'
  stem: string
  optionA: string
  optionB: string
  optionC: string
  optionD: string
  correctAnswer: string
  analysis: string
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

const loading = ref(false)
const saving = ref(false)
const dialogVisible = ref(false)
const importDialogVisible = ref(false)
const deletingId = ref('')
const editingQuestionId = ref('')
const importing = ref(false)
const questionList = ref<TeacherQuestionItem[]>([])
const chapterOptions = ref<TeacherChapterItem[]>([])
const importFileInputRef = ref<HTMLInputElement | null>(null)
const importFile = ref<File | null>(null)
const importFileName = ref('')
const importResult = ref<TeacherQuestionImportResult | null>(null)
const page = ref(1)
const size = ref(10)

const filters = reactive<QuestionFilters>({
  chapterId: '',
  questionType: '',
  difficulty: '',
  keyword: '',
})

const form = reactive<QuestionFormState>({
  chapterId: '',
  questionType: 'SINGLE',
  difficulty: 'MEDIUM',
  stem: '',
  optionA: '',
  optionB: '',
  optionC: '',
  optionD: '',
  correctAnswer: 'A',
  analysis: '',
})

const answerOptions = computed<AnswerOption[]>(() => {
  if (form.questionType === 'BLANK') {
    return []
  }
  if (form.questionType === 'JUDGE') {
    return [
      { label: 'A（正确）', value: 'A' },
      { label: 'B（错误）', value: 'B' },
    ]
  }
  return [
    { label: 'A', value: 'A' },
    { label: 'B', value: 'B' },
    { label: 'C', value: 'C' },
    { label: 'D', value: 'D' },
  ]
})

const pagedQuestionList = computed(() => {
  const start = (page.value - 1) * size.value
  return questionList.value.slice(start, start + size.value)
})

function normalizeQuestion(item: RawTeacherQuestionItem): TeacherQuestionItem {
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

function resetForm(): void {
  editingQuestionId.value = ''
  form.chapterId = ''
  form.questionType = 'SINGLE'
  form.difficulty = 'MEDIUM'
  form.stem = ''
  form.optionA = ''
  form.optionB = ''
  form.optionC = ''
  form.optionD = ''
  form.correctAnswer = 'A'
  form.analysis = ''
}

function handleQuestionTypeChange(value: 'SINGLE' | 'JUDGE' | 'BLANK' | 'SUBJECTIVE'): void {
  if (value === 'JUDGE') {
    form.optionA = '正确'
    form.optionB = '错误'
    form.optionC = ''
    form.optionD = ''
    if (form.correctAnswer !== 'A' && form.correctAnswer !== 'B') {
      form.correctAnswer = 'A'
    }
    return
  }

  if (value === 'BLANK' || value === 'SUBJECTIVE') {
    form.optionA = ''
    form.optionB = ''
    form.optionC = ''
    form.optionD = ''
    form.correctAnswer = ''
    return
  }

  form.optionA = ''
  form.optionB = ''
  form.optionC = ''
  form.optionD = ''
  form.correctAnswer = 'A'
}

function openCreateDialog(): void {
  resetForm()
  dialogVisible.value = true
}

function openImportDialog(): void {
  resetImportForm()
  importDialogVisible.value = true
}

function handleTemplateCommand(command: string): void {
  if (command === 'xlsx' || command === 'csv') {
    void downloadImportTemplate(command)
  }
}

function openEditDialog(row: TeacherQuestionItem): void {
  editingQuestionId.value = row.id
  form.chapterId = row.chapterId
  form.questionType = row.questionType
  form.difficulty = row.difficulty
  form.stem = row.stem
  form.optionA = row.optionA
  form.optionB = row.optionB
  form.optionC = row.optionC
  form.optionD = row.optionD
  form.correctAnswer = row.correctAnswer
  form.analysis = row.analysis
  dialogVisible.value = true
}

function getChapterTitle(chapterId: string): string {
  return chapterOptions.value.find((item) => String(item.id) === chapterId)?.title ?? '-'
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

function getQuestionTypeTagType(questionType: TeacherQuestionItem['questionType']): 'primary' | 'success' | 'warning' | 'info' {
  if (questionType === 'JUDGE') {
    return 'success'
  }
  if (questionType === 'BLANK') {
    return 'warning'
  }
  if (questionType === 'SUBJECTIVE') {
    return 'info'
  }
  return 'primary'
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

function getDifficultyTagType(difficulty: TeacherQuestionItem['difficulty']): 'success' | 'warning' | 'danger' {
  if (difficulty === 'EASY') {
    return 'success'
  }
  if (difficulty === 'HARD') {
    return 'danger'
  }
  return 'warning'
}

function getAnswerText(row: TeacherQuestionItem): string {
  if (row.questionType === 'JUDGE') {
    return row.correctAnswer === 'A' ? '正确' : '错误'
  }
  if (row.questionType === 'SUBJECTIVE') {
    return row.correctAnswer || '-'
  }
  return row.correctAnswer
}

function resetImportForm(): void {
  importFile.value = null
  importFileName.value = ''
  importResult.value = null
  if (importFileInputRef.value) {
    importFileInputRef.value.value = ''
  }
}

function handleImportFileChange(event: Event): void {
  const target = event.target as HTMLInputElement
  const nextFile = target.files && target.files.length > 0 ? target.files[0] : null
  importFile.value = nextFile
  importFileName.value = nextFile?.name ?? ''
  importResult.value = null
}

async function downloadImportTemplate(format: 'csv' | 'xlsx'): Promise<void> {
  try {
    const token = getToken()
    const response = await fetch(`${request.defaults.baseURL}/api/teacher/questions/import-template?format=${format}`, {
      method: 'GET',
      headers: {
        Authorization: token ? `Bearer ${token}` : '',
      },
    })
    if (!response.ok) {
      throw new Error('下载模板失败')
    }
    const blob = await response.blob()
    const url = window.URL.createObjectURL(blob)
    const link = document.createElement('a')
    link.href = url
    link.download = format === 'xlsx' ? '题库批量导入模板.xlsx' : '题库批量导入模板.csv'
    document.body.appendChild(link)
    link.click()
    document.body.removeChild(link)
    window.URL.revokeObjectURL(url)
  } catch (_error) {
    ElMessage.error('下载模板失败，请确认后端已重启')
  }
}

async function loadChapterOptions(): Promise<void> {
  const response = await request.get<never, ApiResponse<TeacherChapterItem[]>>('/api/teacher/chapters')
  chapterOptions.value = Array.isArray(response.data) ? response.data : []
}

async function loadQuestions(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherQuestionItem[]>>('/api/teacher/questions', {
      params: {
        chapterId: filters.chapterId || undefined,
        questionType: filters.questionType || undefined,
        difficulty: filters.difficulty || undefined,
        keyword: filters.keyword.trim() || undefined,
      },
    })
    questionList.value = Array.isArray(response.data) ? response.data.map(normalizeQuestion) : []
    if ((page.value - 1) * size.value >= questionList.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(questionList.value.length / size.value))
    }
  } catch (_error) {
    questionList.value = []
    page.value = 1
  } finally {
    loading.value = false
  }
}

function handleSearch(): void {
  page.value = 1
  void loadQuestions()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

function validateForm(): boolean {
  if (!form.chapterId) {
    ElMessage.warning('请选择章节')
    return false
  }
  if (!form.stem.trim()) {
    ElMessage.warning('请输入题干')
    return false
  }
  if (!form.analysis.trim()) {
    ElMessage.warning('请输入解析')
    return false
  }
  if (form.questionType === 'BLANK' || form.questionType === 'SUBJECTIVE') {
    form.optionA = ''
    form.optionB = ''
    form.optionC = ''
    form.optionD = ''
    if (!form.correctAnswer.trim()) {
      ElMessage.warning(form.questionType === 'SUBJECTIVE' ? '请填写主观题参考答案' : '请填写填空题正确答案')
      return false
    }
    return true
  }
  if (form.questionType === 'SINGLE') {
    if (!form.optionA.trim() || !form.optionB.trim() || !form.optionC.trim() || !form.optionD.trim()) {
      ElMessage.warning('单选题必须填写 A、B、C、D 四个选项')
      return false
    }
    return true
  }

  form.optionA = '正确'
  form.optionB = '错误'
  form.optionC = ''
  form.optionD = ''
  if (form.correctAnswer !== 'A' && form.correctAnswer !== 'B') {
    ElMessage.warning('判断题正确答案只能选择正确或错误')
    return false
  }
  return true
}

async function handleSubmit(): Promise<void> {
  if (!validateForm()) {
    return
  }

  const payload: TeacherQuestionPayload = {
    chapterId: form.chapterId,
    questionType: form.questionType,
    difficulty: form.difficulty,
    stem: form.stem.trim(),
    optionA: form.optionA.trim(),
    optionB: form.optionB.trim(),
    optionC: form.questionType === 'SINGLE' ? form.optionC.trim() : '',
    optionD: form.questionType === 'SINGLE' ? form.optionD.trim() : '',
    correctAnswer: form.correctAnswer.trim(),
    analysis: form.analysis.trim(),
  }

  saving.value = true
  try {
    if (editingQuestionId.value) {
      const response = await request.put<never, ApiResponse<null>>(
        `/api/teacher/questions/${editingQuestionId.value}`,
        payload,
      )
      if (response.code !== 200) {
        ElMessage.error(response.message || '更新题目失败')
        return
      }
      ElMessage.success('题目更新成功')
    } else {
      const response = await request.post<never, ApiResponse<TeacherQuestionItem>>('/api/teacher/questions', payload)
      if (response.code !== 200) {
        ElMessage.error(response.message || '新增题目失败')
        return
      }
      ElMessage.success('题目新增成功')
    }

    dialogVisible.value = false
    await loadQuestions()
  } catch (_error) {
    // handled by interceptor
  } finally {
    saving.value = false
  }
}

async function handleDelete(row: TeacherQuestionItem): Promise<void> {
  deletingId.value = row.id
  try {
    const response = await request.delete<never, ApiResponse<null>>(`/api/teacher/questions/${row.id}`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '删除题目失败')
      return
    }
    ElMessage.success('题目删除成功')
    await loadQuestions()
  } catch (_error) {
    // handled by interceptor
  } finally {
    deletingId.value = ''
  }
}

async function submitImport(): Promise<void> {
  if (!importFile.value) {
    ElMessage.warning('请先选择Excel或CSV文件')
    return
  }

  const formData = new FormData()
  formData.append('file', importFile.value)

  importing.value = true
  try {
    const response = await request.post<FormData, ApiResponse<TeacherQuestionImportResult>>(
      '/api/teacher/questions/import',
      formData,
      {
        headers: {
          'Content-Type': 'multipart/form-data',
        },
      },
    )
    if (response.code !== 200 || !response.data) {
      ElMessage.error(response.message || '批量导入失败')
      return
    }
    importResult.value = response.data
    if (response.data.successCount > 0) {
      ElMessage.success(`成功导入 ${response.data.successCount} 道题目`)
      await loadQuestions()
    } else {
      ElMessage.warning('没有成功导入任何题目，请检查导入文件内容')
    }
  } catch (_error) {
    // handled by interceptor
  } finally {
    importing.value = false
  }
}

onMounted(async () => {
  await loadChapterOptions()
  await loadQuestions()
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

.page-header h2 {
  margin: 0;
  font-size: 24px;
  color: #1f2937;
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

.page-actions {
  flex-wrap: wrap;
  justify-content: flex-end;
}

.toolbar {
  margin-bottom: 16px;
  flex-wrap: wrap;
}

.toolbar-select {
  width: 180px;
}

.search-input {
  width: 300px;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}

.form-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 16px;
}

.option-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 16px;
}

.import-file-input {
  display: block;
  width: 100%;
}

.import-help {
  margin-bottom: 12px;
  padding: 10px 12px;
  border-radius: 6px;
  background: #f5f7fa;
  color: #606266;
  line-height: 1.8;
  font-size: 13px;
}

.import-file-tip {
  margin-top: 8px;
  font-size: 13px;
  color: #6b7280;
}

.import-file-name {
  margin-top: 8px;
  color: #1f2937;
}

.import-result {
  margin-top: 16px;
}

.import-result-summary {
  margin-bottom: 12px;
  font-weight: 600;
  color: #1f2937;
}

.import-result-summary.is-error {
  color: #c45656;
}

.import-error-list {
  max-height: 180px;
  margin-top: 8px;
  padding: 12px;
  overflow-y: auto;
  border-radius: 6px;
  background: #fafafa;
  border: 1px solid #e4e7ed;
}

.import-error-item {
  line-height: 1.6;
  color: #606266;
}
</style>
