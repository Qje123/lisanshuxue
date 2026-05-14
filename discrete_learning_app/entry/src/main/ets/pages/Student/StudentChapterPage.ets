import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../../utils/RequestUtil';
import { ApiResult, ChapterItem, ChapterResourceItem } from '../../models/Types';

interface StudentCourseVideoItem extends ChapterResourceItem {
  chapterTitle?: string;
  chapterSortNo?: number;
}

@Entry
@Component
struct StudentChapterPage {
  @State chapterList: ChapterItem[] = [];
  @State isLoading: boolean = false;
  @State expandedChapterId: string = '';

  async aboutToAppear(): Promise<void> {
    await this.loadChapters();
  }

  async onPageShow(): Promise<void> {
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
      promptAction.showToast({ message: '绔犺妭涓婚敭缂哄け锛岃鍒锋柊鍚庨噸璇? });
      return;
    }
    router.pushUrl({
      url: 'pages/Student/StudentChapterDetailPage',
      params: {
        chapterId: id
      }
    });
  }

  openVideoPage(item: ChapterItem, resource: ChapterResourceItem): void {
    if (!resource.resourceUrl || resource.resourceUrl.length === 0) {
      promptAction.showToast({ message: '褰撳墠绔犺妭鏆傛棤瑙嗛閾炬帴' });
      return;
    }
    const resources = this.getAllCourseVideoResources();
    let currentIndex = resources.findIndex((target: StudentCourseVideoItem) => {
      return target.resourceUrl === resource.resourceUrl && target.chapterId === item.id;
    });
    currentIndex = currentIndex < 0 ? 0 : currentIndex;
    router.pushUrl({
      url: 'pages/Student/StudentChapterVideoPage',
      params: {
        videoTitle: resource.title && resource.title.length > 0 ? resource.title : item.title,
        videoUrl: resource.resourceUrl,
        videoDesc: resource.resourceDesc ? resource.resourceDesc : '',
        chapterTitle: item.title,
        resourcesJson: JSON.stringify(resources),
        currentIndex: currentIndex
      }
    });
  }

  getAllCourseVideoResources(): StudentCourseVideoItem[] {
    let resources: StudentCourseVideoItem[] = [];
    for (let i = 0; i < this.chapterList.length; i++) {
      const chapter = this.chapterList[i];
      const chapterResources = this.getChapterResources(chapter);
      for (let j = 0; j < chapterResources.length; j++) {
        const resource = chapterResources[j];
        const resourceType = resource.resourceType ? resource.resourceType.trim().toUpperCase() : 'VIDEO';
        if (resource.resourceUrl && resource.resourceUrl.length > 0 && resourceType === 'VIDEO') {
          resources.push({
            id: resource.id,
            chapterId: chapter.id,
            chapterTitle: chapter.title,
            chapterSortNo: chapter.sortNo,
            resourceType: 'VIDEO',
            title: resource.title,
            resourceUrl: resource.resourceUrl,
            resourceDesc: resource.resourceDesc,
            sortNo: resource.sortNo ? resource.sortNo : j + 1,
            currentSeconds: resource.currentSeconds,
            durationSeconds: resource.durationSeconds,
            progressPercent: resource.progressPercent,
            progressStatus: resource.progressStatus
          });
        }
      }
    }
    return resources;
  }

  getChapterOrderText(item: ChapterItem): string {
    const sortNo = item.sortNo ? item.sortNo : 0;
    return sortNo > 0 ? `绗?{sortNo}绔燻 : '绔犺妭';
  }

  getChapterResources(item: ChapterItem): ChapterResourceItem[] {
    if (item.resources && item.resources.length > 0) {
      return item.resources;
    }
    return [];
  }

  getVideoTitle(item: ChapterItem, resource: ChapterResourceItem, index: number): string {
    if (resource.title && resource.title.length > 0) {
      return resource.title;
    }
    return `${item.title} 瑙嗛${index + 1}`;
  }

  getChapterProgressPercent(item: ChapterItem): number {
    const resources = this.getChapterResources(item).filter((resource: ChapterResourceItem) => {
      const resourceType = resource.resourceType ? resource.resourceType.trim().toUpperCase() : 'VIDEO';
      return resourceType === 'VIDEO';
    });
    if (resources.length === 0) {
      return 0;
    }
    let totalPercent = 0;
    for (let i = 0; i < resources.length; i++) {
      totalPercent += resources[i].progressPercent ? Number(resources[i].progressPercent) : 0;
    }
    return Math.round(totalPercent / resources.length);
  }

  getChapterProgressText(item: ChapterItem): string {
    const resources = this.getChapterResources(item).filter((resource: ChapterResourceItem) => {
      const resourceType = resource.resourceType ? resource.resourceType.trim().toUpperCase() : 'VIDEO';
      return resourceType === 'VIDEO';
    });
    if (resources.length === 0) {
      return '鏆傛棤瑙嗛杩涘害';
    }
    let finishedCount = 0;
    for (let i = 0; i < resources.length; i++) {
      const percent = resources[i].progressPercent ? Number(resources[i].progressPercent) : 0;
      if (resources[i].progressStatus === 'FINISHED' || percent >= 90) {
        finishedCount++;
      }
    }
    return `${finishedCount}/${resources.length} 涓棰?路 ${this.getChapterProgressPercent(item)}%`;
  }

  getResourceProgressText(resource: ChapterResourceItem): string {
    const percent = resource.progressPercent ? Number(resource.progressPercent) : 0;
    if (resource.progressStatus === 'FINISHED' || percent >= 90) {
      return '宸插畬鎴?;
    }
    if (resource.currentSeconds && Number(resource.currentSeconds) > 0) {
      return `涓婃瀛﹀埌 ${this.formatDuration(Number(resource.currentSeconds))}`;
    }
    return '鏈紑濮?;
  }

  formatDuration(seconds: number): string {
    const safeSeconds = Math.max(0, Math.floor(seconds));
    const minute = Math.floor(safeSeconds / 60);
    const second = safeSeconds % 60;
    return `${minute}:${second < 10 ? '0' : ''}${second}`;
  }

  @Builder CourseItemTag(label: string, bgColor: string, textColor: string) {
    Text(label)
      .fontSize(11)
      .fontColor(textColor)
      .padding({ left: 6, right: 6, top: 3, bottom: 3 })
      .backgroundColor(bgColor)
      .borderRadius(6)
  }

  @Builder CourseResourceRow(label: string, title: string, onTap: () => void, progressText: string) {
    Row() {
      if (label === '姝ｆ枃') {
        this.CourseItemTag('姝ｆ枃', '#EEF2FF', '#5B6EF5')
      } else {
        this.CourseItemTag('瑙嗛', '#E8F7EF', '#1E9E61')
      }

      Column() {
        Text(title)
          .fontSize(16)
          .fontColor('#2B2F36')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        if (progressText.length > 0) {
          Text(progressText)
            .fontSize(12)
            .fontColor('#8A93A6')
            .margin({ top: 4 })
            .width('100%')
        }
      }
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

          Text('绔犺妭瀛︿範')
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
          Text('鍔犺浇涓?..')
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
          Text('鏆傛棤绔犺妭鏁版嵁')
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

                Row() {
                  Text(this.getChapterProgressText(item))
                    .fontSize(13)
                    .fontColor('#4B5563')
                    .layoutWeight(1)

                  Text(this.getChapterProgressPercent(item) >= 90 ? '宸插畬鎴? : '瀛︿範涓?)
                    .fontSize(12)
                    .fontColor(this.getChapterProgressPercent(item) >= 90 ? '#1E9E61' : '#5B6EF5')
                }
                .width('100%')
                .margin({ top: 14 })
                .alignItems(VerticalAlign.Center)

                Stack({ alignContent: Alignment.TopStart }) {
                  Row()
                    .height(6)
                    .width('100%')
                    .backgroundColor('#DCEFE1')
                    .borderRadius(999)

                  Row()
                    .height(6)
                    .width(`${this.getChapterProgressPercent(item)}%`)
                    .backgroundColor('#58C889')
                    .borderRadius(999)
                }
                .width('100%')
                .height(6)
                .margin({ top: 8 })

                if (this.expandedChapterId === item.id) {
                  Column() {
                    this.CourseResourceRow('姝ｆ枃', item.title, () => {
                      this.openDetail(item.id);
                    }, '')
                    ForEach(this.getChapterResources(item), (resource: ChapterResourceItem, resourceIndex?: number) => {
                      this.CourseResourceRow('瑙嗛', this.getVideoTitle(item, resource, resourceIndex ? resourceIndex : 0), () => {
                        this.openVideoPage(item, resource);
                      }, this.getResourceProgressText(resource))
                    })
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
