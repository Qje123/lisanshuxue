import type { QuestionDifficulty, QuestionType } from './question'

export interface TeacherPaperItem {
  id: string
  classId: string
  className: string
  teacherId: string
  title: string
  durationMinutes: number
  totalScore: string
  status: 'DRAFT' | 'PUBLISHED' | 'CANCELLED'
  startTime: string
  endTime: string
  createTime: string
  questionCount: number
  hasExamRecord: boolean
}

export interface TeacherPaperDetailItem extends TeacherPaperItem {
  questions: TeacherPaperQuestionItem[]
}

export interface TeacherPaperQuestionItem {
  paperQuestionId: string
  sortNo: number
  questionId: string
  chapterId: string
  questionType: QuestionType
  difficulty: QuestionDifficulty
  stem: string
  optionA: string
  optionB: string
  optionC: string
  optionD: string
  correctAnswer: string
  analysis: string
  score: string
}

export interface TeacherPaperCreatePayload {
  classIds: string[]
  title: string
  durationMinutes: number
  startTime: string
  endTime: string
}

export interface TeacherPaperUpdatePayload {
  classId: string
  title: string
  durationMinutes: number
  startTime: string
  endTime: string
}
