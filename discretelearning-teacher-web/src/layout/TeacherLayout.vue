<template>
  <el-container class="layout-shell">
    <el-aside width="220px" class="sidebar">
      <div class="brand">教师后台</div>
      <el-menu :default-active="activeMenu" router class="menu">
        <el-menu-item v-for="item in menuItems" :key="item.path" :index="item.path">
          <el-icon><component :is="item.icon" /></el-icon>
          <span>{{ item.label }}</span>
        </el-menu-item>
      </el-menu>
    </el-aside>

    <el-container>
      <el-header class="layout-header">
        <div class="header-title">{{ currentTitle }}</div>
        <div class="header-right">
          <el-avatar :size="34" :src="authStore.user?.avatarUrl">
            {{ avatarFallback }}
          </el-avatar>
          <span class="welcome-text">你好，{{ authStore.displayName }}</span>
          <el-button type="danger" plain class="header-logout-btn" @click="handleLogout">退出登录</el-button>
        </div>
      </el-header>

      <el-main class="layout-main">
        <router-view />
      </el-main>
    </el-container>
  </el-container>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessageBox } from 'element-plus'
import {
  ChatDotRound,
  Collection,
  Document,
  EditPen,
  Files,
  Histogram,
  House,
  Setting,
  UserFilled,
} from '@element-plus/icons-vue'
import { useAuthStore } from '../stores/auth'

const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()

const menuItems = [
  { path: '/dashboard', label: '教师首页', icon: House },
  { path: '/classes', label: '班级成员管理', icon: UserFilled },
  { path: '/chapters', label: '章节管理', icon: Collection },
  { path: '/assignments', label: '作业管理', icon: EditPen },
  { path: '/questions', label: '题库管理', icon: Document },
  { path: '/papers', label: '试卷管理', icon: Files },
  { path: '/exam-results', label: '考试结果管理', icon: Histogram },
  { path: '/forum', label: '论坛管理', icon: ChatDotRound },
  { path: '/messages', label: '私信交流', icon: ChatDotRound },
  { path: '/profile', label: '个人中心', icon: Setting },
]

const activeMenu = computed(() => {
  const path = String(route.path)
  if (path.startsWith('/messages')) {
    return '/messages'
  }
  if (path.startsWith('/profile')) {
    return '/profile'
  }
  if (path.startsWith('/forum')) {
    return '/forum'
  }
  if (path.startsWith('/classes')) {
    return '/classes'
  }
  if (path.startsWith('/assignments')) {
    return '/assignments'
  }
  if (path.startsWith('/assignment-submissions')) {
    return '/assignments'
  }
  if (path.startsWith('/papers')) {
    return '/papers'
  }
  if (path.startsWith('/exam-results')) {
    return '/exam-results'
  }
  return path
})
const currentTitle = computed(() => String(route.meta.title ?? '教师后台'))
const avatarFallback = computed(() => authStore.displayName.slice(0, 1))

async function handleLogout(): Promise<void> {
  await ElMessageBox.confirm('确认退出当前教师账号吗？', '退出登录', {
    type: 'warning',
    confirmButtonText: '退出',
    cancelButtonText: '取消',
  })

  authStore.logout()
  await router.replace('/login')
}
</script>

<style scoped>
.layout-shell {
  min-height: 100vh;
}

.sidebar {
  background: #0f172a;
  color: #ffffff;
}

.brand {
  height: 60px;
  display: flex;
  align-items: center;
  padding: 0 20px;
  font-size: 20px;
  font-weight: 700;
  border-bottom: 1px solid rgba(255, 255, 255, 0.08);
}

.menu {
  border-right: none;
  background: transparent;
}

.menu :deep(.el-menu-item) {
  color: rgba(255, 255, 255, 0.88);
}

.menu :deep(.el-menu-item.is-active) {
  background: #1677ff;
  color: #ffffff;
}

.layout-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 0 24px;
  background: #ffffff;
  border-bottom: 1px solid #ebeef5;
}

.header-title {
  font-size: 20px;
  font-weight: 600;
  color: #1f2937;
}

.header-right {
  display: flex;
  align-items: center;
  gap: 16px;
}

.welcome-text {
  color: #4b5563;
}

.layout-main {
  background: #f5f7fb;
}
</style>
