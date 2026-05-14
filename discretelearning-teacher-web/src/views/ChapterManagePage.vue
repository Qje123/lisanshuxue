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
            <div v-if="row.resources && row.resources.length > 0">
              <div>已配置 {{ row.resources.length }} 个视频</div>
              <div class="video-url-preview">{{ getChapterResourceTitles(row) }}</div>
            </div>
            <span v-else>未配置</span>
          </template>
        </el-table-column>
        <el-table-column label="更新时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.updateTime || row.createTime) }}
          </template>
        </el-table-column>
        <el-table-column label="操作" width="220" fixed="right">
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
        <el-form-item label="上传视频">
          <el-upload
            class="video-uploader"
            drag
            :show-file-list="false"
            :http-request="uploadChapterVideo"
            :before-upload="beforeVideoUpload"
            :disabled="uploadingVideo"
            accept=".mp4,.flv,.avi,video/mp4,video/x-flv,video/x-msvideo"
          >
            <el-icon class="video-upload-icon"><UploadFilled /></el-icon>
            <div class="el-upload__text">
              将文件拖到此处，或<em>点击上传</em>
            </div>
            <template #tip>
              <div class="el-upload__tip">只能上传 mp4/flv/avi 文件，且不超过 300M</div>
            </template>
          </el-upload>
          <div v-if="uploadingVideo" class="video-upload-status">正在上传到 OSS...</div>
          <div v-if="form.resources && form.resources.length > 0" class="chapter-resource-list">
            <div
              v-for="(resource, index) in form.resources"
              :key="`${resource.resourceUrl}-${index}`"
              class="chapter-resource-card"
              role="button"
              tabindex="0"
              @click="openVideoPreview(resource)"
              @keyup.enter="openVideoPreview(resource)"
            >
              <div class="chapter-resource-main">
                <div class="chapter-resource-label">
                  <el-icon><CircleCheck /></el-icon>
                  <span>视频 {{ index + 1 }}</span>
                </div>
                <el-input
                  v-model="resource.title"
                  maxlength="100"
                  placeholder="请输入视频标题，例如：3.1.1 集合的基本概念"
                  @click.stop
                />
                <el-input
                  v-model="resource.resourceDesc"
                  type="textarea"
                  :rows="2"
                  maxlength="255"
                  show-word-limit
                  placeholder="选填：视频说明"
                  @click.stop
                />
              </div>
              <div class="chapter-resource-actions" @click.stop>
                <el-button link type="primary" @click="openVideoPreview(resource)">预览</el-button>
                <el-button link :disabled="index === 0" @click="moveResource(index, -1)">上移</el-button>
                <el-button link :disabled="index === form.resources.length - 1" @click="moveResource(index, 1)">
                  下移
                </el-button>
                <el-button link type="danger" :icon="Delete" @click="removeResource(index)">移除</el-button>
              </div>
            </div>
          </div>
        </el-form-item>
      </el-form>

      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSubmit">
          {{ editingChapterId ? '保存修改' : '确定新增' }}
        </el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="videoPreviewVisible" :title="previewVideoTitle || '视频预览'" width="720px">
      <video v-if="previewVideoUrl" class="video-preview" :src="previewVideoUrl" controls />
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, type UploadRawFile, type UploadRequestOptions } from 'element-plus'
import { CircleCheck, Delete, Plus, Refresh, UploadFilled } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { ChapterResourceItem, TeacherChapterItem, TeacherChapterPayload } from '../types/chapter'
import { formatDateTime } from '../utils/format'

interface RawChapterResourceItem {
  id?: string | number | null
  chapterId?: string | number | null
  resourceType?: string | null
  title?: string | null
  resourceUrl?: string | null
  resourceDesc?: string | null
  sortNo?: number | string | null
}

interface RawTeacherChapterItem {
  id: string | number
  title?: string
  content?: string
  sortNo?: number | string | null
  teacherId?: string | number
  resources?: RawChapterResourceItem[] | null
  createTime?: string | null
  updateTime?: string | null
}

interface ChapterVideoUploadResponse {
  videoUrl?: string | null
}

