import type { QuestionType } from './question'

export type ExamRecordStatus = 'SUBMITTED' | 'GRADED'

export interface TeacherExamStatisticsItem {
  paperId: string
  paperTitle: string
  submitCount: number
  gradedCount: number
  pendingCount: number
  averageScore: string
  maxScore: string
  minScore: string
}

export interface TeacherExamRecordItem {
  recordId: string
  studentId: string
  studentName: string
  totalScore: string
  paperTotalScore: string
  submitTime: string
  status: ExamRecordStatus
}

export interface TeacherExamAnswerDetailItem {
  questionId: string
  questionType: QuestionType
  stem: string
  optionA: string
  optionB: string
  optionC: string
  optionD: string
  studentAnswer: string
  correctAnswer: string
  isCorrect: number
  score: string
  questionScore: string
  analysis: string
  imageUrls: string[]
  comment: string
  gradedBy: string
  gradedTime: string
}

export interface TeacherExamRecordDetailItem {
  recordId: string
  paperId: string
  studentName: string
  paperTitle: string
  totalScore: string
  paperTotalScore: string
  submitTime: string
  status: ExamRecordStatus
  answers: TeacherExamAnswerDetailItem[]
}

export interface TeacherExamAnswerGradePayload {
  questionId: string
  score: number
}
