import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../../utils/RequestUtil';
import {
  ApiResult,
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
  @State paperId: string = '';
  @State title: string = '';
  @State totalScore: string = '0';
  @State durationMinutes: number = 0;
  @State deadlineTime: string = '';
  @State remainingSeconds: number = 0;
  @State countdownText: string = '--:--';
  @State questionList: StudentPaperQuestionItem[] = [];
  @State answerMapText: string = '{}';
  @State isLoading: boolean = false;
  @State isSubmitting: boolean = false;
  @State showSubmitSuccess: boolean = false;
  @State submitRecordId: string = '';
  @State submitScore: string = '0';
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
    questions.forEach((item: StudentPaperQuestionItem) => {
      answerMap[item.questionId] = '';
    });
    this.answerMapText = JSON.stringify(answerMap);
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

  getQuestionTypeText(value: string): string {
    return value === 'JUDGE' ? '判断题' : '单选题';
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

  isAnswerSelected(questionId: string, answer: string): boolean {
    return this.getAnswer(questionId) === answer;
  }

  buildSubmitAnswers(): StudentExamAnswerPayloadItem[] {
    const payload: StudentExamAnswerPayloadItem[] = [];
    this.questionList.forEach((item: StudentPaperQuestionItem) => {
      payload.push({
        questionId: item.questionId,
        studentAnswer: this.getAnswer(item.questionId)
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

  build() {
    Column() {
      Row() {

        Text(this.showSubmitSuccess ? '提交成功' : '在线测试')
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
              Text('提交成功')
                .fontSize(26)
                .fontWeight(FontWeight.Bold)
                .fontColor('#43A047')
                .margin({ bottom: 12 })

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

              Text(`答题时长：${this.formatDurationText(this.durationMinutes)}｜剩余时间：${this.countdownText}`)
                .fontSize(15)
                .fontColor(this.remainingSeconds <= 300 ? '#D95C5C' : '#666666')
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
                .onClick(async () => {
                  await this.submitExam();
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
