export interface UserInfo {
  id?: string;
  userId?: string;
  username?: string;
  role?: string;
  realName?: string;
  nickname?: string;
  phone?: string;
  email?: string;
  avatarUrl?: string;
}

export interface HttpResponse {
  code: number;
  message?: string;
  data?: Object | string | null | UserInfo[];
}

export interface LoginPayload {
  username: string;
  password: string;
}

export interface RegisterPayload {
  username: string;
  password: string;
  realName: string;
  phone?: string;
  email?: string;
  classId: string;
}

export interface RegisterResultItem {
  userId: string;
  username: string;
  realName: string;
  role: string;
}

export interface ApiResult<T> {
  code: number;
  message?: string;
  data?: T | null;
}

export interface PageResult<T> {
  total: number;
  page: number;
  size: number;
  records: T[];
}

export interface AdminUserItem {
  id: string;
  username: string;
  realName: string;
  role: string;
  phone?: string;
  status: number;
  createTime?: string;
}

export interface AdminUserCreatePayload {
  username: string;
  password: string;
  realName: string;
  role: string;
  phone?: string;
  status: number;
}

export interface AdminUserUpdatePayload {
  realName: string;
  phone?: string;
  role: string;
  status: number;
}

export interface ClassInfo {
  id?: string;
  className?: string;
  teacherId?: string;
  teacherName?: string;
  studentCount?: number;
  createTime?: string;
}

export interface AdminClassItem {
  id: string;
  className: string;
  teacherId: string;
  teacherName?: string;
  studentCount: number;
  createTime?: string;
}

export interface AdminClassPayload {
  className: string;
  teacherId?: string;
}

export interface ClassMemberItem {
  studentId: string;
  username?: string;
  realName?: string;
  role?: string;
  phone?: string;
  email?: string;
  status?: number;
  joinTime?: string;
}

export interface ChapterResourceItem {
  id?: string;
  chapterId?: string;
  resourceType?: string;
  title?: string;
  resourceUrl?: string;
  resourceDesc?: string;
  sortNo?: number;
  currentSeconds?: number;
  durationSeconds?: number;
  progressPercent?: number;
  progressStatus?: string;
}

export interface ChapterItem {
  id: string;
  title: string;
  content: string;
  sortNo: number;
  teacherId: string;
  resources?: ChapterResourceItem[];
  createTime?: string;
  updateTime?: string;
}

export interface ChapterPayload {
  title: string;
  content: string;
  sortNo: number;
  resources?: ChapterResourceItem[];
}

export interface VideoProgressItem {
  resourceId: string;
  chapterId: string;
  currentSeconds?: number;
  durationSeconds?: number;
  progressPercent?: number;
  status?: string;
  lastWatchTime?: string;
  finishTime?: string;
}

export interface VideoProgressPayload {
  chapterId: string;
  currentSeconds: number;
  durationSeconds: number;
}

export interface RecentVideoProgressItem {
  resourceId?: string;
  chapterId?: string;
  chapterTitle?: string;
  videoTitle?: string;
  resourceUrl?: string;
  resourceDesc?: string;
  currentSeconds?: number;
  durationSeconds?: number;
  progressPercent?: number;
  status?: string;
  lastWatchTime?: string;
}

export interface TeacherClassOptionItem {
  id: string;
  className: string;
}

export interface TeacherAssignmentItem {
  id: string;
  classId: string;
  className?: string;
  chapterId: string;
  chapterTitle?: string;
  teacherId: string;
  title: string;
  content: string;
  startTime?: string;
  endTime?: string;
  status: string;
  createTime?: string;
  submissionCount?: number;
}

export interface TeacherAssignmentPayload {
  classId: string;
  chapterId: string;
  title: string;
  content: string;
  startTime: string;
  endTime: string;
  status: string;
}

export interface TeacherAssignmentSubmissionItem {
  submissionId: string;
  studentId: string;
  studentName?: string;
  username?: string;
  realName?: string;
  phone?: string;
  submitTime?: string;
  score?: string;
  status?: string;
  gradedTime?: string;
}

export interface TeacherAssignmentSubmissionDetailItem {
  submissionId: string;
  assignmentId: string;
  assignmentTitle?: string;
  studentId: string;
  username?: string;
  realName?: string;
  answerContent?: string;
  submitTime?: string;
  score?: string;
  comment?: string;
  gradedBy?: string;
  gradedTime?: string;
  status?: string;
}

export interface TeacherAssignmentGradePayload {
  score: number;
  comment: string;
}

