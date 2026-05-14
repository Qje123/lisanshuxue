export type ForumPostType = 'STUDY' | 'HELP' | 'EXAM' | 'EXPERIENCE'

export interface ForumPostTypeOption {
  label: string
  value: ForumPostType
}

export const FORUM_POST_TYPE_OPTIONS: ForumPostTypeOption[] = [
  { label: '学习交流', value: 'STUDY' },
  { label: '问题求助', value: 'HELP' },
  { label: '考试讨论', value: 'EXAM' },
  { label: '经验分享', value: 'EXPERIENCE' },
]

export const FORUM_POST_TYPE_LABELS: Record<ForumPostType, string> = {
  STUDY: '学习交流',
  HELP: '问题求助',
  EXAM: '考试讨论',
  EXPERIENCE: '经验分享',
}

export interface ForumPostListItem {
  postId: string
  title: string
  postType: ForumPostType
  contentSummary: string
  userName: string
  userAvatarUrl: string
  createTime: string
  replyCount: number
}

export interface ForumPostDetailItem {
  postId: string
  title: string
  postType: ForumPostType
  content: string
  userId: string
  userName: string
  userAvatarUrl: string
  createTime: string
  updateTime: string
  replyCount: number
}

export interface ForumReplyItem {
  replyId: string
  postId: string
  userId: string
  userName: string
  userAvatarUrl: string
  content: string
  createTime: string
}

export interface ForumReplyPayload {
  content: string
}
