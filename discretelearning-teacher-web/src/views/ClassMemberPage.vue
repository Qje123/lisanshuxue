<template>
  <div class="page-card">
    <div class="page-header">
      <div class="page-header-main">
        <div class="title-row">
          <el-button class="back-link" link type="primary" @click="goBack">返回班级列表</el-button>
          <div class="title-center">
            <h2>{{ className }}</h2>
          </div>
        </div>
      </div>
      <el-button :icon="Refresh" @click="loadPageData">刷新</el-button>
    </div>

    <el-card shadow="never">
      <div class="toolbar">
        <el-input
          v-model="keyword"
          placeholder="按账号 / 姓名 / 手机号查询"
          clearable
          class="search-input"
          @keyup.enter="handleSearch"
          @clear="handleSearch"
        />
        <el-button type="primary" @click="handleSearch">查询</el-button>
        <el-button type="primary" plain @click="openAddDialog">新增</el-button>
      </div>

      <el-table v-loading="loading" :data="pagedMembers" border>
        <el-table-column label="编号" width="80" align="center">
          <template #default="{ $index }">
            {{ (page - 1) * size + $index + 1 }}
          </template>
        </el-table-column>
        <el-table-column prop="username" label="账号" min-width="150" />
        <el-table-column prop="realName" label="姓名" min-width="120" />
        <el-table-column prop="phone" label="手机号" min-width="140" />
        <el-table-column label="状态" width="100" align="center">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'info'">
              {{ formatUserStatus(row.status) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="加入时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.joinTime) }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="140" fixed="right">
          <template #default="{ row }">
            <el-popconfirm title="确认移除该学生吗？" @confirm="handleRemove(row)">
              <template #reference>
                <el-button link type="danger" :loading="removingStudentId === row.studentId">移除</el-button>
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
          :total="filteredMembers.length"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>

    <el-dialog v-model="addDialogVisible" title="新增班级成员" width="760px">
      <div class="toolbar add-toolbar">
        <el-input
          v-model="studentKeyword"
          placeholder="按账号 / 姓名 / 手机号查询学生"
          clearable
          class="search-input"
          @keyup.enter="handleStudentSearch"
          @clear="handleStudentSearch"
        />
        <el-button type="primary" @click="handleStudentSearch">查询</el-button>
      </div>

      <el-table v-loading="studentLoading" :data="studentList" border>
        <el-table-column label="编号" width="80" align="center">
          <template #default="{ $index }">
            {{ (studentPage - 1) * studentSize + $index + 1 }}
          </template>
        </el-table-column>
        <el-table-column prop="username" label="账号" min-width="150" />
        <el-table-column prop="realName" label="姓名" min-width="120" />
        <el-table-column prop="phone" label="手机号" min-width="140" />
        <el-table-column label="状态" width="100" align="center">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'info'">
              {{ formatUserStatus(row.status) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="120" fixed="right">
          <template #default="{ row }">
            <el-button
              link
              type="primary"
              :disabled="memberStudentIdSet.has(row.studentId)"
              :loading="addingStudentId === row.studentId"
              @click="handleAddStudent(row)"
            >
              {{ memberStudentIdSet.has(row.studentId) ? '已在班级' : '添加' }}
            </el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pagination-wrap">
        <el-pagination
          background
          layout="total, sizes, prev, pager, next"
          :current-page="studentPage"
          :page-size="studentSize"
          :page-sizes="[5, 10, 20]"
          :total="studentTotal"
          @current-change="handleStudentPageChange"
          @size-change="handleStudentSizeChange"
        />
      </div>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { TeacherClassItem, TeacherClassMemberItem } from '../types/class'
import { formatDateTime, formatUserStatus } from '../utils/format'

interface RawTeacherClassItem {
  id: string | number
  className?: string
}

interface RawTeacherClassMemberItem {
  studentId: string | number
  username?: string | null
  realName?: string | null
  role?: string | null
  phone?: string | null
  status?: number | null
  joinTime?: string | null
}

interface RawStudentItem {
  id: string | number
  username?: string | null
  realName?: string | null
  phone?: string | null
  status?: number | null
}

interface RawStudentPageResult {
  total?: number | string
  page?: number | string
  size?: number | string
  records?: RawStudentItem[]
}

const route = useRoute()
const router = useRouter()
const loading = ref(false)
const removingStudentId = ref('')
const addingStudentId = ref('')
const addDialogVisible = ref(false)
const members = ref<TeacherClassMemberItem[]>([])
const studentList = ref<TeacherClassMemberItem[]>([])
const classDetail = ref<TeacherClassItem | null>(null)
const keyword = ref('')
const page = ref(1)
const size = ref(10)
const studentKeyword = ref('')
const studentLoading = ref(false)
const studentPage = ref(1)
const studentSize = ref(10)
const studentTotal = ref(0)

const classId = computed(() => String(route.params.id ?? ''))
const className = computed(() => {
  const queryName = route.query.className
  if (typeof queryName === 'string' && queryName.trim()) {
    return queryName
  }
  return classDetail.value?.className || '班级成员'
})
const filteredMembers = computed(() => {
  const searchValue = keyword.value.trim().toLowerCase()
  if (!searchValue) {
    return members.value
  }

  return members.value.filter((item) => {
    const fields = [item.username, item.realName, item.phone]
    return fields.some((field) => field.toLowerCase().includes(searchValue))
  })
})
const pagedMembers = computed(() => {
  const start = (page.value - 1) * size.value
  return filteredMembers.value.slice(start, start + size.value)
})
const memberStudentIdSet = computed(() => new Set(members.value.map((item) => item.studentId)))

function normalizeClassDetail(item: RawTeacherClassItem): TeacherClassItem {
  return {
    id: String(item.id),
    className: item.className ?? '未命名班级',
    teacherId: '',
    teacherName: '',
    studentCount: 0,
    createTime: '',
  }
}

function normalizeMember(item: RawTeacherClassMemberItem): TeacherClassMemberItem {
  return {
    studentId: String(item.studentId),
    username: item.username ?? '-',
    realName: item.realName ?? '-',
    role: item.role ?? '',
    phone: item.phone ?? '-',
    status: item.status ?? null,
    joinTime: item.joinTime ?? '',
  }
}

function normalizeStudent(item: RawStudentItem): TeacherClassMemberItem {
  return {
    studentId: String(item.id),
    username: item.username ?? '-',
    realName: item.realName ?? '-',
    role: 'STUDENT',
    phone: item.phone ?? '-',
    status: item.status ?? null,
    joinTime: '',
  }
}

async function loadClassDetail(): Promise<void> {
  const response = await request.get<never, ApiResponse<RawTeacherClassItem>>(`/api/teacher/classes/${classId.value}`)
  classDetail.value = normalizeClassDetail(response.data)
}

async function loadMembers(): Promise<void> {
  const response = await request.get<never, ApiResponse<RawTeacherClassMemberItem[]>>(
    `/api/teacher/classes/${classId.value}/members`,
  )
  members.value = Array.isArray(response.data) ? response.data.map(normalizeMember) : []
  if ((page.value - 1) * size.value >= members.value.length && page.value > 1) {
    page.value = Math.max(1, Math.ceil(members.value.length / size.value))
  }
}

async function loadStudentList(): Promise<void> {
  studentLoading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawStudentPageResult>>('/api/teacher/students', {
      params: {
        keyword: studentKeyword.value.trim() || undefined,
        page: studentPage.value,
        size: studentSize.value,
      },
    })
    const data = response.data
    studentList.value = Array.isArray(data?.records) ? data.records.map(normalizeStudent) : []
    studentTotal.value = Number(data?.total ?? 0)
    studentPage.value = Number(data?.page ?? studentPage.value)
    studentSize.value = Number(data?.size ?? studentSize.value)
  } catch (_error) {
    studentList.value = []
    studentTotal.value = 0
  } finally {
    studentLoading.value = false
  }
}

async function loadPageData(): Promise<void> {
  if (!classId.value) {
    ElMessage.error('缺少班级编号')
    return
  }

  loading.value = true
  try {
    await Promise.all([loadClassDetail(), loadMembers()])
  } catch (_error) {
    members.value = []
  } finally {
    loading.value = false
  }
}

async function handleRemove(row: TeacherClassMemberItem): Promise<void> {
  removingStudentId.value = row.studentId
  try {
    const response = await request.delete<never, ApiResponse<null>>(
      `/api/teacher/classes/${classId.value}/students/${row.studentId}`,
    )
    if (response.code !== 200) {
      ElMessage.error(response.message || '移除失败')
      return
    }

    ElMessage.success('学生已移除')
    await loadPageData()
  } catch (_error) {
    // handled by request interceptor
  } finally {
    removingStudentId.value = ''
  }
}

async function handleAddStudent(row: TeacherClassMemberItem): Promise<void> {
  addingStudentId.value = row.studentId
  try {
    const response = await request.post<never, ApiResponse<null>>(
      `/api/teacher/classes/${classId.value}/students/${row.studentId}`,
    )
    if (response.code !== 200) {
      ElMessage.error(response.message || '添加学生失败')
      return
    }

    ElMessage.success('学生已加入班级')
    await Promise.all([loadMembers(), loadStudentList()])
  } catch (_error) {
    // handled by request interceptor
  } finally {
    addingStudentId.value = ''
  }
}

function handleSearch(): void {
  page.value = 1
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

function openAddDialog(): void {
  addDialogVisible.value = true
  studentPage.value = 1
  void loadStudentList()
}

function handleStudentSearch(): void {
  studentPage.value = 1
  void loadStudentList()
}

function handleStudentPageChange(nextPage: number): void {
  studentPage.value = nextPage
  void loadStudentList()
}

function handleStudentSizeChange(nextSize: number): void {
  studentSize.value = nextSize
  studentPage.value = 1
  void loadStudentList()
}

function goBack(): void {
  void router.push('/classes')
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

.toolbar {
  display: flex;
  gap: 12px;
  margin-bottom: 16px;
}

.add-toolbar {
  margin-bottom: 16px;
}

.search-input {
  width: 320px;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}
</style>