export interface StudentAssignmentItem {
  id: string;
  classId: string;
  className?: string;
  chapterId: string;
  chapterTitle?: string;
  teacherId: string;
  title: string;
  content: string;
  startTime?: string;
  endTime?: string;
  status?: string;
  createTime?: string;
  submitted?: boolean;
  submissionStatus?: string;
  submissionStatusText?: string;
}

export interface StudentAssignmentSubmitPayload {
  answerContent: string;
  imageUrls?: string[];
}

export interface StudentAssignmentSubmissionItem {
  submissionId: string;
  assignmentId: string;
  answerContent?: string;
  imageUrls?: string[];
  submitTime?: string;
  score?: string;
  comment?: string;
  gradedBy?: string;
  gradedTime?: string;
  status?: string;
}

export interface QuestionItem {
  id: string;
  chapterId: string;
  teacherId: string;
  questionType: string;
  stem: string;
  optionA?: string;
  optionB?: string;
  optionC?: string;
  optionD?: string;
  correctAnswer: string;
  analysis: string;
  score: string;
  createTime?: string;
  updateTime?: string;
}

export interface QuestionPayload {
  chapterId: string;
  questionType: string;
  stem: string;
  optionA?: string;
  optionB?: string;
  optionC?: string;
  optionD?: string;
  correctAnswer: string;
  analysis: string;
  score: number;
}

export interface TeacherPaperItem {
  id: string;
  classId: string;
  className?: string;
  teacherId: string;
  title: string;
  paperType: string;
  totalScore?: string;
  status: string;
  startTime?: string;
  endTime?: string;
  createTime?: string;
  questionCount?: number;
}

export interface TeacherPaperPayload {
  classId: string;
  title: string;
  paperType: string;
  startTime: string;
  endTime: string;
}

export interface TeacherPaperQuestionItem {
  paperQuestionId: string;
  sortNo: number;
  questionId: string;
  chapterId: string;
  questionType: string;
  stem: string;
  optionA?: string;
  optionB?: string;
  optionC?: string;
  optionD?: string;
  correctAnswer: string;
  analysis?: string;
  score?: string;
}

export interface TeacherPaperDetailItem {
  id: string;
  classId: string;
  className?: string;
  teacherId: string;
  title: string;
  paperType: string;
  totalScore?: string;
  status: string;
  startTime?: string;
  endTime?: string;
  createTime?: string;
  questions: TeacherPaperQuestionItem[];
}

export interface TeacherPaperQuestionSavePayload {
  questionIds: string[];
}

export interface StudentPaperItem {
  id: string;
  classId: string;
  className?: string;
  title: string;
  durationMinutes?: number;
  totalScore?: string;
  startTime?: string;
  endTime?: string;
  submitted: boolean;
}

export interface StudentPaperQuestionItem {
  questionId: string;
  questionType: string;
  stem: string;
  optionA?: string;
  optionB?: string;
  optionC?: string;
  optionD?: string;
  score?: string;
}

export interface StudentPaperDetailItem {
  id: string;
  title: string;
  durationMinutes?: number;
  totalScore?: string;
  startTime?: string;
  endTime?: string;
  deadlineTime?: string;
  recordStatus?: string;
  questions: StudentPaperQuestionItem[];
}

export interface StudentExamAnswerPayloadItem {
  questionId: string;
  studentAnswer: string;
  imageUrls?: string[];
}

export interface StudentExamSubmitPayload {
  paperId: string;
  answers: StudentExamAnswerPayloadItem[];
}

export interface StudentExamSubmitResultItem {
  recordId: string;
  paperId: string;
  totalScore?: string;
  submitTime?: string;
  status?: string;
}

export interface StudentExamRecordItem {
  recordId: string;
  paperId: string;
  paperTitle?: string;
  durationMinutes?: number;
  totalScore?: string;
  submitTime?: string;
  status?: string;
}

export interface StudentExamAnswerDetailItem {
  questionId: string;
  questionType: string;
  stem: string;
  optionA?: string;
  optionB?: string;
  optionC?: string;
  optionD?: string;
  studentAnswer?: string;
  correctAnswer: string;
  isCorrect: number;
  score?: string;
  questionScore?: string;
  analysis?: string;
  imageUrls?: string[];
  comment?: string;
  gradedBy?: string;
  gradedTime?: string;
}

export interface AssignmentImageUploadItem {
  imageUrl: string;
}

export interface StudentExamRecordDetailItem {
  recordId: string;
  paperId: string;
  paperTitle?: string;
  durationMinutes?: number;
  paperTotalScore?: string;
  totalScore?: string;
  submitTime?: string;
  status?: string;
  answers: StudentExamAnswerDetailItem[];
}

