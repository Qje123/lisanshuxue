export interface TeacherChapterItem {
  id: string
  title: string
  content: string
  sortNo: number
  teacherId: string
  videoTitle?: string
  videoUrl?: string
  videoDesc?: string
  createTime: string
  updateTime: string
}

export interface TeacherChapterPayload {
  title: string
  content: string
  sortNo: number
  videoTitle?: string
  videoUrl?: string
  videoDesc?: string
}
