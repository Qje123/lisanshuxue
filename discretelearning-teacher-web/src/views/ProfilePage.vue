<template>
  <div class="profile-page">
    <el-row :gutter="20">
      <el-col :xs="24" :lg="14">
        <el-card shadow="never" class="panel-card">
          <template #header>
            <div class="card-header">
              <div>
                <h3>个人信息</h3>
                <p>编辑当前教师账号资料</p>
              </div>
              <div class="header-actions">
                <el-button :loading="profileLoading" @click="loadProfile">刷新</el-button>
                <el-button type="primary" :loading="profileSubmitting" @click="handleSaveProfile">保存资料</el-button>
              </div>
            </div>
          </template>

          <el-form
            ref="profileFormRef"
            :model="profileForm"
            :rules="profileRules"
            label-position="top"
            @submit.prevent="handleSaveProfile"
          >
            <el-row :gutter="16">
              <el-col :xs="24" :md="12">
                <el-form-item label="账号">
                  <el-input :model-value="profile.username" disabled />
                </el-form-item>
              </el-col>
              <el-col :xs="24" :md="12">
                <el-form-item label="角色">
                  <el-input :model-value="getRoleLabel(profile.role)" disabled />
                </el-form-item>
              </el-col>
              <el-col :xs="24" :md="12">
                <el-form-item label="姓名" prop="realName">
                  <el-input v-model="profileForm.realName" maxlength="50" placeholder="请输入姓名" />
                </el-form-item>
              </el-col>
              <el-col :xs="24" :md="12">
                <el-form-item label="手机号" prop="phone">
                  <el-input v-model="profileForm.phone" maxlength="11" placeholder="请输入手机号" />
                </el-form-item>
              </el-col>
              <el-col :xs="24" :md="12">
                <el-form-item label="邮箱" prop="email">
                  <el-input v-model="profileForm.email" maxlength="100" placeholder="请输入邮箱" />
                </el-form-item>
              </el-col>
              <el-col :xs="24">
                <el-form-item label="用户ID">
                  <el-input :model-value="profile.userId" disabled />
                </el-form-item>
              </el-col>
            </el-row>
          </el-form>
        </el-card>
      </el-col>

      <el-col :xs="24" :lg="10">
        <el-card shadow="never" class="panel-card">
          <template #header>
            <div class="card-header">
              <div>
                <h3>修改密码</h3>
                <p>修改当前教师账号登录密码</p>
              </div>
            </div>
          </template>

          <el-form
            ref="passwordFormRef"
            :model="passwordForm"
            :rules="passwordRules"
            label-position="top"
            @submit.prevent="handleChangePassword"
          >
            <el-form-item label="当前密码" prop="oldPassword">
              <el-input v-model="passwordForm.oldPassword" type="password" show-password placeholder="请输入当前密码" />
            </el-form-item>
            <el-form-item label="新密码" prop="newPassword">
              <el-input v-model="passwordForm.newPassword" type="password" show-password placeholder="请输入新密码" />
            </el-form-item>
            <el-form-item label="确认新密码" prop="confirmPassword">
              <el-input
                v-model="passwordForm.confirmPassword"
                type="password"
                show-password
                placeholder="请再次输入新密码"
                @keyup.enter="handleChangePassword"
              />
            </el-form-item>
            <el-button type="primary" class="submit-btn" :loading="submitting" @click="handleChangePassword">
              保存新密码
            </el-button>
          </el-form>
        </el-card>
      </el-col>
    </el-row>
  </div>
</template>

<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import type { FormInstance, FormRules } from 'element-plus'
import request from '../utils/request'
import { useAuthStore } from '../stores/auth'
import type { ApiResponse, ChangePasswordPayload, UpdateProfilePayload, UserProfile } from '../types/auth'

interface PasswordFormState extends ChangePasswordPayload {
  confirmPassword: string
}

interface ProfileFormState {
  realName: string
  phone: string
  email: string
}

const authStore = useAuthStore()
const profileLoading = ref(false)
const profileSubmitting = ref(false)
const submitting = ref(false)
const profileFormRef = ref<FormInstance>()
const passwordFormRef = ref<FormInstance>()

const profile = reactive<UserProfile>({
  userId: '',
  username: '',
  realName: '',
  role: '',
  phone: '',
  email: '',
})

const profileForm = reactive<ProfileFormState>({
  realName: '',
  phone: '',
  email: '',
})

const passwordForm = reactive<PasswordFormState>({
  oldPassword: '',
  newPassword: '',
  confirmPassword: '',
})

const validateConfirmPassword = (_rule: object, value: string, callback: (error?: Error) => void): void => {
  if (!value) {
    callback(new Error('请再次输入新密码'))
    return
  }
  if (value !== passwordForm.newPassword) {
    callback(new Error('两次输入的新密码不一致'))
    return
  }
  callback()
}

