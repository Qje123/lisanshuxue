<template>
  <div class="page-card">
    <div class="page-header">
      <div></div>
      <div class="page-actions">
        <el-input
          v-model="keyword"
          placeholder="按姓名、账号或消息内容筛选"
          clearable
          class="search-input"
        />
        <el-button :icon="Refresh" @click="loadSessions">刷新</el-button>
        <el-button type="primary" :icon="Plus" @click="goContacts">搜索联系人</el-button>
      </div>
    </div>

    <el-card shadow="never">
      <el-table v-loading="loading" :data="pagedSessions" border empty-text="暂无私信会话">
        <el-table-column label="联系人" min-width="180">
          <template #default="{ row }">
            <div class="session-cell">
              <el-avatar :size="34" :src="row.counterpartAvatarUrl">
                {{ getMessageAvatarFallback(row.counterpartName) }}
              </el-avatar>
              <div class="name-cell">
                <span class="primary-text">{{ row.counterpartName }}</span>
                <span class="secondary-text">{{ row.counterpartUsername || '-' }}</span>
              </div>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="角色" width="110" align="center">
          <template #default="{ row }">
            <el-tag size="small" type="info">{{ getMessageRoleText(row.counterpartRole) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="lastMessage" label="最新消息" min-width="320" />
        <el-table-column label="最新时间" min-width="180">
          <template #default="{ row }">
            {{ formatDateTime(row.lastTime) }}
          </template>
        </el-table-column>
        <el-table-column label="未读数" width="100" align="center">
          <template #default="{ row }">
            <el-badge :value="row.unreadCount" :hidden="row.unreadCount <= 0" />
          </template>
        </el-table-column>
        <el-table-column label="操作" width="140" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="goChat(row)">进入聊天</el-button>
          </template>
        </el-table-column>
      </el-table>

      <el-empty
        v-if="!loading && filteredSessions.length === 0"
        description="还没有私信会话，先去联系人列表发起聊天"
      >
        <el-button type="primary" @click="goContacts">搜索联系人</el-button>
      </el-empty>

      <div v-if="filteredSessions.length > 0" class="pagination-wrap">
        <el-pagination
          background
          layout="total, sizes, prev, pager, next"
          :current-page="page"
          :page-size="size"
          :page-sizes="[5, 10, 20]"
          :total="filteredSessions.length"
          @current-change="handlePageChange"
          @size-change="handleSizeChange"
        />
      </div>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { Plus, Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { MessageContactItem, MessageListItem, MessageSessionItem, RawMessageContactItem, RawMessageListItem } from '../types/message'
import { formatDateTime } from '../utils/format'
import {
  buildMessageSessions,
  getMessageAvatarFallback,
  getMessageRoleText,
  normalizeMessageContact,
  normalizeMessageList,
} from '../utils/message'

const router = useRouter()
const loading = ref(false)
const keyword = ref('')
const sessionList = ref<MessageSessionItem[]>([])
const page = ref(1)
const size = ref(10)

const filteredSessions = computed(() => {
  const search = keyword.value.trim().toLowerCase()
  if (!search) {
    return sessionList.value
  }
  return sessionList.value.filter((item) => {
    return (
      item.counterpartName.toLowerCase().includes(search) ||
      item.counterpartUsername.toLowerCase().includes(search) ||
      item.lastMessage.toLowerCase().includes(search)
    )
  })
})

const pagedSessions = computed(() => {
  const start = (page.value - 1) * size.value
  return filteredSessions.value.slice(start, start + size.value)
})

async function loadSessions(): Promise<void> {
  loading.value = true
  try {
    const [contactsResponse, inboxResponse, outboxResponse] = await Promise.all([
      request.get<never, ApiResponse<RawMessageContactItem[]>>('/api/messages/contacts'),
      request.get<never, ApiResponse<RawMessageListItem[]>>('/api/messages/inbox'),
      request.get<never, ApiResponse<RawMessageListItem[]>>('/api/messages/outbox'),
    ])

    const contacts: MessageContactItem[] = Array.isArray(contactsResponse.data)
      ? contactsResponse.data.map(normalizeMessageContact)
      : []
    const inbox: MessageListItem[] = Array.isArray(inboxResponse.data) ? inboxResponse.data.map(normalizeMessageList) : []
    const outbox: MessageListItem[] = Array.isArray(outboxResponse.data) ? outboxResponse.data.map(normalizeMessageList) : []
    sessionList.value = buildMessageSessions(contacts, inbox, outbox)
    if ((page.value - 1) * size.value >= filteredSessions.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(filteredSessions.value.length / size.value))
    }
  } catch (_error) {
    sessionList.value = []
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

function goContacts(): void {
  void router.push('/messages/contacts')
}

function goChat(item: MessageSessionItem): void {
  void router.push({
    name: 'message-chat',
    params: { counterpartId: item.counterpartId },
    query: {
      name: item.counterpartName,
      username: item.counterpartUsername,
      role: item.counterpartRole,
      avatarUrl: item.counterpartAvatarUrl,
    },
  })
}

onMounted(() => {
  void loadSessions()
})

watch(keyword, () => {
  page.value = 1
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
  width: 280px;
}

.name-cell {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.session-cell {
  display: flex;
  align-items: center;
  gap: 10px;
}

.primary-text {
  font-weight: 600;
  color: #1f2937;
}

.secondary-text {
  color: #6b7280;
  font-size: 13px;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}
</style>
