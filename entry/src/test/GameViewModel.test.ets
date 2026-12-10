import { describe, it, expect } from '@ohos/hypium';
import { GameConfig, GameStatus } from '../main/ets/model/GameModel';
import { GameViewModel } from '../main/ets/viewmodel/GameViewModel';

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
      let mineIndex = -1;
      for (let i = 0; i < vm.cells.length; i++) {
        if (vm.cells[i].isMine) {
          mineIndex = i;
          break;
        }
      }
      expect(mineIndex > -1).assertTrue();
      vm.reveal((mineIndex / 4) | 0, mineIndex % 4);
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
  });
}
