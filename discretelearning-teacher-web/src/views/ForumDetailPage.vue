<template>
  <div class="page-card">
    <div class="page-header">
      <div class="page-header-main">
        <div class="title-row">
          <el-button class="back-link" link type="primary" @click="goBack">返回论坛管理</el-button>
          <div class="title-center">
            <h2>{{ detail.title || postTitle }}</h2>
          </div>
        </div>
        
      </div>
      <el-popconfirm title="确认删除该帖子吗？" @confirm="handleDeletePost">
        <template #reference>
          <el-button type="danger">删除帖子</el-button>
        </template>
      </el-popconfirm>
    </div>

    <el-row :gutter="16">
      <el-col :span="9">
        <el-card shadow="never" class="detail-card">
          <template #header>帖子信息</template>
          <div class="detail-item">
            <span>帖子类型：</span>
            <el-tag size="small" effect="plain">{{ getPostTypeLabel(detail.postType) }}</el-tag>
          </div>
          <div class="detail-item detail-user">
            <span>发帖人：</span>
            <el-avatar :size="30" :src="detail.userAvatarUrl">{{ getAvatarFallback(detail.userName) }}</el-avatar>
            <span class="user-name">{{ detail.userName || '-' }}</span>
          </div>
          <div class="detail-item"><span>发布时间：</span>{{ formatDateTime(detail.createTime) }}</div>
          <div class="detail-item"><span>最后更新：</span>{{ formatDateTime(detail.updateTime) }}</div>
          <div class="detail-item"><span>回复数：</span>{{ detail.replyCount }}</div>
          <div class="content-box">{{ detail.content || '暂无正文内容' }}</div>
        </el-card>

        <el-card shadow="never">
          <template #header>教师回复</template>
          <el-input
            v-model="replyContent"
            type="textarea"
            :rows="6"
            maxlength="1000"
            show-word-limit
            placeholder="请输入回复内容"
          />
          <div class="reply-actions">
            <el-button type="primary" :loading="replying" @click="handleReply">提交回复</el-button>
          </div>
        </el-card>
      </el-col>

      <el-col :span="15">
        <el-card shadow="never">
          <template #header>
            <div class="reply-header">
              <span>回复列表</span>
              <span class="reply-subtitle">教师可删除不当回复</span>
            </div>
          </template>

          <el-table v-loading="loading" :data="pagedReplyList" border>
            <el-table-column label="回复人" width="180">
              <template #default="{ row }">
                <div class="user-cell">
                  <el-avatar :size="28" :src="row.userAvatarUrl">{{ getAvatarFallback(row.userName) }}</el-avatar>
                  <span>{{ row.userName || '-' }}</span>
                </div>
              </template>
            </el-table-column>
            <el-table-column prop="content" label="回复内容" min-width="260" />
            <el-table-column label="回复时间" min-width="180">
              <template #default="{ row }">
                {{ formatDateTime(row.createTime) }}
              </template>
            </el-table-column>
            <el-table-column label="操作" width="140" fixed="right">
              <template #default="{ row }">
                <el-popconfirm title="确认删除该回复吗？" @confirm="handleDeleteReply(row.replyId)">
                  <template #reference>
                    <el-button link type="danger">删除回复</el-button>
                  </template>
                </el-popconfirm>
              </template>
            </el-table-column>
          </el-table>

          <div v-if="replyList.length === 0 && !loading" class="empty-tip">当前帖子还没有回复</div>
          <div v-if="replyList.length > 0" class="pagination-wrap">
            <el-pagination
              background
              layout="total, sizes, prev, pager, next"
              :current-page="page"
              :page-size="size"
              :page-sizes="[5, 10, 20]"
              :total="replyList.length"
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
import { ElMessage } from 'element-plus'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import { FORUM_POST_TYPE_LABELS, type ForumPostDetailItem, type ForumPostType, type ForumReplyItem } from '../types/forum'
import { formatDateTime } from '../utils/format'

interface RawForumPostDetailItem {
  postId: string | number
  title?: string | null
  postType?: ForumPostType | null
  content?: string | null
  userId?: string | number
  userName?: string | null
  userAvatarUrl?: string | null
  createTime?: string | null
  updateTime?: string | null
  replyCount?: number | null
}

interface RawForumReplyItem {
  replyId: string | number
  postId?: string | number
  userId?: string | number
  userName?: string | null
  userAvatarUrl?: string | null
  content?: string | null
  createTime?: string | null
}

const route = useRoute()
const router = useRouter()
const loading = ref(false)
const replying = ref(false)
const replyList = ref<ForumReplyItem[]>([])
const replyContent = ref('')
const page = ref(1)
const size = ref(10)

