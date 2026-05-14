import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../utils/RequestUtil';
import { StorageUtil } from '../utils/StorageUtil';
import {
  ApiResult,
  HttpResponse,
  LoginPayload,
  RegisterPayload,
  RegisterResultItem,
  TeacherClassOptionItem,
  UserInfo
} from '../models/Types';

@Entry
@Component
struct LoginPage {
  @State currentTab: number = 0;
  @State loginUsername: string = '';
  @State loginPassword: string = '';
  @State registerUsername: string = '';
  @State registerPassword: string = '';
  @State registerRealName: string = '';
  @State registerPhone: string = '';
  @State registerEmail: string = '';
  @State selectedClassId: string = '';
  @State selectedClassIndex: number = 0;
  @State isLoading: boolean = false;
  @State isClassLoading: boolean = false;
  @State classOptions: TeacherClassOptionItem[] = [];

  async aboutToAppear(): Promise<void> {
    await this.loadRegisterClasses();
  }

  async handleLogin(): Promise<void> {
    if (!this.loginUsername || !this.loginPassword) {
      promptAction.showToast({ message: '请输入账号和密码' });
      return;
    }

    this.isLoading = true;
    try {
      const reqData: LoginPayload = {
        username: this.loginUsername,
        password: this.loginPassword
      };

      const res = await RequestUtil.post<HttpResponse>('/api/auth/login', reqData);
      if (res && res.code === 200 && res.data) {
        const resData = res.data as Record<string, Object | string | number | undefined>;
        const tokenValue = resData['token'];
        if (typeof tokenValue !== 'string' || tokenValue.length === 0) {
          promptAction.showToast({ message: '登录返回缺少 token' });
          return;
        }

        const userIdSource = resData['userId'];
        const userIdValue = typeof userIdSource === 'string'
          ? userIdSource
          : (typeof userIdSource === 'number' ? `${userIdSource}` : undefined);
        const nestedUser = resData['user'] as UserInfo | undefined;
        const user: UserInfo = nestedUser ? nestedUser : {
          id: userIdValue,
          userId: userIdValue,
          username: typeof resData['username'] === 'string' ? (resData['username'] as string) : this.loginUsername,
          realName: typeof resData['realName'] === 'string' ? (resData['realName'] as string) : undefined,
          nickname: typeof resData['nickname'] === 'string' ? (resData['nickname'] as string) : undefined,
          role: typeof resData['role'] === 'string' ? (resData['role'] as string) : undefined,
          avatarUrl: typeof resData['avatarUrl'] === 'string' ? (resData['avatarUrl'] as string) : undefined
        };
        const role = user.role ? user.role.toUpperCase() : '';

        if (role === 'TEACHER') {
          await StorageUtil.clearAuth();
          promptAction.showToast({ message: '教师请使用 Web 后台登录' });
          return;
        }

        if (role !== 'STUDENT') {
          await StorageUtil.clearAuth();
          promptAction.showToast({ message: '当前账号不是学生账号，无法登录 App' });
          return;
        }

        await StorageUtil.saveToken(tokenValue);
        if (user.userId !== undefined) {
          await StorageUtil.saveUserId(user.userId);
        } else if (user.id !== undefined) {
          await StorageUtil.saveUserId(user.id);
        }
        if (user.username) {
          await StorageUtil.saveUsername(user.username);
        }
        if (user.realName) {
          await StorageUtil.saveRealName(user.realName);
        }
        if (user.role) {
          await StorageUtil.saveRole(user.role);
        }
        await StorageUtil.saveUserInfo(user);

        promptAction.showToast({ message: '登录成功' });
        router.replaceUrl({ url: 'pages/StudentHomePage' });
      } else {
        promptAction.showToast({ message: res?.message || '登录失败' });
      }
    } catch (err) {
      promptAction.showToast({ message: '网络请求失败，请检查后端服务是否启动' });
      console.error('Login Error:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  async loadRegisterClasses(): Promise<void> {
    this.isClassLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<TeacherClassOptionItem[]>>('/api/auth/register/classes');
      if (res.code === 200 && res.data) {
        this.classOptions = res.data;
        if (this.selectedClassId.length === 0 && this.classOptions.length > 0) {
          this.selectedClassId = this.classOptions[0].id;
          this.selectedClassIndex = 0;
        }
      } else {
        this.classOptions = [];
        this.selectedClassIndex = 0;
      }
    } catch (err) {
      console.error('Failed to load register classes:', JSON.stringify(err));
      this.classOptions = [];
      this.selectedClassIndex = 0;
    } finally {
      this.isClassLoading = false;
    }
  }

  async handleRegister(): Promise<void> {
    if (this.registerUsername.trim().length < 4) {
      promptAction.showToast({ message: '账号长度至少 4 位' });
      return;
    }
    if (this.registerPassword.trim().length < 6) {
      promptAction.showToast({ message: '密码长度至少 6 位' });
      return;
    }
    if (this.registerRealName.trim().length === 0) {
      promptAction.showToast({ message: '请输入姓名' });
      return;
    }
    if (this.registerPhone.trim().length > 0 && !/^1\d{10}$/.test(this.registerPhone.trim())) {
      promptAction.showToast({ message: '请输入正确的手机号' });
      return;
    }
    if (this.registerEmail.trim().length > 0
      && !/^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/.test(this.registerEmail.trim())) {
      promptAction.showToast({ message: '请输入正确的邮箱' });
      return;
    }
    if (this.selectedClassId.length === 0) {
      promptAction.showToast({ message: '请选择班级' });
      return;
    }

    this.isLoading = true;
    const payload: RegisterPayload = {
      username: this.registerUsername.trim(),
      password: this.registerPassword.trim(),
      realName: this.registerRealName.trim(),
      phone: this.registerPhone.trim(),
      email: this.registerEmail.trim(),
      classId: this.selectedClassId
    };

    try {
      const res = await RequestUtil.post<ApiResult<RegisterResultItem>>('/api/auth/register', payload);
      if (res.code !== 200) {
        promptAction.showToast({ message: res.message ? res.message : '注册失败' });
        return;
      }
      promptAction.showToast({ message: '注册成功，请直接登录' });
      this.loginUsername = this.registerUsername.trim();
      this.loginPassword = this.registerPassword.trim();
      this.resetRegisterForm();
      this.currentTab = 0;
    } catch (err) {
      console.error('Register Error:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  resetRegisterForm(): void {
    this.registerUsername = '';
    this.registerPassword = '';
    this.registerRealName = '';
    this.registerPhone = '';
    this.registerEmail = '';
    if (this.classOptions.length > 0) {
      this.selectedClassId = this.classOptions[0].id;
      this.selectedClassIndex = 0;
    } else {
      this.selectedClassId = '';
      this.selectedClassIndex = 0;
    }
  }

  switchTab(index: number): void {
    this.currentTab = index;
  }

  isTabActive(index: number): boolean {
    return this.currentTab === index;
  }

  getClassSelectOptions(): SelectOption[] {
    let options: SelectOption[] = [];
    for (let i = 0; i < this.classOptions.length; i++) {
      options.push({
        value: this.classOptions[i].className
      });
    }
    return options;
  }

  getSelectedClassName(): string {
    if (this.classOptions.length === 0) {
      return '请选择班级';
    }
    if (this.selectedClassIndex < 0 || this.selectedClassIndex >= this.classOptions.length) {
      return this.classOptions[0].className;
    }
    return this.classOptions[this.selectedClassIndex].className;
  }

  @Builder TabItem(title: string, index: number) {
    Column() {
      Text(title)
        .fontSize(18)
        .fontWeight(this.isTabActive(index) ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.isTabActive(index) ? '#1677FF' : '#8C8C8C')
        .margin({ bottom: 8 })
      Divider()
        .width(24)
        .strokeWidth(3)
        .color(this.isTabActive(index) ? '#1677FF' : Color.Transparent)
        .lineCap(LineCapStyle.Round)
    }
    .width('50%')
    .padding({ top: 12, bottom: 8 })
    .onClick(() => {
      this.switchTab(index);
    })
    .animation({ duration: 200, curve: Curve.EaseInOut })
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column()
        .width('100%')
        .height('35%')
        .linearGradient({
          direction: GradientDirection.Bottom,
          colors: [['#4facfe', 0.0], ['#00c6ff', 1.0]]
        })
        .borderRadius({ bottomLeft: 32, bottomRight: 32 })

      Scroll() {
        Column() {
          Column() {
            Image($r('app.media.app_icon'))
              .width(72)
              .height(72)
              .borderRadius(16)
              .shadow({ radius: 8, color: 'rgba(0,0,0,0.1)', offsetX: 0, offsetY: 4 })
            Text('离散数学学习平台')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
              .margin({ top: 16 })
            Text('专注离散数学，轻松高效学习')
              .fontSize(14)
              .fontColor('rgba(255,255,255,0.85)')
              .margin({ top: 8 })
          }
          .margin({ top: 60, bottom: 30 })

          Column() {
            Row() {
              this.TabItem('登录', 0)
              this.TabItem('注册', 1)
            }
            .width('100%')
            .margin({ bottom: 24 })

            if (this.currentTab === 0) {
              this.LoginForm()
            } else {
              this.RegisterForm()
            }
          }
          .width('90%')
          .padding({ left: 24, right: 24, top: 16, bottom: 32 })
          .backgroundColor(Color.White)
          .borderRadius(24)
          .shadow({ radius: 24, color: 'rgba(0,0,0,0.06)', offsetX: 0, offsetY: 12 })
          .margin({ bottom: 40 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      }
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
  }

  @Builder LoginForm() {
    Column() {
      TextInput({ text: this.loginUsername, placeholder: '用户名/账号' })
        .type(InputType.Normal)
        .height(52)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .margin({ bottom: 16 })
        .padding({ left: 16, right: 16 })
        .onChange((value: string) => {
          this.loginUsername = value;
        })

      TextInput({ text: this.loginPassword, placeholder: '密码' })
        .type(InputType.Password)
        .height(52)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .margin({ bottom: 28 })
        .padding({ left: 16, right: 16 })
        .onChange((value: string) => {
          this.loginPassword = value;
        })

      Button(this.isLoading ? '登录中...' : '登 录')
        .width('100%')
        .height(52)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .backgroundColor('#1677FF')
        .borderRadius(12)
        .onClick(async () => {
          await this.handleLogin();
        })
    }
    .width('100%')
  }

  @Builder RegisterForm() {
    Column() {
      TextInput({ text: this.registerUsername, placeholder: '用户名 (至少4位)' })
        .type(InputType.Normal)
        .height(52)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .margin({ bottom: 16 })
        .padding({ left: 16, right: 16 })
        .onChange((value: string) => {
          this.registerUsername = value;
        })

      TextInput({ text: this.registerPassword, placeholder: '密码 (至少6位)' })
        .type(InputType.Password)
        .height(52)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .margin({ bottom: 16 })
        .padding({ left: 16, right: 16 })
        .onChange((value: string) => {
          this.registerPassword = value;
        })

      TextInput({ text: this.registerRealName, placeholder: '真实姓名' })
        .type(InputType.Normal)
        .height(52)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .margin({ bottom: 16 })
        .padding({ left: 16, right: 16 })
        .onChange((value: string) => {
          this.registerRealName = value;
        })

      TextInput({ text: this.registerPhone, placeholder: '手机号' })
        .type(InputType.PhoneNumber)
        .height(52)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .margin({ bottom: 16 })
        .padding({ left: 16, right: 16 })
        .onChange((value: string) => {
          this.registerPhone = value;
        })

      TextInput({ text: this.registerEmail, placeholder: '邮箱（选填）' })
        .type(InputType.Email)
        .height(52)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .margin({ bottom: 16 })
        .padding({ left: 16, right: 16 })
        .onChange((value: string) => {
          this.registerEmail = value;
        })

      if (this.isClassLoading) {
        Text('班级加载中...')
          .fontSize(13)
          .fontColor('#999999')
          .width('100%')
          .margin({ bottom: 24 })
          .textAlign(TextAlign.Center)
      } else if (this.classOptions.length === 0) {
        Text('暂无可选班级，请联系教师先创建班级')
          .fontSize(13)
          .fontColor('#999999')
          .width('100%')
          .margin({ bottom: 24 })
          .textAlign(TextAlign.Center)
      } else {
        Select(this.getClassSelectOptions())
          .selected(this.selectedClassIndex)
          .value(this.getSelectedClassName())
          .font({ size: 15, weight: FontWeight.Regular })
          .fontColor('#333333')
          .width('100%')
          .height(52)
          .backgroundColor('#F5F7FA')
          .borderRadius(12)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 24 })
          .onSelect((index: number) => {
            this.selectedClassIndex = index;
            this.selectedClassId = this.classOptions[index].id;
          })
      }

      Button(this.isLoading ? '注册中...' : '注 册')
        .width('100%')
        .height(52)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .backgroundColor('#1677FF')
        .borderRadius(12)
        .onClick(async () => {
          await this.handleRegister();
        })
    }
    .width('100%')
  }
}
