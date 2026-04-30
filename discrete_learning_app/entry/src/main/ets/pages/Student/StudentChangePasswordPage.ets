import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../../utils/RequestUtil';
import { ApiResult, ChangePasswordPayload } from '../../models/Types';

@Entry
@Component
struct StudentChangePasswordPage {
  @State oldPassword: string = '';
  @State newPassword: string = '';
  @State confirmPassword: string = '';
  @State isSubmitting: boolean = false;

  async submitChangePassword(): Promise<void> {
    if (this.oldPassword.trim().length === 0) {
      promptAction.showToast({ message: '请输入原密码' });
      return;
    }
    if (this.newPassword.trim().length < 6) {
      promptAction.showToast({ message: '新密码长度至少 6 位' });
      return;
    }
    if (this.newPassword !== this.confirmPassword) {
      promptAction.showToast({ message: '两次输入的新密码不一致' });
      return;
    }

    this.isSubmitting = true;
    const payload: ChangePasswordPayload = {
      oldPassword: this.oldPassword.trim(),
      newPassword: this.newPassword.trim()
    };

    try {
      const res = await RequestUtil.put<ApiResult<Object>>('/api/auth/password', payload);
      if (res.code !== 200) {
        promptAction.showToast({ message: res.message ? res.message : '修改密码失败' });
        return;
      }
      promptAction.showToast({ message: '修改密码成功，请使用新密码重新登录' });
      router.back();
    } catch (err) {
      console.error('Failed to change password:', JSON.stringify(err));
    } finally {
      this.isSubmitting = false;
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
          .onClick(() => {
            router.back();
          })

        Text('修改密码')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1F2430')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank()
          .width(28)
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 18, bottom: 18 })
      .backgroundColor(Color.White)
      .border({ width: { bottom: 1 }, color: '#E8ECF3' })
      .alignItems(VerticalAlign.Center)

      List() {
        ListItem() {
          Column() {
            Text('为了保障账号安全，请定期更新登录密码。')
              .fontSize(14)
              .fontColor('#6B7280')
              .lineHeight(22)
              .width('100%')
              .margin({ bottom: 18 })

            TextInput({ text: this.oldPassword, placeholder: '请输入原密码' })
              .type(InputType.Password)
              .height(48)
              .width('100%')
              .backgroundColor('#F5F7FA')
              .borderRadius(12)
              .padding({ left: 14, right: 14 })
              .margin({ bottom: 12 })
              .onChange((value: string) => {
                this.oldPassword = value;
              })

            TextInput({ text: this.newPassword, placeholder: '请输入新密码（至少 6 位）' })
              .type(InputType.Password)
              .height(48)
              .width('100%')
              .backgroundColor('#F5F7FA')
              .borderRadius(12)
              .padding({ left: 14, right: 14 })
              .margin({ bottom: 12 })
              .onChange((value: string) => {
                this.newPassword = value;
              })

            TextInput({ text: this.confirmPassword, placeholder: '请再次输入新密码' })
              .type(InputType.Password)
              .height(48)
              .width('100%')
              .backgroundColor('#F5F7FA')
              .borderRadius(12)
              .padding({ left: 14, right: 14 })
              .margin({ bottom: 18 })
              .onChange((value: string) => {
                this.confirmPassword = value;
              })

            Button(this.isSubmitting ? '提交中...' : '确认修改密码')
              .width('100%')
              .height(46)
              .backgroundColor('#4E7CFF')
              .fontColor(Color.White)
              .borderRadius(14)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .onClick(async () => {
                await this.submitChangePassword();
              })
          }
          .width('100%')
          .padding(20)
          .backgroundColor(Color.White)
          .borderRadius(20)
          .alignItems(HorizontalAlign.Start)
        }
      }
      .padding({ left: 16, right: 16, top: 16, bottom: 24 })
      .edgeEffect(EdgeEffect.None)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FB')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
