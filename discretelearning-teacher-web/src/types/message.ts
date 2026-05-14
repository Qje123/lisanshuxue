export interface RawMessageContactItem {
  userId: string | number
  username?: string | null
  realName?: string | null
  role?: string | null
  avatarUrl?: string | null
}

export interface RawMessageListItem {
  id: string | number
  senderId: string | number
  senderRealName?: string | null
  senderAvatarUrl?: string | null
  receiverId: string | number
  receiverRealName?: string | null
  receiverAvatarUrl?: string | null
  title?: string | null
  contentSummary?: string | null
  sendTime?: string | null
  isRead?: number | null
}

export interface RawMessageDetailItem {
  id: string | number
  senderId: string | number
  senderRealName?: string | null
  senderAvatarUrl?: string | null
  senderRole?: string | null
  receiverId: string | number
  receiverRealName?: string | null
  receiverAvatarUrl?: string | null
  receiverRole?: string | null
  title?: string | null
  content?: string | null
  sendTime?: string | null
  isRead?: number | null
}

export interface MessageContactItem {
  userId: string
  username: string
  realName: string
  role: string
  avatarUrl: string
}

export interface MessageListItem {
  id: string
  senderId: string
  senderRealName: string
  senderAvatarUrl: string
  receiverId: string
  receiverRealName: string
  receiverAvatarUrl: string
  title: string
  contentSummary: string
  sendTime: string
  isRead: number
}

export interface MessageDetailItem {
  id: string
  senderId: string
  senderRealName: string
  senderAvatarUrl: string
  senderRole: string
  receiverId: string
  receiverRealName: string
  receiverAvatarUrl: string
  receiverRole: string
  title: string
  content: string
  sendTime: string
  isRead: number
}

export interface MessageSessionItem {
  counterpartId: string
  counterpartName: string
  counterpartUsername: string
  counterpartRole: string
  counterpartAvatarUrl: string
  lastMessage: string
  lastTime: string
  unreadCount: number
}

export interface MessageChatItem {
  id: string
  senderId: string
  senderAvatarUrl: string
  receiverId: string
  receiverAvatarUrl: string
  content: string
  sendTime: string
  title: string
}

export interface MessageSendPayload {
  receiverId: string
  title: string
  content: string
}
