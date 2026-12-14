// @file 扫雷 ViewModel：复刻 minesweeper.cn 规则
// - 首次点击 3x3 安全；计时器自首次点击开始
// - chord：数字旁标记雷数 >= 数字时，翻开周围所有未插旗的隐藏格
// - 终局"二选一"：未明格恰好 1 雷 + 1 安全格时，任选一边猜雷；
//   猜错时若能把雷重排过去且已翻数字全部保持成立则继续，否则判负
import { GameConstants, GameUtil, LogUtil } from 'commons';
import { Cell, GameConfig, GameStatus } from '../model/GameModel';

const NEIGHBOR_OFFSETS: Array<Array<number>> = [
  [-1, -1], [-1, 0], [-1, 1],
  [0, -1], [0, 1],
  [1, -1], [1, 0], [1, 1]
];

@ObservedV2
export class GameViewModel {
  @Trace cells: Cell[] = [];
  @Trace status: GameStatus = GameStatus.PLAYING;
  @Trace minesRemaining: number = 0;
  @Trace elapsedSeconds: number = 0;
  @Trace canChoose: boolean = false;
  @Trace choiceCandidates: number[] = [];
  @Trace generation: number = 0;

  config: GameConfig = new GameConfig();
  autoFlag: boolean = false;

  private minesPlaced: boolean = false;
  private timerId: number = -1;

  newGame(config?: GameConfig): void {
    this.stopTimer();
    const src: GameConfig = config !== undefined ? config : this.config;
    this.config = new GameConfig(src.rows, src.cols, src.mines);
    this.minesPlaced = false;
    this.status = GameStatus.PLAYING;
    this.elapsedSeconds = 0;
    this.canChoose = false;
    this.choiceCandidates = [];
    this.generation++;
    const grid: Cell[] = [];
    for (let i = 0; i < this.config.rows * this.config.cols; i++) {
      grid.push(new Cell());
    }
    this.cells = grid;
    this.minesRemaining = this.config.mines;
    LogUtil.info(`新局开始 ${this.config.rows}x${this.config.cols}，雷数 ${this.config.mines}`);
  }

  dispose(): void {
    this.stopTimer();
  }

  getCell(row: number, col: number): Cell {
    return this.cells[GameUtil.indexFromRC(row, col, this.config.cols)];
  }

  getCellByIndex(index: number): Cell {
    return this.cells[index];
  }

  cellIndex(row: number, col: number): number {
    return GameUtil.indexFromRC(row, col, this.config.cols);
  }

  getGridHeight(): number {
    return this.config.rows;
  }

  getGridWidth(): number {
    return this.config.cols;
  }

  totalCells(): number {
    return this.config.rows * this.config.cols;
  }

  reveal(row: number, col: number): void {
    if (this.status !== GameStatus.PLAYING) {
      return;
    }
    const cell = this.getCell(row, col);
    if (cell.isRevealed || cell.isFlagged) {
      return;
    }
    if (!this.minesPlaced) {
      this.placeMinesAvoiding(row, col);
      this.startTimer();
    }
    if (cell.isMine) {
      this.lose(cell);
      return;
    }
    this.floodReveal(row, col);
    if (this.autoFlag) {
      this.autoFlagHiddenMines();
    }
    this.refreshChoiceState();
    this.checkWin();
  }

  toggleFlag(row: number, col: number): void {
    if (this.status !== GameStatus.PLAYING) {
      return;
    }
    const cell = this.getCell(row, col);
    if (cell.isRevealed) {
      return;
    }
    cell.isFlagged = !cell.isFlagged;
    this.minesRemaining = this.config.mines - this.countFlagged();
    this.refreshChoiceState();
  }

