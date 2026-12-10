// @file 扫雷数据模型：格子、游戏状态、难度预设（复刻 minesweeper.cn 规格）
import { GameConstants, GameUtil } from 'commons';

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
  rows: number = GameConstants.DEFAULT_ROWS;
  cols: number = GameConstants.DEFAULT_COLS;
  mines: number = GameConstants.DEFAULT_MINES;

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
  static EASY: GameConfig = new GameConfig(
    GameConstants.EASY_ROWS, GameConstants.EASY_COLS, GameConstants.EASY_MINES);
  static MEDIUM: GameConfig = new GameConfig(
    GameConstants.MEDIUM_ROWS, GameConstants.MEDIUM_COLS, GameConstants.MEDIUM_MINES);
  static EXPERT: GameConfig = new GameConfig(
    GameConstants.EXPERT_ROWS, GameConstants.EXPERT_COLS, GameConstants.EXPERT_MINES);
  static CUSTOM: GameConfig = new GameConfig(
    GameConstants.CUSTOM_ROWS, GameConstants.CUSTOM_COLS, GameConstants.CUSTOM_MINES);

  // 满屏难度雷数公式委托给公共工具
  static fullScreenMines(totalCells: number): number {
    return GameUtil.fullScreenMines(totalCells);
  }
}
