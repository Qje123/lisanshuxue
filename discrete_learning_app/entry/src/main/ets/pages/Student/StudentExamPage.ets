import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../../utils/RequestUtil';
import { ApiResult, StudentExamRecordItem, StudentPaperItem } from '../../models/Types';

@Entry
@Component
struct StudentExamPage {
  @State paperList: StudentPaperItem[] = [];
  @State recordList: StudentExamRecordItem[] = [];
  @State isLoading: boolean = false;
  @State currentFilter: string = 'ALL';

  async aboutToAppear(): Promise<void> {
    await this.loadData();
  }

  onPageShow(): void {
    this.loadData();
  }

  async loadData(): Promise<void> {
    this.isLoading = true;
    try {
      const paperRes = await RequestUtil.get<ApiResult<StudentPaperItem[]>>('/api/student/papers');
      this.paperList = paperRes.code === 200 && paperRes.data ? paperRes.data : [];
    } catch (err) {
      console.error('Failed to load student papers:', JSON.stringify(err));
      this.paperList = [];
    }

    try {
      const recordRes = await RequestUtil.get<ApiResult<StudentExamRecordItem[]>>('/api/student/exams/records');
      this.recordList = recordRes.code === 200 && recordRes.data ? recordRes.data : [];
    } catch (err) {
      console.error('Failed to load student exam records:', JSON.stringify(err));
      this.recordList = [];
    } finally {
      this.isLoading = false;
    }
  }

  formatDateTime(value: string | undefined): string {
    if (!value) {
      return '暂无';
    }
    const formatted = value.replace('T', ' ');
    if (formatted.length > 16) {
      return formatted.substring(0, 16);
    }
    return formatted;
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
    const time = new Date(value.replace(' ', 'T')).getTime();
    if (Number.isNaN(time)) {
      return 0;
    }
    return time;
  }

  getDurationText(value: number | undefined): string {
    if (!value || value <= 0) {
      return '暂无';
    }
    return `${value} 分钟`;
  }

  getPaperStatusText(item: StudentPaperItem): string {
    if (item.submitted) {
      return '已提交';
    }
    const now = Date.now();
    const startTime = this.parseTime(item.startTime);
    const endTime = this.parseTime(item.endTime);
    if (startTime > 0 && now < startTime) {
      return '未开始';
    }
    if (endTime > 0 && now > endTime) {
      return '已结束';
    }
    return '可参加';
  }

  getPaperStatusColor(item: StudentPaperItem): string {
    const status = this.getPaperStatusText(item);
    if (status === '已提交') {
      return '#43A047';
    }
    if (status === '可参加') {
      return '#1E88E5';
    }
    return '#9E9E9E';
  }

  getStatusBackgroundColor(item: StudentPaperItem): string {
    const status = this.getPaperStatusText(item);
    if (status === '已提交') {
      return '#EDF8F1';
    }
    if (status === '可参加') {
      return '#EEF5FF';
    }
    return '#F3F4F6';
  }

  canStartExam(item: StudentPaperItem): boolean {
    return this.getPaperStatusText(item) === '可参加';
  }

  getRecordIdByPaperId(paperId: string): string {
    let recordId: string = '';
    this.recordList.forEach((item: StudentExamRecordItem) => {
      if (item.paperId === paperId) {
        recordId = item.recordId;
      }
    });
    return recordId;
  }

  getRecordByPaperId(paperId: string): StudentExamRecordItem | undefined {
    let record: StudentExamRecordItem | undefined = undefined;
    this.recordList.forEach((item: StudentExamRecordItem) => {
      if (item.paperId === paperId) {
        record = item;
      }
    });
    return record;
  }

  getRecordStatusText(record: StudentExamRecordItem | undefined): string {
    if (!record) {
      return '';
    }
    return record.status === 'GRADED' ? '已完成' : '待批改';
  }

  getRecordSummaryText(item: StudentPaperItem): string {
    const record = this.getRecordByPaperId(item.id);
    if (!record) {
      return '';
    }
    if (record.status === 'GRADED') {
      return `得分：${this.formatScore(record.totalScore)} / ${this.formatScore(item.totalScore)}　已完成`;
    }
    return '';
  }

  getRecordSummaryColor(item: StudentPaperItem): string {
    const record = this.getRecordByPaperId(item.id);
    return record && record.status === 'GRADED' ? '#2E9B57' : '#B7791F';
  }

  shouldShowRecordSummary(item: StudentPaperItem): boolean {
    const record = this.getRecordByPaperId(item.id);
    return record !== undefined && record.status === 'GRADED';
  }

  getRecordButtonText(item: StudentPaperItem): string {
    const record = this.getRecordByPaperId(item.id);
    return record && record.status === 'GRADED' ? '试卷详情' : '待批改';
  }

  canOpenRecord(item: StudentPaperItem): boolean {
    const record = this.getRecordByPaperId(item.id);
    return record !== undefined && record.status === 'GRADED';
  }

  getRecordButtonBackgroundColor(item: StudentPaperItem): string {
    return this.canOpenRecord(item) ? '#43A047' : '#D7DCE3';
  }

  matchesFilter(item: StudentPaperItem): boolean {
    if (this.currentFilter === 'UNSUBMITTED') {
      return item.submitted !== true;
    }
    if (this.currentFilter === 'SUBMITTED') {
      return item.submitted === true;
    }
    return true;
  }

