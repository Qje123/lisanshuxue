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
          placeholder="按账号 / 姓名 / 手机号 / 邮箱查询"
          clearable
          class="search-input"
          @keyup.enter="handleSearch"
          @clear="handleSearch"
        />
        <el-button type="primary" @click="handleSearch">查询</el-button>
        <el-button type="primary" plain @click="openAddDialog">新增</el-button>
      </div>

      <div class="learning-summary">
        <div class="summary-item">
          <span>平均视频进度</span>
          <strong>{{ classProgress?.averageProgress ?? 0 }}%</strong>
        </div>
        <div class="summary-item">
          <span>已完成学生</span>
          <strong>{{ classProgress?.finishedStudentCount ?? 0 }}/{{ classProgress?.studentCount ?? members.length }}</strong>
        </div>
        <div class="summary-item">
          <span>低进度学生</span>
          <strong>{{ classProgress?.lowProgressStudentCount ?? 0 }}</strong>
        </div>
        <div class="summary-item">
          <span>课程视频</span>
          <strong>{{ classProgress?.totalVideoCount ?? 0 }}</strong>
        </div>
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
        <el-table-column prop="email" label="邮箱" min-width="220" />
        <el-table-column label="视频进度" min-width="190">
          <template #default="{ row }">
            <div class="progress-cell">
              <el-progress :percentage="row.progressPercent ?? 0" :stroke-width="8" />
              <span>{{ row.finishedVideoCount ?? 0 }}/{{ row.totalVideoCount ?? 0 }} 个视频</span>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="已完成章节" min-width="120" align="center">
          <template #default="{ row }">
            {{ row.finishedChapterCount ?? 0 }}/{{ row.totalChapterCount ?? 0 }}
          </template>
        </el-table-column>
        <el-table-column label="最近学习" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.lastStudyTime) || '-' }}
          </template>
        </el-table-column>
        <el-table-column label="加入时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.joinTime) }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="220" fixed="right">
          <template #default="{ row }">
            <el-popconfirm title="确认移除该学生吗？" @confirm="handleRemove(row)">
              <template #reference>
                <el-button link type="danger" :loading="removingStudentId === row.studentId">移除</el-button>
              </template>
            </el-popconfirm>
            <el-button link type="primary" @click="openProgressDialog(row)">学习进度</el-button>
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
          placeholder="按账号 / 姓名 / 手机号 / 邮箱查询学生"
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
        <el-table-column prop="email" label="邮箱" min-width="220" />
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

    <el-dialog
      v-model="progressDialogVisible"
      :title="`${selectedProgress?.realName || ''} 学习进度`"
      width="860px"
    >
      <div v-if="selectedProgress" class="student-progress-detail">
        <div class="learning-summary detail-summary">
          <div class="summary-item">
            <span>整体进度</span>
            <strong>{{ selectedProgress.overallProgress }}%</strong>
          </div>
          <div class="summary-item">
            <span>完成章节</span>
            <strong>{{ selectedProgress.finishedChapterCount }}/{{ selectedProgress.totalChapterCount }}</strong>
          </div>
          <div class="summary-item">
            <span>完成视频</span>
            <strong>{{ selectedProgress.finishedVideoCount }}/{{ selectedProgress.totalVideoCount }}</strong>
          </div>
          <div class="summary-item">
            <span>最近学习</span>
            <strong>{{ formatDateTime(selectedProgress.lastStudyTime) || '-' }}</strong>
          </div>
        </div>

        <el-table :data="selectedProgress.chapters" border>
          <el-table-column prop="title" label="章节" min-width="180" />
          <el-table-column label="章节进度" min-width="180">
            <template #default="{ row }">
              <el-progress :percentage="row.progressPercent" :stroke-width="8" />
            </template>
          </el-table-column>
          <el-table-column label="视频完成" width="110" align="center">
            <template #default="{ row }">
              {{ row.finishedVideoCount }}/{{ row.totalVideoCount }}
            </template>
          </el-table-column>
          <el-table-column label="状态" width="100" align="center">
            <template #default="{ row }">
              <el-tag :type="getProgressTagType(row.progressPercent)" effect="light">
                {{ getProgressStatusText(row.progressPercent) }}
              </el-tag>
            </template>
          </el-table-column>
        </el-table>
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
import type {
  TeacherClassItem,
  TeacherClassLearningProgressItem,
  TeacherClassMemberItem,
  TeacherStudentLearningProgressItem,
  TeacherStudentLearningSummaryItem,
} from '../types/class'
import { formatDateTime } from '../utils/format'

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
  email?: string | null
  joinTime?: string | null
}