const loading = ref(false)
const saving = ref(false)
const uploadingVideo = ref(false)
const dialogVisible = ref(false)
const videoPreviewVisible = ref(false)
const previewVideoUrl = ref('')
const previewVideoTitle = ref('')
const deletingId = ref('')
const editingChapterId = ref('')
const keyword = ref('')
const chapterList = ref<TeacherChapterItem[]>([])
const page = ref(1)
const size = ref(10)
const maxVideoSize = 300 * 1024 * 1024
const supportedVideoExtensions = ['mp4', 'flv', 'avi']

const form = reactive<TeacherChapterPayload>({
  title: '',
  content: '',
  sortNo: 1,
  resources: [],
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
    resources: normalizeResources(item),
    createTime: item.createTime ?? '',
    updateTime: item.updateTime ?? '',
  }
}

function normalizeResources(item: RawTeacherChapterItem): ChapterResourceItem[] {
  if (Array.isArray(item.resources) && item.resources.length > 0) {
    return item.resources
      .filter((resource) => !!resource?.resourceUrl)
      .map((resource, index) => ({
        id: resource.id == null ? undefined : String(resource.id),
        chapterId: resource.chapterId == null ? undefined : String(resource.chapterId),
        resourceType: resource.resourceType ?? 'VIDEO',
        title: resource.title ?? `视频 ${index + 1}`,
        resourceUrl: resource.resourceUrl ?? '',
        resourceDesc: resource.resourceDesc ?? '',
        sortNo: Number(resource.sortNo ?? index + 1),
      }))
  }
  return []
}

function getContentPreview(content: string): string {
  if (content.length <= 40) {
    return content
  }
  return `${content.slice(0, 40)}...`
}

function getChapterResourceTitles(row: TeacherChapterItem): string {
  return (row.resources ?? []).map((item) => item.title).join('、')
}

