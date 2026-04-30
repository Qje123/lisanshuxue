export interface TeacherClassItem {
  id: string
  className: string
  teacherId: string
  teacherName: string
  studentCount: number
  createTime: string
}

export interface TeacherClassMemberItem {
  studentId: string
  username: string
  realName: string
  role: string
  phone: string
  status: number | null
  joinTime: string
}

export interface TeacherClassPageResult {
  total: number
  page: number
  size: number
  records: TeacherClassItem[]
}

export interface TeacherClassCreateRequest {
  className: string
}
