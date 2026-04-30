<template>
  <div class="page-card">
    <div class="page-header">
      <div></div>
      <div class="page-actions">
        <el-button :icon="Refresh" @click="loadChapters">刷新</el-button>
        <el-button type="primary" :icon="Plus" @click="openCreateDialog">新增章节</el-button>
      </div>
    </div>

    <el-card shadow="never">
      <div class="toolbar">
        <el-input
          v-model="keyword"
          placeholder="按章节标题搜索"
          clearable
          class="search-input"
          @keyup.enter="handleSearch"
          @clear="handleSearch"
        />
        <el-button type="primary" @click="handleSearch">查询</el-button>
      </div>

      <el-table v-loading="loading" :data="pagedChapterList" border>
        <el-table-column prop="sortNo" label="排序" width="90" align="center" />
        <el-table-column prop="title" label="章节标题" min-width="220" />
        <el-table-column label="章节内容预览" min-width="320">
          <template #default="{ row }">
            {{ getContentPreview(row.content) }}
          </template>
        </el-table-column>
        <el-table-column label="视频信息" min-width="220">
          <template #default="{ row }">
            <div v-if="row.videoUrl">
              <div>{{ row.videoTitle || '未命名视频' }}</div>
              <div class="video-url-preview">{{ row.videoUrl }}</div>
            </div>
            <span v-else>未配置</span>
          </template>
        </el-table-column>
        <el-table-column label="更新时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.updateTime || row.createTime) }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="180" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEditDialog(row)">编辑</el-button>
            <el-popconfirm title="确认删除该章节吗？" @confirm="handleDelete(row)">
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
          :total="chapterList.length"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>

    <el-dialog
      v-model="dialogVisible"
      :title="editingChapterId ? '编辑章节' : '新增章节'"
      width="680px"
      @closed="resetForm"
    >
      <el-form :model="form" label-position="top">
        <el-form-item label="章节标题" required>
          <el-input v-model="form.title" maxlength="100" placeholder="例如：命题与联结词" />
        </el-form-item>
        <el-form-item label="排序号" required>
          <el-input-number v-model="form.sortNo" :min="1" :step="1" controls-position="right" />
        </el-form-item>
        <el-form-item label="章节内容" required>
          <el-input
            v-model="form.content"
            type="textarea"
            :rows="10"
            maxlength="10000"
            show-word-limit
            placeholder="请输入章节正文内容"
          />
        </el-form-item>
        <el-form-item label="视频标题">
          <el-input v-model="form.videoTitle" maxlength="100" placeholder="例如：集合与关系导学视频" />
        </el-form-item>
        <el-form-item label="视频链接">
          <el-input v-model="form.videoUrl" maxlength="500" placeholder="请输入 http:// 或 https:// 视频链接" />
        </el-form-item>
        <el-form-item label="视频说明">
          <el-input
            v-model="form.videoDesc"
            type="textarea"
            :rows="3"
            maxlength="255"
            show-word-limit
            placeholder="选填，用于补充视频内容简介"
          />
        </el-form-item>
      </el-form>

      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSubmit">
          {{ editingChapterId ? '保存修改' : '确定新增' }}
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { Plus, Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { TeacherChapterItem, TeacherChapterPayload } from '../types/chapter'
import { formatDateTime } from '../utils/format'

interface RawTeacherChapterItem {
  id: string | number
  title?: string
  content?: string
  sortNo?: number | string | null
  teacherId?: string | number
  videoTitle?: string | null
  videoUrl?: string | null
  videoDesc?: string | null
  createTime?: string | null
  updateTime?: string | null
}

const loading = ref(false)
const saving = ref(false)
const dialogVisible = ref(false)
const deletingId = ref('')
const editingChapterId = ref('')
const keyword = ref('')
const chapterList = ref<TeacherChapterItem[]>([])
const page = ref(1)
const size = ref(10)

const form = reactive<TeacherChapterPayload>({
  title: '',
  content: '',
  sortNo: 1,
  videoTitle: '',
  videoUrl: '',
  videoDesc: '',
})

const pagedChapterList = computed(() => {
  const start = (page.value - 1) * size.value
  return chapterList.value.slice(start, start + size.value)
})

function normalizeChapter(item: RawTeacherChapterItem): TeacherChapterItem {
  return {
    id: String(item.id),
    title: item.title ?? '',
    content: item.content ?? '',
    sortNo: Number(item.sortNo ?? 1),
    teacherId: item.teacherId == null ? '' : String(item.teacherId),
    videoTitle: item.videoTitle ?? '',
    videoUrl: item.videoUrl ?? '',
    videoDesc: item.videoDesc ?? '',
    createTime: item.createTime ?? '',
    updateTime: item.updateTime ?? '',
  }
}

function getContentPreview(content: string): string {
  if (content.length <= 40) {
    return content
  }
  return `${content.slice(0, 40)}...`
}

function resetForm(): void {
  editingChapterId.value = ''
  form.title = ''
  form.content = ''
  form.sortNo = 1
  form.videoTitle = ''
  form.videoUrl = ''
  form.videoDesc = ''
}

function openCreateDialog(): void {
  resetForm()
  dialogVisible.value = true
}

function openEditDialog(row: TeacherChapterItem): void {
  editingChapterId.value = row.id
  form.title = row.title
  form.content = row.content
  form.sortNo = row.sortNo
  form.videoTitle = row.videoTitle ?? ''
  form.videoUrl = row.videoUrl ?? ''
  form.videoDesc = row.videoDesc ?? ''
  dialogVisible.value = true
}

async function loadChapters(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawTeacherChapterItem[]>>('/api/teacher/chapters', {
      params: {
        keyword: keyword.value.trim() || undefined,
      },
    })
    chapterList.value = Array.isArray(response.data) ? response.data.map(normalizeChapter) : []
    if ((page.value - 1) * size.value >= chapterList.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(chapterList.value.length / size.value))
    }
  } catch (_error) {
    chapterList.value = []
    page.value = 1
  } finally {
    loading.value = false
  }
}

