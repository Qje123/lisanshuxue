<template>
  <div class="page-card">
    <div class="page-header">
      <div class="page-header-main">
        <div class="title-row">
          <el-button class="back-link" link type="primary" @click="goBack">返回会话列表</el-button>
          <div class="title-center">
            <h2>联系人搜索</h2>
          </div>
        </div>
        
      </div>
      <div class="page-actions">
        <el-input
          v-model="keyword"
          placeholder="请输入姓名或账号"`r`n          clearable
          class="search-input"
          @keyup.enter="loadContacts"
        />
        <el-button :icon="Search" type="primary" @click="loadContacts">搜索</el-button>
        <el-button :icon="Refresh" @click="handleReset">重置</el-button>
      </div>
    </div>

    <el-card shadow="never">
      <el-table v-loading="loading" :data="pagedContactList" border empty-text="暂无可联系对象">
        <el-table-column label="姓名" min-width="180">
          <template #default="{ row }">
            <div class="contact-cell">
              <el-avatar :size="32" :src="row.avatarUrl">
                {{ getMessageAvatarFallback(resolveMessageDisplayName(row.realName, row.username)) }}
              </el-avatar>
              <span>{{ row.realName || '-' }}</span>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="username" label="账号" min-width="160" />
        <el-table-column label="角色" width="120" align="center">
          <template #default="{ row }">
            <el-tag size="small" type="info">{{ getMessageRoleText(row.role) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="140" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="goChat(row)">进入聊天</el-button>
          </template>
        </el-table-column>
      </el-table>

      <el-empty v-if="!loading && contactList.length === 0" :description="keyword ? '未找到匹配联系人' : '暂无可联系对象'" />

      <div v-if="contactList.length > 0" class="pagination-wrap">
        <el-pagination
          background
          layout="total, sizes, prev, pager, next"
          :current-page="page"
          :page-size="size"
          :page-sizes="[5, 10, 20]"
          :total="contactList.length"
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
import { Refresh, Search } from '@element-plus/icons-vue'
import request from '../utils/request'
import type { ApiResponse } from '../types/auth'
import type { MessageContactItem, RawMessageContactItem } from '../types/message'
import {
  getMessageAvatarFallback,
  getMessageRoleText,
  normalizeMessageContact,
  resolveMessageDisplayName,
} from '../utils/message'

const router = useRouter()
const loading = ref(false)
const keyword = ref('')
const contactList = ref<MessageContactItem[]>([])
const page = ref(1)
const size = ref(10)

const pagedContactList = computed(() => {
  const start = (page.value - 1) * size.value
  return contactList.value.slice(start, start + size.value)
})

async function loadContacts(): Promise<void> {
  loading.value = true
  try {
    const response = await request.get<never, ApiResponse<RawMessageContactItem[]>>('/api/messages/contacts', {
      params: {
        keyword: keyword.value.trim() || undefined,
      },
    })
    contactList.value = Array.isArray(response.data) ? response.data.map(normalizeMessageContact) : []
    if ((page.value - 1) * size.value >= contactList.value.length && page.value > 1) {
      page.value = Math.max(1, Math.ceil(contactList.value.length / size.value))
    }
  } catch (_error) {
    contactList.value = []
    page.value = 1
  } finally {
    loading.value = false
  }
}

function handleReset(): void {
  keyword.value = ''
  page.value = 1
  void loadContacts()
}

function handlePageChange(nextPage: number): void {
  page.value = nextPage
}

function handleSizeChange(nextSize: number): void {
  size.value = nextSize
  page.value = 1
}

function goBack(): void {
  void router.push('/messages')
}

function goChat(item: MessageContactItem): void {
  void router.push({
    name: 'message-chat',
    params: { counterpartId: item.userId },
    query: {
      name: resolveMessageDisplayName(item.realName, item.username),
      username: item.username,
      role: item.role,
      avatarUrl: item.avatarUrl,
    },
  })
}

onMounted(() => {
  void loadContacts()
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

.page-actions {
  display: flex;
  gap: 12px;
}

.search-input {
  width: 280px;
}

.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 20px;
}

.contact-cell {
  display: flex;
  align-items: center;
  gap: 10px;
}
</style>