  // chord：点击已翻开的数字。旗数 >= 数字时翻开周围未插旗的隐藏格；
  // 命中雷则判负，未命中则安全推进
  chord(row: number, col: number): void {
    if (this.status !== GameStatus.PLAYING) {
      return;
    }
    const cell = this.getCell(row, col);
    if (!cell.isRevealed || cell.isFlagged || cell.adjacentMines === 0) {
      return;
    }
    const flagged = this.countFlagsAround(row, col);
    if (flagged < cell.adjacentMines) {
      return;
    }
    let hitMine: Cell | null = null;
    for (let i = 0; i < NEIGHBOR_OFFSETS.length; i++) {
      const nr = row + NEIGHBOR_OFFSETS[i][0];
      const nc = col + NEIGHBOR_OFFSETS[i][1];
      if (nr < 0 || nr >= this.config.rows || nc < 0 || nc >= this.config.cols) {
        continue;
      }
      const neighbor = this.getCell(nr, nc);
      if (neighbor.isRevealed || neighbor.isFlagged) {
        continue;
      }
      if (neighbor.isMine) {
        neighbor.isRevealed = true;
        hitMine = neighbor;
      } else if (neighbor.adjacentMines === 0) {
        // 0 格交给泛洪：它负责翻开并连锁展开
        this.floodReveal(nr, nc);
      } else {
        neighbor.isRevealed = true;
      }
    }
    if (hitMine !== null) {
      this.lose(hitMine);
      return;
    }
    if (this.autoFlag) {
      this.autoFlagHiddenMines();
    }
    this.refreshChoiceState();
    this.checkWin();
  }

  isChoiceCandidate(index: number): boolean {
    return this.canChoose && this.choiceCandidates.indexOf(index) >= 0;
  }

  applyChoiceAt(index: number): void {
    this.applyChoice(GameUtil.rowFromIndex(index, this.config.cols), GameUtil.colFromIndex(index, this.config.cols));
  }

  // 二选一：玩家指定某格为雷。
  // 猜对 → 翻开并泛洪另一格；猜错 → 若雷可重排过去且已翻数字保持不变则继续，否则判负
  applyChoice(mineRow: number, mineCol: number): void {
    if (!this.canChoose || this.status !== GameStatus.PLAYING) {
      return;
    }
    const pickIndex = this.cellIndex(mineRow, mineCol);
    const candidates = this.choiceCandidates;
    if (candidates.length !== 2 || candidates.indexOf(pickIndex) < 0) {
      return;
    }
    const otherIndex = candidates[0] === pickIndex ? candidates[1] : candidates[0];
    const picked = this.getCellByIndex(pickIndex);
    if (picked.isMine) {
      this.revealSafeCell(otherIndex);
      this.finishChoiceMove();
      return;
    }
    if (this.canSwapMines(pickIndex, otherIndex)) {
      const pickedCell = this.getCellByIndex(pickIndex);
      const otherCell = this.getCellByIndex(otherIndex);
      otherCell.isMine = false;
      pickedCell.isMine = true;
      this.recomputeAllNumbers();
      this.revealSafeCell(otherIndex);
      this.finishChoiceMove();
      return;
    }
    // 猜错：炸的是真正的那颗雷，不是玩家点错的安全格
    this.lose(this.getCellByIndex(otherIndex));
  }

  refreshChoiceState(): void {
    this.canChoose = false;
    this.choiceCandidates = [];
    if (this.status !== GameStatus.PLAYING || !this.minesPlaced) {
      return;
    }
    let hiddenMines = 0;
    let hiddenSafe = 0;
    for (let i = 0; i < this.cells.length; i++) {
      const cell = this.cells[i];
      if (cell.isRevealed || cell.isFlagged) {
        continue;
      }
      if (cell.isMine) {
        hiddenMines++;
      } else {
        hiddenSafe++;
      }
    }
    if (hiddenMines === 1 && hiddenSafe === 1) {
      this.canChoose = true;
      this.choiceCandidates = [];
      for (let i = 0; i < this.cells.length; i++) {
        const cell = this.cells[i];
        if (!cell.isRevealed && !cell.isFlagged) {
          this.choiceCandidates.push(i);
        }
      }
    }
  }

  private revealSafeCell(index: number): void {
    if (this.getCellByIndex(index).isMine) {
      return;
    }
    // floodReveal 会翻开该格：数字格只翻自己，0 格连锁展开
    this.floodReveal(GameUtil.rowFromIndex(index, this.config.cols),
      GameUtil.colFromIndex(index, this.config.cols));
  }

