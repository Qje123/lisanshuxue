import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../utils/RequestUtil';
import { StorageUtil } from '../utils/StorageUtil';
import {
  ApiResult,
  MessageChatItem,
  MessageDetailItem,
  MessageListItem,
  MessageSendPayload,
  UserInfo
} from '../models/Types';

interface MessageChatPageParams {
  counterpartId?: string;
  counterpartName?: string;
  counterpartRole?: string;
  counterpartAvatarUrl?: string;
}

@Entry
@Component
struct MessageChatPage {
  @State currentUserId: string = '';
  @State counterpartId: string = '';
  @State counterpartName: string = '私信';
  @State counterpartRole: string = '';
  @State counterpartAvatarUrl: string = '';
  @State currentUserName: string = '';
  @State currentUserAvatarUrl: string = '';
  @State isLoading: boolean = false;
  @State chatList: MessageChatItem[] = [];
  @State inputContent: string = '';
  @State isDeleting: boolean = false;

  async aboutToAppear(): Promise<void> {
    await this.loadCurrentUserInfo();
    this.currentUserId = await StorageUtil.getUserId();
    const params = router.getParams() as MessageChatPageParams;
    if (params && params.counterpartId) {
      this.counterpartId = params.counterpartId;
      this.counterpartName = params.counterpartName ? params.counterpartName : '未知用户';
      this.counterpartRole = params.counterpartRole ? params.counterpartRole : '';
      this.counterpartAvatarUrl = params.counterpartAvatarUrl ? params.counterpartAvatarUrl : '';
      await this.loadChatMessages();
      return;
    }
    promptAction.showToast({ message: '聊天对象参数缺失，请返回重试' });
  }

  async loadCurrentUserInfo(): Promise<void> {
    try {
      const user = await StorageUtil.getUserInfo() as UserInfo | null;
      if (!user) {
        this.currentUserName = await StorageUtil.getRealName();
        return;
      }
      this.currentUserName = user.nickname ? user.nickname : (user.realName ? user.realName : (user.username ? user.username : '我'));
      this.currentUserAvatarUrl = user.avatarUrl ? user.avatarUrl : '';
    } catch (_error) {
      this.currentUserName = await StorageUtil.getRealName();
      this.currentUserAvatarUrl = '';
    }
  }

  async onPageShow(): Promise<void> {
    if (this.counterpartId.length > 0) {
      await this.loadChatMessages();
    }
  }

