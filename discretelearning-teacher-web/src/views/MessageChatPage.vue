<template>
  <div class="page-card">
    <div class="page-header">
      <div class="page-header-main">
        <div class="title-row">
          <el-button class="back-link" link type="primary" @click="goBack">返回会话列表</el-button>
          <div class="title-center">
            <el-avatar :size="34" :src="counterpartAvatarUrl">{{ getMessageAvatarFallback(counterpartName) }}</el-avatar>
            <h2>{{ counterpartName }}</h2>
            <el-tag v-if="counterpartRole" size="small" type="info">{{ getMessageRoleText(counterpartRole) }}</el-tag>
          </div>
        </div>
        
      </div>
      <div class="page-actions">
        <el-button :icon="Refresh" @click="loadChatMessages">刷新消息</el-button>
        <el-button type="primary" @click="goContacts">更换联系人</el-button>
      </div>
    </div>

    <el-card shadow="never" class="chat-card">
      <template #header>
        <div class="chat-header">
          <span>聊天记录</span>
          <span class="chat-subtitle">{{ counterpartUsername || '未提供账号' }}</span>
        </div>
      </template>

      <div v-loading="loading" class="chat-body">
        <el-empty v-if="!loading && chatList.length === 0" description="暂无聊天记录，发送第一条消息吧" />

        <div v-else class="chat-list">
          <div
            v-for="item in chatList"
            :key="item.id"
            class="message-row"
            :class="{ 'message-row--self': isSelfMessage(item) }"
          >
            <el-avatar
              v-if="!isSelfMessage(item)"
              class="message-avatar"
              :size="32"
              :src="item.senderAvatarUrl || counterpartAvatarUrl"
            >
              {{ getMessageAvatarFallback(counterpartName) }}
            </el-avatar>
            <div class="message-bubble" :class="{ 'message-bubble--self': isSelfMessage(item) }">
              <div class="message-content">{{ item.content }}</div>
              <div class="message-time">{{ formatDateTime(item.sendTime) }}</div>
            </div>
            <el-avatar
              v-if="isSelfMessage(item)"
              class="message-avatar message-avatar--self"
              :size="32"
              :src="item.senderAvatarUrl || currentUserAvatarUrl"
            >
              {{ getMessageAvatarFallback(authStore.user?.realName || authStore.user?.username) }}
            </el-avatar>
          </div>
        </div>
      </div>
    </el-card>

    <el-card shadow="never" class="composer-card">
      <div class="composer-box">
        <el-input
          v-model="content"
          type="textarea"
          :rows="3"
          maxlength="1000"
          show-word-limit
          placeholder="请输入私信内容"
        />
        <div class="send-actions">
          <el-button type="primary" :loading="sending" @click="handleSend">发送</el-button>
        </div>
      </div>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { Refresh } from '@element-plus/icons-vue'
import request from '../utils/request'
import { useAuthStore } from '../stores/auth'
import type { ApiResponse } from '../types/auth'
import type {
  MessageChatItem,
  MessageDetailItem,
  MessageListItem,
  MessageSendPayload,
  RawMessageDetailItem,
  RawMessageListItem,
} from '../types/message'
import { formatDateTime } from '../utils/format'
import {
  buildMessageChatItems,
  collectCounterpartMessageIds,
  getMessageAvatarFallback,
  getMessageRoleText,
  normalizeMessageDetail,
  normalizeMessageList,
} from '../utils/message'

const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()

const loading = ref(false)
const sending = ref(false)
const chatList = ref<MessageChatItem[]>([])
const content = ref('')
const counterpartId = ref('')
const counterpartName = ref('私信')
const counterpartUsername = ref('')
const counterpartRole = ref('')
const counterpartAvatarUrl = ref('')

const currentUserId = computed(() => authStore.user?.userId ?? '')
const currentUserAvatarUrl = computed(() => authStore.user?.avatarUrl ?? '')
const messageTitle = computed(() => `与${counterpartName.value}的私信`)

function syncRouteState(): void {
  counterpartId.value = String(route.params.counterpartId ?? '')
  counterpartName.value =
    typeof route.query.name === 'string' && route.query.name.trim() ? route.query.name.trim() : '未知用户'
  counterpartUsername.value = typeof route.query.username === 'string' ? route.query.username : ''
  counterpartRole.value = typeof route.query.role === 'string' ? route.query.role : ''
  counterpartAvatarUrl.value = typeof route.query.avatarUrl === 'string' ? route.query.avatarUrl : ''
}