  private finishChoiceMove(): void {
    if (this.autoFlag) {
      this.autoFlagHiddenMines();
    }
    this.refreshChoiceState();
    this.checkWin();
  }

  // 判定雷能否从 fromIndex 挪到 toIndex 而不破坏任何已翻开数字
  private canSwapMines(toIndex: number, fromIndex: number): boolean {
    const to = this.getCellByIndex(toIndex);
    const from = this.getCellByIndex(fromIndex);
    if (from.isRevealed || to.isRevealed) {
      return false;
    }
    to.isMine = true;
    from.isMine = false;
    let consistent = true;
    for (let r = 0; r < this.config.rows; r++) {
      for (let c = 0; c < this.config.cols; c++) {
        const cell = this.getCell(r, c);
        if (cell.isRevealed && cell.adjacentMines !== this.countAdjacentMines(r, c)) {
          consistent = false;
          break;
        }
      }
      if (!consistent) {
        break;
      }
    }
    to.isMine = false;
    from.isMine = true;
    return consistent;
  }

  private recomputeAllNumbers(): void {
    for (let r = 0; r < this.config.rows; r++) {
      for (let c = 0; c < this.config.cols; c++) {
        this.getCell(r, c).adjacentMines = this.countAdjacentMines(r, c);
      }
    }
  }

  // 首点安全：雷随机落在 3x3 安全区之外的格子上
  private placeMinesAvoiding(safeRow: number, safeCol: number): void {
    const totalCells = this.totalCells();
    let mineCount = Math.min(this.config.mines, totalCells - 9);
    this.config.mines = mineCount;
    const outside: number[] = [];
    for (let i = 0; i < totalCells; i++) {
      const r = GameUtil.rowFromIndex(i, this.config.cols);
      const c = GameUtil.colFromIndex(i, this.config.cols);
      if (Math.abs(r - safeRow) <= GameConstants.SAFE_RADIUS && Math.abs(c - safeCol) <= GameConstants.SAFE_RADIUS) {
        continue;
      }
      outside.push(i);
    }
    while (outside.length > 0 && mineCount > 0) {
      const pick = outside.splice(GameUtil.randomInt(outside.length), 1)[0];
      this.cells[pick].isMine = true;
      mineCount--;
    }
    for (let i = 0; i < totalCells; i++) {
      const cell = this.cells[i];
      if (!cell.isMine) {
        cell.adjacentMines = this.countAdjacentMines(GameUtil.rowFromIndex(i, this.config.cols), GameUtil.colFromIndex(i, this.config.cols));
      }
    }
    this.minesPlaced = true;
    this.minesRemaining = this.config.mines;
  }

  // 泛洪填充（BFS）：点中 0 时自动展开整个相邻空区
  floodReveal(row: number, col: number): void {
    const start = this.getCell(row, col);
    if (start.isRevealed || start.isFlagged || start.isMine) {
      return;
    }
    const queue: number[] = [this.cellIndex(row, col)];
    let head = 0;
    while (head < queue.length) {
      const current = queue[head];
      head++;
      const cr = GameUtil.rowFromIndex(current, this.config.cols);
      const cc = GameUtil.colFromIndex(current, this.config.cols);
      const cell = this.getCell(cr, cc);
      if (cell.isRevealed || cell.isFlagged) {
        continue;
      }
      cell.isRevealed = true;
      if (cell.isMine || cell.adjacentMines > 0) {
        continue;
      }
      for (let i = 0; i < NEIGHBOR_OFFSETS.length; i++) {
        const nr = cr + NEIGHBOR_OFFSETS[i][0];
        const nc = cc + NEIGHBOR_OFFSETS[i][1];
        if (nr < 0 || nr >= this.config.rows || nc < 0 || nc >= this.config.cols) {
          continue;
        }
        const neighbor = this.getCell(nr, nc);
        if (!neighbor.isRevealed && !neighbor.isFlagged) {
          queue.push(this.cellIndex(nr, nc));
        }
      }
    }
  }

