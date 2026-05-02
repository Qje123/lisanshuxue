import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { ApiConfig } from '../../common/ApiConfig';

interface StudentChapterVideoPageParams {
  videoTitle?: string;
  videoUrl?: string;
  videoDesc?: string;
}

@Entry
@Component
struct StudentChapterVideoPage {
  private videoController: VideoController = new VideoController();
  @State videoTitle: string = '';
  @State videoUrl: string = '';
  @State videoDesc: string = '';

  aboutToAppear(): void {
    const params = router.getParams() as StudentChapterVideoPageParams;
    this.videoTitle = params && params.videoTitle ? params.videoTitle : '课程视频';
    this.videoUrl = this.normalizeVideoUrl(params && params.videoUrl ? params.videoUrl : '');
    this.videoDesc = params && params.videoDesc ? params.videoDesc : '';
    if (this.videoUrl.length === 0) {
      promptAction.showToast({ message: '视频链接缺失，请返回重试' });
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

        Text(this.videoTitle.length > 0 ? this.videoTitle : '课程视频')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1F2430')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Blank()
          .width(28)
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 18, bottom: 18 })
      .backgroundColor(Color.White)
      .border({ width: { bottom: 1 }, color: '#E8ECF3' })
      .alignItems(VerticalAlign.Center)

      List() {
        ListItem() {
          Column() {
          if (this.videoUrl.length > 0) {
            Column() {
              Video({
                src: this.videoUrl,
                controller: this.videoController
              })
                .width('100%')
                .aspectRatio(16 / 9)
                .controls(true)
                .autoPlay(false)
                .loop(false)
                .muted(false)
                .objectFit(ImageFit.Contain)
                .backgroundColor(Color.Black)
                .borderRadius(16)
            }
            .width('100%')
            .padding({ left: 4, right: 4 })
            .margin({ top: 12, bottom: 18 })
          } else {
            Column() {
              Text('暂无可播放的视频链接')
                .fontSize(15)
                .fontColor('#8A93A6')
            }
            .width('100%')
            .aspectRatio(16 / 9)
            .backgroundColor('#F5F7FB')
            .borderRadius(16)
            .margin({ top: 12, bottom: 18 })
            .alignItems(HorizontalAlign.Start)
            .justifyContent(FlexAlign.Start)
            .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          }

          if (this.videoDesc.length > 0) {
            Column() {
              Text('视频说明')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#1F2430')
                .width('100%')
                .margin({ bottom: 10 })

              Text(this.videoDesc)
                .fontSize(15)
                .fontColor('#4B5563')
                .lineHeight(24)
                .width('100%')
            }
            .width('100%')
          }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 0, bottom: 20 })
          .alignItems(HorizontalAlign.Start)
          .justifyContent(FlexAlign.Start)
        }
      }
      .width('100%')
      .layoutWeight(1)
      .edgeEffect(EdgeEffect.None)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
