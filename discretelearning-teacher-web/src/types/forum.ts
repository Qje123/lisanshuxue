export interface ForumPostListItem {
  postId: string
  title: string
  contentSummary: string
  userName: string
  createTime: string
  replyCount: number
}

export interface ForumPostDetailItem {
  postId: string
  title: string
  content: string
  userId: string
  userName: string
  createTime: string
  updateTime: string
  replyCount: number
}

export interface ForumReplyItem {
  replyId: string
  postId: string
  userId: string
  userName: string
  content: string
  createTime: string
}

export interface ForumReplyPayload {
  content: string
}
