<template>
  <div class="page-card">
    <div class="page-header">
      <div></div>
      <div class="page-actions">
        <el-button :icon="Refresh" @click="loadClasses">刷新</el-button>
        <el-button type="primary" :icon="Plus" @click="openCreateDialog">创建班级</el-button>
      </div>
    </div>

    <el-card shadow="never">
      <div class="toolbar">
        <el-input
          v-model="keyword"
          placeholder="按班级名称搜索"
          clearable
          class="search-input"
          @keyup.enter="handleSearch"
          @clear="handleSearch"
        />
        <el-button type="primary" @click="handleSearch">查询</el-button>
      </div>

      <el-table v-loading="loading" :data="classList" border>
        <el-table-column prop="className" label="班级名称" min-width="220">
          <template #default="{ row }">
            <span class="class-name-cell" title="双击编辑班级名称" @dblclick="handleClassNameDblClick(row)">
              {{ row.className || '-' }}
            </span>
          </template>
        </el-table-column>
        <el-table-column prop="teacherName" label="负责教师" min-width="140" />
        <el-table-column prop="studentCount" label="成员数" width="100" align="center" />
        <el-table-column label="创建时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.createTime) }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="220" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="goMembers(row)">查看成员</el-button>
            <el-popconfirm
              title="确定要删除该班级吗？仅未被使用的空班级允许删除，删除后不可恢复。"
              confirm-button-text="删除"
              cancel-button-text="取消"
              @confirm="handleDeleteClass(row)"
            >
              <template #reference>
                <el-button link type="danger">删除</el-button>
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
          :total="total"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>

    <el-dialog v-model="createDialogVisible" :title="dialogTitle" width="420px" @closed="resetCreateForm">
      <el-form :model="createForm" label-position="top">
        <el-form-item label="班级名称" required>
          <el-input v-model="createForm.className" maxlength="100" placeholder="例如：离散数学一班" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="createDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSaveClass">{{ dialogConfirmText }}</el-button>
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
import type { TeacherClassCreateRequest, TeacherClassItem } from '../types/class'
import { formatDateTime } from '../utils/format'

interface RawTeacherClassItem {
  id: string | number
  className?: string
  teacherId?: string | number
  teacherName?: string | null
  studentCount?: number | string | null
  createTime?: string | null
}

interface RawTeacherClassPageResult {
  total?: number | string
  page?: number | string
  size?: number | string
  records?: RawTeacherClassItem[]
}

const router = useRouter()
const loading = ref(false)
const saving = ref(false)
const createDialogVisible = ref(false)
const editingClassId = ref('')
const keyword = ref('')
const page = ref(1)
const size = ref(10)
const total = ref(0)
const classList = ref<TeacherClassItem[]>([])

const createForm = reactive<TeacherClassCreateRequest>({
  className: '',
})

const dialogTitle = computed(() => (editingClassId.value ? '编辑班级' : '创建班级'))
const dialogConfirmText = computed(() => (editingClassId.value ? '保存修改' : '确定创建'))

function normalizeClassItem(item: RawTeacherClassItem): TeacherClassItem {
  return {
    id: String(item.id),
    className: item.className ?? '',
    teacherId: item.teacherId == null ? '' : String(item.teacherId),
    teacherName: item.teacherName ?? '-',
    studentCount: Number(item.studentCount ?? 0),
    createTime: item.createTime ?? '',
  }
}

async function loadClasses(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherClassPageResult>>('/api/teacher/classes', {
      params: {
        keyword: keyword.value.trim() || undefined,
        page: page.value,
        size: size.value,
      },
    })

    const data = response.data
    const records = Array.isArray(data?.records) ? data.records.map(normalizeClassItem) : []
    classList.value = records
    total.value = Number(data?.total ?? 0)
    page.value = Number(data?.page ?? page.value)
    size.value = Number(data?.size ?? size.value)
  } catch (_error) {
    classList.value = []
    total.value = 0
  } finally {
    loading.value = false
  }
}

function openCreateDialog(): void {
  editingClassId.value = ''
  createDialogVisible.value = true
}

function openEditDialog(row: TeacherClassItem): void {
  editingClassId.value = row.id
  createForm.className = row.className
  createDialogVisible.value = true
}

function handleClassNameDblClick(row: TeacherClassItem): void {
  openEditDialog(row)
}

function resetCreateForm(): void {
  editingClassId.value = ''
  createForm.className = ''
}

async function handleSaveClass(): Promise<void> {
  const className = createForm.className.trim()
  if (!className) {
    ElMessage.warning('请输入班级名称')
    return
  }

  saving.value = true
  try {
    const response = editingClassId.value
      ? await request.put<never, ApiResponse<null>>(`/api/teacher/classes/${editingClassId.value}`, { className })
      : await request.post<never, ApiResponse<TeacherClassItem>>('/api/teacher/classes', { className })
    if (response.code !== 200) {
      ElMessage.error(response.message || (editingClassId.value ? '修改班级失败' : '创建班级失败'))
      return
    }

    ElMessage.success(editingClassId.value ? '班级名称修改成功' : '班级创建成功')
    createDialogVisible.value = false
    if (!editingClassId.value) {
      page.value = 1
    }
    await loadClasses()
  } catch (_error) {
    // handled by request interceptor
  } finally {
    saving.value = false
  }
}

async function handleDeleteClass(row: TeacherClassItem): Promise<void> {
  try {
    const response = await request.delete<never, ApiResponse<null>>(`/api/teacher/classes/${row.id}`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '删除班级失败')
      return
    }

    ElMessage.success('班级删除成功')
    if (classList.value.length === 1 && page.value > 1) {
      page.value -= 1
    }
    await loadClasses()
  } catch (_error) {
    // handled by request interceptor
  }
}

function handleSearch(): void {
  page.value = 1
  void loadClasses()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
  void loadClasses()
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
  void loadClasses()
}

function goMembers(row: TeacherClassItem): void {
  void router.push({
    name: 'class-members',
    params: { id: row.id },
    query: { className: row.className },
  })
}

onMounted(() => {
  void loadClasses()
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

.page-actions {
  display: flex;
  gap: 12px;
}

.toolbar {
  display: flex;
  gap: 12px;
  margin-bottom: 16px;
}

.search-input {
  width: 320px;
}

.class-name-cell {
  display: inline-flex;
  max-width: 100%;
  cursor: text;
  color: #1f2937;
}

.class-name-cell:hover {
  color: #1677ff;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}
</style>
