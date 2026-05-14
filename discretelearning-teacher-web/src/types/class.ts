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
  email: string
  joinTime: string
  progressPercent?: number
  finishedChapterCount?: number
  totalChapterCount?: number
  finishedVideoCount?: number
  totalVideoCount?: number
  lastStudyTime?: string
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

export interface TeacherVideoLearningProgressItem {
  resourceId: string
  title: string
  sortNo?: number
  currentSeconds: number
  durationSeconds: number
  progressPercent: number
  status: string
}

export interface TeacherChapterLearningProgressItem {
  chapterId: string
  title: string
  sortNo?: number
  progressPercent: number
  status: string
  finishedVideoCount: number
  totalVideoCount: number
  videos: TeacherVideoLearningProgressItem[]
}

export interface TeacherStudentLearningSummaryItem {
  studentId: string
  username: string
  realName: string
  progressPercent: number
  finishedChapterCount: number
  totalChapterCount: number
  finishedVideoCount: number
  totalVideoCount: number
  lastStudyTime?: string | null
}

export interface TeacherClassLearningProgressItem {
  classId: string
  className: string
  averageProgress: number
  studentCount: number
  finishedStudentCount: number
  lowProgressStudentCount: number
  totalChapterCount: number
  totalVideoCount: number
  students: TeacherStudentLearningSummaryItem[]
}

export interface TeacherStudentLearningProgressItem {
  studentId: string
  username: string
  realName: string
  overallProgress: number
  finishedChapterCount: number
  totalChapterCount: number
  finishedVideoCount: number
  totalVideoCount: number
  lastStudyTime?: string | null
  chapters: TeacherChapterLearningProgressItem[]
}
