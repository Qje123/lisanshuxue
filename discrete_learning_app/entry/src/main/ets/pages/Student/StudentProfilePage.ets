import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import fs from '@ohos.file.fs';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { ApiResult, UpdateProfilePayload, UserInfo, UserMeItem } from '../../models/Types';
import { RequestUtil } from '../../utils/RequestUtil';
import { AuthUtil } from '../../utils/AuthUtil';

interface StudentProfilePageParams {
  realName?: string;
  nickname?: string;
  username?: string;
  phone?: string;
  email?: string;
  avatarUrl?: string;
  className?: string;
  role?: string;
}

@Entry
@Component
struct StudentProfilePage {
  @State realName: string = '';
  @State nickname: string = '';
  @State username: string = '';
  @State phone: string = '';
  @State email: string = '';
  @State avatarUrl: string = '';
  @State className: string = '';
  @State role: string = '';
  @State isLoading: boolean = false;
  @State isSubmitting: boolean = false;
  @State isUploadingAvatar: boolean = false;

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as StudentProfilePageParams;
    this.realName = params && params.realName ? params.realName : '未同步';
    this.nickname = params && params.nickname ? params.nickname : '';
    this.username = params && params.username ? params.username : '未同步';
    this.phone = params && params.phone && params.phone !== '未填写' ? params.phone : '';
    this.email = params && params.email && params.email !== '未填写' ? params.email : '';
    this.avatarUrl = params && params.avatarUrl ? params.avatarUrl : '';
    this.className = params && params.className ? params.className : '暂未分班';
    this.role = params && params.role ? params.role : '学生';
    await this.loadProfile();
  }

  async loadProfile(): Promise<void> {
    this.isLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<UserMeItem>>('/api/auth/me');
      if (res.code !== 200 || !res.data) {
        return;
      }
      this.realName = res.data.realName ? res.data.realName : '';
      this.nickname = res.data.nickname ? res.data.nickname : '';
      this.username = res.data.username ? res.data.username : this.username;
      this.phone = res.data.phone ? res.data.phone : '';
      this.email = res.data.email ? res.data.email : '';
      this.avatarUrl = res.data.avatarUrl ? res.data.avatarUrl : '';
      this.role = this.getRoleText(res.data.role);
    } catch (err) {
      console.error('Failed to load student profile:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  getRoleText(role: string | undefined): string {
    if (role === 'TEACHER') {
      return '教师';
    }
    if (role === 'ADMIN') {
      return '管理员';
    }
    return '学生';
  }

  getPhoneDisplayText(): string {
    return this.phone.trim().length > 0 ? this.phone : '未填写';
  }

  getEmailDisplayText(): string {
    return this.email.trim().length > 0 ? this.email : '未填写';
  }

  getAvatarText(): string {
    const displayName = this.nickname.length > 0 ? this.nickname : (this.realName.length > 0 ? this.realName : this.username);
    return displayName.length > 0 ? displayName.substring(0, 1) : '学';
  }

  async chooseAvatar(): Promise<void> {
    const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
    photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    photoSelectOptions.maxSelectNumber = 1;
    const photoPicker = new photoAccessHelper.PhotoViewPicker();
    try {
      const photoSelectResult = await photoPicker.select(photoSelectOptions);
      if (!photoSelectResult.photoUris || photoSelectResult.photoUris.length === 0) {
        return;
      }
      await this.uploadAvatar(photoSelectResult.photoUris[0]);
    } catch (err) {
      console.error('Failed to choose avatar:', JSON.stringify(err));
    }
  }

  async uploadAvatar(sourceUri: string): Promise<void> {
    this.isUploadingAvatar = true;
    try {
      const cacheFileName = this.copyImageToCache(sourceUri);
      const fileType = this.getFileTypeByName(cacheFileName);
      const res = await RequestUtil.uploadCacheFile<ApiResult<UserMeItem>>(
        '/api/auth/avatar',
        cacheFileName,
        cacheFileName,
        fileType
      );
      if (res.code !== 200 || !res.data || !res.data.avatarUrl) {
        promptAction.showToast({ message: res.message ? res.message : '头像上传失败' });
        return;
      }
      this.applyProfile(res.data);
      await this.saveProfileCache(res.data);
      promptAction.showToast({ message: '头像已更新' });
    } catch (err) {
      console.error('Failed to upload avatar:', JSON.stringify(err));
      promptAction.showToast({ message: '头像上传失败，请稍后重试' });
    } finally {
      this.isUploadingAvatar = false;
    }
  }

  copyImageToCache(sourceUri: string): string {
    const fileName = `${Date.now()}_${this.extractFileName(sourceUri)}`;
    const targetPath = `${getContext().cacheDir}/${fileName}`;
    const sourceFile = fs.openSync(sourceUri, fs.OpenMode.READ_ONLY);
    fs.copyFileSync(sourceFile.fd, targetPath);
    fs.closeSync(sourceFile);
    return fileName;
  }

  extractFileName(sourceUri: string): string {
    if (!sourceUri || sourceUri.lastIndexOf('/') < 0) {
      return 'avatar.jpg';
    }
    const rawName = sourceUri.substring(sourceUri.lastIndexOf('/') + 1);
    return rawName.length > 0 ? rawName : 'avatar.jpg';
  }

  getFileTypeByName(fileName: string): string {
    const dotIndex = fileName.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex === fileName.length - 1) {
      return 'jpg';
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  applyProfile(profile: UserMeItem): void {
    this.realName = profile.realName ? profile.realName : '';
    this.nickname = profile.nickname ? profile.nickname : '';
    this.username = profile.username ? profile.username : this.username;
    this.phone = profile.phone ? profile.phone : '';
    this.email = profile.email ? profile.email : '';
    this.avatarUrl = profile.avatarUrl ? profile.avatarUrl : '';
    this.role = this.getRoleText(profile.role);
  }

  async saveProfileCache(profile: UserMeItem): Promise<void> {
    const cacheUser: UserInfo = {
      userId: profile.userId,
      id: profile.userId,
      username: profile.username,
      realName: profile.realName,
      nickname: profile.nickname,
      role: profile.role,
      phone: profile.phone,
      email: profile.email,
      avatarUrl: profile.avatarUrl
    };
    await AuthUtil.saveUserInfo(cacheUser);
  }

  async submitProfile(): Promise<void> {
    if (this.realName.trim().length === 0) {
      promptAction.showToast({ message: '请输入姓名' });
      return;
    }
    if (this.nickname.trim().length > 50) {
      promptAction.showToast({ message: '昵称长度不能超过 50 个字符' });
      return;
    }
    if (this.phone.trim().length > 0 && !/^1\d{10}$/.test(this.phone.trim())) {
      promptAction.showToast({ message: '请输入正确的手机号' });
      return;
    }
    if (this.email.trim().length > 0
      && !/^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/.test(this.email.trim())) {
      promptAction.showToast({ message: '请输入正确的邮箱' });
      return;
    }

    const payload: UpdateProfilePayload = {
      realName: this.realName.trim(),
      nickname: this.nickname.trim(),
      phone: this.phone.trim(),
      email: this.email.trim()
    };

    this.isSubmitting = true;
    try {
      const res = await RequestUtil.put<ApiResult<UserMeItem>>('/api/auth/me', payload);
      if (res.code !== 200 || !res.data) {
        promptAction.showToast({ message: res.message ? res.message : '保存失败' });
        return;
      }
      this.applyProfile(res.data);
      await this.saveProfileCache(res.data);
      promptAction.showToast({ message: '个人资料保存成功' });
    } catch (err) {
      console.error('Failed to update student profile:', JSON.stringify(err));
    } finally {
      this.isSubmitting = false;
    }
  }

  @Builder InfoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontColor('#8A93A6')

      Blank()

      Text(value)
        .fontSize(15)
        .fontColor('#1F2430')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ top: 16, bottom: 16 })
    .border({
      width: { bottom: 1 },
      color: '#EEF1F6'
    })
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

        Text('个人资料')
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
            if (this.avatarUrl.length > 0) {
              Image(this.avatarUrl)
                .width(76)
                .height(76)
                .borderRadius(38)
                .objectFit(ImageFit.Cover)
                .margin({ bottom: 12 })
            } else {
              Row() {
                Text(this.getAvatarText())
                  .fontSize(30)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
                  .textAlign(TextAlign.Center)
                  .translate({ y: -2 })
              }
                .width(76)
                .height(76)
                .borderRadius(38)
                .backgroundColor('#4E7CFF')
                .justifyContent(FlexAlign.Center)
                .alignItems(VerticalAlign.Center)
                .margin({ bottom: 12 })
            }

            Text(this.nickname.length > 0 ? this.nickname : (this.realName.length > 0 ? this.realName : '未同步'))
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1F2430')
              .margin({ bottom: 10 })

            Text(`${this.className} | ${this.role}`)
              .fontSize(14)
              .fontColor('#5D6785')
              .margin({ bottom: 14 })

            Button(this.isUploadingAvatar ? '上传中...' : '更换头像')
              .height(36)
              .padding({ left: 18, right: 18 })
              .backgroundColor('#EEF3FF')
              .fontColor('#4E7CFF')
              .fontSize(14)
              .borderRadius(18)
              .enabled(!this.isUploadingAvatar)
              .onClick(() => {
                this.chooseAvatar();
              })
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 24, bottom: 24 })
          .backgroundColor(Color.White)
          .borderRadius(20)
          .alignItems(HorizontalAlign.Start)
        }

        ListItem() {
          Column() {
            Text('基本资料')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1F2430')
              .width('100%')
              .margin({ top: 4, bottom: 18 })

            Text('姓名')
              .fontSize(14)
              .fontColor('#8A93A6')
              .width('100%')
              .margin({ bottom: 8 })
            TextInput({ text: this.realName, placeholder: '请输入姓名' })
              .height(48)
              .width('100%')
              .backgroundColor('#F5F7FA')
              .borderRadius(12)
              .padding({ left: 14, right: 14 })
              .margin({ bottom: 16 })
              .onChange((value: string) => {
                this.realName = value;
              })

            Text('昵称')
              .fontSize(14)
              .fontColor('#8A93A6')
              .width('100%')
              .margin({ bottom: 8 })
            TextInput({ text: this.nickname, placeholder: '请输入昵称（选填）' })
              .type(InputType.Normal)
              .height(48)
              .width('100%')
              .backgroundColor('#F5F7FA')
              .borderRadius(12)
              .padding({ left: 14, right: 14 })
              .margin({ bottom: 16 })
              .onChange((value: string) => {
                this.nickname = value;
              })

            Text('手机号')
              .fontSize(14)
              .fontColor('#8A93A6')
              .width('100%')
              .margin({ bottom: 8 })
            TextInput({ text: this.phone, placeholder: '请输入手机号' })
              .type(InputType.PhoneNumber)
              .height(48)
              .width('100%')
              .backgroundColor('#F5F7FA')
              .borderRadius(12)
              .padding({ left: 14, right: 14 })
              .margin({ bottom: 12 })
              .onChange((value: string) => {
                this.phone = value;
              })

            Text('邮箱')
              .fontSize(14)
              .fontColor('#8A93A6')
              .width('100%')
              .margin({ bottom: 8 })
            TextInput({ text: this.email, placeholder: '请输入邮箱（选填）' })
              .type(InputType.Normal)
              .height(48)
              .width('100%')
              .backgroundColor('#F5F7FA')
              .borderRadius(12)
              .padding({ left: 14, right: 14 })
              .margin({ bottom: 12 })
              .onChange((value: string) => {
                this.email = value;
              })

            if (this.isLoading) {
              Text('资料加载中...')
                .fontSize(13)
                .fontColor('#8A93A6')
                .width('100%')
                .margin({ bottom: 12 })
            }

            Button(this.isSubmitting ? '保存中...' : '保存资料')
              .width('100%')
              .height(44)
              .backgroundColor('#4E7CFF')
              .fontColor(Color.White)
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .borderRadius(14)
              .enabled(!this.isSubmitting)
              .margin({ bottom: 10 })
              .onClick(() => {
                this.submitProfile();
              })

            this.InfoRow('学号', this.username)
            this.InfoRow('昵称展示', this.nickname.length > 0 ? this.nickname : '未填写')
            this.InfoRow('手机号展示', this.getPhoneDisplayText())
            this.InfoRow('邮箱展示', this.getEmailDisplayText())
            this.InfoRow('班级', this.className)
            this.InfoRow('角色', this.role)
          }
          .width('100%')
          .padding({ left: 20, right: 20 })
          .margin({ top: 16 })
          .backgroundColor(Color.White)
          .borderRadius(20)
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
