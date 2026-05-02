<template>
  <div class="login-container">
    <div class="login-box">
      <div class="login-header">
        <h2 class="sys-title">离散数学学习平台</h2>
        <p class="sys-subtitle">教师后台登录</p>
      </div>

      <el-form :model="form" class="login-form" @submit.prevent="handleLogin">
        <el-form-item>
          <el-input
            v-model="form.username"
            :prefix-icon="User"
            placeholder="请输入账号"
            size="large"
          />
        </el-form-item>
        
        <el-form-item>
          <el-input
            v-model="form.password"
            :prefix-icon="Lock"
            type="password"
            show-password
            placeholder="请输入密码"
            size="large"
            @keyup.enter="handleLogin"
          />
        </el-form-item>

        <el-button type="primary" size="large" class="login-btn" :loading="loading" @click="handleLogin">
          登 录
        </el-button>
      </el-form>
    </div>

    <div class="login-footer">
      <p>建议使用 Chrome、Edge 等现代浏览器访问</p>
      <p>Copyright © 2024 离散数学教学平台 All Rights Reserved.</p>
    </div>
  </div>
</template>

<script setup lang="ts">
import { reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { Lock, User } from '@element-plus/icons-vue'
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
.login-container {
  position: relative;
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  /* 经典的中后台深色背景，给人稳定、专业的真实感 */
  background-color: #2d3a4b;
}

.login-box {
  width: 420px;
  max-width: 90%;
  padding: 40px 35px;
  background: #ffffff;
  /* 克制的圆角和阴影，没有浮夸的毛玻璃效果 */
  border-radius: 6px;
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.15);
}

.login-header {
  text-align: center;
  margin-bottom: 30px;
}

.sys-title {
  margin: 0 0 10px;
  font-size: 26px;
  color: #303133;
  font-weight: 600;
  letter-spacing: 1px;
}

.sys-subtitle {
  margin: 0;
  font-size: 15px;
  color: #909399;
}

.login-form {
  margin-top: 20px;
}

.login-btn {
  width: 100%;
  margin-top: 10px;
  font-size: 16px;
  letter-spacing: 4px;
  border-radius: 4px;
}

.login-footer {
  position: absolute;
  bottom: 20px;
  width: 100%;
  text-align: center;
  color: #8a94a6;
  font-size: 13px;
  line-height: 1.8;
}

.login-footer p {
  margin: 0;
}

:deep(.el-input__wrapper) {
  border-radius: 4px;
}
</style>
