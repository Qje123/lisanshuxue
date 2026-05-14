import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../../utils/RequestUtil';
import {
  ApiResult,
  StudentExamAnswerDetailItem,
  StudentExamRecordDetailItem
} from '../../models/Types';

interface StudentExamDetailPageParams {
  recordId?: string;
}

@Entry
@Component
struct StudentExamDetailPage {
  @State detailRecordId: string = '';
  @State detailPaperTitle: string = '';
  @State detailDurationMinutes: number = 0;
  @State detailPaperTotalScore: string = '0';
  @State detailMyTotalScore: string = '0';
  @State detailSubmitTime: string = '';
  @State detailAnswers: StudentExamAnswerDetailItem[] = [];
  @State isLoading: boolean = false;
  @State currentFilter: string = 'ALL';

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as StudentExamDetailPageParams;
    if (params && params.recordId) {
      this.detailRecordId = params.recordId;
      await this.loadDetail();
      return;
    }
    promptAction.showToast({ message: '成绩记录参数缺失，请返回重试' });
  }

  async loadDetail(): Promise<void> {
    if (this.detailRecordId.length === 0) {
      promptAction.showToast({ message: '成绩记录主键缺失，请返回重试' });
      return;
    }
    this.isLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<StudentExamRecordDetailItem>>(`/api/student/exams/records/${this.detailRecordId}`);
      if (res.code !== 200 || !res.data) {
        promptAction.showToast({ message: res.message ? res.message : '获取答题详情失败' });
        return;
      }
      this.detailPaperTitle = res.data.paperTitle ? res.data.paperTitle : '未知试卷';
      this.detailDurationMinutes = res.data.durationMinutes ? Number(res.data.durationMinutes) : 0;
      this.detailPaperTotalScore = res.data.paperTotalScore ? `${res.data.paperTotalScore}` : '0';
      this.detailMyTotalScore = res.data.totalScore ? `${res.data.totalScore}` : '0';
      this.detailSubmitTime = this.formatDateTime(res.data.submitTime);
      this.detailAnswers = res.data.answers ? res.data.answers : [];
    } catch (err) {
      console.error('Failed to load student exam detail:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  formatDateTime(value: string | undefined): string {
    if (!value) {
      return '暂无';
    }
    return value.replace('T', ' ');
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

  getDurationText(value: number): string {
    if (!value || value <= 0) {
      return '暂无';
    }
    return `${value} 分钟`;
  }

  getQuestionTypeText(value: string): string {
    if (value === 'JUDGE') {
      return '判断题';
    }
    if (value === 'BLANK') {
      return '填空题';
    }
    return '单选题';
  }

  getAnswerText(value: string | undefined, questionType: string): string {
    if (!value || value.length === 0) {
      return '未作答';
    }
    if (questionType === 'BLANK') {
      return value;
    }
    if (questionType === 'JUDGE') {
      return value === 'A' ? 'A（正确）' : 'B（错误）';
    }
    return value;
  }

  getCorrectCount(): number {
    let count = 0;
    this.detailAnswers.forEach((item: StudentExamAnswerDetailItem) => {
      if (item.isCorrect === 1) {
        count += 1;
      }
    });
    return count;
  }

  isAnswerCorrect(item: StudentExamAnswerDetailItem): boolean {
    return item.isCorrect === 1;
  }

  getVisibleAnswers(): StudentExamAnswerDetailItem[] {
    if (this.currentFilter !== 'WRONG_ONLY') {
      return this.detailAnswers;
    }
    const wrongAnswers: StudentExamAnswerDetailItem[] = [];
    this.detailAnswers.forEach((item: StudentExamAnswerDetailItem) => {
      if (!this.isAnswerCorrect(item)) {
        wrongAnswers.push(item);
      }
    });
    return wrongAnswers;
  }

  getScoreColor(): string {
    const myScore = Number.parseFloat(this.detailMyTotalScore) || 0;
    const totalScore = Number.parseFloat(this.detailPaperTotalScore) || 100;
    if (totalScore > 0 && myScore / totalScore < 0.6) {
      return '#D95C5C'; // Red for fail
    }
    return '#2E9B57'; // Green for pass
  }

  getOptionLabelColor(label: string, studentAnswer: string | undefined, correctAnswer: string): string {
    if (label === correctAnswer) return '#2E9B57';
    if (label === studentAnswer && label !== correctAnswer) return '#D95C5C';
    return '#5D6785';
  }

  getOptionLabelBgColor(label: string, studentAnswer: string | undefined, correctAnswer: string): string {
    if (label === correctAnswer) return '#EDF8F1';
    if (label === studentAnswer && label !== correctAnswer) return '#FFF1F1';
    return '#F2F3F5';
  }

  getOptionTextColor(label: string, studentAnswer: string | undefined, correctAnswer: string): string {
    if (label === correctAnswer) return '#2E9B57';
    if (label === studentAnswer && label !== correctAnswer) return '#D95C5C';
    return '#1F2430';
  }

  getOptionBgColor(label: string, studentAnswer: string | undefined, correctAnswer: string): string {
    if (label === correctAnswer) return '#F2FAF5';
    if (label === studentAnswer && label !== correctAnswer) return '#FFF7F7';
    return 'transparent';
  }

  getOptionBorderColor(label: string, studentAnswer: string | undefined, correctAnswer: string): string {
    if (label === correctAnswer) return '#A8DDBA';
    if (label === studentAnswer && label !== correctAnswer) return '#F3BABA';
    return '#E5E7EB';
  }

  @Builder OptionItem(label: string, text: string, studentAnswer: string | undefined, correctAnswer: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.getOptionLabelColor(label, studentAnswer, correctAnswer))
        .width(28)
        .height(28)
        .textAlign(TextAlign.Center)
        .backgroundColor(this.getOptionLabelBgColor(label, studentAnswer, correctAnswer))
        .borderRadius(14)
        .margin({ right: 12 })

      Text(text)
        .fontSize(15)
        .fontColor(this.getOptionTextColor(label, studentAnswer, correctAnswer))
        .layoutWeight(1)
        .lineHeight(22)
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.getOptionBgColor(label, studentAnswer, correctAnswer))
    .borderRadius(8)
    .margin({ bottom: 8 })
    .borderWidth(1)
    .borderColor(this.getOptionBorderColor(label, studentAnswer, correctAnswer))
    .alignItems(VerticalAlign.Center)
  }

  @Builder FilterChip(label: string, value: string) {
    Text(label)
      .fontSize(14)
      .fontColor(this.currentFilter === value ? '#2E5BFF' : '#5D6785')
      .padding({ left: 16, right: 16, top: 6, bottom: 6 })
      .backgroundColor(this.currentFilter === value ? '#EAEFFF' : '#F2F3F5')
      .borderRadius(16)
      .margin({ right: 12 })
      .onClick(() => {
        this.currentFilter = value;
      })
  }

  build() {
    Column() {
      Row() {
        Text('答题详情')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1F2430')
        Blank()
      }
      .width('100%')
      .padding({ top: 16, bottom: 12, left: 20, right: 20 })
      .backgroundColor(Color.White)
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column() {
          if (this.isLoading) {
            Column() {
              LoadingProgress()
                .width(36)
                .height(36)
                .color('#2E5BFF')
              Text('加载中...')
                .fontSize(14)
                .fontColor('#8A93A6')
                .margin({ top: 12 })
            }
            .width('100%')
            .padding({ top: 60, bottom: 60 })
          } else {
            Column() {
              // 成绩概览卡片
              Column() {
                Text(this.detailPaperTitle)
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#1F2430')
                  .width('100%')
                  .margin({ bottom: 20 })

                Row() {
                  Column() {
                    Text('得分')
                      .fontSize(13)
                      .fontColor('#8A93A6')
                      .margin({ bottom: 4 })
                    Row() {
                      Text(this.formatScore(this.detailMyTotalScore))
                        .fontSize(36)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(this.getScoreColor())
                      Text(` / ${this.formatScore(this.detailPaperTotalScore)}`)
                        .fontSize(16)
                        .fontWeight(FontWeight.Medium)
                        .fontColor('#8A93A6')
                        .margin({ bottom: 6, left: 4 })
                    }
                    .alignItems(VerticalAlign.Bottom)
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)

                  Column() {
                    Text('答对题数')
                      .fontSize(13)
                      .fontColor('#8A93A6')
                      .margin({ bottom: 4 })
                    Text(`${this.getCorrectCount()} / ${this.detailAnswers.length}`)
                      .fontSize(22)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#1F2430')
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                }
                .width('100%')
                .margin({ bottom: 20 })

                Divider().color('#F2F3F5').margin({ bottom: 12 })

                Row() {
                  Text(`用时：${this.getDurationText(this.detailDurationMinutes)}`)
                    .fontSize(12)
                    .fontColor('#8A93A6')
                  Text(`提交于：${this.detailSubmitTime}`)
                    .fontSize(12)
                    .fontColor('#8A93A6')
                }
                .width('100%')
                .justifyContent(FlexAlign.SpaceBetween)
              }
              .width('100%')
              .padding({ top: 20, bottom: 16, left: 20, right: 20 })
              .margin({ bottom: 16 })
              .backgroundColor(Color.White)
              .borderRadius(16)

              // 筛选标签
              Row() {
                this.FilterChip('全部题目', 'ALL')
                this.FilterChip('只看错题', 'WRONG_ONLY')
              }
              .width('100%')
              .margin({ bottom: 16, left: 4 })

              // 题目列表
              ForEach(this.getVisibleAnswers(), (item: StudentExamAnswerDetailItem, index: number) => {
                Column() {
                  Row() {
                    Text(`${this.getQuestionTypeText(item.questionType)} | 第 ${index + 1} 题`)
                      .fontSize(13)
                      .fontColor('#8A93A6')
                    Blank()
                    Text(this.isAnswerCorrect(item) ? '正确' : '错误')
                      .fontSize(12)
                      .fontColor(this.isAnswerCorrect(item) ? '#2E9B57' : '#D95C5C')
                      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      .backgroundColor(this.isAnswerCorrect(item) ? '#EDF8F1' : '#FFF1F1')
                      .borderRadius(6)
                  }
                  .width('100%')
                  .margin({ bottom: 12 })

                  Text(item.stem)
                    .fontSize(16)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#1F2430')
                    .width('100%')
                    .margin({ bottom: 16 })
                    .lineHeight(24)

                  if (!item.studentAnswer || item.studentAnswer.length === 0) {
                    Text('未作答')
                      .fontSize(14)
                      .fontColor('#D95C5C')
                      .width('100%')
                      .margin({ bottom: 12 })
                  }

                  // 答题结果区（选项展示）
                  Column() {
                    if (item.questionType === 'BLANK') {
                      Column() {
                        Text(`你的答案：${this.getAnswerText(item.studentAnswer, item.questionType)}`)
                          .fontSize(14)
                          .fontColor(this.isAnswerCorrect(item) ? '#2E9B57' : '#D95C5C')
                          .width('100%')
                          .margin({ bottom: 8 })
                        Text(`正确答案：${this.getAnswerText(item.correctAnswer, item.questionType)}`)
                          .fontSize(14)
                          .fontColor('#2E9B57')
                          .width('100%')
                      }
                      .width('100%')
                    } else if (item.questionType === 'SINGLE') {
                      if (item.optionA) {
                        this.OptionItem('A', item.optionA, item.studentAnswer, item.correctAnswer)
                      }
                      if (item.optionB) {
                        this.OptionItem('B', item.optionB, item.studentAnswer, item.correctAnswer)
                      }
                      if (item.optionC) {
                        this.OptionItem('C', item.optionC, item.studentAnswer, item.correctAnswer)
                      }
                      if (item.optionD) {
                        this.OptionItem('D', item.optionD, item.studentAnswer, item.correctAnswer)
                      }
                    } else if (item.questionType === 'JUDGE') {
                      this.OptionItem('A', '正确', item.studentAnswer, item.correctAnswer)
                      this.OptionItem('B', '错误', item.studentAnswer, item.correctAnswer)
                    }
                  }
                  .width('100%')
                  .margin({ bottom: item.analysis ? 14 : 0 })

                  if (item.analysis) {
                    Column() {
                      Text('解析')
                        .fontSize(13)
                        .fontColor('#8A93A6')
                        .margin({ bottom: 6 })
                      Text(item.analysis)
                        .fontSize(14)
                        .fontColor('#5D6785')
                        .lineHeight(22)
                    }
                    .width('100%')
                    .alignItems(HorizontalAlign.Start)
                  }
                }
                .width('100%')
                .padding(20)
                .margin({ bottom: 12 })
                .backgroundColor(Color.White)
                .borderRadius(16)
              })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 8, bottom: 24 })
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
    .backgroundColor('#F4F5F7')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
