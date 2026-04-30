import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../utils/RequestUtil';
import { StorageUtil } from '../utils/StorageUtil';
import {
  ApiResult,
  MessageChatItem,
  MessageDetailItem,
  MessageListItem,
  MessageSendPayload
} from '../models/Types';

interface MessageChatPageParams {
  counterpartId?: string;
  counterpartName?: string;
  counterpartRole?: string;
}

@Entry
@Component
struct MessageChatPage {
  @State currentUserId: string = '';
  @State counterpartId: string = '';
  @State counterpartName: string = '私信';
  @State counterpartRole: string = '';
  @State isLoading: boolean = false;
  @State chatList: MessageChatItem[] = [];
  @State inputContent: string = '';
  @State isDeleting: boolean = false;

  async aboutToAppear(): Promise<void> {
    this.currentUserId = await StorageUtil.getUserId();
    const params = router.getParams() as MessageChatPageParams;
    if (params && params.counterpartId) {
      this.counterpartId = params.counterpartId;
      this.counterpartName = params.counterpartName ? params.counterpartName : '未知用户';
      this.counterpartRole = params.counterpartRole ? params.counterpartRole : '';
      await this.loadChatMessages();
      return;
    }
    promptAction.showToast({ message: '聊天对象参数缺失，请返回重试' });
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
            receiverId: detailRes.data.receiverId,
            receiverRealName: detailRes.data.receiverRealName,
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
    if (this.inputContent.trim().length === 0) {
      promptAction.showToast({ message: '请输入消息内容' });
      return;
    }
    const payload: MessageSendPayload = {
      receiverId: this.counterpartId,
      title: `与${this.counterpartName}的私信`,
      content: this.inputContent.trim()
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

  build() {
    Column() {
      Row() {
        Text('<')
          .fontSize(24)
          .fontWeight(FontWeight.Medium)
          .fontColor('#1F2430')
          .width(28)
          .textAlign(TextAlign.Center)
          .margin({ right: 12 })
          .onClick(() => {
            router.back();
          })
        Column() {
          Text(this.counterpartName)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
          if (this.counterpartRole.length > 0) {
            Text(this.getRoleText(this.counterpartRole))
              .fontSize(12)
              .fontColor('#666666')
          }
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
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
      .padding({ top: 20, bottom: 18, left: 20, right: 20 })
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
      } else {
        Scroll() {
          Column() {
            if (this.chatList.length === 0) {
              Text('暂无聊天记录，发送第一条消息吧')
                .fontSize(14)
                .fontColor('#999999')
                .margin({ top: 30 })
            } else {
              ForEach(this.chatList, (item: MessageChatItem, index?: number) => {
                Column() {
                  Row() {
                    if (!this.isSelfMessage(item)) {
                      Stack({ alignContent: Alignment.Center }) {
                        Circle()
                          .width(34)
                          .height(34)
                          .fill('#EAF1FF')
                        Text(this.getAvatarText(this.counterpartName))
                          .fontSize(14)
                          .fontWeight(FontWeight.Bold)
                          .fontColor('#4E7CFF')
                      }
                      .margin({ right: 10, top: 2 })

                      Column() {
                        Text(item.content)
                          .fontSize(15)
                          .fontColor('#333333')
                          .lineHeight(22)
                      }
                      .padding({ left: 14, right: 14, top: 12, bottom: 12 })
                      .backgroundColor(Color.White)
                      .borderRadius(16)
                      .constraintSize({ maxWidth: '75%' })
                      .shadow({ radius: 8, color: 'rgba(0,0,0,0.03)', offsetX: 0, offsetY: 2 })
                      Blank()
                    } else {
                      Blank()
                      Column() {
                        Text(item.content)
                          .fontSize(15)
                          .fontColor(Color.White)
                          .lineHeight(22)
                      }
                      .padding({ left: 14, right: 14, top: 12, bottom: 12 })
                      .backgroundColor('#5C6BC0')
                      .borderRadius(16)
                      .constraintSize({ maxWidth: '75%' })
                    }
                  }
                  .width('100%')

                  Text(this.formatDateTime(item.sendTime))
                    .fontSize(11)
                    .fontColor('#999999')
                    .width('100%')
                    .textAlign(this.isSelfMessage(item) ? TextAlign.End : TextAlign.Start)
                    .margin({ top: 6 })
                }
                .width('100%')
                .margin({ top: index ? 12 : 0 })
              })
            }
          }
          .width('100%')
          .margin({ bottom: 16 })
          .alignItems(HorizontalAlign.Start)
          .justifyContent(FlexAlign.Start)
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
      }

      Row() {
        TextInput({ text: this.inputContent, placeholder: '请输入内容……' })
          .layoutWeight(1)
          .height(42)
          .backgroundColor(Color.White)
          .borderRadius(21)
          .margin({ right: 10 })
          .onChange((value: string) => {
            this.inputContent = value;
          })

        Button('发送')
          .height(42)
          .backgroundColor('#5C6BC0')
          .fontColor(Color.White)
          .borderRadius(21)
          .onClick(async () => {
            await this.sendMessage();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 16 })
      .backgroundColor('#F7F9FC')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#EDEFF3')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
