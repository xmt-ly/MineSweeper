/** 设备类型（按窗口宽度断点判定） */
export type DeviceType = 'phone' | 'tablet' | '2in1';

/** 窗口断点阈值(vp) */
export const BREAKPOINT_SMALL: number = 600;
export const BREAKPOINT_MEDIUM: number = 840;

// @file 全局常量
export class GameConstants {
  /** 默认难度预设 */
  static readonly DEFAULT_ROWS: number = 9;
  static readonly DEFAULT_COLS: number = 9;
  static readonly DEFAULT_MINES: number = 10;

  /** 难度预设（复刻 minesweeper.cn 规格） */
  static readonly EASY_ROWS: number = 9;
  static readonly EASY_COLS: number = 9;
  static readonly EASY_MINES: number = 10;
  static readonly MEDIUM_ROWS: number = 16;
  static readonly MEDIUM_COLS: number = 16;
  static readonly MEDIUM_MINES: number = 40;
  static readonly EXPERT_ROWS: number = 16;
  static readonly EXPERT_COLS: number = 30;
  static readonly EXPERT_MINES: number = 99;
  static readonly CUSTOM_ROWS: number = 15;
  static readonly CUSTOM_COLS: number = 15;
  static readonly CUSTOM_MINES: number = 20;

  /** 首点安全区半径（3x3） */
  static readonly SAFE_RADIUS: number = 1;

  /** 长按判定阈值（ms） */
  static readonly LONG_PRESS_MS: number = 320;

  /** 满屏难度雷数公式阈值 */
  static readonly FULL_SCREEN_THRESHOLD: number = 480;
}
