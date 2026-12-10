// @file 单个棋格：现代扁平 + 柔和阴影 + 多设备输入
//   鼠标（电脑）：左键=翻开、右键=插旗、点已翻数字=chord（onMouse 区分按键）
//   触屏（手机/平板）：点按=插旗（工具"铲"时=翻开）、长按=直接翻开、点数字=chord（onTouch，仅手指）
import { Cell } from '../model/GameModel';

@ComponentV2
export struct CellView {
  @Param cell: Cell = new Cell();
  @Param cellIndex: number = 0;
  @Param fontSizeVp: number = 18;
  @Param cellSizeVp: number = 36;
  // 工具是否处于"铲"（翻开）：true 时触屏点按=翻开；false（"旗"）时点按=插旗
  @Param toolIsReveal: boolean = false;
  @Event onReveal: (index: number) => void = () => {};
  @Event onFlag: (index: number) => void = () => {};
  @Event onNumberTap: (index: number) => void = () => {};

  private downX: number = -1;
  private downY: number = -1;
  private downTs: number = 0;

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

  private chord(): void {
    if (this.cell.isRevealed && this.cell.adjacentMines > 0) {
      this.onNumberTap(this.cellIndex);
    }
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
    // 鼠标：左键松开=翻开（数字格=chord），右键松开=插旗
    .onMouse((event: MouseEvent) => {
      if (event.action !== MouseAction.Release) {
        return;
      }
      if (event.button === MouseButton.Right) {
        if (!this.cell.isRevealed) {
          this.onFlag(this.cellIndex);
        }
      } else if (event.button === MouseButton.Left) {
        if (this.cell.isRevealed) {
          this.chord();
        } else {
          this.onReveal(this.cellIndex);
        }
      }
    })
    // 触屏（仅手指）：记录按下，Up 时按时长判定 点按 / 长按
    .onTouch((event: TouchEvent) => {
      // 鼠标左键会被系统转换成触摸事件，仅处理真实手指来源，避免重复触发
      if (event.sourceTool !== SourceTool.Finger || event.touches.length === 0) {
        return;
      }
      const t = event.touches[0];
      if (event.type === TouchType.Down) {
        this.downX = t.x;
        this.downY = t.y;
        this.downTs = Date.now();
      } else if (event.type === TouchType.Up) {
        const moved = Math.abs(t.x - this.downX) > this.cellSizeVp * 0.5 ||
          Math.abs(t.y - this.downY) > this.cellSizeVp * 0.5;
        if (moved) {
          return;
        }
        const dur = Date.now() - this.downTs;
        if (this.cell.isRevealed) {
          this.chord();
          return;
        }
        if (dur >= 320) {
          // 长按：直接翻开（触屏主操作，不受工具影响）
          this.onReveal(this.cellIndex);
        } else if (this.toolIsReveal) {
          this.onReveal(this.cellIndex);
        } else {
          this.onFlag(this.cellIndex);
        }
      }
    })
  }
}
