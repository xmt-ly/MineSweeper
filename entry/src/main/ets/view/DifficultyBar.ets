// @file 难度选择：分段圆角胶囊（选中段填充蓝色 + 柔和阴影）
@ComponentV2
export struct DifficultyBar {
  @Param selected: number = 1;
  @Event onSelect: (level: number) => void = () => {};

  @Builder
  difficultyButton(level: number, label: ResourceStr): void {
    Text(label)
      .layoutWeight(1)
      .fontSize($r('app.float.status_font_size'))
      .fontWeight(this.selected === level ? FontWeight.Medium : FontWeight.Normal)
      .padding({ top: 8, bottom: 8 })
      .textAlign(TextAlign.Center)
      .borderRadius(12)
      .fontColor(this.selected === level ? $r('app.color.text_light') : $r('app.color.diff_normal'))
      .backgroundColor(this.selected === level ? $r('app.color.diff_selected') : Color.Transparent)
      .onClick(() => {
        this.onSelect(level);
      })
  }

  build() {
    Row({ space: 4 }) {
      this.difficultyButton(1, $r('app.string.easy'));
      this.difficultyButton(2, $r('app.string.medium'));
      this.difficultyButton(3, $r('app.string.hard'));
      this.difficultyButton(4, $r('app.string.full_screen'));
      this.difficultyButton(5, $r('app.string.custom'));
    }
    .width('100%')
    .justifyContent(FlexAlign.Start)
    .padding(4)
    .backgroundColor($r('app.color.input_background'))
    .borderRadius(14)
    .border({ width: 1, color: $r('app.color.input_border') })
    .shadow({
      radius: 8,
      color: '#14000000',
      offsetY: 2
    })
  }
}
