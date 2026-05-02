export interface TeacherExamStatisticsItem {
  paperId: string
  paperTitle: string
  submitCount: number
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
}

export interface TeacherExamAnswerDetailItem {
  questionId: string
  questionType: 'SINGLE' | 'JUDGE'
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
}

export interface TeacherExamRecordDetailItem {
  recordId: string
  paperId: string
  studentName: string
  paperTitle: string
  totalScore: string
  paperTotalScore: string
  submitTime: string
  answers: TeacherExamAnswerDetailItem[]
}
