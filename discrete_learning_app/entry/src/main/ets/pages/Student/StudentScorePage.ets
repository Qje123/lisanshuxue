@Entry
@Component
struct StudentScorePage {
  build() {
    Column() {
      Text('StudentScorePage')
        .fontSize(30)
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .backgroundColor('#F7F9FC')
  }
}
