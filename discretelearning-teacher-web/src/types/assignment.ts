export interface TeacherAssignmentItem {
  id: string
  classId: string
  className: string
  chapterId: string
  chapterTitle: string
  teacherId: string
  title: string
  content: string
  startTime: string
  endTime: string
  status: string
  createTime: string
  submissionCount: number
}

export interface TeacherAssignmentPayload {
  classId: string
  chapterId: string
  title: string
  content: string
  startTime: string
  endTime: string
  status: string
}

export interface TeacherAssignmentSubmissionItem {
  submissionId: string
  studentId: string
  studentName: string
  username: string
  realName: string
  phone: string
  submitTime: string
  score: string
  status: string
  gradedTime: string
}

export interface TeacherAssignmentSubmissionDetailItem {
  submissionId: string
  assignmentId: string
  assignmentTitle: string
  studentId: string
  username: string
  realName: string
  answerContent: string
  imageUrls: string[]
  submitTime: string
  score: string
  comment: string
  gradedBy: string
  gradedTime: string
  status: string
}

export interface TeacherAssignmentGradePayload {
  score: number
  comment: string
}

export interface TeacherClassOptionItem {
  id: string
  className: string
}

export interface TeacherChapterOptionItem {
  id: string
  title: string
}
