<template>
  <div class="page-card">
    <div class="page-header">
      <div></div>
      <div class="page-actions">
        <el-button :icon="Refresh" @click="loadAssignments">刷新</el-button>
        <el-button type="primary" :icon="Plus" @click="openCreateDialog">发布作业</el-button>
      </div>
    </div>

    <el-card shadow="never">
      <div class="toolbar">
        <el-select v-model="filters.classId" clearable placeholder="按班级筛选" class="toolbar-select">
          <el-option v-for="item in classOptions" :key="item.id" :label="item.className" :value="item.id" />
        </el-select>
        <el-select v-model="filters.chapterId" clearable placeholder="按章节筛选" class="toolbar-select">
          <el-option v-for="item in chapterOptions" :key="item.id" :label="item.title" :value="item.id" />
        </el-select>
        <el-input
          v-model="filters.keyword"
          placeholder="按作业标题搜索"
          clearable
          class="search-input"
          @keyup.enter="handleSearch"
          @clear="handleSearch"
        />
        <el-button type="primary" @click="handleSearch">查询</el-button>
      </div>

      <el-table v-loading="loading" :data="pagedAssignmentList" border>
        <el-table-column prop="title" label="作业标题" min-width="180" />
        <el-table-column prop="className" label="班级" min-width="130" />
        <el-table-column prop="chapterTitle" label="章节" min-width="140" />
        <el-table-column label="开放时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.startTime) }}
          </template>
        </el-table-column>
        <el-table-column label="截止时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.endTime) }}
          </template>
        </el-table-column>
        <el-table-column label="状态" width="100" align="center">
          <template #default="{ row }">
            <el-tag :type="row.status === 'PUBLISHED' ? 'success' : 'info'">
              {{ row.status === 'PUBLISHED' ? '已发布' : '草稿' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="submissionCount" label="提交数" width="90" align="center" />
        <el-table-column label="操作" width="240" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="goSubmissions(row)">提交列表</el-button>
            <el-button link type="primary" @click="openEditDialog(row)">编辑</el-button>
            <el-popconfirm title="确认删除该作业吗？" @confirm="handleDelete(row)">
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
          :total="assignmentList.length"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>

    <el-dialog
      v-model="dialogVisible"
      :title="editingAssignmentId ? '编辑作业' : '发布作业'"
      width="760px"
      @closed="resetForm"
    >
      <el-form :model="form" label-position="top">
        <div class="form-grid">
          <el-form-item label="所属班级" required>
            <el-select v-model="form.classId" placeholder="请选择班级">
              <el-option v-for="item in classOptions" :key="item.id" :label="item.className" :value="item.id" />
            </el-select>
          </el-form-item>
          <el-form-item label="所属章节" required>
            <el-select v-model="form.chapterId" placeholder="请选择章节">
              <el-option v-for="item in chapterOptions" :key="item.id" :label="item.title" :value="item.id" />
            </el-select>
          </el-form-item>
        </div>

        <el-form-item label="作业标题" required>
          <el-input v-model="form.title" maxlength="100" placeholder="例如：命题公式训练作业" />
        </el-form-item>

        <el-form-item label="作业内容" required>
          <el-input
            v-model="form.content"
            type="textarea"
            :rows="6"
            maxlength="10000"
            show-word-limit
            placeholder="请输入作业说明和作答要求"
          />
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

        <el-form-item label="状态" required>
          <el-radio-group v-model="form.status">
            <el-radio value="PUBLISHED">直接发布</el-radio>
            <el-radio value="DRAFT">保存草稿</el-radio>
          </el-radio-group>
        </el-form-item>
      </el-form>

      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSubmit">
          {{ editingAssignmentId ? '保存修改' : '确定发布' }}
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
import type { TeacherChapterItem } from '../types/chapter'
import type {
  TeacherAssignmentItem,
  TeacherAssignmentPayload,
  TeacherChapterOptionItem,
  TeacherClassOptionItem,
} from '../types/assignment'
import { formatDateTime } from '../utils/format'

interface RawTeacherAssignmentItem {
  id: string | number
  classId?: string | number
  className?: string | null
  chapterId?: string | number
  chapterTitle?: string | null
  teacherId?: string | number
  title?: string
  content?: string
  startTime?: string | null
  endTime?: string | null
  status?: string | null
  createTime?: string | null
  submissionCount?: string | number | null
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
const editingAssignmentId = ref('')
const assignmentList = ref<TeacherAssignmentItem[]>([])
const classOptions = ref<TeacherClassOptionItem[]>([])
const chapterOptions = ref<TeacherChapterOptionItem[]>([])
const page = ref(1)
const size = ref(10)

const filters = reactive({
  classId: '',
  chapterId: '',
  keyword: '',
})

const form = reactive<TeacherAssignmentPayload>({
  classId: '',
  chapterId: '',
  title: '',
  content: '',
  startTime: '',
  endTime: '',
  status: 'PUBLISHED',
})

const pagedAssignmentList = computed(() => {
  const start = (page.value - 1) * size.value
  return assignmentList.value.slice(start, start + size.value)
})

function normalizeAssignment(item: RawTeacherAssignmentItem): TeacherAssignmentItem {
  return {
    id: String(item.id),
    classId: item.classId == null ? '' : String(item.classId),
    className: item.className ?? '-',
    chapterId: item.chapterId == null ? '' : String(item.chapterId),
    chapterTitle: item.chapterTitle ?? '-',
    teacherId: item.teacherId == null ? '' : String(item.teacherId),
    title: item.title ?? '',
    content: item.content ?? '',
    startTime: normalizeDateTimeForForm(item.startTime),
    endTime: normalizeDateTimeForForm(item.endTime),
    status: item.status ?? 'DRAFT',
    createTime: item.createTime ?? '',
    submissionCount: Number(item.submissionCount ?? 0),
  }
}

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) {
    return ''
  }
  return value.replace('T', ' ')
}

function resetForm(): void {
  editingAssignmentId.value = ''
  form.classId = ''
  form.chapterId = ''
  form.title = ''
  form.content = ''
  form.startTime = ''
  form.endTime = ''
  form.status = 'PUBLISHED'
}

function openCreateDialog(): void {
  resetForm()
  dialogVisible.value = true
}

function openEditDialog(row: TeacherAssignmentItem): void {
  editingAssignmentId.value = row.id
  form.classId = row.classId
  form.chapterId = row.chapterId
  form.title = row.title
  form.content = row.content
  form.startTime = row.startTime
  form.endTime = row.endTime
  form.status = row.status
  dialogVisible.value = true
}

function handleSearch(): void {
  page.value = 1
  void loadAssignments()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

function goSubmissions(row: TeacherAssignmentItem): void {
  void router.push({
    name: 'assignment-submissions',
    params: { id: row.id },
    query: { title: row.title },
  })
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

async function loadChapterOptions(): Promise<void> {
  const response = await request.get<never, ApiResponse<TeacherChapterItem[]>>('/api/teacher/chapters')
  chapterOptions.value = Array.isArray(response.data)
    ? response.data.map((item) => ({
        id: String(item.id),
        title: item.title,
      }))
    : []
}

async function loadAssignments(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherAssignmentItem[]>>('/api/teacher/assignments', {
      params: {
        classId: filters.classId || undefined,
        chapterId: filters.chapterId || undefined,
        keyword: filters.keyword.trim() || undefined,
      },
    })
    assignmentList.value = Array.isArray(response.data) ? response.data.map(normalizeAssignment) : []
    if ((page.value - 1) * size.value >= assignmentList.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(assignmentList.value.length / size.value))
    }
  } catch (_error) {
    assignmentList.value = []
    page.value = 1
  } finally {
    loading.value = false
  }
}

function validateForm(): boolean {
  if (!form.classId) {
    ElMessage.warning('请选择班级')
    return false
  }
  if (!form.chapterId) {
    ElMessage.warning('请选择章节')
    return false
  }
  if (!form.title.trim()) {
    ElMessage.warning('请输入作业标题')
    return false
  }
  if (!form.content.trim()) {
    ElMessage.warning('请输入作业内容')
    return false
  }
  if (!form.startTime || !form.endTime) {
    ElMessage.warning('请选择开始和截止时间')
    return false
  }
  if (new Date(form.endTime).getTime() <= new Date(form.startTime).getTime()) {
    ElMessage.warning('截止时间必须晚于开始时间')
    return false
  }
  return true
}

async function handleSubmit(): Promise<void> {
  if (!validateForm()) {
    return
  }

  const payload: TeacherAssignmentPayload = {
    classId: form.classId,
    chapterId: form.chapterId,
    title: form.title.trim(),
    content: form.content.trim(),
    startTime: form.startTime,
    endTime: form.endTime,
    status: form.status,
  }

  saving.value = true
  try {
    if (editingAssignmentId.value) {
      const response = await request.put<never, ApiResponse<null>>(
        `/api/teacher/assignments/${editingAssignmentId.value}`,
        payload,
      )
      if (response.code !== 200) {
        ElMessage.error(response.message || '更新作业失败')
        return
      }
      ElMessage.success('作业更新成功')
    } else {
      const response = await request.post<never, ApiResponse<TeacherAssignmentItem>>(
        '/api/teacher/assignments',
        payload,
      )
      if (response.code !== 200) {
        ElMessage.error(response.message || '发布作业失败')
        return
      }
      ElMessage.success('作业发布成功')
    }

    dialogVisible.value = false
    await loadAssignments()
  } catch (_error) {
    // handled by interceptor
  } finally {
    saving.value = false
  }
}

async function handleDelete(row: TeacherAssignmentItem): Promise<void> {
  deletingId.value = row.id
  try {
    const response = await request.delete<never, ApiResponse<null>>(`/api/teacher/assignments/${row.id}`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '删除作业失败')
      return
    }
    ElMessage.success('作业删除成功')
    await loadAssignments()
  } catch (_error) {
    // handled by interceptor
  } finally {
    deletingId.value = ''
  }
}

onMounted(async () => {
  await Promise.all([loadClassOptions(), loadChapterOptions()])
  await loadAssignments()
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

.search-input {
  width: 280px;
}

.toolbar-select {
  width: 180px;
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