async function loadChatMessages(): Promise<void> {
  if (!counterpartId.value) {
    chatList.value = []
    return
  }

  loading.value = true
  try {
    const [inboxResponse, outboxResponse] = await Promise.all([
      request.get<never, ApiResponse<RawMessageListItem[]>>('/api/messages/inbox'),
      request.get<never, ApiResponse<RawMessageListItem[]>>('/api/messages/outbox'),
    ])

    const inbox: MessageListItem[] = Array.isArray(inboxResponse.data) ? inboxResponse.data.map(normalizeMessageList) : []
    const outbox: MessageListItem[] = Array.isArray(outboxResponse.data) ? outboxResponse.data.map(normalizeMessageList) : []
    const messageIds = collectCounterpartMessageIds(counterpartId.value, inbox, outbox)

    if (messageIds.length === 0) {
      chatList.value = []
      return
    }

    const detailResponses = await Promise.all(
      messageIds.map((id) => request.get<never, ApiResponse<RawMessageDetailItem>>(`/api/messages/${id}`)),
    )
    const details: MessageDetailItem[] = detailResponses
      .map((response) => response.data)
      .filter((item): item is RawMessageDetailItem => Boolean(item))
      .map(normalizeMessageDetail)

    chatList.value = buildMessageChatItems(details)
  } catch (_error) {
    chatList.value = []
  } finally {
    loading.value = false
  }
}

function isSelfMessage(item: MessageChatItem): boolean {
  return item.senderId === currentUserId.value
}

async function handleSend(): Promise<void> {
  if (!counterpartId.value) {
    ElMessage.warning('聊天对象缺失，请返回重试')
    return
  }
  if (!content.value.trim()) {
    ElMessage.warning('聊天对象缺失，请返回重试')
    return
  }

  sending.value = true
  try {
    const payload: MessageSendPayload = {
      receiverId: counterpartId.value,
      title: messageTitle.value,
      content: content.value.trim(),
    }
    const response = await request.post<never, ApiResponse<null>>('/api/messages', payload)
    if (response.code !== 200) {
      ElMessage.error(response.message || '发送消息失败')
      return
    }
    ElMessage.success('消息已发送')
    content.value = ''
    await loadChatMessages()
  } catch (_error) {
    // handled by interceptor
  } finally {
    sending.value = false
  }
}

function goBack(): void {
  void router.push('/messages')
}

function goContacts(): void {
  void router.push('/messages/contacts')
}

watch(
  () => route.fullPath,
  () => {
    syncRouteState()
    void loadChatMessages()
  },
)

onMounted(() => {
  syncRouteState()
  void loadChatMessages()
})
</script>

<style scoped>
.page-card {
  display: flex;
  flex-direction: column;
  gap: 16px;
  height: calc(100vh - 100px);
  min-height: calc(100vh - 100px);
  overflow: hidden;
  box-sizing: border-box;
}

.page-header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 16px;
  flex-shrink: 0;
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
  gap: 8px;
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

.page-actions {
  display: flex;
  gap: 12px;
}

.chat-card {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  overflow: hidden;
}

.chat-card :deep(.el-card__body) {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
}

.chat-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 16px;
}

.chat-subtitle {
  color: #6b7280;
  font-size: 13px;
}

.chat-body {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  padding-right: 4px;
}

.chat-list {
  display: flex;
  flex-direction: column;
  gap: 14px;
}

.message-row {
  display: flex;
  justify-content: flex-start;
  align-items: flex-start;
  gap: 10px;
}

.message-row--self {
  justify-content: flex-end;
}

.message-avatar {
  flex: 0 0 auto;
  margin-top: 2px;
}

.message-bubble {
  max-width: 70%;
  padding: 14px 16px;
  border-radius: 16px;
  background: #f3f4f6;
}

.message-bubble--self {
  background: #1677ff;
  color: #ffffff;
}

.message-content {
  line-height: 1.8;
  white-space: pre-wrap;
  word-break: break-word;
}

.message-time {
  margin-top: 8px;
  font-size: 12px;
  opacity: 0.78;
}

.composer-card {
  flex-shrink: 0;
}

.composer-box {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.send-actions {
  display: flex;
  justify-content: flex-end;
}
</style>
