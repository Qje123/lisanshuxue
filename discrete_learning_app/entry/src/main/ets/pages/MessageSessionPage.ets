import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../utils/RequestUtil';
import {
  ApiResult,
  MessageContactItem,
  MessageListItem,
  MessageSessionItem
} from '../models/Types';

@Entry
@Component
struct MessageSessionPage {
  @State isLoading: boolean = false;
  @State sessionList: MessageSessionItem[] = [];

  async aboutToAppear(): Promise<void> {
    await this.loadSessions();
  }

  async onPageShow(): Promise<void> {
    await this.loadSessions();
  }

  async loadSessions(): Promise<void> {
    this.isLoading = true;
    try {
      const contactsRes = await RequestUtil.get<ApiResult<MessageContactItem[]>>('/api/messages/contacts');
      const inboxRes = await RequestUtil.get<ApiResult<MessageListItem[]>>('/api/messages/inbox');
      const outboxRes = await RequestUtil.get<ApiResult<MessageListItem[]>>('/api/messages/outbox');
      const contacts: MessageContactItem[] = contactsRes.code === 200 && contactsRes.data ? contactsRes.data : [];
      const inbox: MessageListItem[] = inboxRes.code === 200 && inboxRes.data ? inboxRes.data : [];
      const outbox: MessageListItem[] = outboxRes.code === 200 && outboxRes.data ? outboxRes.data : [];
      this.sessionList = this.buildSessions(contacts, inbox, outbox);
    } catch (err) {
      console.error('Failed to load message sessions:', JSON.stringify(err));
      this.sessionList = [];
    } finally {
      this.isLoading = false;
    }
  }

  buildSessions(contacts: MessageContactItem[], inbox: MessageListItem[], outbox: MessageListItem[]): MessageSessionItem[] {
    const sessions: MessageSessionItem[] = [];
    for (let i = 0; i < inbox.length; i++) {
      const item = inbox[i];
      const contact = this.findContact(contacts, item.senderId);
      this.upsertSession(
        sessions,
        item.senderId,
        item.senderRealName ? item.senderRealName : '未知用户',
        contact ? contact.role : '',
        item.contentSummary ? item.contentSummary : item.title,
        item.sendTime,
        item.isRead === 1 ? 0 : 1,
        item.id,
        contact && contact.avatarUrl ? contact.avatarUrl : (item.senderAvatarUrl ? item.senderAvatarUrl : '')
      );
    }
    for (let i = 0; i < outbox.length; i++) {
      const item = outbox[i];
      const contact = this.findContact(contacts, item.receiverId);
      this.upsertSession(
        sessions,
        item.receiverId,
        item.receiverRealName ? item.receiverRealName : '未知用户',
        contact ? contact.role : '',
        item.contentSummary ? item.contentSummary : item.title,
        item.sendTime,
        0,
        item.id,
        contact && contact.avatarUrl ? contact.avatarUrl : (item.receiverAvatarUrl ? item.receiverAvatarUrl : '')
      );
    }
    sessions.sort((left: MessageSessionItem, right: MessageSessionItem) => {
      return this.toTimestamp(right.lastTime) - this.toTimestamp(left.lastTime);
    });
    return sessions;
  }