  // 自动标雷：只标"能被已翻数字推出来"的雷——当某数字周围「已插旗数 + 隐藏邻居数 == 数字」时，
  // 隐藏邻居必全是雷；若旗数已等于数字，则剩余隐藏邻居必是安全格，绝不能标。
  // 不读 isMine 真值，因此不会剧透，也不会让"二选一"失效
  private autoFlagHiddenMines(): void {
    let changed = true;
    while (changed) {
      changed = false;
      for (let r = 0; r < this.config.rows; r++) {
        for (let c = 0; c < this.config.cols; c++) {
          const cell = this.getCell(r, c);
          if (!cell.isRevealed || cell.adjacentMines === 0) {
            continue;
          }
          let flags = 0;
          const hidden: number[] = [];
          for (let i = 0; i < NEIGHBOR_OFFSETS.length; i++) {
            const nr = r + NEIGHBOR_OFFSETS[i][0];
            const nc = c + NEIGHBOR_OFFSETS[i][1];
            if (nr < 0 || nr >= this.config.rows || nc < 0 || nc >= this.config.cols) {
              continue;
            }
            const n = this.getCell(nr, nc);
            if (n.isFlagged) {
              flags++;
            } else if (!n.isRevealed) {
              hidden.push(this.cellIndex(nr, nc));
            }
          }
          if (hidden.length > 0 && flags + hidden.length === cell.adjacentMines) {
            for (const idx of hidden) {
              this.cells[idx].isFlagged = true;
            }
            changed = true;
          }
        }
      }
    }
    this.minesRemaining = this.config.mines - this.countFlagged();
  }

  private countFlagged(): number {
    let flagged = 0;
    for (const cell of this.cells) {
      if (cell.isFlagged) {
        flagged++;
      }
    }
    return flagged;
  }

  private countFlagsAround(row: number, col: number): number {
    let count = 0;
    for (let i = 0; i < NEIGHBOR_OFFSETS.length; i++) {
      const nr = row + NEIGHBOR_OFFSETS[i][0];
      const nc = col + NEIGHBOR_OFFSETS[i][1];
      if (nr >= 0 && nr < this.config.rows && nc >= 0 && nc < this.config.cols) {
        const neighbor = this.getCell(nr, nc);
        if (neighbor.isFlagged) {
          count++;
        }
      }
    }
    return count;
  }

  countAdjacentMines(row: number, col: number): number {
    let total = 0;
    for (let i = 0; i < NEIGHBOR_OFFSETS.length; i++) {
      const nr = row + NEIGHBOR_OFFSETS[i][0];
      const nc = col + NEIGHBOR_OFFSETS[i][1];
      if (nr >= 0 && nr < this.config.rows && nc >= 0 && nc < this.config.cols) {
        const neighbor = this.getCell(nr, nc);
        if (neighbor.isMine) {
          total++;
        }
      }
    }
    return total;
  }

  private lose(explodedCell: Cell): void {
    this.status = GameStatus.LOST;
    this.stopTimer();
    LogUtil.warn(`踩雷失败，用时 ${this.elapsedSeconds}s`);
    this.canChoose = false;
    this.choiceCandidates = [];
    for (const cell of this.cells) {
      if (cell.isMine && !cell.isFlagged) {
        cell.isRevealed = true;
      }
      if (!cell.isMine && cell.isFlagged) {
        cell.isWrongFlag = true;
      }
    }
    explodedCell.isExploded = true;
    explodedCell.isRevealed = true;
  }

  private checkWin(): void {
    let revealed = 0;
    for (const cell of this.cells) {
      if (cell.isRevealed) {
        revealed++;
      }
    }
    if (revealed === this.totalCells() - this.config.mines) {
      this.status = GameStatus.WON;
      this.stopTimer();
      LogUtil.info(`通关！用时 ${this.elapsedSeconds}s`);
      this.canChoose = false;
      this.choiceCandidates = [];
      for (const cell of this.cells) {
        if (cell.isMine && !cell.isFlagged) {
          cell.isFlagged = true;
        }
      }
      this.minesRemaining = this.config.mines - this.countFlagged();
    }
  }

  private startTimer(): void {
    if (this.timerId !== -1) {
      return;
    }
    this.timerId = setInterval(() => {
      this.elapsedSeconds++;
    }, 1000);
  }

  private stopTimer(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }
}
