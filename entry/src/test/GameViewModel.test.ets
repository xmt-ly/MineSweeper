import { describe, it, expect } from '@ohos/hypium';
import { GameConfig, GameStatus, GameViewModel } from 'gamecore';

function makeBoard(rows: number, cols: number, mines: number): GameViewModel {
  const vm = new GameViewModel();
  vm.newGame(new GameConfig(rows, cols, mines));
  return vm;
}

function revealedCount(vm: GameViewModel): number {
  let n = 0;
  for (const cell of vm.cells) {
    if (cell.isRevealed) {
      n++;
    }
  }
  return n;
}

function flaggedCount(vm: GameViewModel): number {
  let n = 0;
  for (const cell of vm.cells) {
    if (cell.isFlagged) {
      n++;
    }
  }
  return n;
}

// 手工摆盘：重置全部格子后按索引列表布雷/翻开/插旗，并按真实雷位重算数字；
// 同时复位状态（首次 reveal 可能已泛洪通关，status 会停在 WON 干扰后续触发）
function setupBoard(vm: GameViewModel, mineIdx: number[], revealedIdx: number[], flaggedIdx: number[]): void {
  vm.status = GameStatus.PLAYING;
  vm.canChoose = false;
  vm.choiceCandidates = [];
  for (let i = 0; i < vm.cells.length; i++) {
    const cell = vm.cells[i];
    cell.isMine = false;
    cell.adjacentMines = 0;
    cell.isRevealed = false;
    cell.isFlagged = false;
    cell.isExploded = false;
    cell.isWrongFlag = false;
  }
  for (const idx of mineIdx) {
    vm.cells[idx].isMine = true;
  }
  for (let r = 0; r < vm.getGridHeight(); r++) {
    for (let c = 0; c < vm.getGridWidth(); c++) {
      vm.getCell(r, c).adjacentMines = vm.countAdjacentMines(r, c);
    }
  }
  for (const idx of revealedIdx) {
    vm.cells[idx].isRevealed = true;
  }
  for (const idx of flaggedIdx) {
    vm.cells[idx].isFlagged = true;
  }
}

