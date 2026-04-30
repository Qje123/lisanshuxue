<template>
  <div class="login-page">
    <div class="login-panel">
      <div class="panel-header">
        <h1>教师后台登录</h1>
      </div>

      <el-form :model="form" label-position="top" @submit.prevent="handleLogin">
        <el-form-item label="账号">
          <el-input v-model="form.username" placeholder="请输入教师账号" size="large" />
        </el-form-item>
        <el-form-item label="密码">
          <el-input
            v-model="form.password"
            type="password"
            show-password
            placeholder="请输入密码"
            size="large"
            @keyup.enter="handleLogin"
          />
        </el-form-item>
        <el-button type="primary" size="large" class="login-btn" :loading="loading" @click="handleLogin">
          登录
        </el-button>
      </el-form>
    </div>
  </div>
</template>

<script setup lang="ts">
import { reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import request from '../utils/request'
import { useAuthStore } from '../stores/auth'
import type { ApiResponse, LoginRequest, LoginResponse } from '../types/auth'

const router = useRouter()
const authStore = useAuthStore()
const loading = ref(false)

const form = reactive<LoginRequest>({
  username: '',
  password: '',
})

async function handleLogin(): Promise<void> {
  if (!form.username.trim() || !form.password.trim()) {
    ElMessage.warning('请输入账号和密码')
    return
  }

  loading.value = true
  try {
    const response = await request.post<never, ApiResponse<LoginResponse>>('/api/auth/login', form)
    if (response.code !== 200) {
      ElMessage.error(response.message || '登录失败')
      return
    }

    if (response.data.role !== 'TEACHER') {
      ElMessage.error('当前账号不是教师账号，无法进入教师后台')
      return
    }

    authStore.setAuth({
      ...response.data,
      userId: String(response.data.userId),
    })
    ElMessage.success('登录成功')
    await router.replace('/dashboard')
  } catch (_error) {
    // error message handled by axios interceptor
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.login-page {
  position: relative;
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 24px;
  background: #f3f5f8;
}

.login-panel {
  position: relative;
  width: 100%;
  max-width: 400px;
  padding: 36px 32px 30px;
  border: 1px solid #e4e7ed;
  border-radius: 12px;
  background: #ffffff;
  box-shadow: 0 8px 24px rgba(15, 23, 42, 0.06);
}

.panel-header {
  margin-bottom: 24px;
  text-align: center;
}

.panel-header h1 {
  margin: 0;
  color: #303133;
  font-size: 28px;
  font-weight: 700;
  letter-spacing: 0;
}

:deep(.el-form-item__label) {
  color: #606266;
  font-weight: 500;
}

:deep(.el-input__wrapper) {
  border-radius: 6px;
  box-shadow: 0 0 0 1px #dcdfe6 inset;
}

:deep(.el-input__wrapper.is-focus) {
  box-shadow: 0 0 0 1px #409eff inset;
}

.login-btn {
  width: 100%;
  margin-top: 6px;
  height: 42px;
  border-radius: 6px;
  font-weight: 600;
}
</style>
