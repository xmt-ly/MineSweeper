// @file 棋盘视图：每行一个 Row、固定格尺寸，大棋盘可双向滚动
// 输入由各 CellView 处理（鼠标 onMouse / 触屏 onTouch），此处只负责布局与事件透传
import { Cell } from '../model/GameModel';
import { display } from '@kit.ArkUI';
import { GameViewModel } from '../viewmodel/GameViewModel';
import { CellView } from './CellView';

@ComponentV2
export struct BoardView {
  @Param vm: GameViewModel = new GameViewModel();
  @Param toolIsReveal: boolean = false;
  @Event onReveal: (index: number) => void = () => {};
  @Event onFlag: (index: number) => void = () => {};
  @Event onNumberTap: (index: number) => void = () => {};

  private cellSize(): number {
    const cols = this.vm.getGridWidth();
    let base = 36;
    if (cols > 9) {
      base = 30;
    }
    if (cols > 16) {
      base = 24;
    }
    // 优先让棋盘宽度 fit 入屏幕（减去页面左右边距）；太小则保底 16vp，超出部分靠滚动
    const info = display.getDefaultDisplaySync();
    const density = info.densityPixels > 0 ? info.densityPixels : 1;
    const availVp = info.width / density - 32;
    const fit = Math.floor(availVp / cols);
    let size = Math.min(base, fit);
    if (size < 16) {
      size = 16;
    }
    return size;
  }

  private rowIndices(): number[] {
    const result: number[] = [];
    for (let r = 0; r < this.vm.getGridHeight(); r++) {
      result.push(r);
    }
    return result;
  }

  private colIndices(): number[] {
    const result: number[] = [];
    for (let c = 0; c < this.vm.getGridWidth(); c++) {
      result.push(c);
    }
    return result;
  }

  private cellAt(row: number, col: number): Cell {
    return this.vm.getCell(row, col);
  }

  build() {
    Column() {
      ForEach(this.rowIndices(), (row: number) => {
        Row() {
          ForEach(this.colIndices(), (col: number) => {
            CellView({
              cell: this.cellAt(row, col),
              cellIndex: this.vm.cellIndex(row, col),
              cellSizeVp: this.cellSize(),
              fontSizeVp: Math.floor(this.cellSize() * 0.5),
              toolIsReveal: this.toolIsReveal,
              onReveal: (i: number): void => {
                this.onReveal(i);
              },
              onFlag: (i: number): void => {
                this.onFlag(i);
              },
              onNumberTap: (i: number): void => {
                this.onNumberTap(i);
              }
            })
          }, (col: number) => `${this.vm.generation}_${row}_${col}`)
        }
      }, (row: number) => `${this.vm.generation}_row_${row}`)
    }
    .width(this.vm.getGridWidth() * this.cellSize())
    .height(this.vm.getGridHeight() * this.cellSize())
    .backgroundColor($r('app.color.board_background'))
    .borderRadius($r('app.float.card_corner_radius'))
    .clip(true)
  }
}
