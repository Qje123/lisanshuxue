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

export function normalizeMessageContact(item: RawMessageContactItem): MessageContactItem {
  return {
    userId: String(item.userId),
    username: item.username?.trim() ?? '',
    realName: item.realName?.trim() ?? '',
    role: item.role ?? '',
  }
}

export function normalizeMessageList(item: RawMessageListItem): MessageListItem {
  return {
    id: String(item.id),
    senderId: String(item.senderId),
    senderRealName: item.senderRealName?.trim() ?? '',
    receiverId: String(item.receiverId),
    receiverRealName: item.receiverRealName?.trim() ?? '',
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
    senderRole: item.senderRole ?? '',
    receiverId: String(item.receiverId),
    receiverRealName: item.receiverRealName?.trim() ?? '',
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
  ) => {
    const contact = contactMap.get(counterpartId)
    const counterpartName = resolveMessageDisplayName(contact?.realName, contact?.username || fallbackName)
    const next: MessageSessionItem = {
      counterpartId,
      counterpartName,
      counterpartUsername: contact?.username ?? '',
      counterpartRole: contact?.role ?? '',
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
    )
  })

  outbox.forEach((item) => {
    upsertSession(item.receiverId, item.contentSummary || item.title, item.sendTime, 0, item.receiverRealName)
  })

  return Array.from(sessionMap.values()).sort((left, right) => toTimestamp(right.lastTime) - toTimestamp(left.lastTime))
}

export function buildMessageChatItems(details: MessageDetailItem[]): MessageChatItem[] {
  return details
    .map((item) => ({
      id: item.id,
      senderId: item.senderId,
      receiverId: item.receiverId,
      content: item.content,
      sendTime: item.sendTime,
      title: item.title,
    }))
    .sort((left, right) => toTimestamp(left.sendTime) - toTimestamp(right.sendTime))
}
