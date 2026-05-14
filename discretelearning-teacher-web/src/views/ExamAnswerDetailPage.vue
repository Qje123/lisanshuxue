<template>
  <div class="page-card">
    <div class="page-header">
      <div class="title-row">
        <el-button class="back-link" link type="primary" @click="goBack">返回考试结果</el-button>
        <h2>答题详情</h2>
      </div>
    </div>

    <el-row :gutter="16" class="answer-layout">
      <el-col :xs="24" :sm="24" :md="7" :lg="6" :xl="5">
        <el-card shadow="never" class="detail-card">
          <template #header>成绩概览</template>
          <div class="detail-item"><span>试卷：</span>{{ detail.paperTitle || paperTitle }}</div>
          <div class="detail-item"><span>学生：</span>{{ detail.studentName || '-' }}</div>
          <div class="detail-item"><span>得分：</span>{{ detail.totalScore }} / {{ detail.paperTotalScore }}</div>
          <div class="detail-item">
            <span>阅卷状态：</span>
            <el-tag :type="detail.status === 'GRADED' ? 'success' : 'warning'">
              {{ detail.status === 'GRADED' ? '已完成' : '待批改' }}
            </el-tag>
          </div>
          <div class="detail-item"><span>提交时间：</span>{{ formatDateTime(detail.submitTime) }}</div>
          <div class="detail-item"><span>答题数：</span>{{ detail.answers.length }}</div>
        </el-card>
      </el-col>

      <el-col :xs="24" :sm="24" :md="17" :lg="18" :xl="19">
        <el-card shadow="never">
          <template #header>答题明细</template>
          <el-table v-loading="loading" :data="pagedAnswers" border class="answer-table">
            <el-table-column label="题型" width="90" align="center">
              <template #default="{ row }">
                {{ getQuestionTypeText(row.questionType) }}
              </template>
            </el-table-column>
            <el-table-column prop="stem" label="题干" min-width="260" />
            <el-table-column label="学生答案" min-width="160">
              <template #default="{ row }">
                <div class="answer-preview">{{ renderAnswer(row.questionType, row.studentAnswer) }}</div>
                <el-tag v-if="row.imageUrls.length > 0" size="small" type="info">含图片 {{ row.imageUrls.length }}</el-tag>
              </template>
            </el-table-column>
            <el-table-column label="参考/正确答案" min-width="160">
              <template #default="{ row }">
                {{ renderAnswer(row.questionType, row.correctAnswer) }}
              </template>
            </el-table-column>
            <el-table-column label="判定" width="132" align="center">
              <template #default="{ row }">
                <el-button
                  v-if="row.questionType === 'SUBJECTIVE'"
                  size="small"
                  type="primary"
                  plain
                  @click="openGradeDialog(row)"
                >
                  批改
                </el-button>
                <template v-else>
                  <el-tag :type="getAnswerStatusTag(row)">
                    {{ getAnswerStatusText(row) }}
                  </el-tag>
                </template>
              </template>
            </el-table-column>
            <el-table-column label="得分" width="120" align="center">
              <template #default="{ row }">
                {{ row.score }} / {{ row.questionScore }}
              </template>
            </el-table-column>
            <el-table-column prop="analysis" label="解析" min-width="160" />
          </el-table>

          <div v-if="detail.answers.length > 0" class="pagination-wrap">
            <el-pagination
              background
              layout="total, sizes, prev, pager, next"
              :current-page="page"
              :page-size="size"
              :page-sizes="[5, 10, 20]"
              :total="detail.answers.length"
              @current-change="handlePageChange"
              @size-change="handleSizeChange"
            />
          </div>
        </el-card>
      </el-col>
    </el-row>

    <el-dialog v-model="gradeDialogVisible" title="主观题批改" width="720px" @closed="resetGradeDialog">
      <div v-if="currentAnswer" class="grade-dialog">
        <div class="grade-block">
          <div class="grade-label">题干</div>
          <div class="grade-content">{{ currentAnswer.stem }}</div>
        </div>
        <div class="grade-block">
          <div class="grade-label">学生答案</div>
          <div class="grade-content whitespace">{{ currentAnswer.studentAnswer || '未作答' }}</div>
        </div>
        <div v-if="currentAnswer.imageUrls.length > 0" class="grade-block">
          <div class="grade-label">答题图片</div>
          <div class="answer-images">
            <el-image
              v-for="(imageUrl, index) in currentAnswer.imageUrls"
              :key="`${imageUrl}-${index}`"
              class="answer-image"
              :src="imageUrl"
              fit="cover"
              :preview-src-list="currentAnswer.imageUrls"
              :initial-index="index"
              preview-teleported
            />
          </div>
        </div>
        <div class="grade-block">
          <div class="grade-label">参考答案</div>
          <div class="grade-content whitespace">{{ currentAnswer.correctAnswer || '-' }}</div>
        </div>
        <el-form :model="gradeForm" label-position="top">
          <el-form-item :label="`得分（满分 ${currentAnswer.questionScore}）`" required>
            <el-input-number v-model="gradeForm.score" :min="0" :max="Number(currentAnswer.questionScore || 0)" :step="1" />
          </el-form-item>
        </el-form>
      </div>
      <template #footer>
        <el-button @click="gradeDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="savingGrade" @click="submitGrade">保存批改</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type {
  TeacherExamAnswerDetailItem,
  TeacherExamAnswerGradePayload,
  TeacherExamRecordDetailItem,
} from '../types/exam-result'
import { formatDateTime } from '../utils/format'