  upsertSession(
    sessions: MessageSessionItem[],
    counterpartId: string,
    counterpartName: string,
    counterpartRole: string | undefined,
    lastMessage: string,
    lastTime: string | undefined,
    unreadIncrement: number,
    messageId: string,
    counterpartAvatarUrl: string
  ): void {
    let targetIndex: number = -1;
    for (let i = 0; i < sessions.length; i++) {
      if (sessions[i].counterpartId === counterpartId) {
        targetIndex = i;
        break;
      }
    }
    if (targetIndex < 0) {
      sessions.push({
        counterpartId: counterpartId,
        counterpartName: counterpartName,
        counterpartRole: counterpartRole,
        counterpartAvatarUrl: counterpartAvatarUrl,
        lastMessage: lastMessage,
        lastTime: lastTime,
        unreadCount: unreadIncrement,
        messageIds: [messageId]
      });
      return;
    }

    const target = sessions[targetIndex];
    target.unreadCount = target.unreadCount + unreadIncrement;
    this.appendMessageId(target, messageId);
    if (this.toTimestamp(lastTime) >= this.toTimestamp(target.lastTime)) {
      target.counterpartName = counterpartName;
      target.counterpartRole = counterpartRole;
      target.counterpartAvatarUrl = counterpartAvatarUrl;
      target.lastMessage = lastMessage;
      target.lastTime = lastTime;
    }
  }

  appendMessageId(target: MessageSessionItem, messageId: string): void {
    if (!target.messageIds) {
      target.messageIds = [messageId];
      return;
    }
    for (let i = 0; i < target.messageIds.length; i++) {
      if (target.messageIds[i] === messageId) {
        return;
      }
    }
    target.messageIds.push(messageId);
  }

  findContact(contacts: MessageContactItem[], userId: string): MessageContactItem | undefined {
    for (let i = 0; i < contacts.length; i++) {
      if (contacts[i].userId === userId) {
        return contacts[i];
      }
    }
    return undefined;
  }

  toTimestamp(value: string | undefined): number {
    if (!value || value.length === 0) {
      return 0;
    }
    const timestamp = Date.parse(value.replace(' ', 'T'));
    return Number.isNaN(timestamp) ? 0 : timestamp;
  }

  formatDateTime(value: string | undefined): string {
    if (!value) {
      return '暂无';
    }
    const normalized = value.replace('T', ' ');
    if (normalized.length > 16) {
      return normalized.substring(5, 16);
    }
    return normalized;
  }

  getRoleText(role: string | undefined): string {
    if (role === 'STUDENT') {
      return '学生';
    }
    if (role === 'TEACHER') {
      return '教师';
    }
    if (role === 'ADMIN') {
      return '管理员';
    }
    return '';
  }

  getAvatarText(name: string | undefined): string {
    if (!name || name.length === 0) {
      return '?';
    }
    return name.substring(0, 1).toUpperCase();
  }

  @Builder SessionDeleteAction(item: MessageSessionItem) {
    Button('删除')
      .width(72)
      .height('100%')
      .backgroundColor('#E35D5D')
      .fontColor(Color.White)
      .fontSize(13)
      .borderRadius(18)
      .onClick(async () => {
        await this.deleteSession(item);
      })
  }

  openContactPage(): void {
    router.pushUrl({ url: 'pages/MessageContactPage' });
  }

  openChat(item: MessageSessionItem): void {
    item.unreadCount = 0;
    router.pushUrl({
      url: 'pages/MessageChatPage',
      params: {
        counterpartId: item.counterpartId,
        counterpartName: item.counterpartName,
        counterpartRole: item.counterpartRole,
        counterpartAvatarUrl: item.counterpartAvatarUrl ? item.counterpartAvatarUrl : ''
      }
    });
  }

