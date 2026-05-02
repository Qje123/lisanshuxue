<template>
  <div class="page-card">
    <div class="page-header">
      <div class="page-header-main">
        <div class="title-row">
          <el-button class="back-link" link type="primary" @click="goBack">返回考试结果</el-button>
          <div class="title-center">
            <h2>答题详情</h2>
          </div>
        </div>
        
      </div>
    </div>

    <el-row :gutter="16">
      <el-col :span="8">
        <el-card shadow="never" class="detail-card">
          <template #header>成绩概览</template>
          <div class="detail-item"><span>试卷：</span>{{ detail.paperTitle || paperTitle }}</div>
          <div class="detail-item"><span>学生：</span>{{ detail.studentName || '-' }}</div>
          <div class="detail-item"><span>得分：</span>{{ detail.totalScore }} / {{ detail.paperTotalScore }}</div>
          <div class="detail-item"><span>提交时间：</span>{{ formatDateTime(detail.submitTime) }}</div>
          <div class="detail-item"><span>答题数：</span>{{ detail.answers.length }}</div>
        </el-card>
      </el-col>

      <el-col :span="16">
        <el-card shadow="never">
          <template #header>答题明细</template>
          <el-table v-loading="loading" :data="pagedAnswers" border>
            <el-table-column label="题型" width="90" align="center">
              <template #default="{ row }">
                {{ row.questionType === 'JUDGE' ? '判断题' : '单选题' }}
              </template>
            </el-table-column>
            <el-table-column prop="stem" label="题干" min-width="260" />
            <el-table-column label="学生答案" width="120" align="center">
              <template #default="{ row }">
                {{ renderAnswer(row.questionType, row.studentAnswer) }}
              </template>
            </el-table-column>
            <el-table-column label="正确答案" width="120" align="center">
              <template #default="{ row }">
                {{ renderAnswer(row.questionType, row.correctAnswer) }}
              </template>
            </el-table-column>
            <el-table-column label="判定" width="90" align="center">
              <template #default="{ row }">
                <el-tag :type="row.isCorrect === 1 ? 'success' : 'danger'">
                  {{ row.isCorrect === 1 ? '正确' : '错误' }}
                </el-tag>
              </template>
            </el-table-column>
            <el-table-column label="得分" width="90" align="center">
              <template #default="{ row }">
                {{ row.score }} / {{ row.questionScore }}
              </template>
            </el-table-column>
            <el-table-column prop="analysis" label="解析" min-width="220" />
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
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { TeacherExamAnswerDetailItem, TeacherExamRecordDetailItem } from '../types/exam-result'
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
}

interface RawTeacherExamRecordDetailItem {
  recordId: string | number
  paperId?: string | number
  studentName?: string | null
  paperTitle?: string | null
  totalScore?: string | number | null
  paperTotalScore?: string | number | null
  submitTime?: string | null
  answers?: RawTeacherExamAnswerDetailItem[]
}

const route = useRoute()
const router = useRouter()
const loading = ref(false)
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

const pagedAnswers = computed(() => {
  const start = (page.value - 1) * size.value
  return detail.answers.slice(start, start + size.value)
})

const detail = reactive<TeacherExamRecordDetailItem>({
  recordId: '',
  paperId: '',
  studentName: '',
  paperTitle: '',
  totalScore: '0',
  paperTotalScore: '0',
  submitTime: '',
  answers: [],
})

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) return ''
  return value.replace('T', ' ')
}

function normalizeAnswer(item: RawTeacherExamAnswerDetailItem): TeacherExamAnswerDetailItem {
  return {
    questionId: String(item.questionId),
    questionType: item.questionType === 'JUDGE' ? 'JUDGE' : 'SINGLE',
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
  }
}

function fillDetail(item: RawTeacherExamRecordDetailItem): void {
  detail.recordId = String(item.recordId)
  detail.paperId = item.paperId == null ? '' : String(item.paperId)
  detail.studentName = item.studentName ?? ''
  detail.paperTitle = item.paperTitle ?? ''
  detail.totalScore = item.totalScore == null ? '0' : String(item.totalScore)
  detail.paperTotalScore = item.paperTotalScore == null ? '0' : String(item.paperTotalScore)
  detail.submitTime = normalizeDateTimeForForm(item.submitTime)
  detail.answers = Array.isArray(item.answers) ? item.answers.map(normalizeAnswer) : []
}

function renderAnswer(questionType: 'SINGLE' | 'JUDGE', answer: string): string {
  if (questionType !== 'JUDGE') {
    return answer || '-'
  }
  if (answer === 'A') return '正确'
  if (answer === 'B') return '错误'
  return answer || '-'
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

.page-header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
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

.detail-card {
  height: 100%;
}

.detail-item {
  margin-bottom: 12px;
  color: #374151;
  line-height: 1.7;
}

.detail-item span {
  color: #6b7280;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}
</style>