interface RawTeacherExamAnswerDetailItem {
  questionId: string | number
  questionType?: string | null
  stem?: string | null
  optionA?: string | null
  optionB?: string | null
  optionC?: string | null
  optionD?: string | null
  studentAnswer?: string | null
  correctAnswer?: string | null
  isCorrect?: number | null
  score?: string | number | null
  questionScore?: string | number | null
  analysis?: string | null
  imageUrls?: string[] | null
  comment?: string | null
  gradedBy?: string | number | null
  gradedTime?: string | null
}

interface RawTeacherExamRecordDetailItem {
  recordId: string | number
  paperId?: string | number
  studentName?: string | null
  paperTitle?: string | null
  totalScore?: string | number | null
  paperTotalScore?: string | number | null
  submitTime?: string | null
  status?: string | null
  answers?: RawTeacherExamAnswerDetailItem[]
}

const route = useRoute()
const router = useRouter()
const loading = ref(false)
const savingGrade = ref(false)
const gradeDialogVisible = ref(false)
const currentAnswer = ref<TeacherExamAnswerDetailItem | null>(null)
const page = ref(1)
const size = ref(10)

const recordId = computed(() => String(route.params.recordId ?? ''))
const paperId = computed(() => {
  const id = route.query.paperId
  return typeof id === 'string' ? id : ''
})
const paperTitle = computed(() => {
  const title = route.query.title
  return typeof title === 'string' ? title : '考试结果'
})

const detail = reactive<TeacherExamRecordDetailItem>({
  recordId: '',
  paperId: '',
  studentName: '',
  paperTitle: '',
  totalScore: '0',
  paperTotalScore: '0',
  submitTime: '',
  status: 'SUBMITTED',
  answers: [],
})

const gradeForm = reactive<TeacherExamAnswerGradePayload>({
  questionId: '',
  score: 0,
})

const pagedAnswers = computed(() => {
  const start = (page.value - 1) * size.value
  return detail.answers.slice(start, start + size.value)
})

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) return ''
  return value.replace('T', ' ')
}

function normalizeAnswer(item: RawTeacherExamAnswerDetailItem): TeacherExamAnswerDetailItem {
  const rawQuestionType =
    item.questionType === 'JUDGE' || item.questionType === 'BLANK' || item.questionType === 'SUBJECTIVE'
      ? item.questionType
      : 'SINGLE'
  return {
    questionId: String(item.questionId),
    questionType: rawQuestionType,
    stem: item.stem ?? '',
    optionA: item.optionA ?? '',
    optionB: item.optionB ?? '',
    optionC: item.optionC ?? '',
    optionD: item.optionD ?? '',
    studentAnswer: item.studentAnswer ?? '',
    correctAnswer: item.correctAnswer ?? '',
    isCorrect: Number(item.isCorrect ?? 0),
    score: item.score == null ? '0' : String(item.score),
    questionScore: item.questionScore == null ? '0' : String(item.questionScore),
    analysis: item.analysis ?? '',
    imageUrls: Array.isArray(item.imageUrls) ? item.imageUrls.filter((url) => typeof url === 'string') : [],
    comment: item.comment ?? '',
    gradedBy: item.gradedBy == null ? '' : String(item.gradedBy),
    gradedTime: normalizeDateTimeForForm(item.gradedTime),
  }
}