interface RawStudentItem {
  id: string | number
  username?: string | null
  realName?: string | null
  phone?: string | null
  email?: string | null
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
const classProgress = ref<TeacherClassLearningProgressItem | null>(null)
const progressDialogVisible = ref(false)
const selectedProgress = ref<TeacherStudentLearningProgressItem | null>(null)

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
    const fields = [item.username, item.realName, item.phone, item.email]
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
    email: item.email ?? '-',
    joinTime: item.joinTime ?? '',
  }
}

function mergeMemberProgress(
  memberList: TeacherClassMemberItem[],
  progressList: TeacherStudentLearningSummaryItem[],
): TeacherClassMemberItem[] {
  const progressMap = new Map(progressList.map((item) => [String(item.studentId), item]))
  return memberList.map((member) => {
    const progress = progressMap.get(member.studentId)
    if (!progress) {
      return member
    }
    return {
      ...member,
      progressPercent: Number(progress.progressPercent ?? 0),
      finishedChapterCount: Number(progress.finishedChapterCount ?? 0),
      totalChapterCount: Number(progress.totalChapterCount ?? 0),
      finishedVideoCount: Number(progress.finishedVideoCount ?? 0),
      totalVideoCount: Number(progress.totalVideoCount ?? 0),
      lastStudyTime: progress.lastStudyTime ?? '',
    }
  })
}

function normalizeStudent(item: RawStudentItem): TeacherClassMemberItem {
  return {
    studentId: String(item.id),
    username: item.username ?? '-',
    realName: item.realName ?? '-',
    role: 'STUDENT',
    phone: item.phone ?? '-',
    email: item.email ?? '-',
    joinTime: '',
  }
}

async function loadClassDetail(): Promise<void> {
  const response = await request.get<never, ApiResponse<RawTeacherClassItem>>(`/api/teacher/classes/${classId.value}`)
  classDetail.value = normalizeClassDetail(response.data)
}

async function loadMembers(): Promise<void> {
  const [memberResponse, progressResponse] = await Promise.all([
    request.get<never, ApiResponse<RawTeacherClassMemberItem[]>>(
      `/api/teacher/classes/${classId.value}/members`,
    ),
    request.get<never, ApiResponse<TeacherClassLearningProgressItem>>(
      `/api/teacher/classes/${classId.value}/learning-progress`,
    ),
  ])
  classProgress.value = progressResponse.data ?? null
  const normalizedMembers = Array.isArray(memberResponse.data) ? memberResponse.data.map(normalizeMember) : []
  members.value = mergeMemberProgress(normalizedMembers, classProgress.value?.students ?? [])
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
    classProgress.value = null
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

async function openProgressDialog(row: TeacherClassMemberItem): Promise<void> {
  progressDialogVisible.value = true
  selectedProgress.value = null
  try {
    const response = await request.get<never, ApiResponse<TeacherStudentLearningProgressItem>>(
      `/api/teacher/classes/students/${row.studentId}/learning-progress`,
    )
    selectedProgress.value = response.data
  } catch (_error) {
    progressDialogVisible.value = false
  }
}

function getProgressStatusText(percent: number): string {
  if (percent >= 90) {
    return '已完成'
  }
  if (percent > 0) {
    return '学习中'
  }
  return '未开始'
}

function getProgressTagType(percent: number): 'success' | 'warning' | 'info' {
  if (percent >= 90) {
    return 'success'
  }
  if (percent > 0) {
    return 'warning'
  }
  return 'info'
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

.learning-summary {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 16px;
}

.summary-item {
  display: flex;
  flex-direction: column;
  gap: 8px;
  padding: 14px 16px;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  background: #f9fafb;
}

.summary-item span {
  color: #6b7280;
  font-size: 13px;
}

.summary-item strong {
  color: #1f2937;
  font-size: 22px;
  line-height: 1;
}

.progress-cell {
  display: flex;
  flex-direction: column;
  gap: 6px;
}

.progress-cell span {
  color: #6b7280;
  font-size: 12px;
}

.detail-summary {
  margin-bottom: 18px;
}

@media (max-width: 1200px) {
  .learning-summary {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
</style>