  async loadChatMessages(): Promise<void> {
    if (this.counterpartId.length === 0) {
      return;
    }
    this.isLoading = true;
    try {
      const inboxRes = await RequestUtil.get<ApiResult<MessageListItem[]>>('/api/messages/inbox');
      const outboxRes = await RequestUtil.get<ApiResult<MessageListItem[]>>('/api/messages/outbox');
      const inbox: MessageListItem[] = inboxRes.code === 200 && inboxRes.data ? inboxRes.data : [];
      const outbox: MessageListItem[] = outboxRes.code === 200 && outboxRes.data ? outboxRes.data : [];
      const relatedIds: string[] = [];

      for (let i = 0; i < inbox.length; i++) {
        if (inbox[i].senderId === this.counterpartId) {
          relatedIds.push(inbox[i].id);
        }
      }
      for (let i = 0; i < outbox.length; i++) {
        if (outbox[i].receiverId === this.counterpartId) {
          relatedIds.push(outbox[i].id);
        }
      }

      const detailPromises: Promise<ApiResult<MessageDetailItem>>[] = [];
      for (let i = 0; i < relatedIds.length; i++) {
        detailPromises.push(RequestUtil.get<ApiResult<MessageDetailItem>>(`/api/messages/${relatedIds[i]}`));
      }
      const detailResults = await Promise.all(detailPromises);
      const details: MessageChatItem[] = [];
      for (let i = 0; i < detailResults.length; i++) {
        const detailRes = detailResults[i];
        if (detailRes.code === 200 && detailRes.data) {
          details.push({
            id: detailRes.data.id,
            senderId: detailRes.data.senderId,
            senderRealName: detailRes.data.senderRealName,
            senderAvatarUrl: detailRes.data.senderAvatarUrl,
            receiverId: detailRes.data.receiverId,
            receiverRealName: detailRes.data.receiverRealName,
            receiverAvatarUrl: detailRes.data.receiverAvatarUrl,
            content: detailRes.data.content,
            sendTime: detailRes.data.sendTime
          });
        }
      }

      details.sort((left: MessageChatItem, right: MessageChatItem) => {
        return this.toTimestamp(left.sendTime) - this.toTimestamp(right.sendTime);
      });
      this.chatList = details;
    } catch (err) {
      console.error('Failed to load chat messages:', JSON.stringify(err));
      this.chatList = [];
    } finally {
      this.isLoading = false;
    }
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

  isSelfMessage(item: MessageChatItem): boolean {
    return item.senderId === this.currentUserId;
  }

  async sendMessage(): Promise<void> {
    if (this.counterpartId.length === 0) {
      promptAction.showToast({ message: '聊天对象缺失，请返回重试' });
      return;
    }
    const content = this.inputContent.trim();
    if (content.length === 0) {
      promptAction.showToast({ message: '请输入消息内容' });
      return;
    }
    const payload: MessageSendPayload = {
      receiverId: this.counterpartId,
      title: `与${this.counterpartName}的私信`,
      content: content
    };
    try {
      const res = await RequestUtil.post<ApiResult<Object>>('/api/messages', payload);
      if (res.code !== 200) {
        promptAction.showToast({ message: res.message ? res.message : '发送消息失败' });
        return;
      }
      this.inputContent = '';
      await this.loadChatMessages();
    } catch (err) {
      console.error('Failed to send chat message:', JSON.stringify(err));
    }
  }

  async deleteCurrentConversation(): Promise<void> {
    if (this.chatList.length === 0) {
      promptAction.showToast({ message: '当前会话暂无消息可删除' });
      return;
    }
    this.isDeleting = true;
    try {
      for (let i = 0; i < this.chatList.length; i++) {
        const res = await RequestUtil.delete<ApiResult<Object>>(`/api/messages/${this.chatList[i].id}`);
        if (res.code !== 200) {
          promptAction.showToast({ message: res.message ? res.message : '清空会话失败' });
          return;
        }
      }
      promptAction.showToast({ message: '会话已清空' });
      router.back();
    } catch (err) {
      console.error('Failed to delete current conversation:', JSON.stringify(err));
    } finally {
      this.isDeleting = false;
    }
  }

  @Builder ChatHeader() {
    Row() {
      Text('<')
        .fontSize(24)
        .fontWeight(FontWeight.Medium)
        .fontColor('#1F2430')
        .width(32)
        .height(44)
        .textAlign(TextAlign.Center)
        .lineHeight(44)
        .margin({ right: 8 })
        .onClick(() => {
          router.back();
        })

      this.UserAvatar(this.counterpartAvatarUrl, this.counterpartName, 40)

      Column() {
        Text(this.counterpartName)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1F2430')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        if (this.counterpartRole.length > 0) {
          Text(this.getRoleText(this.counterpartRole))
            .fontSize(12)
            .fontColor('#6B7280')
            .margin({ top: 2 })
        }
      }
      .layoutWeight(1)
      .margin({ left: 10 })
      .alignItems(HorizontalAlign.Start)

      Button(this.isDeleting ? '处理中' : '清空')
        .fontSize(12)
        .height(30)
        .backgroundColor('#F7F0F0')
        .fontColor('#D16A6A')
        .borderRadius(15)
        .padding({ left: 12, right: 12 })
        .onClick(async () => {
          await this.deleteCurrentConversation();
        })
    }
    .width('100%')
    .height(88)
    .padding({ left: 18, right: 18, top: 24, bottom: 14 })
    .backgroundColor(Color.White)
    .border({
      width: { bottom: 1 },
      color: '#EEF0F4'
    })
    .alignItems(VerticalAlign.Center)
  }