function fillDetail(item?: RawTeacherExamRecordDetailItem | null): void {
  if (!item) return
  detail.recordId = String(item.recordId)
  detail.paperId = item.paperId == null ? '' : String(item.paperId)
  detail.studentName = item.studentName ?? ''
  detail.paperTitle = item.paperTitle ?? ''
  detail.totalScore = item.totalScore == null ? '0' : String(item.totalScore)
  detail.paperTotalScore = item.paperTotalScore == null ? '0' : String(item.paperTotalScore)
  detail.submitTime = normalizeDateTimeForForm(item.submitTime)
  detail.status = item.status === 'GRADED' ? 'GRADED' : 'SUBMITTED'
  detail.answers = Array.isArray(item.answers) ? item.answers.map(normalizeAnswer) : []
}

function getQuestionTypeText(questionType: TeacherExamAnswerDetailItem['questionType']): string {
  if (questionType === 'JUDGE') return '判断题'
  if (questionType === 'BLANK') return '填空题'
  if (questionType === 'SUBJECTIVE') return '主观题'
  return '单选题'
}

function renderAnswer(questionType: TeacherExamAnswerDetailItem['questionType'], answer: string): string {
  if (!answer) return '-'
  if (questionType === 'JUDGE') {
    if (answer === 'A') return '正确'
    if (answer === 'B') return '错误'
  }
  return answer
}

function getAnswerStatusText(row: TeacherExamAnswerDetailItem): string {
  if (row.questionType === 'SUBJECTIVE') {
    return row.gradedTime ? '已批改' : '待批改'
  }
  return row.isCorrect === 1 ? '正确' : '错误'
}

function getAnswerStatusTag(row: TeacherExamAnswerDetailItem): 'success' | 'warning' | 'danger' {
  if (row.questionType === 'SUBJECTIVE') {
    return row.gradedTime ? 'success' : 'warning'
  }
  return row.isCorrect === 1 ? 'success' : 'danger'
}

async function loadDetail(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherExamRecordDetailItem>>(
      `/api/teacher/exam-results/${recordId.value}`,
    )
    fillDetail(response.data)
    if ((page.value - 1) * size.value >= detail.answers.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(detail.answers.length / size.value))
    }
  } finally {
    loading.value = false
  }
}

function openGradeDialog(row: TeacherExamAnswerDetailItem): void {
  currentAnswer.value = row
  gradeForm.questionId = row.questionId
  gradeForm.score = Number(row.score || 0)
  gradeDialogVisible.value = true
}

function resetGradeDialog(): void {
  currentAnswer.value = null
  gradeForm.questionId = ''
  gradeForm.score = 0
}

async function submitGrade(): Promise<void> {
  if (!currentAnswer.value) return
  const maxScore = Number(currentAnswer.value.questionScore || 0)
  if (gradeForm.score < 0 || gradeForm.score > maxScore) {
    ElMessage.warning('得分不能小于 0 或超过题目满分')
    return
  }
  savingGrade.value = true
  try {
    const response = await request.put<TeacherExamAnswerGradePayload, ApiResponse<RawTeacherExamRecordDetailItem>>(
      `/api/teacher/exam-results/${recordId.value}/answers/grade`,
      {
        questionId: gradeForm.questionId,
        score: gradeForm.score,
      },
    )
    fillDetail(response.data)
    gradeDialogVisible.value = false
    ElMessage.success('批改结果已保存')
  } finally {
    savingGrade.value = false
  }
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

function goBack(): void {
  if (paperId.value) {
    void router.push({
      name: 'exam-results',
      query: { paperId: paperId.value },
    })
    return
  }
  void router.push('/exam-results')
}

onMounted(() => {
  void loadDetail()
})
</script>

<style scoped>
.page-card {
  display: flex;
  flex-direction: column;
  gap: 16px;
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

.page-header h2 {
  margin: 0;
  font-size: 24px;
  color: #1f2937;
  text-align: center;
}

.detail-card {
  height: 100%;
}

.answer-layout {
  row-gap: 16px;
}

.detail-item {
  margin-bottom: 12px;
  color: #374151;
  line-height: 1.7;
  word-break: break-word;
}

.detail-item span {
  color: #6b7280;
}

.answer-preview {
  display: -webkit-box;
  overflow: hidden;
  text-overflow: ellipsis;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
}

.answer-table :deep(.el-button) {
  white-space: nowrap;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}

.grade-dialog {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.grade-label {
  margin-bottom: 6px;
  font-size: 13px;
  color: #6b7280;
}

.grade-content {
  padding: 12px;
  border: 1px solid #ebeef5;
  border-radius: 6px;
  color: #1f2937;
  line-height: 1.7;
  background: #fafafa;
}

.whitespace {
  white-space: pre-wrap;
}

.answer-images {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
}

.answer-image {
  width: 112px;
  height: 112px;
  border-radius: 6px;
  border: 1px solid #ebeef5;
}
</style>
