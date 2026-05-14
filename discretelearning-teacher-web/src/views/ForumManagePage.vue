<template>
  <div class="page-card">
    <div class="page-header">
      <div></div>
      <div class="page-actions">
        <el-select v-model="selectedPostType" clearable placeholder="全部类型" class="type-select" @change="handleFilterChange">
          <el-option
            v-for="option in FORUM_POST_TYPE_OPTIONS"
            :key="option.value"
            :label="option.label"
            :value="option.value"
          />
        </el-select>
        <el-input
          v-model="keyword"
          placeholder="按标题或发帖人搜索"
          clearable
          class="search-input"
        />
        <el-button :icon="Refresh" @click="loadPosts">刷新</el-button>
      </div>
    </div>

    <el-card shadow="never">
      <el-table v-loading="loading" :data="pagedPosts" border>
        <el-table-column prop="title" label="帖子标题" min-width="220" />
        <el-table-column label="帖子类型" width="120" align="center">
          <template #default="{ row }">
            <el-tag size="small" effect="plain">{{ getPostTypeLabel(row.postType) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="发帖人" width="180">
          <template #default="{ row }">
            <div class="user-cell">
              <el-avatar :size="28" :src="row.userAvatarUrl">{{ getAvatarFallback(row.userName) }}</el-avatar>
              <span>{{ row.userName || '-' }}</span>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="replyCount" label="回复数" width="90" align="center" />
        <el-table-column label="发布时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.createTime) }}
          </template>
        </el-table-column>
        <el-table-column prop="contentSummary" label="内容摘要" min-width="260" />
        <el-table-column label="操作" width="220" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="goDetail(row)">查看详情</el-button>
            <el-popconfirm title="确认删除该帖子吗？" @confirm="handleDeletePost(row.postId)">
              <template #reference>
                <el-button link type="danger">删除帖子</el-button>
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
          :total="filteredPosts.length"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import {
  FORUM_POST_TYPE_LABELS,
  FORUM_POST_TYPE_OPTIONS,
  type ForumPostListItem,
  type ForumPostType,
} from '../types/forum'
import { formatDateTime } from '../utils/format'

interface RawForumPostListItem {
  postId: string | number
  title?: string | null
  postType?: ForumPostType | null
  contentSummary?: string | null
  userName?: string | null
  userAvatarUrl?: string | null
  createTime?: string | null
  replyCount?: number | null
}

const router = useRouter()
const loading = ref(false)
const keyword = ref('')
const postList = ref<ForumPostListItem[]>([])
const selectedPostType = ref<ForumPostType | ''>('')
const page = ref(1)
const size = ref(10)

const filteredPosts = computed(() => {
  const search = keyword.value.trim().toLowerCase()
  if (!search) return postList.value
  return postList.value.filter(
    (item) =>
      item.title.toLowerCase().includes(search) ||
      item.userName.toLowerCase().includes(search) ||
      item.contentSummary.toLowerCase().includes(search),
  )
})

const pagedPosts = computed(() => {
  const start = (page.value - 1) * size.value
  return filteredPosts.value.slice(start, start + size.value)
})

function normalizeDateTimeForForm(value?: string | null): string {
  if (!value) return ''
  return value.replace('T', ' ')
}

function normalizePost(item: RawForumPostListItem): ForumPostListItem {
  return {
    postId: String(item.postId),
    title: item.title ?? '',
    postType: item.postType ?? 'STUDY',
    contentSummary: item.contentSummary ?? '',
    userName: item.userName ?? '未知用户',
    userAvatarUrl: item.userAvatarUrl ?? '',
    createTime: normalizeDateTimeForForm(item.createTime),
    replyCount: Number(item.replyCount ?? 0),
  }
}

async function loadPosts(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawForumPostListItem[]>>('/api/forum/posts', {
      params: {
        postType: selectedPostType.value || undefined,
      },
    })
    postList.value = Array.isArray(response.data) ? response.data.map(normalizePost) : []
    if ((page.value - 1) * size.value >= filteredPosts.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(filteredPosts.value.length / size.value))
    }
  } catch (_error) {
    postList.value = []
    page.value = 1
  } finally {
    loading.value = false
  }
}

function getPostTypeLabel(postType: ForumPostType): string {
  return FORUM_POST_TYPE_LABELS[postType] ?? '学习交流'
}

function getAvatarFallback(name?: string): string {
  const displayName = name?.trim()
  return displayName ? displayName.slice(0, 1).toUpperCase() : '?'
}

function handleFilterChange(): void {
  page.value = 1
  void loadPosts()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

function goDetail(row: ForumPostListItem): void {
  void router.push({
    name: 'forum-detail',
    params: { postId: row.postId },
    query: { title: row.title },
  })
}

async function handleDeletePost(postId: string): Promise<void> {
  try {
    const response = await request.delete<never, ApiResponse<null>>(`/api/forum/posts/${postId}`)
    if (response.code !== 200) {
      ElMessage.error(response.message || '删除帖子失败')
      return
    }
    ElMessage.success('帖子已删除')
    await loadPosts()
  } catch (_error) {
    // handled by interceptor
  }
}

onMounted(() => {
  void loadPosts()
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

.search-input {
  width: 260px;
}

.type-select {
  width: 140px;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}

.user-cell {
  display: flex;
  align-items: center;
  gap: 8px;
}
</style>


