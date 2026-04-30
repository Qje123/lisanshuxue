import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { RequestUtil } from '../../utils/RequestUtil';
import { ApiResult, ChapterItem } from '../../models/Types';

interface StudentChapterDetailPageParams {
  chapterId?: string;
}

@Entry
@Component
struct StudentChapterDetailPage {
  @State chapterId: string = '';
  @State title: string = '';
  @State content: string = '';
  @State isLoading: boolean = false;

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as StudentChapterDetailPageParams;
    if (params && params.chapterId) {
      this.chapterId = params.chapterId;
      await this.loadDetail();
      return;
    }
    promptAction.showToast({ message: '章节参数缺失，请返回重试' });
  }

  async loadDetail(): Promise<void> {
    if (this.chapterId.length === 0) {
      promptAction.showToast({ message: '章节主键缺失，请返回重试' });
      return;
    }
    this.isLoading = true;
    try {
      const res = await RequestUtil.get<ApiResult<ChapterItem>>(`/api/student/chapters/${this.chapterId}`);
      if (res.code !== 200 || !res.data) {
        promptAction.showToast({ message: res.message ? res.message : '获取章节详情失败' });
        return;
      }
      this.title = res.data.title;
      this.content = res.data.content;
    } catch (err) {
      console.error('Failed to load chapter detail:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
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

        Text(this.title.length > 0 ? this.title : '章节正文')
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
      } else {
        List() {
          ListItem() {
            Text(this.content.length > 0 ? this.content : '暂无正文内容')
              .fontSize(16)
              .fontColor('#333333')
              .lineHeight(28)
              .width('100%')
              .textAlign(TextAlign.Start)
              .padding({ left: 20, right: 20, top: 12, bottom: 24 })
          }
        }
        .width('100%')
        .layoutWeight(1)
        .edgeEffect(EdgeEffect.None)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
