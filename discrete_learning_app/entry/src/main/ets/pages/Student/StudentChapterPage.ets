import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../../utils/RequestUtil';
import { ApiResult, ChapterItem } from '../../models/Types';

@Entry
@Component
struct StudentChapterPage {
  @State chapterList: ChapterItem[] = [];
  @State isLoading: boolean = false;
  @State expandedChapterId: string = '';

  async aboutToAppear(): Promise<void> {
    await this.loadChapters();
  }

  async loadChapters(): Promise<void> {
    this.isLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<ChapterItem[]>>('/api/student/chapters');
      if (res.code === 200 && res.data) {
        this.chapterList = res.data;
      } else {
        this.chapterList = [];
      }
    } catch (err) {
      console.error('Failed to load student chapters:', JSON.stringify(err));
      this.chapterList = [];
    } finally {
      this.isLoading = false;
    }
  }

  toggleChapter(id: string): void {
    if (this.expandedChapterId === id) {
      this.expandedChapterId = '';
      return;
    }
    this.expandedChapterId = id;
  }

  openDetail(id: string): void {
    if (id.length === 0) {
      promptAction.showToast({ message: '章节主键缺失，请刷新后重试' });
      return;
    }
    router.pushUrl({
      url: 'pages/Student/StudentChapterDetailPage',
      params: {
        chapterId: id
      }
    });
  }

  openVideoPage(item: ChapterItem): void {
    if (!item.videoUrl || item.videoUrl.length === 0) {
      promptAction.showToast({ message: '当前章节暂无视频链接' });
      return;
    }
    router.pushUrl({
      url: 'pages/Student/StudentChapterVideoPage',
      params: {
        videoTitle: item.videoTitle && item.videoTitle.length > 0 ? item.videoTitle : item.title,
        videoUrl: item.videoUrl,
        videoDesc: item.videoDesc ? item.videoDesc : ''
      }
    });
  }

  getChapterOrderText(item: ChapterItem): string {
    const sortNo = item.sortNo ? item.sortNo : 0;
    return sortNo > 0 ? `第${sortNo}章` : '章节';
  }

  getVideoTitle(item: ChapterItem): string {
    if (item.videoTitle && item.videoTitle.length > 0) {
      return item.videoTitle;
    }
    return `${item.title}讲解视频`;
  }

  @Builder CourseItemTag(label: string, bgColor: string, textColor: string) {
    Text(label)
      .fontSize(11)
      .fontColor(textColor)
      .padding({ left: 6, right: 6, top: 3, bottom: 3 })
      .backgroundColor(bgColor)
      .borderRadius(6)
  }

  @Builder CourseResourceRow(label: string, title: string, onTap: () => void) {
    Row() {
      if (label === '正文') {
        this.CourseItemTag('正文', '#EEF2FF', '#5B6EF5')
      } else {
        this.CourseItemTag('视频', '#E8F7EF', '#1E9E61')
      }

      Text(title)
        .fontSize(16)
        .fontColor('#2B2F36')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .margin({ left: 10, right: 12 })

      Text('>')
        .fontSize(18)
        .fontColor('#B3B9C6')
    }
    .width('100%')
    .padding({ left: 6, right: 6, top: 14, bottom: 14 })
    .border({
      width: { bottom: 1 },
      color: '#F0F2F5'
    })
    .onClick(() => {
      onTap();
    })
  }

  build() {
    Column() {
      Row() {
        Blank()
          .width(28)

        Row() {
          Image($r('app.media.chapter'))
            .width(24)
            .height(24)
            .objectFit(ImageFit.Contain)
            .margin({ right: 10 })

          Text('章节学习')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1F2430')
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
      } else if (this.chapterList.length === 0) {
        Column() {
          Text('暂无章节数据')
            .fontSize(16)
            .fontColor('#999999')
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List() {
          ForEach(this.chapterList, (item: ChapterItem, index?: number) => {
            ListItem() {
              Column() {
                Row() {
                  Column() {
                    Text(this.getChapterOrderText(item))
                      .fontSize(13)
                      .fontColor('#8A93A6')
                      .margin({ bottom: 6 })

                    Text(item.title)
                      .fontSize(20)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#20242C')
                      .maxLines(1)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Text(this.expandedChapterId === item.id ? '^' : 'v')
                    .fontSize(18)
                    .fontColor('#9AA3B2')
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)
                .onClick(() => {
                  this.toggleChapter(item.id);
                })

                if (this.expandedChapterId === item.id) {
                  Column() {
                    this.CourseResourceRow('正文', item.title, () => {
                      this.openDetail(item.id);
                    })
                    if (item.videoUrl && item.videoUrl.length > 0) {
                      this.CourseResourceRow('视频', this.getVideoTitle(item), () => {
                        this.openVideoPage(item);
                      })
                    }
                  }
                  .width('100%')
                  .margin({ top: 16 })
                  .padding({ left: 4, right: 4, bottom: 2 })
                  .backgroundColor('#FAFBFD')
                  .borderRadius(14)
                }
              }
              .width('100%')
              .padding(20)
              .margin({ top: index ? 16 : 0 })
              .backgroundColor('#EAF7E8')
              .borderRadius(20)
              .shadow({ radius: 12, color: 'rgba(31,36,48,0.04)', offsetX: 0, offsetY: 4 })
            }
          })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 0, bottom: 20 })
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