export default function gameViewModelTest() {
  describe('GameViewModel', () => {
    it('should_place_exact_mine_count_after_first_click', 0, () => {
      const vm = makeBoard(5, 5, 4);
      vm.reveal(2, 2);
      let mineCount = 0;
      for (const cell of vm.cells) {
        if (cell.isMine) {
          mineCount++;
        }
      }
      expect(mineCount).assertEqual(4);
      expect(vm.status).assertEqual(GameStatus.PLAYING);
      expect(vm.getCell(2, 2).isRevealed).assertTrue();
      vm.dispose();
    });

    it('should_keep_first_click_3x3_safe', 0, () => {
      for (let attempt = 0; attempt < 50; attempt++) {
        const vm = makeBoard(9, 9, 10);
        vm.reveal(4, 4);
        for (let dr = -1; dr <= 1; dr++) {
          for (let dc = -1; dc <= 1; dc++) {
            expect(vm.getCell(4 + dr, 4 + dc).isMine).assertFalse();
          }
        }
        vm.dispose();
      }
    });

    it('should_flood_reveal_entire_board_when_no_mines', 0, () => {
      const vm = makeBoard(4, 4, 0);
      vm.reveal(0, 0);
      expect(revealedCount(vm)).assertEqual(16);
      expect(vm.status).assertEqual(GameStatus.WON);
      vm.dispose();
    });

    it('should_toggle_flag_and_update_remaining', 0, () => {
      const vm = makeBoard(5, 5, 3);
      expect(vm.minesRemaining).assertEqual(3);
      vm.toggleFlag(4, 4);
      expect(vm.minesRemaining).assertEqual(2);
      vm.toggleFlag(4, 4);
      expect(vm.minesRemaining).assertEqual(3);
    });

    it('should_lose_when_revealing_a_mine', 0, () => {
      const vm = makeBoard(4, 4, 2);
      vm.reveal(0, 0);
      // 确定性摆盘：雷在 (2,2)=10、(3,3)=15（随机首击可能泛洪直接通关而使本用例不确定）
      setupBoard(vm, [10, 15], [0], []);
      vm.reveal(2, 2);
      expect(vm.status).assertEqual(GameStatus.LOST);
      let shownMines = 0;
      for (const cell of vm.cells) {
        if (cell.isMine && cell.isRevealed) {
          shownMines++;
        }
      }
      expect(shownMines).assertEqual(2);
      vm.dispose();
    });

    // 自动标雷：数字周围旗数已满足（flags == 数字）时，剩余隐藏邻居必为安全格，不得误标
    it('should_not_autoflag_safe_cells_when_number_is_satisfied', 0, () => {
      const vm = makeBoard(4, 4, 1);
      vm.autoFlag = true;
      vm.reveal(0, 0);
      // 雷在 (2,2)=10；(1,1)=5 数字为 1 且该雷已被正确标记；其余隐藏邻居全是安全格
      setupBoard(vm, [10], [5], [10]);
      vm.reveal(3, 3);
      expect(vm.getCell(0, 0).isFlagged).assertFalse();
      expect(vm.getCell(0, 2).isFlagged).assertFalse();
      expect(vm.getCell(2, 0).isFlagged).assertFalse();
      expect(flaggedCount(vm)).assertEqual(1);
      expect(vm.minesRemaining).assertEqual(0);
      // 未被误标的安全格仍可直接翻开
      vm.reveal(0, 0);
      expect(vm.getCell(0, 0).isRevealed).assertTrue();
      vm.dispose();
    });

    // 自动标雷：旗数 + 隐藏邻居数 == 数字时，隐藏邻居必全是雷，必须全部标出
    it('should_autoflag_hidden_mines_when_all_remaining_hidden_are_mines', 0, () => {
      const vm = makeBoard(4, 4, 2);
      vm.autoFlag = true;
      vm.reveal(0, 0);
      // 雷在 (2,1)=9、(2,2)=10；(1,1)=5 的邻居除两雷外全部已翻开，数字为 2
      setupBoard(vm, [9, 10], [0, 1, 2, 4, 5, 6, 8], []);
      vm.reveal(3, 3);
      expect(vm.getCell(2, 1).isFlagged).assertTrue();
      expect(vm.getCell(2, 2).isFlagged).assertTrue();
      expect(flaggedCount(vm)).assertEqual(2);
      expect(vm.minesRemaining).assertEqual(0);
      vm.dispose();
    });

    // 自动标雷：不确定态（旗数 + 隐藏邻居数 > 数字）一格都不标
    it('should_not_autoflag_when_remaining_hidden_are_uncertain', 0, () => {
      const vm = makeBoard(4, 4, 1);
      vm.autoFlag = true;
      vm.reveal(0, 0);
      // 雷在 (2,2)=10；(1,1)=5 数字为 1，无旗、7 个隐藏邻居，无法推出雷位
      setupBoard(vm, [10], [5], []);
      vm.reveal(3, 3);
      expect(flaggedCount(vm)).assertEqual(0);
      expect(vm.minesRemaining).assertEqual(1);
      vm.dispose();
    });

    // 自动标雷关闭时：必雷态也不自动插旗（行为与修复前一致）
    it('should_not_autoflag_when_autoflag_is_off', 0, () => {
      const vm = makeBoard(4, 4, 2);
      vm.reveal(0, 0);
      setupBoard(vm, [9, 10], [0, 1, 2, 4, 5, 6, 8], []);
      vm.reveal(3, 3);
      expect(vm.getCell(2, 1).isFlagged).assertFalse();
      expect(vm.getCell(2, 2).isFlagged).assertFalse();
      expect(flaggedCount(vm)).assertEqual(0);
      vm.dispose();
    });

    // 玩家误插旗时自动标雷不崩溃、不改动误旗本身
    it('should_survive_wrong_player_flag_without_crash', 0, () => {
      const vm = makeBoard(4, 4, 1);
      vm.autoFlag = true;
      vm.reveal(0, 0);
      // (0,0)=0 是安全格但被玩家误插旗；(1,1)=5 数字为 1
      setupBoard(vm, [10], [5], [0]);
      vm.reveal(3, 3);
      expect(vm.status).assertEqual(GameStatus.PLAYING);
      expect(vm.getCell(0, 0).isFlagged).assertTrue();
      expect(flaggedCount(vm)).assertEqual(1);
      expect(vm.minesRemaining).assertEqual(0);
      vm.dispose();
    });

    // 自动标雷开启且无法推出雷位时，二选一残局仍可达（安全候选格不被标掉）
    it('should_keep_two_choice_endgame_reachable_with_autoflag_on', 0, () => {
      const vm = makeBoard(3, 3, 1);
      vm.autoFlag = true;
      vm.reveal(0, 0);
      // 雷在 (0,0)=0；安全候选 (1,1)=4 与雷同为隐藏格；翻开 (0,1)=1 触发自动标雷：
      // (0,1) 与 (1,0) 的隐藏邻居都是 {雷, 安全候选}，推不出雷位，不应标任何旗
      setupBoard(vm, [0], [2, 3, 5, 6, 7, 8], []);
      vm.reveal(0, 1);
      expect(flaggedCount(vm)).assertEqual(0);
      expect(vm.getCell(1, 1).isFlagged).assertFalse();
      expect(vm.canChoose).assertTrue();
      expect(vm.choiceCandidates.indexOf(0) >= 0).assertTrue();
      expect(vm.choiceCandidates.indexOf(4) >= 0).assertTrue();
      vm.dispose();
    });
  });
}
