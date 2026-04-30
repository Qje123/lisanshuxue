import router from '@ohos.router';

@Entry
@Component
struct StudentAboutPage {
  @Builder AboutRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontColor('#8A93A6')

      Blank()

      Text(value)
        .fontSize(15)
        .fontColor('#1F2430')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ top: 16, bottom: 16 })
    .border({
      width: { bottom: 1 },
      color: '#EEF1F6'
    })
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

        Text('关于系统')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1F2430')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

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
            Text('离散数学学习平台')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1F2430')
              .width('100%')
              .margin({ bottom: 10 })

            Text('面向离散数学课程学习场景，支持章节学习、作业练习、在线考试、论坛交流和私信沟通。')
              .fontSize(14)
              .fontColor('#6B7280')
              .lineHeight(22)
              .width('100%')
          }
          .width('100%')
          .padding(20)
          .backgroundColor(Color.White)
          .borderRadius(20)
          .alignItems(HorizontalAlign.Start)
        }

        ListItem() {
          Column() {
            this.AboutRow('当前版本', 'v1.0.0')
            this.AboutRow('适用角色', '学生端')
            this.AboutRow('核心能力', '学习、作业、考试、交流')
          }
          .width('100%')
          .padding({ left: 20, right: 20 })
          .margin({ top: 16 })
          .backgroundColor(Color.White)
          .borderRadius(20)
        }
      }
      .padding({ left: 16, right: 16, top: 16, bottom: 24 })
      .edgeEffect(EdgeEffect.None)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FB')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
