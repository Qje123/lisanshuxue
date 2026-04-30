import router from '@ohos.router';
import { RequestUtil } from '../utils/RequestUtil';
import {
  ApiResult,
  MessageContactItem
} from '../models/Types';

@Entry
@Component
struct MessageContactPage {
  @State isLoading: boolean = false;
  @State contactList: MessageContactItem[] = [];
  @State keyword: string = '';

  async aboutToAppear(): Promise<void> {
    await this.loadContacts();
  }

  async loadContacts(): Promise<void> {
    this.isLoading = true;
    try {
      const query = this.keyword.trim().length > 0 ? `?keyword=${encodeURIComponent(this.keyword.trim())}` : '';
      const res = await RequestUtil.get<ApiResult<MessageContactItem[]>>(`/api/messages/contacts${query}`);
      this.contactList = res.code === 200 && res.data ? res.data : [];
    } catch (err) {
      console.error('Failed to load message contacts:', JSON.stringify(err));
      this.contactList = [];
    } finally {
      this.isLoading = false;
    }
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
    return '未知角色';
  }

  getAvatarText(item: MessageContactItem): string {
    const displayName = item.realName ? item.realName : (item.username ? item.username : '?');
    if (displayName.length === 0) {
      return '?';
    }
    return displayName.substring(0, 1).toUpperCase();
  }

  openChat(item: MessageContactItem): void {
    router.replaceUrl({
      url: 'pages/MessageChatPage',
      params: {
        counterpartId: item.userId,
        counterpartName: item.realName ? item.realName : (item.username ? item.username : '未知用户'),
        counterpartRole: item.role
      }
    });
  }

  build() {
    Column() {
      Row() {

        Text('选择联系人')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        Blank()
      }
      .width('100%')
      .padding({ top: 20, bottom: 20, left: 20, right: 20 })
      .backgroundColor(Color.White)
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.05)', offsetX: 0, offsetY: 2 })
      .alignItems(VerticalAlign.Center)

      Column() {
        TextInput({ text: this.keyword, placeholder: '请输入姓名 / 账号搜索' })
          .height(44)
          .backgroundColor('#F5F7FA')
          .borderRadius(12)
          .margin({ bottom: 12 })
          .onChange((value: string) => {
            this.keyword = value;
          })

        Button('搜索')
          .width('100%')
          .height(40)
          .backgroundColor('#5C6BC0')
          .fontColor(Color.White)
          .borderRadius(12)
          .onClick(async () => {
            await this.loadContacts();
          })
      }
      .width('100%')
      .padding(18)
      .margin({ top: 16, bottom: 8 })
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.04)', offsetX: 0, offsetY: 3 })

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
      } else if (this.contactList.length === 0) {
        Column() {
          Text(this.keyword.trim().length > 0 ? '未找到匹配联系人' : '暂无可联系对象')
            .fontSize(16)
            .fontColor('#999999')
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column() {
            ForEach(this.contactList, (item: MessageContactItem, index?: number) => {
              Row() {
                Stack({ alignContent: Alignment.Center }) {
                  Circle()
                    .width(50)
                    .height(50)
                    .fill('#EAF1FF')
                  Text(this.getAvatarText(item))
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#4E7CFF')
                }
                .margin({ right: 14 })

                Column() {
                  Text(item.realName ? item.realName : '未知用户')
                    .fontSize(17)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333333')
                    .width('100%')
                    .margin({ bottom: 6 })
                  Text(item.username ? item.username : '暂无账号')
                    .fontSize(13)
                    .fontColor('#666666')
                    .width('100%')
                    .margin({ bottom: 4 })

                  Text(this.getRoleText(item.role))
                    .fontSize(12)
                    .fontColor('#5C6BC0')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .backgroundColor('#EEF2FF')
                    .borderRadius(10)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Text('聊天')
                  .fontSize(13)
                  .fontColor('#5C6BC0')
                  .fontWeight(FontWeight.Medium)
              }
              .width('100%')
              .padding(18)
              .margin({ top: index ? 12 : 0 })
              .backgroundColor(Color.White)
              .borderRadius(15)
              .shadow({ radius: 10, color: 'rgba(0,0,0,0.03)', offsetX: 0, offsetY: 3 })
              .onClick(() => {
                this.openChat(item);
              })
            })
          }
          .width('100%')
          .margin({ bottom: 20 })
        }
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16 })
    .backgroundColor('#F7F9FC')
  }
}
