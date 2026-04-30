<template>
  <div class="page-card">
    <div class="page-header">
      <div class="page-header-main">
        <div class="title-row">
          <el-button class="back-link" link type="primary" @click="goBack">返回提交列表</el-button>
          <div class="title-center">
            <h2>作业批改</h2>
          </div>
        </div>
        <p>查看学生答案并填写分数和教师评语。</p>
      </div>
    </div>

    <el-row :gutter="16">
      <el-col :span="12">
        <el-card shadow="never" class="detail-card">
          <template #header>提交信息</template>
          <div class="detail-item"><span>作业标题：</span>{{ detail.assignmentTitle || assignmentTitle }}</div>
          <div class="detail-item"><span>学生账号：</span>{{ detail.username || '-' }}</div>
          <div class="detail-item"><span>学生姓名：</span>{{ detail.realName || '-' }}</div>
          <div class="detail-item"><span>提交时间：</span>{{ formatDateTime(detail.submitTime) }}</div>
          <div class="detail-item"><span>状态：</span>{{ detail.status === 'GRADED' ? '已批改' : '待批改' }}</div>
        </el-card>

        <el-card shadow="never" class="detail-card">
          <template #header>学生答案</template>
          <div class="answer-content">{{ detail.answerContent || '暂无作答内容' }}</div>
          <div v-if="detail.imageUrls.length > 0" class="image-section">
            <div class="image-section-title">作业图片</div>
            <div class="image-list">
              <el-image
                v-for="(imageUrl, index) in detail.imageUrls"
                :key="`${imageUrl}-${index}`"
                :src="imageUrl"
                fit="cover"
                class="answer-image"
                :preview-src-list="detail.imageUrls"
                preview-teleported
              />
            </div>
          </div>
        </el-card>
      </el-col>

      <el-col :span="12">
        <el-card shadow="never">
          <template #header>批改表单</template>
          <el-form :model="gradeForm" label-position="top">
            <el-form-item label="分数" required>
              <el-input-number v-model="gradeForm.score" :min="0" :max="100" :step="1" controls-position="right" />
            </el-form-item>
            <el-form-item label="教师评语" required>
              <el-input
                v-model="gradeForm.comment"
                type="textarea"
                :rows="8"
                maxlength="1000"
                show-word-limit
                placeholder="请输入教师评语"
              />
            </el-form-item>
          </el-form>
          <div class="form-actions">
            <el-button type="primary" :loading="saving" @click="handleGrade">
              {{ detail.status === 'GRADED' ? '更新批改结果' : '提交批改结果' }}
            </el-button>
          </div>
        </el-card>
      </el-col>
    </el-row>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive } from 'vue'
import { ElMessage } from 'element-plus'
import { useRoute, useRouter } from 'vue-router'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { TeacherAssignmentGradePayload, TeacherAssignmentSubmissionDetailItem } from '../types/assignment'
import { formatDateTime } from '../utils/format'
import { ref } from 'vue'

interface RawTeacherAssignmentSubmissionDetailItem {
  submissionId: string | number
  assignmentId?: string | number
  assignmentTitle?: string | null
  studentId?: string | number
  username?: string | null
  realName?: string | null
  answerContent?: string | null
  imageUrls?: string[] | null
  submitTime?: string | null
  score?: string | number | null
  comment?: string | null
  gradedBy?: string | number | null
  gradedTime?: string | null
  status?: string | null
}

const route = useRoute()
const router = useRouter()
const saving = ref(false)
const assignmentTitle = computed(() => {
  const title = route.query.title
  return typeof title === 'string' ? title : '作业'
})
const assignmentId = computed(() => {
  const id = route.query.assignmentId
  return typeof id === 'string' ? id : ''
})
const submissionId = computed(() => String(route.params.submissionId ?? ''))

const detail = reactive<TeacherAssignmentSubmissionDetailItem>({
  submissionId: '',
  assignmentId: '',
  assignmentTitle: '',
  studentId: '',
  username: '',
  realName: '',
  answerContent: '',
  imageUrls: [],
  submitTime: '',
  score: '',
  comment: '',
  gradedBy: '',
  gradedTime: '',
  status: '',
})

const gradeForm = reactive<TeacherAssignmentGradePayload>({
  score: 0,
  comment: '',
})

function fillDetail(data: RawTeacherAssignmentSubmissionDetailItem): void {
  detail.submissionId = String(data.submissionId)
  detail.assignmentId = data.assignmentId == null ? '' : String(data.assignmentId)
  detail.assignmentTitle = data.assignmentTitle ?? ''
  detail.studentId = data.studentId == null ? '' : String(data.studentId)
  detail.username = data.username ?? ''
  detail.realName = data.realName ?? ''
  detail.answerContent = data.answerContent ?? ''
  detail.imageUrls = Array.isArray(data.imageUrls) ? data.imageUrls.filter((item) => typeof item === 'string') : []
  detail.submitTime = data.submitTime ?? ''
  detail.score = data.score == null ? '' : String(data.score)
  detail.comment = data.comment ?? ''
  detail.gradedBy = data.gradedBy == null ? '' : String(data.gradedBy)
  detail.gradedTime = data.gradedTime ?? ''
  detail.status = data.status ?? ''

  gradeForm.score = Number(data.score ?? 0)
  gradeForm.comment = data.comment ?? ''
}

async function loadDetail(): Promise<void> {
  const response = await request.get<never, ApiResponse<RawTeacherAssignmentSubmissionDetailItem>>(
    `/api/teacher/assignment-submissions/${submissionId.value}`,
  )
  fillDetail(response.data)
}

async function handleGrade(): Promise<void> {
  if (gradeForm.score < 0 || gradeForm.score > 100) {
    ElMessage.warning('分数必须在 0 到 100 之间')
    return
  }
  if (!gradeForm.comment.trim()) {
    ElMessage.warning('请输入教师评语')
    return
  }

  saving.value = true
  try {
    const response = await request.put<never, ApiResponse<null>>(
      `/api/teacher/assignment-submissions/${submissionId.value}/grade`,
      {
        score: gradeForm.score,
        comment: gradeForm.comment.trim(),
      },
    )
    if (response.code !== 200) {
      ElMessage.error(response.message || '批改失败')
      return
    }

    ElMessage.success('批改成功')
    await loadDetail()
  } catch (_error) {
    // handled by interceptor
  } finally {
    saving.value = false
  }
}

function goBack(): void {
  if (assignmentId.value) {
    void router.push({
      name: 'assignment-submissions',
      params: { id: assignmentId.value },
      query: { title: assignmentTitle.value },
    })
    return
  }
  void router.push('/assignments')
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
  margin-bottom: 16px;
}

.detail-item {
  margin-bottom: 10px;
  color: #374151;
}

.detail-item span {
  color: #6b7280;
}

.answer-content {
  white-space: pre-wrap;
  line-height: 1.8;
  color: #374151;
}

.image-section {
  margin-top: 20px;
}

.image-section-title {
  margin-bottom: 10px;
  color: #6b7280;
  font-size: 14px;
}

.image-list {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
}

.answer-image {
  width: 120px;
  height: 120px;
  border-radius: 12px;
  border: 1px solid #e5e7eb;
  background: #f8fafc;
}

.form-actions {
  display: flex;
  justify-content: flex-end;
}
</style>
