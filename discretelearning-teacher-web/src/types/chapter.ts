export interface ChapterResourceItem {
  id?: string
  chapterId?: string
  resourceType: string
  title: string
  resourceUrl: string
  resourceDesc?: string
  sortNo: number
}

export interface TeacherChapterItem {
  id: string
  title: string
  content: string
  sortNo: number
  teacherId: string
  resources?: ChapterResourceItem[]
  createTime: string
  updateTime: string
}

export interface TeacherChapterPayload {
  title: string
  content: string
  sortNo: number
  resources?: ChapterResourceItem[]
}