const passwordRules: FormRules<PasswordFormState> = {
  oldPassword: [{ required: true, message: '请输入当前密码', trigger: 'blur' }],
  newPassword: [
    { required: true, message: '请输入新密码', trigger: 'blur' },
    { min: 6, max: 32, message: '新密码长度需为 6-32 位', trigger: 'blur' },
  ],
  confirmPassword: [{ validator: validateConfirmPassword, trigger: 'blur' }],
}

const profileRules: FormRules<ProfileFormState> = {
  realName: [
    { required: true, message: '请输入姓名', trigger: 'blur' },
    { min: 1, max: 50, message: '姓名长度不能超过 50 个字符', trigger: 'blur' },
  ],
  phone: [
    {
      validator: (_rule: object, value: string, callback: (error?: Error) => void): void => {
        const phone = value.trim()
        if (!phone || /^1\d{10}$/.test(phone)) {
          callback()
          return
        }
        callback(new Error('请输入正确的手机号'))
      },
      trigger: 'blur',
    },
  ],
  email: [
    {
      validator: (_rule: object, value: string, callback: (error?: Error) => void): void => {
        const email = value.trim()
        if (!email || /^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/.test(email)) {
          callback()
          return
        }
        callback(new Error('请输入正确的邮箱'))
      },
      trigger: 'blur',
    },
  ],
}

function getRoleLabel(role: string): string {
  if (role === 'TEACHER') {
    return '教师'
  }
  if (role === 'STUDENT') {
    return '学生'
  }
  if (role === 'ADMIN') {
    return '管理员'
  }
  return role || '-'
}

async function loadProfile(): Promise<void> {
  profileLoading.value = true
  try {
    const response = await request.get<never, ApiResponse<UserProfile>>('/api/auth/me')
    const nextProfile: UserProfile = {
      userId: String(response.data.userId ?? ''),
      username: response.data.username ?? '',
      realName: response.data.realName ?? '',
      role: response.data.role ?? '',
      phone: response.data.phone ?? '',
      email: response.data.email ?? '',
    }

    Object.assign(profile, nextProfile)
    profileForm.realName = nextProfile.realName
    profileForm.phone = nextProfile.phone ?? ''
    profileForm.email = nextProfile.email ?? ''
    profileFormRef.value?.clearValidate()
    authStore.updateUser(nextProfile)
  } finally {
    profileLoading.value = false
  }
}

async function handleSaveProfile(): Promise<void> {
  if (!profileFormRef.value) {
    return
  }

  const valid = await profileFormRef.value.validate().catch(() => false)
  if (!valid) {
    return
  }

  profileSubmitting.value = true
  try {
    const payload: UpdateProfilePayload = {
      realName: profileForm.realName.trim(),
      phone: profileForm.phone.trim(),
      email: profileForm.email.trim(),
    }
    const response = await request.put<never, ApiResponse<UserProfile>>('/api/auth/me', payload)
    if (response.code !== 200) {
      ElMessage.error(response.message || '保存资料失败')
      return
    }

    const nextProfile: UserProfile = {
      userId: String(response.data.userId ?? ''),
      username: response.data.username ?? '',
      realName: response.data.realName ?? '',
      role: response.data.role ?? '',
      phone: response.data.phone ?? '',
      email: response.data.email ?? '',
    }
    Object.assign(profile, nextProfile)
    profileForm.realName = nextProfile.realName
    profileForm.phone = nextProfile.phone ?? ''
    profileForm.email = nextProfile.email ?? ''
    authStore.updateUser(nextProfile)
    ElMessage.success('个人资料已保存')
  } finally {
    profileSubmitting.value = false
  }
}

function resetPasswordForm(): void {
  passwordForm.oldPassword = ''
  passwordForm.newPassword = ''
  passwordForm.confirmPassword = ''
  passwordFormRef.value?.clearValidate()
}

async function handleChangePassword(): Promise<void> {
  if (!passwordFormRef.value) {
    return
  }

  const valid = await passwordFormRef.value.validate().catch(() => false)
  if (!valid) {
    return
  }

  submitting.value = true
  try {
    const payload: ChangePasswordPayload = {
      oldPassword: passwordForm.oldPassword.trim(),
      newPassword: passwordForm.newPassword.trim(),
    }
    const response = await request.put<never, ApiResponse<null>>('/api/auth/password', payload)
    if (response.code !== 200) {
      ElMessage.error(response.message || '修改密码失败')
      return
    }

    ElMessage.success('密码修改成功')
    resetPasswordForm()
  } finally {
    submitting.value = false
  }
}

onMounted(() => {
  void loadProfile()
})
</script>

<style scoped>
.profile-page {
  display: flex;
  flex-direction: column;
  gap: 20px;
}

.panel-card {
  border: 1px solid #ebeef5;
}

.card-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
}

.header-actions {
  display: flex;
  align-items: center;
  gap: 12px;
}

.card-header h3 {
  margin: 0;
  font-size: 18px;
  color: #303133;
}

.card-header p {
  margin: 6px 0 0;
  color: #909399;
  font-size: 13px;
}

.submit-btn {
  width: 100%;
  margin-top: 8px;
}
</style>
