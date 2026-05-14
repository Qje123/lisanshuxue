import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import fs from '@ohos.file.fs';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { RequestUtil } from '../../utils/RequestUtil';
import {
  ApiResult,
  AssignmentImageUploadItem,
  StudentAssignmentItem,
  StudentAssignmentSubmissionItem,
  StudentAssignmentSubmitPayload
} from '../../models/Types';

interface StudentAssignmentDetailPageParams {
  assignmentId?: string;
}

@Entry
@Component
struct StudentAssignmentDetailPage {
  private static readonly MAX_IMAGE_COUNT: number = 3;

  @State assignmentId: string = '';
  @State isLoading: boolean = false;
  @State hasLoaded: boolean = false;
  @State title: string = '';
  @State content: string = '';
  @State chapterTitle: string = '';
  @State endTime: string = '';
  @State statusText: string = '未提交';
  @State submissionStatus: string = '';
  @State answerContent: string = '';
  @State submitted: boolean = false;
  @State resultScore: string = '暂无';
  @State resultComment: string = '暂无';
  @State resultSubmitTime: string = '暂无';
  @State resultStatus: string = '未提交';
  @State imageUrls: string[] = [];
  @State isUploadingImage: boolean = false;

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as StudentAssignmentDetailPageParams;
    if (params && params.assignmentId) {
      this.assignmentId = params.assignmentId;
      await this.loadDetail();
      this.hasLoaded = true;
      return;
    }
    promptAction.showToast({ message: '作业参数缺失，请返回重试' });
  }

  async onPageShow(): Promise<void> {
    if (this.assignmentId.length > 0 && this.hasLoaded) {
      await this.loadDetail();
    }
  }

  async loadDetail(): Promise<void> {
    if (this.assignmentId.length === 0) {
      promptAction.showToast({ message: '作业主键缺失，请返回重试' });
      return;
    }
    this.isLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<StudentAssignmentItem>>(`/api/student/assignments/${this.assignmentId}`);
      if (res.code !== 200 || !res.data) {
        promptAction.showToast({ message: res.message ? res.message : '获取作业详情失败' });
        return;
      }
      this.title = res.data.title;
      this.content = res.data.content;
      this.chapterTitle = res.data.chapterTitle ? res.data.chapterTitle : '暂无';
      this.endTime = this.formatDateTime(res.data.endTime);
      this.statusText = res.data.submissionStatusText ? res.data.submissionStatusText : '未提交';
      this.submissionStatus = res.data.submissionStatus ? res.data.submissionStatus : '';
      this.submitted = res.data.submitted === true;

      if (!this.submitted && this.isExpired()) {
        this.statusText = '已截止';
      }

      if (!this.submitted) {
        this.answerContent = '';
        this.imageUrls = [];
        this.resultScore = '暂无';
        this.resultComment = '暂无';
        this.resultSubmitTime = '暂无';
        this.resultStatus = '未提交';
        return;
      }

      await this.loadSubmissionData();
    } catch (err) {
      console.error('Failed to load assignment detail page:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  async loadSubmissionData(): Promise<void> {
    try {
      const res = await RequestUtil.get<ApiResult<StudentAssignmentSubmissionItem>>(`/api/student/assignments/${this.assignmentId}/my-submission`);
      if (res.code !== 200 || !res.data) {
        return;
      }
      this.answerContent = res.data.answerContent ? res.data.answerContent : '';
      this.imageUrls = res.data.imageUrls ? res.data.imageUrls : [];
      this.resultScore = (res.data.score !== undefined && res.data.score !== null) ? `${res.data.score}` : '暂无';
      this.resultComment = res.data.comment ? res.data.comment : '暂无';
      this.resultSubmitTime = this.formatDateTime(res.data.submitTime);
      this.resultStatus = this.getSubmissionStatusText(res.data.status);
      this.statusText = this.resultStatus;
      this.submissionStatus = res.data.status ? res.data.status : '';
    } catch (err) {
      console.error('Failed to load assignment submission detail:', JSON.stringify(err));
    }
  }

  formatDateTime(value: string | undefined): string {
    if (!value) {
      return '暂无';
    }
    const normalized = value.replace('T', ' ');
    if (normalized.length > 16) {
      return normalized.substring(0, 16);
    }
    return normalized;
  }

  getSubmissionStatusText(status: string | undefined): string {
    if (status === 'GRADED') {
      return '已批改';
    }
    if (status === 'SUBMITTED') {
      return '已提交';
    }
    return '未提交';
  }

  isExpired(): boolean {
    if (!this.endTime || this.endTime === '暂无') {
      return false;
    }
    const endTimestamp = Date.parse(this.endTime.replace(' ', 'T'));
    if (Number.isNaN(endTimestamp)) {
      return false;
    }
    return endTimestamp < Date.now();
  }

  canSubmit(): boolean {
    return this.submissionStatus !== 'GRADED' && !this.isExpired();
  }

  canAddMoreImages(): boolean {
    return this.imageUrls.length < StudentAssignmentDetailPage.MAX_IMAGE_COUNT;
  }

  getStatusColor(): string {
    if (this.statusText === '已批改') {
      return '#2E9B57';
    }
    if (this.statusText === '已提交') {
      return '#5C6BC0';
    }
    if (this.statusText === '已截止') {
      return '#999999';
    }
    return '#1E88E5';
  }

  getSubmitButtonText(): string {
    if (this.submitted) {
      return '重新提交作业';
    }
    return '提交作业';
  }

  getImageSectionTitle(): string {
    if (this.canSubmit()) {
      return `作业图片（最多${StudentAssignmentDetailPage.MAX_IMAGE_COUNT}张）`;
    }
    return '作业图片';
  }

  getAddImageButtonText(): string {
    if (this.isUploadingImage) {
      return '图片上传中...';
    }
    return '从相册选择图片';
  }

  async chooseImages(): Promise<void> {
    if (!this.canSubmit()) {
      return;
    }
    if (!this.canAddMoreImages()) {
      promptAction.showToast({ message: '最多只能上传3张图片' });
      return;
    }
    const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
    photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    photoSelectOptions.maxSelectNumber = StudentAssignmentDetailPage.MAX_IMAGE_COUNT - this.imageUrls.length;
    const photoPicker = new photoAccessHelper.PhotoViewPicker();
    try {
      const photoSelectResult = await photoPicker.select(photoSelectOptions);
      if (!photoSelectResult.photoUris || photoSelectResult.photoUris.length === 0) {
        return;
      }
      for (let index = 0; index < photoSelectResult.photoUris.length; index += 1) {
        await this.uploadPickedImage(photoSelectResult.photoUris[index]);
      }
    } catch (err) {
      console.error('Failed to choose assignment images:', JSON.stringify(err));
    }
  }

  async uploadPickedImage(sourceUri: string): Promise<void> {
    this.isUploadingImage = true;
    try {
      const cacheFileName = this.copyImageToCache(sourceUri);
      const fileType = this.getFileTypeByName(cacheFileName);
      const res = await RequestUtil.uploadCacheFile<ApiResult<AssignmentImageUploadItem>>(
        '/api/student/assignments/upload-image',
        cacheFileName,
        cacheFileName,
        fileType
      );
      if (res.code !== 200 || !res.data || !res.data.imageUrl) {
        promptAction.showToast({ message: res.message ? res.message : '上传图片失败' });
        return;
      }
      this.imageUrls.push(res.data.imageUrl);
    } catch (err) {
      console.error('Failed to upload assignment image:', JSON.stringify(err));
      promptAction.showToast({ message: '上传图片失败，请稍后重试' });
    } finally {
      this.isUploadingImage = false;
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
      return 'assignment-image.jpg';
    }
    const rawName = sourceUri.substring(sourceUri.lastIndexOf('/') + 1);
    if (rawName.length === 0) {
      return 'assignment-image.jpg';
    }
    return rawName;
  }

  getFileTypeByName(fileName: string): string {
    const dotIndex = fileName.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex === fileName.length - 1) {
      return 'jpg';
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  removeImage(index: number): void {
    if (!this.canSubmit()) {
      return;
    }
    if (index < 0 || index >= this.imageUrls.length) {
      return;
    }
    this.imageUrls.splice(index, 1);
    this.imageUrls = [...this.imageUrls];
  }

  async submitAssignment(): Promise<void> {
    if (this.assignmentId.length === 0) {
      promptAction.showToast({ message: '作业主键缺失，请返回重试' });
      return;
    }
    if (!this.canSubmit()) {
      promptAction.showToast({ message: '该作业已批改，当前不可再次提交' });
      return;
    }
    if (this.answerContent.trim().length === 0 && this.imageUrls.length === 0) {
      promptAction.showToast({ message: '请输入作业答案或上传作业图片' });
      return;
    }
    const payload: StudentAssignmentSubmitPayload = {
      answerContent: this.answerContent.trim(),
      imageUrls: this.imageUrls
    };
    try {
      const res = await RequestUtil.post<ApiResult<Object>>(`/api/student/assignments/${this.assignmentId}/submit`, payload);
      if (res.code !== 200) {
        promptAction.showToast({ message: res.message ? res.message : '提交作业失败' });
        return;
      }
      promptAction.showToast({ message: '提交作业成功' });
      await this.loadDetail();
    } catch (err) {
      console.error('Failed to submit assignment detail page:', JSON.stringify(err));
    }
  }

  confirmSubmitAssignment(): void {
    if (this.assignmentId.length === 0) {
      promptAction.showToast({ message: '作业主键缺失，请返回重试' });
      return;
    }
    if (!this.canSubmit()) {
      promptAction.showToast({ message: '该作业已批改，当前不可再次提交' });
      return;
    }
    if (this.answerContent.trim().length === 0 && this.imageUrls.length === 0) {
      promptAction.showToast({ message: '请输入作业答案或上传作业图片' });
      return;
    }

    AlertDialog.show({
      title: this.submitted ? '确认重新提交作业' : '确认提交作业',
      message: this.submitted
        ? '重新提交后将覆盖上一次作业内容，确认继续吗？'
        : '提交后教师将看到你的作答内容，确认现在提交吗？',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: this.submitted ? '重新提交' : '确认提交',
        fontColor: '#4E7CFF',
        action: () => {
          void this.submitAssignment();
        }
      }
    });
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

        Text('作业详情')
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

      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color('#1E88E5')
          Text('加载中...')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 10 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List() {
          ListItem() {
            Column() {
              Row() {
                Text(this.title.length > 0 ? this.title : '作业标题')
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#1F2430')
                  .layoutWeight(1)

                Text(this.statusText)
                  .fontSize(12)
                  .fontColor(this.getStatusColor())
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                  .backgroundColor('#F5F7FB')
                  .borderRadius(12)
              }
              .width('100%')
              .margin({ bottom: 12 })
              .alignItems(VerticalAlign.Center)

              Text(`所属章节：${this.chapterTitle}`)
                .fontSize(14)
                .fontColor('#666666')
                .width('100%')
                .margin({ bottom: 6 })

              Text(`截止时间：${this.endTime}`)
                .fontSize(14)
                .fontColor('#666666')
                .width('100%')
            }
            .width('100%')
            .padding(20)
            .backgroundColor(Color.White)
            .borderRadius(18)
            .alignItems(HorizontalAlign.Start)
          }

          ListItem() {
            Column() {
              Text('作业内容')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor('#1F2430')
                .width('100%')
                .margin({ bottom: 12 })

              Text(this.content.length > 0 ? this.content : '暂无作业内容')
                .fontSize(15)
                .fontColor('#333333')
                .lineHeight(24)
                .width('100%')
            }
            .width('100%')
            .padding(20)
            .margin({ top: 16 })
            .backgroundColor(Color.White)
            .borderRadius(18)
            .alignItems(HorizontalAlign.Start)
          }

          ListItem() {
            Column() {
              Text(this.canSubmit() ? '我的作答' : '我的提交')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor('#1F2430')
                .width('100%')
                .margin({ bottom: 12 })

              if (this.canSubmit()) {
                TextArea({ text: this.answerContent, placeholder: '请输入你的作业答案' })
                  .height(140)
                  .width('100%')
                  .backgroundColor('#F5F7FA')
                  .borderRadius(12)
                  .padding(12)
                  .margin({ bottom: 14 })
                  .onChange((value: string) => {
                    this.answerContent = value;
                  })

                Text(this.getImageSectionTitle())
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#1F2430')
                  .width('100%')
                  .margin({ bottom: 10 })

                if (this.imageUrls.length > 0) {
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.imageUrls, (item: string, index: number) => {
                      Stack({ alignContent: Alignment.TopEnd }) {
                        Image(item)
                          .width(88)
                          .height(88)
                          .borderRadius(12)
                          .objectFit(ImageFit.Cover)

                        Text('x')
                          .fontSize(12)
                          .fontColor(Color.White)
                          .width(20)
                          .height(20)
                          .textAlign(TextAlign.Center)
                          .backgroundColor('#D95C5C')
                          .borderRadius(10)
                          .margin({ top: 6, right: 6 })
                          .onClick(() => {
                            this.removeImage(index);
                          })
                      }
                      .margin({ right: 10, bottom: 10 })
                    }, (item: string, index: number) => `${item}-${index}`)
                  }
                  .width('100%')
                }

                Button(this.getAddImageButtonText())
                  .width('100%')
                  .height(40)
                  .margin({ bottom: 14 })
                  .backgroundColor(this.canAddMoreImages() && !this.isUploadingImage ? '#EEF3FF' : '#F3F4F6')
                  .fontColor(this.canAddMoreImages() && !this.isUploadingImage ? '#4E7CFF' : '#999999')
                  .borderRadius(12)
                  .fontSize(14)
                  .enabled(this.canAddMoreImages() && !this.isUploadingImage)
                  .onClick(async () => {
                    await this.chooseImages();
                  })

                Button(this.getSubmitButtonText())
                  .width('100%')
                  .height(44)
                  .backgroundColor('#4E7CFF')
                  .fontColor(Color.White)
                  .borderRadius(14)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .onClick(() => {
                    this.confirmSubmitAssignment();
                  })
              } else {
                Text(this.answerContent.length > 0 ? this.answerContent : '暂无作答内容')
                  .fontSize(15)
                  .fontColor('#333333')
                  .lineHeight(24)
                  .width('100%')

                if (this.imageUrls.length > 0) {
                  Text(this.getImageSectionTitle())
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#1F2430')
                    .width('100%')
                    .margin({ top: 14, bottom: 10 })

                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.imageUrls, (item: string, index: number) => {
                      Image(item)
                        .width(88)
                        .height(88)
                        .borderRadius(12)
                        .objectFit(ImageFit.Cover)
                        .margin({ right: 10, bottom: 10 })
                    }, (item: string, index: number) => `${item}-${index}`)
                  }
                  .width('100%')
                }
              }

              if (this.submitted) {
                Text(`提交时间：${this.resultSubmitTime}`)
                  .fontSize(13)
                  .fontColor('#8A93A6')
                  .width('100%')
                  .margin({ top: 14 })
              }
            }
            .width('100%')
            .padding(20)
            .margin({ top: 16 })
            .backgroundColor(Color.White)
            .borderRadius(18)
            .alignItems(HorizontalAlign.Start)
          }

          if (this.submissionStatus === 'GRADED') {
            ListItem() {
              Column() {
                Text('批改结果')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#1F2430')
                  .width('100%')
                  .margin({ bottom: 12 })

                Text(`作业分数：${this.resultScore}`)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#2E9B57')
                  .width('100%')
                  .margin({ bottom: 10 })

                Text(`状态：${this.resultStatus}`)
                  .fontSize(14)
                  .fontColor('#666666')
                  .width('100%')
                  .margin({ bottom: 8 })

                Text(`教师评语：${this.resultComment}`)
                  .fontSize(15)
                  .fontColor('#333333')
                  .lineHeight(24)
                  .width('100%')
              }
              .width('100%')
              .padding(20)
              .margin({ top: 16 })
              .backgroundColor(Color.White)
              .borderRadius(18)
              .alignItems(HorizontalAlign.Start)
            }
          }
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 16, bottom: 20 })
        .edgeEffect(EdgeEffect.None)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
