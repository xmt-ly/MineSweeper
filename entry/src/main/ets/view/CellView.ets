// @file 单个棋格：只负责渲染 + 上报原始事件，不含交互策略
// 鼠标和触摸两条通道都接收（不确定设备是否把点击转成触摸），
// 靠 accept() 去重，保证一次点击只产生一个动作。
import { Cell } from 'gamecore';
import { GameConstants } from 'commons';

/** 同一次点击可能同时触发 onMouse 与 onTouch，此窗口内的重复动作丢弃 */
const DEDUPE_MS: number = 400;

@ComponentV2
export struct CellView {
  @Param cell: Cell = new Cell();
  @Param cellIndex: number = 0;
  @Param fontSizeVp: number = 18;
  @Param cellSizeVp: number = 36;
  @Event onPrimary: (index: number) => void = () => {};
  // 触摸通道的主操作与鼠标通道分开上报：触摸必须跟随当前工具（2in1 上选旗时点按应插旗而非翻开）
  @Event onTouchPrimary: (index: number) => void = () => {};
  @Event onSecondary: (index: number) => void = () => {};
  @Event onLong: (index: number) => void = () => {};
  @Event onNumberTap: (index: number) => void = () => {};

  private downX: number = -1;
  private downY: number = -1;
  private downTs: number = 0;
  private lastActAt: number = 0;

  /** 去重：一次点击只放行一个动作 */
  private accept(): boolean {
    const now = Date.now();
    if (now - this.lastActAt < DEDUPE_MS) {
      return false;
    }
    this.lastActAt = now;
    return true;
  }

  private numberColor(count: number): Resource {
    switch (count) {
      case 1:
        return $r('app.color.number_1');
      case 2:
        return $r('app.color.number_2');
      case 3:
        return $r('app.color.number_3');
      case 4:
        return $r('app.color.number_4');
      case 5:
        return $r('app.color.number_5');
      case 6:
        return $r('app.color.number_6');
      case 7:
        return $r('app.color.number_7');
      case 8:
        return $r('app.color.number_8');
      default:
        return $r('app.color.text_primary');
    }
  }

  private showNumber(): boolean {
    return this.cell.isRevealed && this.cell.adjacentMines > 0 &&
      !this.cell.isMine && !this.cell.isWrongFlag;
  }

  private glyph(): string {
    if (this.cell.isWrongFlag) {
      return '❌';
    }
    if (this.cell.isRevealed && this.cell.isMine) {
      return '💣';
    }
    if (this.cell.isFlagged && !this.cell.isRevealed) {
      return '🚩';
    }
    return '';
  }

  private tileBackground(): Resource {
    if (this.cell.isRevealed && this.cell.isExploded) {
      return $r('app.color.cell_mine_exploded');
    }
    if (this.cell.isRevealed) {
      return $r('app.color.cell_revealed');
    }
    return $r('app.color.cell_hidden');
  }

  private tileBorder(): Resource {
    if (this.cell.isRevealed) {
      return $r('app.color.cell_revealed_border');
    }
    return $r('app.color.cell_hidden_border');
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.glyph() !== '') {
        Text(this.glyph())
          .fontSize(this.fontSizeVp)
      } else if (this.showNumber()) {
        Text(`${this.cell.adjacentMines}`)
          .fontSize(this.fontSizeVp)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.numberColor(this.cell.adjacentMines))
      }
    }
    .width(this.cellSizeVp)
    .height(this.cellSizeVp)
    .backgroundColor(this.tileBackground())
    .borderRadius(Math.max(4, Math.floor(this.cellSizeVp * 0.12)))
    .border({ width: 1, color: this.tileBorder() })
    // 鼠标通道
    .onMouse((event: MouseEvent) => {
      if (event.action !== MouseAction.Release) {
        return;
      }
      if (event.button === MouseButton.Right) {
        if (!this.cell.isRevealed && this.accept()) {
          this.onSecondary(this.cellIndex);
        }
      } else if (event.button === MouseButton.Left) {
        if (this.cell.isRevealed) {
          if (this.accept()) {
            this.onNumberTap(this.cellIndex);
          }
        } else if (this.accept()) {
          this.onPrimary(this.cellIndex);
        }
      }
    })
    // 触摸通道
    .onTouch((event: TouchEvent) => {
      const pts = event.touches.length > 0 ? event.touches : event.changedTouches;
      if (pts.length === 0) {
        return;
      }
      const t = pts[0];
      if (event.type === TouchType.Down) {
        this.downX = t.x;
        this.downY = t.y;
        this.downTs = Date.now();
        return;
      }
      if (event.type !== TouchType.Up) {
        return;
      }
      if (Math.abs(t.x - this.downX) > this.cellSizeVp * 0.5 ||
        Math.abs(t.y - this.downY) > this.cellSizeVp * 0.5) {
        return;
      }
      if (this.cell.isRevealed) {
        if (this.accept()) {
          this.onNumberTap(this.cellIndex);
        }
      } else if (Date.now() - this.downTs >= GameConstants.LONG_PRESS_MS) {
        if (this.accept()) {
          this.onLong(this.cellIndex);
        }
      } else if (this.accept()) {
        this.onTouchPrimary(this.cellIndex);
      }
    })
  }
}