function handleSearch(): void {
  page.value = 1
  void loadChapters()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

async function handleSubmit(): Promise<void> {
  const payload: TeacherChapterPayload = {
    title: form.title.trim(),
    content: form.content.trim(),
    sortNo: Number(form.sortNo),
    videoTitle: form.videoTitle?.trim() || '',
    videoUrl: form.videoUrl?.trim() || '',
    videoDesc: form.videoDesc?.trim() || '',
  }

  if (!payload.title) {
    ElMessage.warning('请输入章节标题')
    return
  }
  if (!payload.content) {
    ElMessage.warning('请输入章节内容')
    return
  }
  if (!Number.isInteger(payload.sortNo) || payload.sortNo < 1) {
    ElMessage.warning('排序号必须是大于 0 的整数')
    return
  }
  if (payload.videoUrl && !payload.videoTitle) {
    ElMessage.warning('填写视频链接时请同时填写视频标题')
    return
  }
  if (payload.videoUrl && !/^https?:\/\//i.test(payload.videoUrl)) {
    ElMessage.warning('视频链接必须以 http:// 或 https:// 开头')
    return
  }

  saving.value = true
  try {
    if (editingChapterId.value) {
      const response = await request.put<never, ApiResponse<null>>(
        `/api/teacher/chapters/${editingChapterId.value}`,
        payload,
      )
      if (response.code !== 200) {
        ElMessage.error(response.message || '更新章节失败')
        return
      }
      ElMessage.success('章节更新成功')
    } else {
      const response = await request.post<never, ApiResponse<TeacherChapterItem>>('/api/teacher/chapters', payload)
      if (response.code !== 200) {
        ElMessage.error(response.message || '新增章节失败')
        return
      }
      ElMessage.success('章节新增成功')
    }

    dialogVisible.value = false
    await loadChapters()
  } catch (_error) {
    // handled by request interceptor
  } finally {
    saving.value = false
  }
}

async function handleDelete(row: TeacherChapterItem): Promise<void> {
  deletingId.value = row.id
  try {
    const response = await request.delete<never, ApiResponse<null>>(`/api/teacher/chapters/${row.id}`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '删除章节失败')
      return
    }

    ElMessage.success('章节删除成功')
    await loadChapters()
  } catch (_error) {
    // handled by request interceptor
  } finally {
    deletingId.value = ''
  }
}

onMounted(() => {
  void loadChapters()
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

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}

.video-url-preview {
  margin-top: 4px;
  color: #6b7280;
  font-size: 12px;
  word-break: break-all;
}
</style>