function resetForm(): void {
  editingChapterId.value = ''
  form.title = ''
  form.content = ''
  form.sortNo = 1
  form.resources = []
  previewVideoUrl.value = ''
  previewVideoTitle.value = ''
  videoPreviewVisible.value = false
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
  form.resources = [...(row.resources ?? [])]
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

function beforeVideoUpload(file: UploadRawFile): boolean {
  const extension = getFileExtension(file.name)
  if (!supportedVideoExtensions.includes(extension)) {
    ElMessage.warning('只能上传 mp4/flv/avi 格式的视频')
    return false
  }
  if (file.size > maxVideoSize) {
    ElMessage.warning('视频大小不能超过 300M')
    return false
  }
  return true
}

async function uploadChapterVideo(options: UploadRequestOptions): Promise<void> {
  const uploadFile = options.file
  if (!uploadFile) {
    ElMessage.warning('请选择要上传的视频')
    return
  }

  if (!beforeVideoUpload(uploadFile as UploadRawFile)) {
    options.onError(new Error('视频格式或大小不符合要求') as never)
    return
  }

  const formData = new FormData()
  formData.append('file', uploadFile)
  uploadingVideo.value = true
  try {
    const response = await request.post<never, ApiResponse<ChapterVideoUploadResponse>>(
      '/api/teacher/chapters/upload-video',
      formData,
      {
        headers: {
          'Content-Type': 'multipart/form-data',
        },
        timeout: 180000,
      },
    )
    if (response.code !== 200 || !response.data?.videoUrl) {
      ElMessage.error(response.message || '视频上传失败')
      options.onError(new Error(response.message || '视频上传失败') as never)
      return
    }

    const videoTitle = uploadFile.name.replace(/\.[^.]+$/, '')
    form.resources = [
      ...(form.resources ?? []),
      {
        resourceType: 'VIDEO',
        title: videoTitle,
        resourceUrl: response.data.videoUrl,
        resourceDesc: '',
        sortNo: (form.resources?.length ?? 0) + 1,
      },
    ]
    ElMessage.success('视频已上传到 OSS')
    options.onSuccess(response.data)
  } catch (error) {
    options.onError(error as never)
  } finally {
    uploadingVideo.value = false
  }
}

function removeResource(index: number): void {
  form.resources = (form.resources ?? []).filter((_item, currentIndex) => currentIndex !== index)
  refreshResourceSortNo()
  videoPreviewVisible.value = false
}

function moveResource(index: number, offset: number): void {
  const resources = [...(form.resources ?? [])]
  const targetIndex = index + offset
  if (targetIndex < 0 || targetIndex >= resources.length) {
    return
  }
  const current = resources[index]
  resources[index] = resources[targetIndex]
  resources[targetIndex] = current
  form.resources = resources
  refreshResourceSortNo()
}

function openVideoPreview(resource: ChapterResourceItem): void {
  if (!resource.resourceUrl) {
    return
  }
  previewVideoUrl.value = resource.resourceUrl
  previewVideoTitle.value = resource.title
  videoPreviewVisible.value = true
}

function refreshResourceSortNo(): void {
  form.resources = (form.resources ?? []).map((resource, index) => ({
    ...resource,
    sortNo: index + 1,
  }))
}

function getFileExtension(filename: string): string {
  const index = filename.lastIndexOf('.')
  return index >= 0 ? filename.slice(index + 1).toLowerCase() : ''
}

async function handleSubmit(): Promise<void> {
  const payload: TeacherChapterPayload = {
    title: form.title.trim(),
    content: form.content.trim(),
    sortNo: Number(form.sortNo),
    resources: (form.resources ?? []).map((resource, index) => ({
      resourceType: 'VIDEO',
      title: resource.title.trim(),
      resourceUrl: resource.resourceUrl.trim(),
      resourceDesc: resource.resourceDesc?.trim() || '',
      sortNo: index + 1,
    })),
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
  const invalidResource = payload.resources?.find((resource) => resource.resourceUrl && !resource.title)
  if (invalidResource) {
    ElMessage.warning('已上传的视频必须填写视频标题')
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

.video-uploader {
  width: 320px;
}

.video-uploader :deep(.el-upload) {
  width: 100%;
}

.video-uploader :deep(.el-upload-dragger) {
  display: flex;
  min-height: 160px;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  border-radius: 6px;
}

.video-upload-icon {
  margin-bottom: 10px;
  font-size: 32px;
  color: #8c939d;
}

.video-upload-status {
  margin-top: 10px;
  color: #409eff;
}

.chapter-resource-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
  width: 100%;
  margin-top: 14px;
}

.chapter-resource-card {
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto;
  gap: 12px;
  box-sizing: border-box;
  width: 100%;
  padding: 14px;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  cursor: pointer;
  background: #f9fafb;
}

.chapter-resource-card:hover {
  border-color: #16a34a;
  background: #f6fef9;
}

.chapter-resource-main {
  display: flex;
  min-width: 0;
  flex-direction: column;
  gap: 10px;
}

.chapter-resource-label {
  display: flex;
  align-items: center;
  gap: 6px;
  color: #16a34a;
  font-weight: 600;
}

.chapter-resource-actions {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  justify-content: center;
  gap: 4px;
}

.video-upload-cover {
  position: relative;
  display: flex;
  width: 320px;
  min-height: 160px;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  box-sizing: border-box;
  padding: 24px 44px;
  border: 1px dashed #409eff;
  border-radius: 6px;
  color: #16a34a;
  cursor: pointer;
  background: #f8fffb;
  transition: border-color 0.2s ease, background-color 0.2s ease;
}

.video-upload-cover:hover {
  border-color: #16a34a;
  background: #f0fdf4;
}

.video-upload-cover-icon {
  margin-bottom: 10px;
  font-size: 30px;
}

.video-upload-cover-title {
  width: 100%;
  overflow: hidden;
  color: #16a34a;
  text-align: center;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.video-upload-cover-tip {
  margin-top: 8px;
  color: #6b7280;
  font-size: 13px;
}

.video-upload-remove {
  position: absolute;
  right: 12px;
  bottom: 10px;
}

.video-preview {
  width: 100%;
  max-height: 420px;
  background: #000;
}
</style>
