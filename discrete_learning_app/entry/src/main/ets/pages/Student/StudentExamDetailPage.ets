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
    return value === 'JUDGE' ? '判断题' : '单选题';
  }

  getAnswerText(value: string | undefined, questionType: string): string {
    if (!value || value.length === 0) {
      return '未作答';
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

  @Builder FilterChip(label: string, value: string) {
    Text(label)
      .fontSize(14)
      .fontColor(this.currentFilter === value ? Color.White : '#5D6785')
      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
      .backgroundColor(this.currentFilter === value ? '#4E7CFF' : '#EEF2FF')
      .borderRadius(16)
      .margin({ right: 10 })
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
                .color('#FFB300')
              Text('加载中...')
                .fontSize(14)
                .fontColor('#999999')
                .margin({ top: 10 })
            }
            .width('100%')
            .padding({ top: 48, bottom: 48 })
          } else {
            Column() {
              Column() {
                Text(this.detailPaperTitle)
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#1F2430')
                  .width('100%')
                  .margin({ bottom: 14 })

                Text(`本次得分：${this.formatScore(this.detailMyTotalScore)}`)
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#2E9B57')
                  .width('100%')
                  .margin({ bottom: 12 })

                Row() {
                  Column() {
                    Text('试卷总分')
                      .fontSize(13)
                      .fontColor('#8A93A6')
                    Text(this.formatScore(this.detailPaperTotalScore))
                      .fontSize(18)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#1F2430')
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)

                  Column() {
                    Text('答对题数')
                      .fontSize(13)
                      .fontColor('#8A93A6')
                    Text(`${this.getCorrectCount()} / ${this.detailAnswers.length}`)
                      .fontSize(18)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#1F2430')
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                }
                .width('100%')
                .margin({ bottom: 12 })

                Text(`答题时长：${this.getDurationText(this.detailDurationMinutes)}｜提交时间：${this.detailSubmitTime}`)
                  .fontSize(14)
                  .fontColor('#666666')
                  .width('100%')
              }
              .width('100%')
              .padding(18)
              .margin({ bottom: 16 })
              .backgroundColor(Color.White)
              .borderRadius(18)
              .shadow({ radius: 10, color: 'rgba(31,36,48,0.04)', offsetX: 0, offsetY: 3 })

              Row() {
                this.FilterChip('全部题目', 'ALL')
                this.FilterChip('只看错题', 'WRONG_ONLY')
              }
              .width('100%')
              .margin({ bottom: 16 })

              ForEach(this.getVisibleAnswers(), (item: StudentExamAnswerDetailItem, index: number) => {
                Column() {
                  Row() {
                    Text(`题目 ${index + 1}`)
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333333')
                    Text(this.isAnswerCorrect(item) ? '回答正确' : '回答错误')
                      .fontSize(12)
                      .fontColor(this.isAnswerCorrect(item) ? '#2E9B57' : '#D95C5C')
                      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                      .backgroundColor(this.isAnswerCorrect(item) ? '#EDF8F1' : '#FFF1F1')
                      .borderRadius(12)
                  }
                  .width('100%')
                  .margin({ bottom: 8 })
                  .justifyContent(FlexAlign.SpaceBetween)

                  Text(item.stem)
                    .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
                .width('100%')
                .margin({ bottom: 18 })

                  Text(`题型：${this.getQuestionTypeText(item.questionType)}`)
                    .fontSize(13)
                    .fontColor('#666666')
                    .width('100%')
                    .margin({ bottom: 4 })

                  Text(`我的答案：${this.getAnswerText(item.studentAnswer, item.questionType)}`)
                    .fontSize(13)
                    .fontColor(this.isAnswerCorrect(item) ? '#43A047' : '#C62828')
                    .width('100%')
                    .margin({ bottom: 4 })

                  Text(`正确答案：${this.getAnswerText(item.correctAnswer, item.questionType)}`)
                    .fontSize(13)
                    .fontColor('#1E88E5')
                    .width('100%')
                    .margin({ bottom: 4 })

                  Text(`得分：${this.formatScore(item.score)}`)
                    .fontSize(13)
                    .fontColor('#666666')
                    .width('100%')
                    .margin({ bottom: 4 })

                  Text(`解析：${item.analysis ? item.analysis : '暂无解析'}`)
                    .fontSize(13)
                    .fontColor('#666666')
                    .width('100%')
                    .lineHeight(22)
                }
                .width('100%')
                .padding(16)
                .margin({ bottom: 14 })
                .backgroundColor(Color.White)
                .borderRadius(16)
                .shadow({ radius: 10, color: 'rgba(0,0,0,0.03)', offsetX: 0, offsetY: 3 })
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
