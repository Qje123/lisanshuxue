import type {
  MessageChatItem,
  MessageContactItem,
  MessageDetailItem,
  MessageListItem,
  MessageSessionItem,
  RawMessageContactItem,
  RawMessageDetailItem,
  RawMessageListItem,
} from '../types/message'

function normalizeDateTime(value?: string | null): string {
  if (!value) {
    return ''
  }
  return value.replace('T', ' ')
}

function toTimestamp(value?: string): number {
  if (!value) {
    return 0
  }
  const timestamp = Date.parse(value.replace(' ', 'T'))
  return Number.isNaN(timestamp) ? 0 : timestamp
}

export function getMessageRoleText(role?: string): string {
  if (role === 'TEACHER') {
    return '教师'
  }
  if (role === 'STUDENT') {
    return '学生'
  }
  return '未知角色'
}

export function resolveMessageDisplayName(realName?: string | null, username?: string | null): string {
  if (realName && realName.trim()) {
    return realName.trim()
  }
  if (username && username.trim()) {
    return username.trim()
  }
  return '未知用户'
}

export function getMessageAvatarFallback(name?: string | null): string {
  const displayName = name?.trim()
  return displayName ? displayName.slice(0, 1).toUpperCase() : '?'
}

export function normalizeMessageContact(item: RawMessageContactItem): MessageContactItem {
  return {
    userId: String(item.userId),
    username: item.username?.trim() ?? '',
    realName: item.realName?.trim() ?? '',
    role: item.role ?? '',
    avatarUrl: item.avatarUrl?.trim() ?? '',
  }
}

export function normalizeMessageList(item: RawMessageListItem): MessageListItem {
  return {
    id: String(item.id),
    senderId: String(item.senderId),
    senderRealName: item.senderRealName?.trim() ?? '',
    senderAvatarUrl: item.senderAvatarUrl?.trim() ?? '',
    receiverId: String(item.receiverId),
    receiverRealName: item.receiverRealName?.trim() ?? '',
    receiverAvatarUrl: item.receiverAvatarUrl?.trim() ?? '',
    title: item.title?.trim() ?? '',
    contentSummary: item.contentSummary?.trim() ?? '',
    sendTime: normalizeDateTime(item.sendTime),
    isRead: Number(item.isRead ?? 0),
  }
}

export function normalizeMessageDetail(item: RawMessageDetailItem): MessageDetailItem {
  return {
    id: String(item.id),
    senderId: String(item.senderId),
    senderRealName: item.senderRealName?.trim() ?? '',
    senderAvatarUrl: item.senderAvatarUrl?.trim() ?? '',
    senderRole: item.senderRole ?? '',
    receiverId: String(item.receiverId),
    receiverRealName: item.receiverRealName?.trim() ?? '',
    receiverAvatarUrl: item.receiverAvatarUrl?.trim() ?? '',
    receiverRole: item.receiverRole ?? '',
    title: item.title?.trim() ?? '',
    content: item.content?.trim() ?? '',
    sendTime: normalizeDateTime(item.sendTime),
    isRead: Number(item.isRead ?? 0),
  }
}

export function collectCounterpartMessageIds(
  counterpartId: string,
  inbox: MessageListItem[],
  outbox: MessageListItem[],
): string[] {
  const idSet = new Set<string>()
  inbox.forEach((item) => {
    if (item.senderId === counterpartId) {
      idSet.add(item.id)
    }
  })
  outbox.forEach((item) => {
    if (item.receiverId === counterpartId) {
      idSet.add(item.id)
    }
  })
  return Array.from(idSet)
}

export function buildMessageSessions(
  contacts: MessageContactItem[],
  inbox: MessageListItem[],
  outbox: MessageListItem[],
): MessageSessionItem[] {
  const sessionMap = new Map<string, MessageSessionItem>()
  const contactMap = new Map(contacts.map((item) => [item.userId, item]))

  const upsertSession = (
    counterpartId: string,
    lastMessage: string,
    lastTime: string,
    unreadIncrement: number,
    fallbackName: string,
    fallbackAvatarUrl: string,
  ) => {
    const contact = contactMap.get(counterpartId)
    const counterpartName = resolveMessageDisplayName(contact?.realName, contact?.username || fallbackName)
    const counterpartAvatarUrl = contact?.avatarUrl || fallbackAvatarUrl
    const next: MessageSessionItem = {
      counterpartId,
      counterpartName,
      counterpartUsername: contact?.username ?? '',
      counterpartRole: contact?.role ?? '',
      counterpartAvatarUrl,
      lastMessage: lastMessage || '暂无消息',
      lastTime,
      unreadCount: unreadIncrement,
    }

    const current = sessionMap.get(counterpartId)
    if (!current) {
      sessionMap.set(counterpartId, next)
      return
    }

    current.unreadCount += unreadIncrement
    if (toTimestamp(lastTime) >= toTimestamp(current.lastTime)) {
      current.counterpartName = next.counterpartName
      current.counterpartUsername = next.counterpartUsername
      current.counterpartRole = next.counterpartRole
      current.counterpartAvatarUrl = next.counterpartAvatarUrl
      current.lastMessage = next.lastMessage
      current.lastTime = next.lastTime
    }
  }

  inbox.forEach((item) => {
    upsertSession(
      item.senderId,
      item.contentSummary || item.title,
      item.sendTime,
      item.isRead === 1 ? 0 : 1,
      item.senderRealName,
      item.senderAvatarUrl,
    )
  })

  outbox.forEach((item) => {
    upsertSession(
      item.receiverId,
      item.contentSummary || item.title,
      item.sendTime,
      0,
      item.receiverRealName,
      item.receiverAvatarUrl,
    )
  })

  return Array.from(sessionMap.values()).sort((left, right) => toTimestamp(right.lastTime) - toTimestamp(left.lastTime))
}

export function buildMessageChatItems(details: MessageDetailItem[]): MessageChatItem[] {
  return details
    .map((item) => ({
      id: item.id,
      senderId: item.senderId,
      senderAvatarUrl: item.senderAvatarUrl,
      receiverId: item.receiverId,
      receiverAvatarUrl: item.receiverAvatarUrl,
      content: item.content,
      sendTime: item.sendTime,
      title: item.title,
    }))
    .sort((left, right) => toTimestamp(left.sendTime) - toTimestamp(right.sendTime))
}

