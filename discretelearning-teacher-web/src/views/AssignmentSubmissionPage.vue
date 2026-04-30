<template>
  <div class="page-card">
    <div class="page-header">
      <div class="page-header-main">
        <div class="title-row">
          <el-button class="back-link" link type="primary" @click="goBack">返回作业管理</el-button>
          <div class="title-center">
            <h2>{{ assignmentTitle }}</h2>
          </div>
        </div>
        
      </div>
      <el-button :icon="Refresh" @click="loadSubmissions">刷新</el-button>
    </div>

    <el-card shadow="never">
      <el-table v-loading="loading" :data="pagedSubmissionList" border>
        <el-table-column prop="studentName" label="学生姓名" min-width="130" />
        <el-table-column prop="username" label="账号" min-width="140" />
        <el-table-column prop="phone" label="手机号" min-width="140" />
        <el-table-column label="提交时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.submitTime) }}
          </template>
        </el-table-column>
        <el-table-column label="状态" width="100" align="center">
          <template #default="{ row }">
            <el-tag :type="row.status === 'GRADED' ? 'success' : 'warning'">
              {{ row.status === 'GRADED' ? '已批改' : '待批改' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="分数" width="100" align="center">
          <template #default="{ row }">
            {{ row.score || '-' }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="140" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="goGrade(row)">查看 / 批改</el-button>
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
          :total="submissionList.length"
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
import type { TeacherAssignmentSubmissionItem } from '../types/assignment'
import { formatDateTime } from '../utils/format'

interface RawTeacherAssignmentSubmissionItem {
  submissionId: string | number
  studentId?: string | number
  studentName?: string | null
  username?: string | null
  realName?: string | null
  phone?: string | null
  submitTime?: string | null
  score?: string | number | null
  status?: string | null
  gradedTime?: string | null
}

const route = useRoute()
const router = useRouter()
const loading = ref(false)
const submissionList = ref<TeacherAssignmentSubmissionItem[]>([])
const page = ref(1)
const size = ref(10)

const assignmentId = computed(() => String(route.params.id ?? ''))
const assignmentTitle = computed(() => {
  const title = route.query.title
  return typeof title === 'string' && title.trim() ? title : '作业提交列表'
})

const pagedSubmissionList = computed(() => {
  const start = (page.value - 1) * size.value
  return submissionList.value.slice(start, start + size.value)
})

function normalizeSubmission(item: RawTeacherAssignmentSubmissionItem): TeacherAssignmentSubmissionItem {
  return {
    submissionId: String(item.submissionId),
    studentId: item.studentId == null ? '' : String(item.studentId),
    studentName: item.studentName ?? '-',
    username: item.username ?? '-',
    realName: item.realName ?? '-',
    phone: item.phone ?? '-',
    submitTime: item.submitTime ?? '',
    score: item.score == null ? '' : String(item.score),
    status: item.status ?? 'SUBMITTED',
    gradedTime: item.gradedTime ?? '',
  }
}

async function loadSubmissions(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherAssignmentSubmissionItem[]>>(
      `/api/teacher/assignments/${assignmentId.value}/submissions`,
    )
    submissionList.value = Array.isArray(response.data) ? response.data.map(normalizeSubmission) : []
    if ((page.value - 1) * size.value >= submissionList.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(submissionList.value.length / size.value))
    }
  } catch (_error) {
    submissionList.value = []
    page.value = 1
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
  void router.push('/assignments')
}

function goGrade(row: TeacherAssignmentSubmissionItem): void {
  void router.push({
    name: 'assignment-grade',
    params: { submissionId: row.submissionId },
    query: {
      assignmentId: assignmentId.value,
      title: assignmentTitle.value,
    },
  })
}

onMounted(() => {
  void loadSubmissions()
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

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}
</style>
