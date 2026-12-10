// @file 表头：余雷数（LCD 风）+ 表情按钮（点按=新游戏）+ 计时器（LCD 风）
import { GameStatus, GameViewModel } from 'gamecore';
import { GameUtil } from 'commons';

@ComponentV2
export struct GameHeader {
  @Param vm: GameViewModel = new GameViewModel();
  @Event onNewGame: () => void = () => {};

  private faceText(): string {
    switch (this.vm.status) {
      case GameStatus.WON:
        return '😎';
      case GameStatus.LOST:
        return '😵';
      default:
        return '🙂';
    }
  }

  build() {
    Row({ space: 14 }) {
      Text(`${this.vm.minesRemaining}`)
        .fontSize($r('app.float.header_font_size'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_light'))
        .fontFamily('monospace')
        .backgroundColor($r('app.color.lcd_background'))
        .width(64)
        .height(32)
        .textAlign(TextAlign.Center)
        .borderRadius(8)

      Text(this.faceText())
        .fontSize(22)
        .backgroundColor($r('app.color.accent'))
        .width(44)
        .height(44)
        .textAlign(TextAlign.Center)
        .borderRadius(22)
        .shadow({
          radius: 10,
          color: '#33000000',
          offsetY: 2
        })
        .onClick(() => {
          this.onNewGame();
        })

      Text(GameUtil.padSeconds(this.vm.elapsedSeconds))
        .fontSize($r('app.float.header_font_size'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_light'))
        .fontFamily('monospace')
        .backgroundColor($r('app.color.lcd_background'))
        .width(64)
        .height(32)
        .textAlign(TextAlign.Center)
        .borderRadius(8)
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceEvenly)
  }
}
