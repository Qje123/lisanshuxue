import type { LoginUser } from '../types/auth'

const TOKEN_KEY = 'teacher_web_token'
const USER_KEY = 'teacher_web_user'

export function getToken(): string {
  return localStorage.getItem(TOKEN_KEY) ?? ''
}

export function setToken(token: string): void {
  localStorage.setItem(TOKEN_KEY, token)
}

export function clearToken(): void {
  localStorage.removeItem(TOKEN_KEY)
}

export function getStoredUser(): LoginUser | null {
  const raw = localStorage.getItem(USER_KEY)
  if (!raw) {
    return null
  }

  try {
    return JSON.parse(raw) as LoginUser
  } catch (_error) {
    localStorage.removeItem(USER_KEY)
    return null
  }
}

export function setStoredUser(user: LoginUser): void {
  localStorage.setItem(USER_KEY, JSON.stringify(user))
}

export function clearStoredUser(): void {
  localStorage.removeItem(USER_KEY)
}

export function clearAuthStorage(): void {
  clearToken()
  clearStoredUser()
}