  getVisiblePaperList(): StudentPaperItem[] {
    const result: StudentPaperItem[] = [];
    this.paperList.forEach((item: StudentPaperItem) => {
      if (this.matchesFilter(item)) {
        result.push(item);
      }
    });
    return result;
  }

  openExam(item: StudentPaperItem): void {
    if (!this.canStartExam(item)) {
      promptAction.showToast({ message: `当前状态为${this.getPaperStatusText(item)}，不可开始考试` });
      return;
    }
    router.pushUrl({
      url: 'pages/Student/StudentExamAnswerPage',
      params: {
        paperId: item.id
      }
    });
  }

  openRecord(item: StudentPaperItem): void {
    const record = this.getRecordByPaperId(item.id);
    if (!record || record.status !== 'GRADED') {
      promptAction.showToast({ message: '试卷待批改完成后才能查看详情' });
      return;
    }
    const recordId = this.getRecordIdByPaperId(item.id);
    if (recordId.length === 0) {
      promptAction.showToast({ message: '未找到考试成绩记录，请稍后重试' });
      return;
    }
    router.pushUrl({
      url: 'pages/Student/StudentExamDetailPage',
      params: {
        recordId: recordId
      }
    });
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
        Blank()
          .width(28)

        Row() {
          Image($r('app.media.exam'))
            .width(24)
            .height(24)
            .objectFit(ImageFit.Contain)
            .margin({ right: 10 })

          Text('在线测试')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)

        Blank()
          .width(28)
      }
      .width('100%')
      .padding({ top: 20, bottom: 20, left: 20, right: 20 })
      .backgroundColor(Color.White)
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.05)', offsetX: 0, offsetY: 2 })
      .alignItems(VerticalAlign.Center)

      Row() {
        this.FilterChip('全部', 'ALL')
        this.FilterChip('未提交', 'UNSUBMITTED')
        this.FilterChip('已提交', 'SUBMITTED')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })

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
          } else if (this.getVisiblePaperList().length === 0) {
            Column() {
              Text('当前筛选下暂无测试')
                .fontSize(16)
                .fontColor('#999999')
            }
            .width('100%')
            .padding({ top: 48, bottom: 48 })
          } else {
            Column() {
              ForEach(this.getVisiblePaperList(), (item: StudentPaperItem, index?: number) => {
                Column() {
                  Row() {
                    Text(item.title)
                      .fontSize(18)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333333')
                      .layoutWeight(1)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    Text(this.getPaperStatusText(item))
                      .fontSize(12)
                      .fontColor(this.getPaperStatusColor(item))
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                      .backgroundColor(this.getStatusBackgroundColor(item))
                      .borderRadius(12)
                  }
                  .width('100%')
                  .margin({ bottom: 10 })
                  .alignItems(VerticalAlign.Center)

                  Row() {
                    Text(`总分：${this.formatScore(item.totalScore)}`)
                      .fontSize(14)
                      .fontColor('#666666')
                      .layoutWeight(1)

                    Text(`时长：${this.getDurationText(item.durationMinutes)}`)
                      .fontSize(14)
                      .fontColor('#666666')
                  }
                  .width('100%')
                  .margin({ bottom: 4 })

                  Text(`开始时间：${this.formatDateTime(item.startTime)}`)
                    .fontSize(14)
                    .fontColor('#666666')
                    .width('100%')
                    .margin({ bottom: 4 })

                  Text(`结束时间：${this.formatDateTime(item.endTime)}`)
                    .fontSize(14)
                    .fontColor('#666666')
                    .width('100%')
                    .margin({ bottom: this.shouldShowRecordSummary(item) ? 8 : 14 })

                  if (item.submitted && this.shouldShowRecordSummary(item)) {
                    Text(this.getRecordSummaryText(item))
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(this.getRecordSummaryColor(item))
                      .width('100%')
                      .margin({ bottom: 14 })
                  }

                  if (item.submitted) {
                    Button(this.getRecordButtonText(item))
                      .width('100%')
                      .height(40)
                      .backgroundColor(this.getRecordButtonBackgroundColor(item))
                      .fontColor(Color.White)
                      .borderRadius(12)
                      .enabled(this.canOpenRecord(item))
                      .onClick(() => {
                        this.openRecord(item);
                      })
                  } else {
                    Button('开始答题')
                      .width('100%')
                      .height(40)
                      .backgroundColor(this.canStartExam(item) ? '#FB8C00' : '#D7DCE3')
                      .fontColor(Color.White)
                      .borderRadius(12)
                      .enabled(this.canStartExam(item))
                      .onClick(() => {
                        this.openExam(item);
                      })
                  }
                }
                .width('100%')
                .padding(20)
                .margin({ top: index ? 16 : 0 })
                .backgroundColor(Color.White)
                .borderRadius(15)
                .shadow({ radius: 10, color: 'rgba(0,0,0,0.03)', offsetX: 0, offsetY: 3 })
              })
            }
            .width('100%')
            .padding({ left: 15, right: 15, top: 0, bottom: 20 })
            .justifyContent(FlexAlign.Start)
            .alignItems(HorizontalAlign.Start)
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
        .justifyContent(FlexAlign.Start)
        .alignItems(HorizontalAlign.Start)
      }
      .scrollBar(BarState.Off)
      .align(Alignment.TopStart)
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
