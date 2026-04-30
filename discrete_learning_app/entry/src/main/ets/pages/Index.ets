import router from '@ohos.router';
import { AuthUtil } from '../utils/AuthUtil';
import promptAction from '@ohos.promptAction';

@Entry
@Component
struct Index {
  @State message: string = '正在加载...';

  async aboutToAppear() {
    // 检查 Token 和用户信息
    const token = await AuthUtil.getToken();
    const user = await AuthUtil.getUserInfo();

    setTimeout(async () => {
      if (token && user && user.role) {
        const role = user.role.toUpperCase();
        if (role === 'STUDENT') {
          router.replaceUrl({ url: 'pages/StudentHomePage' });
        } else {
          await AuthUtil.clearAuth();
          if (role === 'TEACHER') {
            promptAction.showToast({ message: '教师请使用 Web 后台登录' });
          }
          router.replaceUrl({ url: 'pages/LoginPage' });
        }
      } else {
        router.replaceUrl({ url: 'pages/LoginPage' });
      }
    }, 1000); // 模拟一个加载页面
  }

  build() {
    Row() {
      Column() {

        Text('离散数学学习平台')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 10 })
        Text(this.message)
          .fontSize(16)
          .fontColor(Color.Gray)
      }
      .width('100%')
    }
    .height('100%')
    .backgroundColor('#F5F5F5')
    .alignItems(VerticalAlign.Center)
  }
}