export interface TeacherExamPaperResultItem {
  paperId: string;
  classId: string;
  className?: string;
  title: string;
  paperType: string;
  status: string;
  totalScore?: string;
  startTime?: string;
  endTime?: string;
  participantCount: number;
  averageScore?: string;
  maxScore?: string;
  minScore?: string;
}

export interface TeacherExamStudentRecordItem {
  recordId: string;
  studentId?: string;
  studentName?: string;
  username?: string;
  realName?: string;
  totalScore?: string;
  paperTotalScore?: string;
  submitTime?: string;
}

export interface TeacherExamPaperResultDetailItem {
  paperId: string;
  classId: string;
  className?: string;
  title: string;
  paperType: string;
  status: string;
  totalScore?: string;
  startTime?: string;
  endTime?: string;
  participantCount: number;
  averageScore?: string;
  maxScore?: string;
  minScore?: string;
  records: TeacherExamStudentRecordItem[];
}

export interface TeacherExamAnswerDetailItem {
  questionId: string;
  questionType: string;
  stem: string;
  studentAnswer?: string;
  correctAnswer: string;
  correct: boolean;
  score?: string;
  analysis?: string;
}

export interface TeacherExamRecordDetailItem {
  recordId: string;
  paperId: string;
  studentName?: string;
  paperTitle?: string;
  paperType?: string;
  paperTotalScore?: string;
  studentId?: string;
  username?: string;
  realName?: string;
  totalScore?: string;
  submitTime?: string;
  answers: TeacherExamAnswerDetailItem[];
}

export interface TeacherExamStatisticsItem {
  paperId: string;
  paperTitle?: string;
  submitCount: number;
  averageScore?: string;
  maxScore?: string;
  minScore?: string;
}

export interface ForumPostItem {
  postId: string;
  title: string;
  postType: string;
  contentSummary?: string;
  userName?: string;
  userAvatarUrl?: string;
  createTime?: string;
  replyCount: number;
}

export interface ForumPostDetailItem {
  postId: string;
  title: string;
  postType: string;
  content: string;
  userId: string;
  userName?: string;
  userAvatarUrl?: string;
  createTime?: string;
  updateTime?: string;
  replyCount: number;
}

export interface ForumReplyItem {
  replyId: string;
  postId: string;
  userId: string;
  userName?: string;
  userAvatarUrl?: string;
  content: string;
  createTime?: string;
}

export interface ForumPostPayload {
  title: string;
  postType: string;
  content: string;
}

export interface ForumReplyPayload {
  content: string;
}

export interface MessageContactItem {
  userId: string;
  username?: string;
  realName?: string;
  role?: string;
  avatarUrl?: string;
}

export interface MessageListItem {
  id: string;
  senderId: string;
  senderRealName?: string;
  senderAvatarUrl?: string;
  receiverId: string;
  receiverRealName?: string;
  receiverAvatarUrl?: string;
  title: string;
  contentSummary?: string;
  sendTime?: string;
  isRead?: number;
}

export interface MessageDetailItem {
  id: string;
  senderId: string;
  senderRealName?: string;
  senderAvatarUrl?: string;
  senderRole?: string;
  receiverId: string;
  receiverRealName?: string;
  receiverAvatarUrl?: string;
  receiverRole?: string;
  title: string;
  content: string;
  sendTime?: string;
  isRead?: number;
}

export interface MessageSendPayload {
  receiverId: string;
  title: string;
  content: string;
}

export interface MessageSessionItem {
  counterpartId: string;
  counterpartName?: string;
  counterpartRole?: string;
  counterpartAvatarUrl?: string;
  lastMessage?: string;
  lastTime?: string;
  unreadCount: number;
  messageIds?: string[];
}

export interface MessageChatItem {
  id: string;
  senderId: string;
  senderRealName?: string;
  senderAvatarUrl?: string;
  receiverId: string;
  receiverRealName?: string;
  receiverAvatarUrl?: string;
  content: string;
  sendTime?: string;
}

export interface UserMeItem {
  userId: string;
  username: string;
  realName?: string;
  nickname?: string;
  role?: string;
  phone?: string;
  email?: string;
  avatarUrl?: string;
}

export interface UpdateProfilePayload {
  realName: string;
  nickname?: string;
  phone?: string;
  email?: string;
}

export interface ChangePasswordPayload {
  oldPassword: string;
  newPassword: string;
}

export interface HomeModuleItem {
  id: string;
  title: string;
  subtitle: string;
  route: string;
  badge: string;
  bgColor: string;
  accentColor: string;
  icon: Resource;
}
