import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import fs from '@ohos.file.fs';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { RequestUtil } from '../../utils/RequestUtil';
import {
  ApiResult,
  AssignmentImageUploadItem,
  StudentExamAnswerPayloadItem,
  StudentExamSubmitPayload,
  StudentExamSubmitResultItem,
  StudentPaperDetailItem,
  StudentPaperQuestionItem
} from '../../models/Types';

interface StudentExamAnswerPageParams {
  paperId?: string;
}

@Entry
@Component
struct StudentExamAnswerPage {
  private static readonly MAX_SUBJECTIVE_IMAGE_COUNT: number = 3;

  @State paperId: string = '';
  @State title: string = '';
  @State totalScore: string = '0';
  @State durationMinutes: number = 0;
  @State deadlineTime: string = '';
  @State remainingSeconds: number = 0;
  @State countdownText: string = '--:--';
  @State questionList: StudentPaperQuestionItem[] = [];
  @State answerMapText: string = '{}';
  @State answerImageMapText: string = '{}';
  @State isLoading: boolean = false;
  @State isSubmitting: boolean = false;
  @State isUploadingImage: boolean = false;
  @State uploadingQuestionId: string = '';
  @State showSubmitSuccess: boolean = false;
  @State submitRecordId: string = '';
  @State submitScore: string = '0';
  @State submitStatus: string = '';
  @State allowLeavePage: boolean = false;
  private countdownTimerId: number = -1;

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as StudentExamAnswerPageParams;
    if (params && params.paperId) {
      this.paperId = params.paperId;
      await this.loadPaperDetail();
      return;
    }
    promptAction.showToast({ message: '试卷参数缺失，请返回重试' });
  }

  aboutToDisappear(): void {
    this.stopCountdown();
  }

  onBackPress(): boolean {
    if (this.shouldConfirmLeave()) {
      this.confirmLeaveExam();
      return true;
    }
    return false;
  }

  async loadPaperDetail(): Promise<void> {
    if (this.paperId.length === 0) {
      promptAction.showToast({ message: '试卷主键缺失，请返回重试' });
      return;
    }
    this.isLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<StudentPaperDetailItem>>(`/api/student/papers/${this.paperId}`);
      if (res.code !== 200 || !res.data) {
        promptAction.showToast({ message: res.message ? res.message : '获取试卷详情失败' });
        return;
      }
      this.title = res.data.title;
      this.totalScore = res.data.totalScore ? `${res.data.totalScore}` : '0';
      this.durationMinutes = res.data.durationMinutes ? Number(res.data.durationMinutes) : 0;
      this.deadlineTime = res.data.deadlineTime ? res.data.deadlineTime : '';
      this.questionList = res.data.questions ? res.data.questions : [];
      this.initAnswerMap(this.questionList);
      this.startCountdown();
    } catch (err) {
      console.error('Failed to load student paper detail:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  initAnswerMap(questions: StudentPaperQuestionItem[]): void {
    const answerMap: Record<string, string> = {};
    const answerImageMap: Record<string, string[]> = {};
    questions.forEach((item: StudentPaperQuestionItem) => {
      answerMap[item.questionId] = '';
      answerImageMap[item.questionId] = [];
    });
    this.answerMapText = JSON.stringify(answerMap);
    this.answerImageMapText = JSON.stringify(answerImageMap);
  }

  getAnswerMap(): Record<string, string> {
    try {
      return JSON.parse(this.answerMapText) as Record<string, string>;
    } catch (err) {
      console.error('Failed to parse answer map:', JSON.stringify(err));
      return {};
    }
  }

  setAnswer(questionId: string, answer: string): void {
    const answerMap = this.getAnswerMap();
    answerMap[questionId] = answer;
    this.answerMapText = JSON.stringify(answerMap);
  }

  getAnswer(questionId: string): string {
    const answerMap = this.getAnswerMap();
    const answer = answerMap[questionId];
    return answer ? answer : '';
  }

  getAnswerImageMap(): Record<string, string[]> {
    try {
      return JSON.parse(this.answerImageMapText) as Record<string, string[]>;
    } catch (err) {
      console.error('Failed to parse answer image map:', JSON.stringify(err));
      return {};
    }
  }

  setAnswerImages(questionId: string, imageUrls: string[]): void {
    const answerImageMap = this.getAnswerImageMap();
    answerImageMap[questionId] = imageUrls;
    this.answerImageMapText = JSON.stringify(answerImageMap);
  }

  getAnswerImages(questionId: string): string[] {
    const answerImageMap = this.getAnswerImageMap();
    const imageUrls = answerImageMap[questionId];
    return imageUrls ? imageUrls : [];
  }

  getQuestionTypeText(value: string): string {
    if (value === 'JUDGE') {
      return '判断题';
    }
    if (value === 'BLANK') {
      return '填空题';
    }
    if (value === 'SUBJECTIVE') {
      return '主观题';
    }
    return '单选题';
  }

  getAnsweredCount(): number {
    const answerMap = this.getAnswerMap();
    const answerImageMap = this.getAnswerImageMap();
    let count = 0;
    this.questionList.forEach((item: StudentPaperQuestionItem) => {
      const answer = answerMap[item.questionId];
      const imageUrls = answerImageMap[item.questionId];
      if ((answer && answer.trim().length > 0) || (imageUrls && imageUrls.length > 0)) {
        count++;
      }
    });
    return count;
  }

  getCountdownColor(): string {
    if (this.remainingSeconds > 0 && this.remainingSeconds <= 300) {
      return '#D95C5C';
    }
    return '#1E88E5';
  }

  formatScore(value: string | undefined): string {
    if (!value) {
      return '0';
    }
    const score = Number.parseFloat(value);
    if (Number.isNaN(score)) {
      return value;
    }
    return `${score}`;
  }

  parseTime(value: string | undefined): number {
    if (!value) {
      return 0;
    }
    const timestamp = new Date(value.replace(' ', 'T')).getTime();
    if (Number.isNaN(timestamp)) {
      return 0;
    }
    return timestamp;
  }

  formatDurationText(value: number): string {
    if (!value || value <= 0) {
      return '暂无';
    }
    return `${value} 分钟`;
  }

  updateCountdown(): void {
    const deadline = this.parseTime(this.deadlineTime);
    if (deadline <= 0) {
      this.remainingSeconds = 0;
      this.countdownText = '--:--';
      return;
    }
    const remaining = Math.floor((deadline - Date.now()) / 1000);
    if (remaining <= 0) {
      this.remainingSeconds = 0;
      this.countdownText = '00:00';
      this.stopCountdown();
      void this.handleTimeExpired();
      return;
    }
    this.remainingSeconds = remaining;
    const minutes = Math.floor(remaining / 60);
    const seconds = remaining % 60;
    this.countdownText = `${minutes < 10 ? '0' : ''}${minutes}:${seconds < 10 ? '0' : ''}${seconds}`;
  }

  startCountdown(): void {
    this.stopCountdown();
    this.updateCountdown();
    if (this.showSubmitSuccess || this.remainingSeconds <= 0) {
      return;
    }
    this.countdownTimerId = setInterval(() => {
      this.updateCountdown();
    }, 1000);
  }

  stopCountdown(): void {
    if (this.countdownTimerId >= 0) {
      clearInterval(this.countdownTimerId);
      this.countdownTimerId = -1;
    }
  }

  async handleTimeExpired(): Promise<void> {
    if (this.showSubmitSuccess || this.isSubmitting) {
      return;
    }
    promptAction.showToast({ message: '答题时间已到，正在自动交卷' });
    await this.submitExam();
  }

  shouldConfirmLeave(): boolean {
    return !this.allowLeavePage && !this.showSubmitSuccess && !this.isSubmitting;
  }

  confirmLeaveExam(): void {
    AlertDialog.show({
      title: '确认退出考试',
      message: '退出后本次未提交的作答不会保存，倒计时仍会继续。确认离开当前答题页面吗？',
      autoCancel: true,
      primaryButton: {
        value: '继续答题',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认退出',
        fontColor: '#D95C5C',
        action: () => {
          this.allowLeavePage = true;
          router.back();
        }
      }
    });
  }

  handleBackAction(): void {
    if (this.showSubmitSuccess) {
      router.back();
      return;
    }
    this.confirmLeaveExam();
  }

  canAddSubjectiveImages(questionId: string): boolean {
    return this.getAnswerImages(questionId).length < StudentExamAnswerPage.MAX_SUBJECTIVE_IMAGE_COUNT;
  }

  getSubjectiveImageButtonText(questionId: string): string {
    if (this.isUploadingImage && this.uploadingQuestionId === questionId) {
      return '图片上传中...';
    }
    return '从相册选择图片';
  }

  async chooseSubjectiveImages(questionId: string): Promise<void> {
    if (!this.canAddSubjectiveImages(questionId)) {
      promptAction.showToast({ message: '每道主观题最多上传3张图片' });
      return;
    }
    const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
    photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    photoSelectOptions.maxSelectNumber =
      StudentExamAnswerPage.MAX_SUBJECTIVE_IMAGE_COUNT - this.getAnswerImages(questionId).length;
    const photoPicker = new photoAccessHelper.PhotoViewPicker();
    try {
      const photoSelectResult = await photoPicker.select(photoSelectOptions);
      if (!photoSelectResult.photoUris || photoSelectResult.photoUris.length === 0) {
        return;
      }
      for (let index = 0; index < photoSelectResult.photoUris.length; index += 1) {
        await this.uploadSubjectiveImage(questionId, photoSelectResult.photoUris[index]);
      }
    } catch (err) {
      console.error('Failed to choose exam answer images:', JSON.stringify(err));
    }
  }

  async uploadSubjectiveImage(questionId: string, sourceUri: string): Promise<void> {
    this.isUploadingImage = true;
    this.uploadingQuestionId = questionId;
    try {
      const cacheFileName = this.copyImageToCache(sourceUri);
      const fileType = this.getFileTypeByName(cacheFileName);
      const res = await RequestUtil.uploadCacheFile<ApiResult<AssignmentImageUploadItem>>(
        '/api/student/exams/upload-image',
        cacheFileName,
        cacheFileName,
        fileType
      );
      if (res.code !== 200 || !res.data || !res.data.imageUrl) {
        promptAction.showToast({ message: res.message ? res.message : '上传图片失败' });
        return;
      }
      const nextImages = this.getAnswerImages(questionId);
      nextImages.push(res.data.imageUrl);
      this.setAnswerImages(questionId, nextImages);
    } catch (err) {
      console.error('Failed to upload exam answer image:', JSON.stringify(err));
      promptAction.showToast({ message: '上传图片失败，请稍后重试' });
    } finally {
      this.isUploadingImage = false;
      this.uploadingQuestionId = '';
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
      return 'exam-answer-image.jpg';
    }
    const rawName = sourceUri.substring(sourceUri.lastIndexOf('/') + 1);
    if (rawName.length === 0) {
      return 'exam-answer-image.jpg';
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

  removeSubjectiveImage(questionId: string, imageIndex: number): void {
    const imageUrls = this.getAnswerImages(questionId);
    if (imageIndex < 0 || imageIndex >= imageUrls.length) {
      return;
    }
    imageUrls.splice(imageIndex, 1);
    this.setAnswerImages(questionId, imageUrls);
  }

  isAnswerSelected(questionId: string, answer: string): boolean {
    return this.getAnswer(questionId) === answer;
  }

  getUnansweredQuestionCount(): number {
    let count = 0;
    this.questionList.forEach((item: StudentPaperQuestionItem) => {
      if (this.getAnswer(item.questionId).trim().length === 0 && this.getAnswerImages(item.questionId).length === 0) {
        count += 1;
      }
    });
    return count;
  }

  confirmSubmitExam(): void {
    if (this.isSubmitting || this.showSubmitSuccess) {
      return;
    }
    if (this.paperId.length === 0) {
      promptAction.showToast({ message: '试卷主键缺失，请返回重试' });
      return;
    }
    if (this.questionList.length === 0) {
      promptAction.showToast({ message: '试卷暂无题目，无法提交' });
      return;
    }

    const unansweredCount = this.getUnansweredQuestionCount();
    AlertDialog.show({
      title: unansweredCount > 0 ? '仍有题目未作答' : '确认提交试卷',
      message: unansweredCount > 0
        ? `当前还有 ${unansweredCount} 道题未作答，提交后未作答题目将按空答案处理，确认提交吗？`
        : '提交后不能再修改答案，确认现在交卷吗？',
      autoCancel: true,
      primaryButton: {
        value: '继续答题',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认提交',
        fontColor: '#FB8C00',
        action: () => {
          void this.submitExam();
        }
      }
    });
  }

  buildSubmitAnswers(): StudentExamAnswerPayloadItem[] {
    const payload: StudentExamAnswerPayloadItem[] = [];
    this.questionList.forEach((item: StudentPaperQuestionItem) => {
      payload.push({
        questionId: item.questionId,
        studentAnswer: this.getAnswer(item.questionId),
        imageUrls: item.questionType === 'SUBJECTIVE' ? this.getAnswerImages(item.questionId) : []
      });
    });
    return payload;
  }

  async submitExam(): Promise<void> {
    if (this.isSubmitting || this.showSubmitSuccess) {
      return;
    }
    if (this.paperId.length === 0) {
      promptAction.showToast({ message: '试卷主键缺失，请返回重试' });
      return;
    }
    if (this.questionList.length === 0) {
      promptAction.showToast({ message: '试卷暂无题目，无法提交' });
      return;
    }
    this.isSubmitting = true;
    const payload: StudentExamSubmitPayload = {
      paperId: this.paperId,
      answers: this.buildSubmitAnswers()
    };
    try {
      const res = await RequestUtil.post<ApiResult<StudentExamSubmitResultItem>>('/api/student/exams/submit', payload);
      if (res.code !== 200 || !res.data) {
        promptAction.showToast({ message: res.message ? res.message : '提交试卷失败' });
        return;
      }
      this.stopCountdown();
      this.submitRecordId = res.data.recordId;
      this.submitScore = res.data.totalScore ? `${res.data.totalScore}` : '0';
      this.submitStatus = res.data.status ? res.data.status : '';
      this.showSubmitSuccess = true;
    } catch (err) {
      console.error('Failed to submit exam:', JSON.stringify(err));
    } finally {
      this.isSubmitting = false;
    }
  }

  goResultPage(): void {
    if (this.submitRecordId.length === 0) {
      promptAction.showToast({ message: '成绩记录不存在，请返回列表重试' });
      return;
    }
    router.pushUrl({
      url: 'pages/Student/StudentExamDetailPage',
      params: {
        recordId: this.submitRecordId
      }
    });
  }

  isWaitingForGrade(): boolean {
    return this.submitStatus === 'SUBMITTED';
  }

  @Builder AnswerOption(questionId: string, label: string, content: string, selectedColor: string) {
    Row() {
      Text(`${label}.`)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.isAnswerSelected(questionId, label) ? Color.White : '#333333')
        .margin({ right: 8 })
      Text(content)
        .fontSize(15)
        .fontColor(this.isAnswerSelected(questionId, label) ? Color.White : '#333333')
        .layoutWeight(1)
    }
    .width('100%')
    .padding(14)
    .margin({ bottom: 10 })
    .backgroundColor(this.isAnswerSelected(questionId, label) ? selectedColor : '#F5F7FA')
    .borderRadius(12)
    .onClick(() => {
      this.setAnswer(questionId, label);
    })
  }

  @Builder BlankAnswerInput(questionId: string) {
    Column() {
      Text('请填写答案')
        .fontSize(14)
        .fontColor('#666666')
        .width('100%')
        .margin({ bottom: 8 })

      TextInput({ text: this.getAnswer(questionId), placeholder: '请输入填空答案' })
        .type(InputType.Normal)
        .height(48)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .padding({ left: 14, right: 14 })
        .onChange((value: string) => {
          this.setAnswer(questionId, value);
        })
    }
    .width('100%')
    .margin({ bottom: 8 })
  }

  @Builder SubjectiveAnswerInput(questionId: string) {
    Column() {
      Text('请填写主观题答案')
        .fontSize(14)
        .fontColor('#666666')
        .width('100%')
        .margin({ bottom: 8 })

      TextArea({ text: this.getAnswer(questionId), placeholder: '请输入你的作答内容' })
        .height(120)
        .width('100%')
        .backgroundColor('#F5F7FA')
        .borderRadius(12)
        .padding(12)
        .onChange((value: string) => {
          this.setAnswer(questionId, value);
        })

      Text(`答题图片（最多${StudentExamAnswerPage.MAX_SUBJECTIVE_IMAGE_COUNT}张）`)
        .fontSize(14)
        .fontColor('#666666')
        .width('100%')
        .margin({ top: 12, bottom: 8 })

      if (this.getAnswerImages(questionId).length > 0) {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.getAnswerImages(questionId), (item: string, index: number) => {
            Stack({ alignContent: Alignment.TopEnd }) {
              Image(item)
                .width(82)
                .height(82)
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
                  this.removeSubjectiveImage(questionId, index);
                })
            }
            .margin({ right: 10, bottom: 10 })
          }, (item: string, index: number) => `${item}-${index}`)
        }
        .width('100%')
      }

      Button(this.getSubjectiveImageButtonText(questionId))
        .width('100%')
        .height(40)
        .margin({ top: 4 })
        .backgroundColor(this.canAddSubjectiveImages(questionId) && !this.isUploadingImage ? '#EEF3FF' : '#F3F4F6')
        .fontColor(this.canAddSubjectiveImages(questionId) && !this.isUploadingImage ? '#4E7CFF' : '#999999')
        .borderRadius(12)
        .fontSize(14)
        .enabled(this.canAddSubjectiveImages(questionId) && !this.isUploadingImage)
        .onClick(async () => {
          await this.chooseSubjectiveImages(questionId);
        })
    }
    .width('100%')
    .margin({ bottom: 8 })
  }

  @Builder ExamStatusBar() {
    Row() {
      Column() {
        Text('剩余时间')
          .fontSize(12)
          .fontColor('#7B8794')
          .margin({ bottom: 2 })
        Text(this.countdownText)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.getCountdownColor())
      }
      .layoutWeight(1)

      Column() {
        Text('已答')
          .fontSize(12)
          .fontColor('#7B8794')
          .margin({ bottom: 2 })
        Text(`${this.getAnsweredCount()}/${this.questionList.length}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)

      Column() {
        Text('总分')
          .fontSize(12)
          .fontColor('#7B8794')
          .margin({ bottom: 2 })
        Text(`${this.totalScore} 分`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .border({ width: { top: 1 }, color: '#EEF1F6' })
    .shadow({ radius: 8, color: 'rgba(0,0,0,0.04)', offsetX: 0, offsetY: 2 })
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
            this.handleBackAction();
          })

        Text(this.showSubmitSuccess ? '提交成功' : '在线测试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank()
          .width(28)
      }
      .width('100%')
      .padding({ top: 20, bottom: 20, left: 20, right: 20 })
      .backgroundColor(Color.White)
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.05)', offsetX: 0, offsetY: 2 })
      .alignItems(VerticalAlign.Center)

      if (!this.showSubmitSuccess) {
        this.ExamStatusBar()
      }

      Scroll() {
        Column() {
          if (this.isLoading) {
            Column() {
              LoadingProgress()
                .width(40)
                .height(40)
                .color('#FB8C00')
              Text('加载中...')
                .fontSize(14)
                .fontColor('#999999')
                .margin({ top: 10 })
            }
            .width('100%')
            .padding({ top: 48, bottom: 48 })
          } else if (this.showSubmitSuccess) {
            Column() {
              Text('已成功提交')
                .fontSize(26)
                .fontWeight(FontWeight.Bold)
                .fontColor('#43A047')
                .margin({ bottom: 12 })

              Text(this.title)
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
                .fontColor('#333333')
                .textAlign(TextAlign.Center)
                .width('100%')
                .margin({ bottom: this.isWaitingForGrade() ? 10 : 12 })

              if (this.isWaitingForGrade()) {
                Text('请耐心等待教师批改。')
                  .fontSize(16)
                  .fontColor('#666666')
                  .textAlign(TextAlign.Center)
                  .width('100%')
                  .margin({ bottom: 24 })
              } else {
                Text(`本次得分：${this.submitScore} 分`)
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#333333')
                  .margin({ bottom: 24 })

                Button('查看测试成绩')
                  .width('100%')
                  .height(44)
                  .backgroundColor('#43A047')
                  .fontColor(Color.White)
                  .borderRadius(12)
                  .margin({ bottom: 12 })
                  .onClick(() => {
                    this.goResultPage();
                  })
              }

              Button('返回测试列表')
                .width('100%')
                .height(44)
                .backgroundColor('#FB8C00')
                .fontColor(Color.White)
                .borderRadius(12)
                .onClick(() => {
                  router.back();
                })
            }
            .width('100%')
            .padding(24)
            .margin({ top: 16, bottom: 16 })
            .backgroundColor(Color.White)
            .borderRadius(16)
            .shadow({ radius: 10, color: 'rgba(0,0,0,0.04)', offsetX: 0, offsetY: 3 })
          } else {
            Column() {
              Text(this.title)
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
                .width('100%')
                .margin({ bottom: 8 })

              Text(`总分：${this.totalScore}`)
                .fontSize(15)
                .fontColor('#666666')
                .width('100%')
                .margin({ bottom: 4 })
              Text(`答题时长：${this.formatDurationText(this.durationMinutes)}`)
                .fontSize(15)
                .fontColor('#666666')
                .width('100%')
                .margin({ bottom: 18 })

              ForEach(this.questionList, (item: StudentPaperQuestionItem, index: number) => {
                Column() {
                  Text(`题目 ${index + 1}：${item.stem}`)
                    .fontSize(17)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333333')
                    .width('100%')
                    .margin({ bottom: 8 })

                  Text(`题型：${this.getQuestionTypeText(item.questionType)}｜分值：${this.formatScore(item.score)}`)
                    .fontSize(13)
                    .fontColor('#666666')
                    .width('100%')
                    .margin({ bottom: 14 })

                  if (item.questionType === 'SUBJECTIVE') {
                    this.SubjectiveAnswerInput(item.questionId)
                  } else if (item.questionType === 'BLANK') {
                    this.BlankAnswerInput(item.questionId)
                  } else {
                    this.AnswerOption(item.questionId, 'A', item.optionA ? item.optionA : '', '#1E88E5')
                    this.AnswerOption(item.questionId, 'B', item.optionB ? item.optionB : '', '#1E88E5')

                    if (item.questionType !== 'JUDGE') {
                      Column() {
                        this.AnswerOption(item.questionId, 'C', item.optionC ? item.optionC : '', '#1E88E5')
                        this.AnswerOption(item.questionId, 'D', item.optionD ? item.optionD : '', '#1E88E5')
                      }
                      .width('100%')
                    }
                  }
                }
                .width('100%')
                .padding(20)
                .margin({ bottom: 16 })
                .backgroundColor(Color.White)
                .borderRadius(16)
                .shadow({ radius: 10, color: 'rgba(0,0,0,0.03)', offsetX: 0, offsetY: 3 })
              })

              Button(this.isSubmitting ? '提交中...' : '提交试卷')
                .width('100%')
                .height(44)
                .backgroundColor(this.isSubmitting ? '#D7DCE3' : '#FB8C00')
                .fontColor(Color.White)
                .borderRadius(12)
                .enabled(!this.isSubmitting)
                .margin({ top: 8, bottom: 6 })
                .onClick(() => {
                  this.confirmSubmitExam();
                })
            }
            .width('100%')
            .padding(16)
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .justifyContent(FlexAlign.Start)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
