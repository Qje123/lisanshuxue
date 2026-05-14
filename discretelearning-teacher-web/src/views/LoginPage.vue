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
	        <div class="register-entry">
	          <el-link type="primary" :underline="false" @click="showRegisterDialog = true">
	            教师邀请码注册
	          </el-link>
	        </div>
	      </el-form>
	    </div>

	    <el-dialog
	      v-model="showRegisterDialog"
	      title="教师注册"
	      width="420px"
	      class="teacher-register-dialog"
	      @closed="resetRegisterForm"
	    >
	      <el-form :model="registerForm" label-position="top" @submit.prevent="handleTeacherRegister">
	        <el-form-item label="账号">
	          <el-input v-model="registerForm.username" placeholder="请输入账号" />
	        </el-form-item>
	        <el-form-item label="密码">
	          <el-input v-model="registerForm.password" type="password" show-password placeholder="请输入密码" />
	        </el-form-item>
	        <el-form-item label="姓名">
	          <el-input v-model="registerForm.realName" placeholder="请输入姓名" />
	        </el-form-item>
	        <el-form-item label="手机号">
	          <el-input v-model="registerForm.phone" placeholder="选填" />
	        </el-form-item>
	        <el-form-item label="邮箱">
	          <el-input v-model="registerForm.email" placeholder="选填" />
	        </el-form-item>
	        <el-form-item label="教师邀请码">
	          <el-input v-model="registerForm.teacherInviteCode" placeholder="请输入教师邀请码" />
	        </el-form-item>
	      </el-form>

	      <template #footer>
	        <el-button @click="showRegisterDialog = false">取消</el-button>
	        <el-button type="primary" :loading="registerLoading" @click="handleTeacherRegister">
	          注册
	        </el-button>
	      </template>
	    </el-dialog>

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
import type { ApiResponse, LoginRequest, LoginResponse, RegisterResponse, TeacherRegisterRequest } from '../types/auth'

const router = useRouter()
const authStore = useAuthStore()
const loading = ref(false)
const registerLoading = ref(false)
const showRegisterDialog = ref(false)

const form = reactive<LoginRequest>({
  username: '',
  password: '',
})

const registerForm = reactive<TeacherRegisterRequest>({
  username: '',
  password: '',
  realName: '',
  phone: '',
  email: '',
  role: 'TEACHER',
  teacherInviteCode: '',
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

async function handleTeacherRegister(): Promise<void> {
  const username = registerForm.username.trim()
  const password = registerForm.password.trim()
  const realName = registerForm.realName.trim()
  const phone = registerForm.phone?.trim() ?? ''
  const email = registerForm.email?.trim() ?? ''
  const teacherInviteCode = registerForm.teacherInviteCode.trim()

  if (username.length < 4) {
    ElMessage.warning('账号至少4位')
    return
  }
  if (password.length < 6) {
    ElMessage.warning('密码至少6位')
    return
  }
  if (!realName) {
    ElMessage.warning('请输入姓名')
    return
  }
  if (phone && !/^1\d{10}$/.test(phone)) {
    ElMessage.warning('手机号格式不正确')
    return
  }
  if (email && !/^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/.test(email)) {
    ElMessage.warning('邮箱格式不正确')
    return
  }
  if (!teacherInviteCode) {
    ElMessage.warning('请输入教师邀请码')
    return
  }

  registerLoading.value = true
  try {
    const payload: TeacherRegisterRequest = {
      username,
      password,
      realName,
      phone,
      email,
      role: 'TEACHER',
      teacherInviteCode,
    }
    const response = await request.post<never, ApiResponse<RegisterResponse>>('/api/auth/register', payload)
    if (response.code !== 200) {
      ElMessage.error(response.message || '注册失败')
      return
    }

    form.username = username
    form.password = password
    showRegisterDialog.value = false
    ElMessage.success('注册成功，请登录')
  } catch (_error) {
    // error message handled by axios interceptor
  } finally {
    registerLoading.value = false
  }
}

function resetRegisterForm(): void {
  registerForm.username = ''
  registerForm.password = ''
  registerForm.realName = ''
  registerForm.phone = ''
  registerForm.email = ''
  registerForm.teacherInviteCode = ''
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

.register-entry {
  margin-top: 16px;
  text-align: center;
}

:deep(.teacher-register-dialog .el-dialog) {
  border-radius: 6px;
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
