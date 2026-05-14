import { computed, ref } from 'vue'
import { defineStore } from 'pinia'
import type { LoginResponse, LoginUser, UserProfile } from '../types/auth'
import { clearAuthStorage, getStoredUser, getToken, setStoredUser, setToken } from '../utils/token'

export const useAuthStore = defineStore('auth', () => {
  const token = ref<string>(getToken())
  const user = ref<LoginUser | null>(getStoredUser())

  const isLoggedIn = computed(() => token.value.length > 0)
  const displayName = computed(() => user.value?.nickname || user.value?.realName || user.value?.username || '教师用户')

  function setAuth(payload: LoginResponse): void {
    token.value = payload.token
    user.value = {
      userId: payload.userId,
      username: payload.username,
      realName: payload.realName,
      nickname: payload.nickname,
      role: payload.role,
      avatarUrl: payload.avatarUrl,
    }
    setToken(payload.token)
    setStoredUser(user.value)
  }

  function logout(): void {
    token.value = ''
    user.value = null
    clearAuthStorage()
  }

  function updateUser(profile: UserProfile): void {
    user.value = {
      userId: profile.userId,
      username: profile.username,
      realName: profile.realName,
      nickname: profile.nickname,
      role: profile.role,
      email: profile.email,
      avatarUrl: profile.avatarUrl,
    }
    setStoredUser(user.value)
  }

  return {
    token,
    user,
    isLoggedIn,
    displayName,
    setAuth,
    updateUser,
    logout,
  }
})
