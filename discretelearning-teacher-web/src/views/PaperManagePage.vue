<template>
  <div class="page-card">
    <div class="page-header">
      <div></div>
      <div class="page-actions">
        <el-button :icon="Refresh" @click="loadPapers">刷新</el-button>
        <el-button type="primary" :icon="Plus" @click="openCreateDialog">创建试卷</el-button>
      </div>
    </div>

    <el-card shadow="never">
      <div class="toolbar">
        <el-select v-model="filters.classId" clearable placeholder="按班级筛选" class="toolbar-select">
          <el-option v-for="item in classOptions" :key="item.id" :label="item.className" :value="item.id" />
        </el-select>
        <el-select v-model="filters.status" clearable placeholder="按状态筛选" class="toolbar-select">
          <el-option label="草稿" value="DRAFT" />
          <el-option label="已发布" value="PUBLISHED" />
          <el-option label="已作废" value="CANCELLED" />
        </el-select>
        <el-input
          v-model="filters.keyword"
          placeholder="按试卷标题搜索"
          clearable
          class="search-input"
          @keyup.enter="handleSearch"
          @clear="handleSearch"
        />
        <el-button type="primary" @click="handleSearch">查询</el-button>
      </div>

      <el-table v-loading="loading" :data="pagedPaperList" border>
        <el-table-column prop="title" label="试卷标题" min-width="180" />
        <el-table-column prop="className" label="班级" min-width="130" />
        <el-table-column label="时长" width="100" align="center">
          <template #default="{ row }">
            {{ row.durationMinutes }} 分钟
          </template>
        </el-table-column>
        <el-table-column label="状态" width="100" align="center">
          <template #default="{ row }">
            <el-tag :type="statusTagType(row.status)">
              {{ statusText(row.status) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="questionCount" label="题数" width="80" align="center" />
        <el-table-column prop="totalScore" label="总分" width="90" align="center" />
        <el-table-column label="开始时间" min-width="170">
          <template #default="{ row }">
            {{ formatDateTime(row.startTime) }}
          </template>
        </el-table-column>
        <el-table-column label="截止时间" min-width="170">
          <template #default="{ row }">
            {{ formatDateTime(row.endTime) }}
          </template>
        </el-table-column>
        <el-table-column label="操作" min-width="360" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="goCompose(row)">手动组卷</el-button>
            <el-button v-if="row.status === 'DRAFT'" link type="primary" @click="openEditDialog(row)">编辑</el-button>
            <el-button v-if="row.status === 'DRAFT'" link type="success" @click="handlePublish(row)">发布</el-button>
            <el-button v-if="canWithdraw(row)" link type="warning" @click="handleWithdraw(row)">撤回</el-button>
            <el-button v-if="canCancel(row)" link type="danger" @click="handleCancel(row)">作废</el-button>
            <el-popconfirm v-if="canDelete(row)" :title="deleteConfirmText(row)" @confirm="handleDelete(row)">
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
          :total="paperList.length"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>

    <el-dialog
      v-model="dialogVisible"
      :title="editingPaperId ? '编辑试卷' : '创建试卷'"
      width="720px"
      @closed="resetForm"
    >
      <el-form :model="form" label-position="top">
        <div class="form-grid">
          <el-form-item :label="editingPaperId ? '所属班级' : '发布班级'" required>
            <el-select
              v-if="editingPaperId"
              v-model="form.classId"
              placeholder="请选择班级"
            >
              <el-option v-for="item in classOptions" :key="item.id" :label="item.className" :value="item.id" />
            </el-select>
            <el-select
              v-else
              v-model="form.classIds"
              multiple
              collapse-tags
              collapse-tags-tooltip
              placeholder="请选择一个或多个班级"
            >
              <el-option v-for="item in classOptions" :key="item.id" :label="item.className" :value="item.id" />
            </el-select>
          </el-form-item>
          <el-form-item label="考试时长（分钟）" required>
            <el-input-number v-model="form.durationMinutes" :min="10" :max="180" :step="10" controls-position="right" />
          </el-form-item>
        </div>

        <el-form-item label="试卷标题" required>
          <el-input v-model="form.title" maxlength="100" placeholder="例如：第一章离散数学在线测试" />
        </el-form-item>

        <div class="form-grid">
          <el-form-item label="开始时间" required>
            <el-date-picker
              v-model="form.startTime"
              type="datetime"
              value-format="YYYY-MM-DD HH:mm:ss"
              placeholder="请选择开始时间"
            />
          </el-form-item>
          <el-form-item label="截止时间" required>
            <el-date-picker
              v-model="form.endTime"
              type="datetime"
              value-format="YYYY-MM-DD HH:mm:ss"
              placeholder="请选择截止时间"
            />
          </el-form-item>
        </div>
      </el-form>

      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSubmit">
          {{ editingPaperId ? '保存修改' : '确定创建' }}
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { Plus, Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { TeacherClassOptionItem } from '../types/assignment'
import type { TeacherPaperCreatePayload, TeacherPaperItem, TeacherPaperUpdatePayload } from '../types/paper'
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

interface RawTeacherClassOptionItem {
  id: string | number
  className?: string | null
}

const router = useRouter()
const loading = ref(false)
const saving = ref(false)
const deletingId = ref('')
const dialogVisible = ref(false)
const editingPaperId = ref('')
const paperList = ref<TeacherPaperItem[]>([])
const classOptions = ref<TeacherClassOptionItem[]>([])
const page = ref(1)
const size = ref(10)

const filters = reactive({
  classId: '',
  status: '',
  keyword: '',
})

const form = reactive({
  classId: '',
  classIds: [] as string[],
  title: '',
  durationMinutes: 60,
  startTime: '',
  endTime: '',
})

const pagedPaperList = computed(() => {
  const start = (page.value - 1) * size.value
  return paperList.value.slice(start, start + size.value)
})

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) {
    return ''
  }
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

function statusText(status: TeacherPaperItem['status']): string {
  if (status === 'PUBLISHED') return '已发布'
  if (status === 'CANCELLED') return '已作废'
  return '草稿'
}

function statusTagType(status: TeacherPaperItem['status']): 'info' | 'success' | 'danger' {
  if (status === 'PUBLISHED') return 'success'
  if (status === 'CANCELLED') return 'danger'
  return 'info'
}

function canDelete(row: TeacherPaperItem): boolean {
  if (row.status === 'DRAFT') {
    return true
  }
  return row.status === 'PUBLISHED' && !row.hasExamRecord
}

function canCancel(row: TeacherPaperItem): boolean {
  return row.status === 'PUBLISHED' && row.hasExamRecord
}

function canWithdraw(row: TeacherPaperItem): boolean {
  return row.status === 'PUBLISHED' && !row.hasExamRecord
}

function deleteConfirmText(row: TeacherPaperItem): string {
  if (row.status === 'PUBLISHED') {
    return '该试卷尚无学生作答记录，确认直接删除吗？'
  }
  return '确认删除该试卷吗？'
}

function resetForm(): void {
  editingPaperId.value = ''
  form.classId = ''
  form.classIds = []
  form.title = ''
  form.durationMinutes = 60
  form.startTime = ''
  form.endTime = ''
}

function openCreateDialog(): void {
  resetForm()
  dialogVisible.value = true
}

function openEditDialog(row: TeacherPaperItem): void {
  editingPaperId.value = row.id
  form.classId = row.classId
  form.classIds = [row.classId]
  form.title = row.title
  form.durationMinutes = row.durationMinutes
  form.startTime = row.startTime
  form.endTime = row.endTime
  dialogVisible.value = true
}

function goCompose(row: TeacherPaperItem): void {
  void router.push({
    name: 'paper-compose',
    params: { id: row.id },
    query: { title: row.title },
  })
}

function handleSearch(): void {
  page.value = 1
  void loadPapers()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

async function loadClassOptions(): Promise<void> {
  const response = await request.get<never, ApiResponse<RawTeacherClassOptionItem[]>>('/api/teacher/classes/options')
  classOptions.value = Array.isArray(response.data)
    ? response.data.map((item) => ({
        id: String(item.id),
        className: item.className ?? '未命名班级',
      }))
    : []
}

async function loadPapers(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherPaperItem[]>>('/api/teacher/papers', {
      params: {
        classId: filters.classId || undefined,
        status: filters.status || undefined,
        keyword: filters.keyword.trim() || undefined,
      },
    })
    const list = Array.isArray(response.data) ? response.data.map(normalizePaper) : []
    paperList.value = filters.status ? list : list.filter((item) => item.status !== 'CANCELLED')
    if ((page.value - 1) * size.value >= paperList.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(paperList.value.length / size.value))
    }
  } catch (_error) {
    paperList.value = []
    page.value = 1
  } finally {
    loading.value = false
  }
}

function validateForm(): boolean {
  if (editingPaperId.value) {
    if (!form.classId) {
      ElMessage.warning('请选择班级')
      return false
    }
  } else if (form.classIds.length === 0) {
    ElMessage.warning('请至少选择一个班级')
    return false
  }
  if (!form.title.trim()) {
    ElMessage.warning('请输入试卷标题')
    return false
  }
  if (!form.startTime || !form.endTime) {
    ElMessage.warning('请选择开始和截止时间')
    return false
  }
  if (!form.durationMinutes || form.durationMinutes < 10 || form.durationMinutes > 180) {
    ElMessage.warning('考试时长需在10到180分钟之间')
    return false
  }
  if (new Date(form.endTime).getTime() <= new Date(form.startTime).getTime()) {
    ElMessage.warning('截止时间必须晚于开始时间')
    return false
  }
  return true
}

async function handleSubmit(): Promise<void> {
  if (!validateForm()) return

  saving.value = true
  try {
    if (editingPaperId.value) {
      const payload: TeacherPaperUpdatePayload = {
        classId: form.classId,
        title: form.title.trim(),
        durationMinutes: form.durationMinutes,
        startTime: form.startTime,
        endTime: form.endTime,
      }
      const response = await request.put<never, ApiResponse<null>>(`/api/teacher/papers/${editingPaperId.value}`, payload)
      if (response.code !== 200) {
        ElMessage.error(response.message || '更新试卷失败')
        return
      }
      ElMessage.success('试卷更新成功')
    } else {
      const payload: TeacherPaperCreatePayload = {
        classIds: form.classIds,
        title: form.title.trim(),
        durationMinutes: form.durationMinutes,
        startTime: form.startTime,
        endTime: form.endTime,
      }
      const response = await request.post<never, ApiResponse<TeacherPaperItem[]>>('/api/teacher/papers', payload)
      if (response.code !== 200) {
        ElMessage.error(response.message || '创建试卷失败')
        return
      }
      const createdCount = Array.isArray(response.data) ? response.data.length : form.classIds.length
      ElMessage.success(`已为 ${createdCount} 个班级创建试卷草稿，请在列表中分别手动组卷`)
    }
    dialogVisible.value = false
    await loadPapers()
  } catch (_error) {
    // handled by interceptor
  } finally {
    saving.value = false
  }
}

async function handleDelete(row: TeacherPaperItem): Promise<void> {
  deletingId.value = row.id
  try {
    const response = await request.delete<never, ApiResponse<null>>(`/api/teacher/papers/${row.id}`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '删除试卷失败')
      return
    }
    ElMessage.success('试卷删除成功')
    await loadPapers()
  } catch (_error) {
    // handled by interceptor
  } finally {
    deletingId.value = ''
  }
}

async function handlePublish(row: TeacherPaperItem): Promise<void> {
  try {
    const response = await request.put<never, ApiResponse<null>>(`/api/teacher/papers/${row.id}/publish`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '发布试卷失败')
      return
    }
    ElMessage.success('试卷发布成功')
    await loadPapers()
  } catch (_error) {
    // handled by interceptor
  }
}

async function handleCancel(row: TeacherPaperItem): Promise<void> {
  try {
    const response = await request.put<never, ApiResponse<null>>(`/api/teacher/papers/${row.id}/cancel`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '作废试卷失败')
      return
    }
    ElMessage.success('试卷已作废')
    await loadPapers()
  } catch (_error) {
    // handled by interceptor
  }
}

async function handleWithdraw(row: TeacherPaperItem): Promise<void> {
  try {
    const response = await request.put<never, ApiResponse<null>>(`/api/teacher/papers/${row.id}/withdraw`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '撤回试卷失败')
      return
    }
    ElMessage.success('试卷已撤回为草稿')
    await loadPapers()
  } catch (_error) {
    // handled by interceptor
  }
}

onMounted(async () => {
  await loadClassOptions()
  await loadPapers()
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
</style>