const postId = computed(() => String(route.params.postId ?? ''))
const postTitle = computed(() => {
  const title = route.query.title
  return typeof title === 'string' ? title : '帖子详情'
})
const pagedReplyList = computed(() => {
  const start = (page.value - 1) * size.value
  return replyList.value.slice(start, start + size.value)
})

const detail = reactive<ForumPostDetailItem>({
  postId: '',
  title: '',
  postType: 'STUDY',
  content: '',
  userId: '',
  userName: '',
  userAvatarUrl: '',
  createTime: '',
  updateTime: '',
  replyCount: 0,
})

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) return ''
  return value.replace('T', ' ')
}

function fillDetail(item: RawForumPostDetailItem): void {
  detail.postId = String(item.postId)
  detail.title = item.title ?? ''
  detail.postType = item.postType ?? 'STUDY'
  detail.content = item.content ?? ''
  detail.userId = item.userId == null ? '' : String(item.userId)
  detail.userName = item.userName ?? '未知用户'
  detail.userAvatarUrl = item.userAvatarUrl ?? ''
  detail.createTime = normalizeDateTimeForForm(item.createTime)
  detail.updateTime = normalizeDateTimeForForm(item.updateTime)
  detail.replyCount = Number(item.replyCount ?? 0)
}

function getPostTypeLabel(postType: ForumPostType): string {
  return FORUM_POST_TYPE_LABELS[postType] ?? '学习交流'
}

function getAvatarFallback(name?: string): string {
  const displayName = name?.trim()
  return displayName ? displayName.slice(0, 1).toUpperCase() : '?'
}

function normalizeReply(item: RawForumReplyItem): ForumReplyItem {
  return {
    replyId: String(item.replyId),
    postId: item.postId == null ? '' : String(item.postId),
    userId: item.userId == null ? '' : String(item.userId),
    userName: item.userName ?? '未知用户',
    userAvatarUrl: item.userAvatarUrl ?? '',
    content: item.content ?? '',
    createTime: normalizeDateTimeForForm(item.createTime),
  }
}

async function loadDetail(): Promise<void> {
  loading.value = true
  try {
    const [detailResponse, replyResponse] = await Promise.all([
      request.get<never, ApiResponse<RawForumPostDetailItem>>(`/api/forum/posts/${postId.value}`),
      request.get<never, ApiResponse<RawForumReplyItem[]>>(`/api/forum/posts/${postId.value}/replies`),
    ])
    fillDetail(detailResponse.data)
    replyList.value = Array.isArray(replyResponse.data) ? replyResponse.data.map(normalizeReply) : []
    if ((page.value - 1) * size.value >= replyList.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(replyList.value.length / size.value))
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

async function handleReply(): Promise<void> {
  if (!replyContent.value.trim()) {
    ElMessage.warning('请输入回复内容')
    return
  }

  replying.value = true
  try {
    const response = await request.post<never, ApiResponse<null>>(`/api/forum/posts/${postId.value}/replies`, {
      content: replyContent.value.trim(),
    })
    if (response.code !== 200) {
      ElMessage.error(response.message || '提交回复失败')
      return
    }
    ElMessage.success('回复成功')
    replyContent.value = ''
    await loadDetail()
  } catch (_error) {
    // handled by interceptor
  } finally {
    replying.value = false
  }
}

async function handleDeletePost(): Promise<void> {
  try {
    const response = await request.delete<never, ApiResponse<null>>(`/api/forum/posts/${postId.value}`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '删除帖子失败')
      return
    }
    ElMessage.success('帖子已删除')
    void router.push('/forum')
  } catch (_error) {
    // handled by interceptor
  }
}

async function handleDeleteReply(replyId: string): Promise<void> {
  try {
    const response = await request.delete<never, ApiResponse<null>>(`/api/forum/replies/${replyId}`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '删除回复失败')
      return
    }
    ElMessage.success('回复已删除')
    await loadDetail()
  } catch (_error) {
    // handled by interceptor
  }
}

function goBack(): void {
  void router.push('/forum')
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

.detail-card {
  margin-bottom: 16px;
}

.detail-item {
  margin-bottom: 12px;
  color: #374151;
}

.detail-user,
.user-cell {
  display: flex;
  align-items: center;
  gap: 8px;
}

.user-name {
  color: #374151;
}

.detail-item span {
  color: #6b7280;
}

.content-box {
  margin-top: 14px;
  padding: 14px;
  background: #f8fafc;
  border-radius: 12px;
  white-space: pre-wrap;
  line-height: 1.8;
  color: #374151;
}

.reply-actions {
  display: flex;
  justify-content: flex-end;
  margin-top: 12px;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}

.reply-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 16px;
}

.reply-subtitle,
.empty-tip {
  color: #6b7280;
}
</style>


