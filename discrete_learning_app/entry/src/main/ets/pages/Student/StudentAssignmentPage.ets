import router from '@ohos.router';
import { RequestUtil } from '../../utils/RequestUtil';
import { ApiResult, StudentAssignmentItem } from '../../models/Types';

@Entry
@Component
struct StudentAssignmentPage {
  @State assignmentList: StudentAssignmentItem[] = [];
  @State isLoading: boolean = false;
  @State currentFilter: string = 'ALL';

  async aboutToAppear(): Promise<void> {
    await this.loadAssignments();
  }

  async onPageShow(): Promise<void> {
    await this.loadAssignments();
  }

  async loadAssignments(): Promise<void> {
    this.isLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<StudentAssignmentItem[]>>('/api/student/assignments');
      this.assignmentList = res.code === 200 && res.data ? res.data : [];
    } catch (err) {
      console.error('Failed to load student assignments:', JSON.stringify(err));
      this.assignmentList = [];
    } finally {
      this.isLoading = false;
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

  parseTime(value: string | undefined): number {
    if (!value || value.length === 0) {
      return 0;
    }
    const timestamp = Date.parse(value.replace(' ', 'T'));
    if (Number.isNaN(timestamp)) {
      return 0;
    }
    return timestamp;
  }

  getDeadlineText(item: StudentAssignmentItem): string {
    const formatted = this.formatDateTime(item.endTime);
    const endTimestamp = this.parseTime(item.endTime);
    if (endTimestamp <= 0) {
      return `截止时间：${formatted}`;
    }
    if (endTimestamp < Date.now()) {
      return `已截止：${formatted}`;
    }
    return `截止时间：${formatted}`;
  }

  getDeadlineColor(item: StudentAssignmentItem): string {
    const endTimestamp = this.parseTime(item.endTime);
    if (endTimestamp <= 0) {
      return '#666666';
    }
    if (endTimestamp < Date.now()) {
      return '#D95C5C';
    }
    const remaining = endTimestamp - Date.now();
    if (remaining <= 24 * 60 * 60 * 1000) {
      return '#F59E0B';
    }
    return '#666666';
  }

  getStatusText(item: StudentAssignmentItem): string {
    return item.submissionStatusText ? item.submissionStatusText : '未提交';
  }

  getStatusColor(item: StudentAssignmentItem): string {
    if (item.submissionStatus === 'GRADED') {
      return '#2E9B57';
    }
    if (item.submitted) {
      return '#5C6BC0';
    }
    return '#1E88E5';
  }

  getPrimaryActionText(item: StudentAssignmentItem): string {
    if (item.submissionStatus === 'GRADED') {
      return '查看结果';
    }
    if (item.submitted) {
      return '查看提交';
    }
    const endTimestamp = this.parseTime(item.endTime);
    if (endTimestamp > 0 && endTimestamp < Date.now()) {
      return '已截止';
    }
    return '去完成';
  }

  getPrimaryActionColor(item: StudentAssignmentItem): string {
    if (item.submissionStatus === 'GRADED') {
      return '#2E9B57';
    }
    if (item.submitted) {
      return '#5C6BC0';
    }
    const endTimestamp = this.parseTime(item.endTime);
    if (endTimestamp > 0 && endTimestamp < Date.now()) {
      return '#999999';
    }
    return '#4E7CFF';
  }

  matchesFilter(item: StudentAssignmentItem): boolean {
    if (this.currentFilter === 'UNSUBMITTED') {
      return item.submitted !== true;
    }
    if (this.currentFilter === 'SUBMITTED') {
      return item.submissionStatus === 'SUBMITTED';
    }
    if (this.currentFilter === 'GRADED') {
      return item.submissionStatus === 'GRADED';
    }
    return true;
  }

  getVisibleAssignments(): StudentAssignmentItem[] {
    const result: StudentAssignmentItem[] = [];
    for (let i = 0; i < this.assignmentList.length; i++) {
      if (this.matchesFilter(this.assignmentList[i])) {
        result.push(this.assignmentList[i]);
      }
    }
    return result;
  }

  openDetailPage(item: StudentAssignmentItem): void {
    router.pushUrl({
      url: 'pages/Student/StudentAssignmentDetailPage',
      params: {
        assignmentId: item.id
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
          Image($r('app.media.assignment'))
            .width(24)
            .height(24)
            .objectFit(ImageFit.Contain)
            .margin({ right: 10 })

          Text('作业中心')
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

      Column() {
        Row() {
          this.FilterChip('全部', 'ALL')
          this.FilterChip('未提交', 'UNSUBMITTED')
          this.FilterChip('已提交', 'SUBMITTED')
          this.FilterChip('已批改', 'GRADED')
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 8 })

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
        } else if (this.getVisibleAssignments().length === 0) {
          Column() {
            Text('当前筛选下暂无作业')
              .fontSize(16)
              .fontColor('#999999')
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else {
          List() {
            ForEach(this.getVisibleAssignments(), (item: StudentAssignmentItem, index?: number) => {
              ListItem() {
                Column() {
                  Row() {
                    Text(item.title)
                      .fontSize(19)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#1F2430')
                      .layoutWeight(1)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    Text(this.getStatusText(item))
                      .fontSize(12)
                      .fontColor(this.getStatusColor(item))
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                      .backgroundColor('#F5F7FB')
                      .borderRadius(12)
                  }
                  .width('100%')
                  .margin({ bottom: 12 })
                  .alignItems(VerticalAlign.Center)

                  Text(`所属章节：${item.chapterTitle ? item.chapterTitle : '暂无'}`)
                    .fontSize(14)
                    .fontColor('#666666')
                    .width('100%')
                    .margin({ bottom: 6 })

                  Text(this.getDeadlineText(item))
                    .fontSize(14)
                    .fontColor(this.getDeadlineColor(item))
                    .width('100%')
                    .margin({ bottom: 12 })

                  Text(item.content ? item.content : '暂无作业内容')
                    .fontSize(14)
                    .fontColor('#7A8396')
                    .lineHeight(22)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')
                    .margin({ bottom: 14 })

                  Button(this.getPrimaryActionText(item))
                    .width('100%')
                    .height(42)
                    .backgroundColor(this.getPrimaryActionColor(item))
                    .fontColor(Color.White)
                    .borderRadius(14)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .onClick(() => {
                      this.openDetailPage(item);
                    })
                }
                .width('100%')
                .padding(18)
                .margin({ top: index ? 14 : 0 })
                .backgroundColor(Color.White)
                .borderRadius(18)
                .shadow({ radius: 10, color: 'rgba(31,36,48,0.04)', offsetX: 0, offsetY: 3 })
              }
            })
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 16, right: 16, bottom: 20 })
          .edgeEffect(EdgeEffect.None)
        }
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