  @Builder UserAvatar(url: string | undefined, name: string | undefined, size: number) {
    if (url && url.length > 0) {
      Image(url)
        .width(size)
        .height(size)
        .borderRadius(size / 2)
        .objectFit(ImageFit.Cover)
    } else {
      Stack({ alignContent: Alignment.Center }) {
        Circle()
          .width(size)
          .height(size)
          .fill('#EAF1FF')
        Text(this.getAvatarText(name))
          .fontSize(size >= 40 ? 16 : 14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#4E7CFF')
      }
    }
  }

  @Builder EmptyChat() {
    Column() {
      Text('暂无聊天记录')
        .fontSize(16)
        .fontColor('#8A93A6')
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 8 })

      Text('发送第一条消息吧')
        .fontSize(14)
        .fontColor('#A0A7B5')
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder MessageBubble(item: MessageChatItem) {
    if (this.isSelfMessage(item)) {
      Column() {
        Row() {
          Blank()
          Text(item.content)
            .fontSize(15)
            .fontColor(Color.White)
            .lineHeight(22)
            .padding({ left: 14, right: 14, top: 11, bottom: 11 })
            .backgroundColor('#5C6BC0')
            .borderRadius(16)
            .constraintSize({ maxWidth: '72%' })

          Row() {
            this.UserAvatar(this.currentUserAvatarUrl, this.currentUserName, 34)
          }
          .margin({ left: 10 })
        }
        .width('100%')

        Text(this.formatDateTime(item.sendTime))
          .fontSize(11)
          .fontColor('#9CA3AF')
          .width('100%')
          .textAlign(TextAlign.End)
          .margin({ top: 5 })
      }
      .width('100%')
      .margin({ top: 12 })
    } else {
      Column() {
        Row() {
          this.UserAvatar(item.senderAvatarUrl ? item.senderAvatarUrl : this.counterpartAvatarUrl, this.counterpartName, 34)

          Text(item.content)
            .fontSize(15)
            .fontColor('#1F2937')
            .lineHeight(22)
            .padding({ left: 14, right: 14, top: 11, bottom: 11 })
            .backgroundColor(Color.White)
            .borderRadius(16)
            .constraintSize({ maxWidth: '72%' })
            .margin({ left: 10 })

          Blank()
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)

        Text(this.formatDateTime(item.sendTime))
          .fontSize(11)
          .fontColor('#9CA3AF')
          .margin({ left: 44, top: 5 })
      }
      .width('100%')
      .margin({ top: 12 })
    }
  }

  @Builder MessageArea() {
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
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#EDEFF3')
    } else if (this.chatList.length === 0) {
      this.EmptyChat()
    } else {
      List() {
        ForEach(this.chatList, (item: MessageChatItem) => {
          ListItem() {
            this.MessageBubble(item)
          }
        }, (item: MessageChatItem) => item.id)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 16, right: 16, top: 12, bottom: 14 })
      .backgroundColor('#EDEFF3')
      .edgeEffect(EdgeEffect.None)
    }
  }

  @Builder ChatComposer() {
    Row() {
      TextInput({ text: this.inputContent, placeholder: '请输入内容……' })
        .layoutWeight(1)
        .height(42)
        .fontSize(15)
        .fontColor('#1F2937')
        .backgroundColor(Color.White)
        .borderRadius(21)
        .padding({ left: 16, right: 16 })
        .margin({ right: 10 })
        .onChange((value: string) => {
          this.inputContent = value;
        })

      Button('发送')
        .width(68)
        .height(42)
        .fontSize(16)
        .backgroundColor('#5C6BC0')
        .fontColor(Color.White)
        .borderRadius(21)
        .onClick(async () => {
          await this.sendMessage();
        })
    }
    .width('100%')
    .height(74)
    .padding({ left: 16, right: 16, top: 10, bottom: 14 })
    .backgroundColor('#F7F9FC')
    .border({
      width: { top: 1 },
      color: '#EEF0F4'
    })
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Column() {
      this.ChatHeader()
      this.MessageArea()
      this.ChatComposer()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#EDEFF3')
  }
}