  async deleteSession(item: MessageSessionItem): Promise<void> {
    if (!item.messageIds || item.messageIds.length === 0) {
      promptAction.showToast({ message: '当前会话暂无可删除消息' });
      return;
    }
    this.isLoading = true;
    try {
      for (let i = 0; i < item.messageIds.length; i++) {
        const res = await RequestUtil.delete<ApiResult<Object>>(`/api/messages/${item.messageIds[i]}`);
        if (res.code !== 200) {
          promptAction.showToast({ message: res.message ? res.message : '删除会话失败' });
          return;
        }
      }
      promptAction.showToast({ message: '会话已删除' });
      await this.loadSessions();
    } catch (err) {
      console.error('Failed to delete message session:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column() {
      Row() {
        Blank()
          .width(78)

        Text('私信')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Button('新聊天')
          .fontSize(14)
          .height(32)
          .width(78)
          .padding({ left: 14, right: 14 })
          .backgroundColor('#5C6BC0')
          .fontColor(Color.White)
          .borderRadius(16)
          .onClick(() => {
            this.openContactPage();
          })
      }
      .width('100%')
      .padding({ top: 20, bottom: 20, left: 20, right: 20 })
      .backgroundColor(Color.White)
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.05)', offsetX: 0, offsetY: 2 })
      .alignItems(VerticalAlign.Center)

      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color('#5C6BC0')
          Text('加载中...')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 10 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.sessionList.length === 0) {
        Column() {
          Text('暂无私信会话')
            .fontSize(16)
            .fontColor('#999999')
            .textAlign(TextAlign.Center)
            .margin({ bottom: 12 })
          Button('选择联系人')
            .height(40)
            .backgroundColor('#5C6BC0')
            .fontColor(Color.White)
            .borderRadius(12)
            .onClick(() => {
              this.openContactPage();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List() {
          ForEach(this.sessionList, (item: MessageSessionItem, index?: number) => {
            ListItem() {
              Row() {
                Row() {
                  if (item.counterpartAvatarUrl && item.counterpartAvatarUrl.length > 0) {
                    Image(item.counterpartAvatarUrl ? item.counterpartAvatarUrl : '')
                      .width(58)
                      .height(58)
                      .borderRadius(29)
                      .objectFit(ImageFit.Cover)
                  } else {
                    Stack({ alignContent: Alignment.Center }) {
                      Circle()
                        .width(58)
                        .height(58)
                        .fill('#EAF1FF')
                      Text(this.getAvatarText(item.counterpartName))
                        .fontSize(22)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#4E7CFF')
                    }
                  }
                }
                .margin({ right: 16 })

                Column() {
                  Row() {
                      Text(item.counterpartName ? item.counterpartName : '未知用户')
                      .fontSize(18)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333333')
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    if (item.counterpartRole && item.counterpartRole.length > 0) {
                      Text(this.getRoleText(item.counterpartRole))
                        .fontSize(11)
                        .fontColor('#5C6BC0')
                        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                        .backgroundColor('#EEF2FF')
                        .borderRadius(10)
                        .margin({ left: 8 })
                    }
                  }
                  .width('100%')
                  .margin({ bottom: 8 })
                  .alignItems(VerticalAlign.Center)

                  Text(item.lastMessage ? item.lastMessage : '暂无消息')
                    .fontSize(15)
                    .fontColor('#7A8396')
                    .width('100%')
                    .lineHeight(22)
                    .maxLines(1)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Column() {
                  Text(this.formatDateTime(item.lastTime))
                    .fontSize(12)
                    .fontColor('#999999')
                    .margin({ bottom: item.unreadCount > 0 ? 10 : 8 })
                  if (item.unreadCount > 0) {
                    Text(`${item.unreadCount}`)
                      .fontSize(12)
                      .fontColor(Color.White)
                      .backgroundColor('#F4511E')
                      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      .borderRadius(10)
                      .margin({ bottom: 10 })
                  }
                }
                .alignItems(HorizontalAlign.End)
              }
              .width('100%')
              .padding({ left: 18, right: 18, top: 18, bottom: 18 })
              .margin({ top: index ? 14 : 0 })
              .backgroundColor(Color.White)
              .borderRadius(20)
              .shadow({ radius: 10, color: 'rgba(31,36,48,0.04)', offsetX: 0, offsetY: 3 })
              .onClick(() => {
                this.openChat(item);
              })
            }
            .swipeAction({
              end: this.SessionDeleteAction(item),
              edgeEffect: SwipeEdgeEffect.Spring
            })
          })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 12, bottom: 20 })
        .edgeEffect(EdgeEffect.None)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
    .justifyContent(FlexAlign.Start)
  }
}
