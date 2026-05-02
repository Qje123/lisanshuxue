export interface ApiResponse<T> {
  code: number
  message: string
  data: T
}

export interface LoginRequest {
  username: string
  password: string
}

export interface LoginUser {
  userId: string
  username: string
  realName: string
  role: string
  email?: string
}

export interface LoginResponse extends LoginUser {
  token: string
}

export interface UserProfile {
  userId: string
  username: string
  realName: string
  role: string
  phone?: string
  email?: string
}

export interface UpdateProfilePayload {
  realName: string
  phone?: string
  email?: string
}

export interface ChangePasswordPayload {
  oldPassword: string
  newPassword: string
}
