export type QuestionType = 'SINGLE' | 'JUDGE' | 'BLANK' | 'SUBJECTIVE'
export type QuestionDifficulty = 'EASY' | 'MEDIUM' | 'HARD'

export interface TeacherQuestionItem {
  id: string
  chapterId: string
  teacherId: string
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
  createTime: string
  updateTime: string
}

export interface TeacherQuestionPayload {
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
  score?: number
}

export interface TeacherQuestionImportResult {
  totalCount: number
  successCount: number
  failureCount: number
  failureMessages: string[]
}
