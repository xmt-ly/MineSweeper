// @file 扫雷数据模型：格子、游戏状态、难度预设（复刻 minesweeper.cn 规格）
@ObservedV2
export class Cell {
  @Trace isMine: boolean = false;
  @Trace adjacentMines: number = 0;
  @Trace isRevealed: boolean = false;
  @Trace isFlagged: boolean = false;
  @Trace isExploded: boolean = false;
  @Trace isWrongFlag: boolean = false;
}

export enum GameStatus {
  PLAYING = 0,
  WON = 1,
  LOST = 2
}

export class GameConfig {
  rows: number = 9;
  cols: number = 9;
  mines: number = 10;

  constructor(rows?: number, cols?: number, mines?: number) {
    if (rows !== undefined) {
      this.rows = rows;
    }
    if (cols !== undefined) {
      this.cols = cols;
    }
    if (mines !== undefined) {
      this.mines = mines;
    }
  }
}

// 网站各难度规格：基础 9x9/10，中级 16x16/40，专家 16x30/99，自定义默认 15x15/20
export class DifficultyPresets {
  static EASY: GameConfig = new GameConfig(9, 9, 10);
  static MEDIUM: GameConfig = new GameConfig(16, 16, 40);
  static EXPERT: GameConfig = new GameConfig(16, 30, 99);
  static CUSTOM: GameConfig = new GameConfig(15, 15, 20);

  // 网站"满屏"难度雷数公式：面积>=480 格按 20.625% 密度，否则 O^2/5760 + O/8
  static fullScreenMines(totalCells: number): number {
    if (totalCells >= 480) {
      return Math.floor(totalCells * 0.20625);
    }
    return Math.floor(totalCells * totalCells / 5760 + totalCells / 8);
  }
}
