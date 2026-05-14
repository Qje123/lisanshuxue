export interface ApiResponse<T> {
  code: number
  message: string
  data: T
}

export interface LoginRequest {
  username: string
  password: string
}

export interface TeacherRegisterRequest {
  username: string
  password: string
  realName: string
  phone?: string
  email?: string
  role: 'TEACHER'
  teacherInviteCode: string
}

export interface RegisterResponse {
  userId: string
  username: string
  realName: string
  role: string
}

export interface LoginUser {
  userId: string
  username: string
  realName: string
  nickname?: string
  role: string
  email?: string
  avatarUrl?: string
}

export interface LoginResponse extends LoginUser {
  token: string
}

export interface UserProfile {
  userId: string
  username: string
  realName: string
  nickname?: string
  role: string
  phone?: string
  email?: string
  avatarUrl?: string
}

export interface UpdateProfilePayload {
  realName: string
  nickname?: string
  phone?: string
  email?: string
}

export interface ChangePasswordPayload {
  oldPassword: string
  newPassword: string
}
