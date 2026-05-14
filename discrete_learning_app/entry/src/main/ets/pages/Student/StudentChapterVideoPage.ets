import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { ApiConfig } from '../../common/ApiConfig';
import { RequestUtil } from '../../utils/RequestUtil';
import { ApiResult, ChapterResourceItem, VideoProgressItem, VideoProgressPayload } from '../../models/Types';

interface StudentChapterVideoPageParams {
  videoTitle?: string;
  videoUrl?: string;
  videoDesc?: string;
  chapterTitle?: string;
  resourcesJson?: string;
  currentIndex?: number;
}

interface StudentCourseVideoItem extends ChapterResourceItem {
  chapterTitle?: string;
  chapterSortNo?: number;
}

@Entry
@Component
struct StudentChapterVideoPage {
  private videoController: VideoController = new VideoController();
  @State videoTitle: string = '';
  @State videoUrl: string = '';
  @State videoDesc: string = '';
  @State chapterTitle: string = '';
  @State resourceList: StudentCourseVideoItem[] = [];
  @State currentIndex: number = 0;
  @State videoVisible: boolean = true;
  @State currentSeconds: number = 0;
  @State durationSeconds: number = 0;
  @State progressPercent: number = 0;
  @State progressStatus: string = 'NOT_STARTED';
  private lastReportSeconds: number = 0;
  private isReportingProgress: boolean = false;
  private pendingProgressReport: Promise<void> | null = null;

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as StudentChapterVideoPageParams;
    this.videoTitle = params && params.videoTitle ? params.videoTitle : '课程视频';
    this.videoUrl = this.normalizeVideoUrl(params && params.videoUrl ? params.videoUrl : '');
    this.videoDesc = params && params.videoDesc ? params.videoDesc : '';
    this.chapterTitle = params && params.chapterTitle ? params.chapterTitle : this.videoTitle;
    this.currentIndex = params && params.currentIndex !== undefined ? Number(params.currentIndex) : 0;
    this.resourceList = this.parseResources(params && params.resourcesJson ? params.resourcesJson : '');
    if (this.resourceList.length > 0) {
      this.currentIndex = this.currentIndex >= 0 && this.currentIndex < this.resourceList.length ? this.currentIndex : 0;
      const currentResource = this.resourceList[this.currentIndex];
      this.videoTitle = currentResource.title && currentResource.title.length > 0 ? currentResource.title : this.videoTitle;
      this.videoUrl = this.normalizeVideoUrl(currentResource.resourceUrl ? currentResource.resourceUrl : this.videoUrl);
      this.videoDesc = currentResource.resourceDesc ? currentResource.resourceDesc : this.videoDesc;
      this.chapterTitle = currentResource.chapterTitle && currentResource.chapterTitle.length > 0 ? currentResource.chapterTitle : this.chapterTitle;
    }
    if (this.resourceList.length === 0 && this.videoUrl.length > 0) {
      this.resourceList = [{
        resourceType: 'VIDEO',
        title: this.videoTitle,
        resourceUrl: this.videoUrl,
        resourceDesc: this.videoDesc,
        chapterTitle: this.chapterTitle,
        sortNo: 1
      }];
    }
    if (this.videoUrl.length === 0) {
      promptAction.showToast({ message: '视频链接缺失，请返回重试' });
    }
    this.applyResourceProgress();
    await this.loadCurrentProgress();
  }

  aboutToDisappear(): void {
    this.reportProgress(false);
  }

  parseResources(rawValue: string): StudentCourseVideoItem[] {
    if (!rawValue || rawValue.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(rawValue) as StudentCourseVideoItem[];
      if (!parsed || parsed.length === 0) {
        return [];
      }
      return parsed.filter((item: StudentCourseVideoItem) => {
        return !!item.resourceUrl && item.resourceUrl.length > 0;
      });
    } catch (err) {
      console.error('Failed to parse chapter resources:', JSON.stringify(err));
      return [];
    }
  }

  normalizeVideoUrl(rawUrl: string): string {
    if (!rawUrl || rawUrl.length === 0) {
      return '';
    }
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    if (rawUrl.startsWith('/')) {
      return `${ApiConfig.BASE_URL}${rawUrl}`;
    }
    return `${ApiConfig.BASE_URL}/${rawUrl}`;
  }

  getCurrentResource(): StudentCourseVideoItem | undefined {
    if (this.resourceList.length === 0 || this.currentIndex < 0 || this.currentIndex >= this.resourceList.length) {
      return undefined;
    }
    return this.resourceList[this.currentIndex];
  }

  applyResourceProgress(): void {
    const resource = this.getCurrentResource();
    if (!resource) {
      this.currentSeconds = 0;
      this.durationSeconds = 0;
      this.progressPercent = 0;
      this.progressStatus = 'NOT_STARTED';
      this.lastReportSeconds = 0;
      return;
    }
    this.currentSeconds = resource.currentSeconds ? Number(resource.currentSeconds) : 0;
    this.durationSeconds = resource.durationSeconds ? Number(resource.durationSeconds) : 0;
    this.progressPercent = resource.progressPercent ? Number(resource.progressPercent) : 0;
    this.progressStatus = resource.progressStatus ? resource.progressStatus : 'NOT_STARTED';
    this.lastReportSeconds = this.currentSeconds;
  }

  applyProgress(progress: VideoProgressItem): void {
    this.currentSeconds = progress.currentSeconds ? Number(progress.currentSeconds) : 0;
    this.durationSeconds = progress.durationSeconds ? Number(progress.durationSeconds) : this.durationSeconds;
    this.progressPercent = progress.progressPercent ? Number(progress.progressPercent) : 0;
    this.progressStatus = progress.status ? progress.status : 'NOT_STARTED';
    this.lastReportSeconds = this.currentSeconds;

    const nextList = this.resourceList.slice();
    const current = nextList[this.currentIndex];
    if (current) {
      current.currentSeconds = this.currentSeconds;
      current.durationSeconds = this.durationSeconds;
      current.progressPercent = this.progressPercent;
      current.progressStatus = this.progressStatus;
      nextList[this.currentIndex] = current;
      this.resourceList = nextList;
    }
  }

  async loadCurrentProgress(): Promise<void> {
    const resource = this.getCurrentResource();
    if (!resource || !resource.id || resource.id.length === 0) {
      return;
    }
    try {
      const res = await RequestUtil.get<ApiResult<VideoProgressItem>>(`/api/student/videos/${resource.id}/progress`);
      if (res.code === 200 && res.data) {
        this.applyProgress(res.data);
      }
    } catch (err) {
      console.error('Failed to load video progress:', JSON.stringify(err));
    }
  }

  async reportProgress(forceFinish: boolean): Promise<void> {
    const resource = this.getCurrentResource();
    if (!resource || !resource.id || resource.id.length === 0 || !resource.chapterId || resource.chapterId.length === 0) {
      return;
    }
    if (this.isReportingProgress) {
      if (this.pendingProgressReport) {
        await this.pendingProgressReport;
      }
      return;
    }
    const currentSeconds = forceFinish && this.durationSeconds > 0 ? this.durationSeconds : Math.max(0, Math.floor(this.currentSeconds));
    const durationSeconds = Math.max(0, Math.floor(this.durationSeconds));
    if (currentSeconds <= 0 && durationSeconds <= 0) {
      return;
    }
    this.isReportingProgress = true;
    this.pendingProgressReport = this.doReportProgress(resource, currentSeconds, durationSeconds);
    try {
      await this.pendingProgressReport;
    } finally {
      this.pendingProgressReport = null;
      this.isReportingProgress = false;
    }
  }

  async doReportProgress(resource: StudentCourseVideoItem, currentSeconds: number, durationSeconds: number): Promise<void> {
    try {
      const payload: VideoProgressPayload = {
        chapterId: resource.chapterId ? resource.chapterId : '',
        currentSeconds: currentSeconds,
        durationSeconds: durationSeconds
      };
      const res = await RequestUtil.post<ApiResult<VideoProgressItem>>(`/api/student/videos/${resource.id ? resource.id : ''}/progress`, payload);
      if (res.code === 200 && res.data) {
        this.applyProgress(res.data);
      }
    } catch (err) {
      console.error('Failed to report video progress:', JSON.stringify(err));
    }
  }

  async goBack(): Promise<void> {
    await this.reportProgress(false);
    router.back();
  }

  handleVideoPrepared(event: Object): void {
    const data = event as Record<string, number>;
    const duration = Number(data['duration']);
    if (duration > 0) {
      this.durationSeconds = Math.floor(duration);
      this.progressPercent = this.calculateProgressPercent();
    }
  }

  handleVideoUpdate(event: Object): void {
    const data = event as Record<string, number>;
    const time = Number(data['time']);
    if (time < 0) {
      return;
    }
    this.currentSeconds = Math.floor(time);
    this.progressPercent = this.calculateProgressPercent();
    if (Math.abs(this.currentSeconds - this.lastReportSeconds) >= 15) {
      this.lastReportSeconds = this.currentSeconds;
      this.reportProgress(false);
    }
  }

  calculateProgressPercent(): number {
    if (this.durationSeconds <= 0 || this.currentSeconds <= 0) {
      return this.progressPercent;
    }
    return Math.min(100, Math.round(this.currentSeconds * 100 / this.durationSeconds));
  }

  async switchVideo(resource: StudentCourseVideoItem, index: number): Promise<void> {
    if (!resource.resourceUrl || resource.resourceUrl.length === 0) {
      promptAction.showToast({ message: '视频链接缺失' });
      return;
    }
    await this.reportProgress(false);
    this.videoVisible = false;
    this.videoController.pause();
    this.currentIndex = index;
    this.videoTitle = resource.title && resource.title.length > 0 ? resource.title : `视频${index + 1}`;
    this.videoUrl = this.normalizeVideoUrl(resource.resourceUrl);
    this.videoDesc = resource.resourceDesc ? resource.resourceDesc : '';
    this.chapterTitle = resource.chapterTitle && resource.chapterTitle.length > 0 ? resource.chapterTitle : this.chapterTitle;
    this.videoController = new VideoController();
    this.applyResourceProgress();
    this.loadCurrentProgress();
    setTimeout(() => {
      this.videoVisible = true;
    }, 50);
  }

  getDisplayTitle(resource: StudentCourseVideoItem, index: number): string {
    if (resource.title && resource.title.length > 0) {
      return resource.title;
    }
    return `视频${index + 1}`;
  }

  getCardMeta(resource: StudentCourseVideoItem): string {
    if (resource.chapterTitle && resource.chapterTitle.length > 0) {
      return `视频 · ${resource.chapterTitle}`;
    }
    return '视频';
  }

  @Builder VideoSwitchCard(resource: StudentCourseVideoItem, index: number) {
    Column() {
      Text(this.getCardMeta(resource))
        .fontSize(13)
        .fontColor(index === this.currentIndex ? '#58C889' : '#9CA3AF')
        .width('100%')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ bottom: 10 })

      Text(this.getDisplayTitle(resource, index))
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(index === this.currentIndex ? '#58C889' : '#2B2F36')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

    }
    .width(172)
    .height(96)
    .padding({ left: 18, right: 14, top: 14, bottom: 12 })
    .backgroundColor(index === this.currentIndex ? '#F0FDF4' : '#F6F7FA')
    .borderRadius(10)
    .border({
      width: index === this.currentIndex ? 1 : 0,
      color: index === this.currentIndex ? '#58C889' : '#F6F7FA'
    })
    .margin({ right: 12 })
    .onClick(() => {
      this.switchVideo(resource, index);
    })
  }

  build() {
    Column() {
      Column() {
        Row() {
          Text('<')
            .fontSize(34)
            .fontColor(Color.White)
            .width(42)
            .textAlign(TextAlign.Start)
            .onClick(() => {
              this.goBack();
            })

          Text(this.videoTitle)
            .fontSize(21)
            .fontColor(Color.White)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Blank()
            .width(42)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 18, top: 28, bottom: 12 })

        if (this.videoUrl.length > 0 && this.videoVisible) {
          Video({
            src: this.videoUrl,
            controller: this.videoController
          })
            .width('100%')
            .height(260)
            .controls(true)
            .autoPlay(false)
            .loop(false)
            .muted(false)
            .objectFit(ImageFit.Contain)
            .backgroundColor(Color.Black)
            .onPrepared((event) => {
              this.handleVideoPrepared(event as Object);
            })
            .onUpdate((event) => {
              this.handleVideoUpdate(event as Object);
            })
            .onPause(() => {
              this.reportProgress(false);
            })
            .onFinish(() => {
              this.reportProgress(true);
            })
        } else if (this.videoUrl.length > 0) {
          Column() {
            LoadingProgress()
              .width(36)
              .height(36)
              .color('#58C889')
          }
          .width('100%')
          .height(260)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor(Color.Black)
        } else {
          Column() {
            Text('暂无可播放的视频链接')
              .fontSize(15)
              .fontColor('#CBD5E1')
          }
          .width('100%')
          .height(260)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor(Color.Black)
        }
      }
      .width('100%')
      .backgroundColor(Color.Black)

      Column() {
        Text(this.chapterTitle)
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor('#2B2F36')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ bottom: 20 })

        Scroll() {
          Row() {
            ForEach(this.resourceList, (resource: StudentCourseVideoItem, index?: number) => {
              this.VideoSwitchCard(resource, index ? index : 0)
            })
          }
        }
        .width('100%')
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)

        if (this.videoDesc.length > 0) {
          Text(this.videoDesc)
            .fontSize(15)
            .fontColor('#6B7280')
            .lineHeight(24)
            .width('100%')
            .margin({ top: 18 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 22, bottom: 24 })
      .backgroundColor(Color.White)
      .borderRadius(18)
      .margin({ left: 14, right: 14, top: 16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
