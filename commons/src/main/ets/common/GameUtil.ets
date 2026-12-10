// @file 通用工具：随机、坐标换算、满屏雷数公式等
import { GameConstants } from './Constants';

export class GameUtil {
  /** 0..n 随机整数 */
  static randomInt(n: number): number {
    return (Math.random() * n) | 0;
  }

  /** 行/列 -> 一维下标 */
  static indexFromRC(row: number, col: number, cols: number): number {
    return row * cols + col;
  }

  /** 一维下标 -> 行 */
  static rowFromIndex(index: number, cols: number): number {
    return (index / cols) | 0;
  }

  /** 一维下标 -> 列 */
  static colFromIndex(index: number, cols: number): number {
    return index % cols;
  }

  /** 满屏难度雷数公式（复刻原站：面积>=480 按 20.625% 密度，否则 O^2/5760 + O/8） */
  static fullScreenMines(totalCells: number): number {
    if (totalCells >= GameConstants.FULL_SCREEN_THRESHOLD) {
      return Math.floor(totalCells * 0.20625);
    }
    return Math.floor(totalCells * totalCells / 5760 + totalCells / 8);
  }

  /** 计时器数字补零（<10 → 00n，<100 → 0n） */
  static padSeconds(s: number): string {
    if (s < 10) {
      return `00${s}`;
    }
    if (s < 100) {
      return `0${s}`;
    }
    return `${s}`;
  }
}
