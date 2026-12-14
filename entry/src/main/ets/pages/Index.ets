// @file 扫雷主页面：难度、棋盘、表头、二选一提示、自动标雷
// 桌面（鼠标）：左键=翻开 / 右键或工具切换=插旗 / 点已翻数字=chord
// 触屏：长按=翻开，点按=插旗
import { DifficultyPresets, GameConfig, GameStatus, GameViewModel } from 'gamecore';
import { GameRecord, RecordService } from 'gamerecord';
import { DeviceUtil, StorageUtil } from 'commons';
import { display } from '@kit.ArkUI';
import { GameHeader } from '../view/GameHeader';
import { DifficultyBar } from '../view/DifficultyBar';
import { BoardView } from '../view/BoardView';

@Entry
@ComponentV2
struct Index {
  @Local vm: GameViewModel = new GameViewModel();
  @Local difficulty: number = 1;
  @Local showCustom: boolean = false;
  @Local customWidth: number = 15;
  @Local customHeight: number = 15;
  @Local customMines: number = 20;
  @Local autoFlagOn: boolean = false;
  // 默认"铲"：点按/左键=翻开（手机模拟器与桌面均可直接翻开）；切到"旗"则点按=插旗
  @Local toolFlag: boolean = false;
  // 按屏幕宽度断点判定：2in1 用鼠标模型，phone/tablet 用触摸模型（只走一条通道）
  @Local useMouse: boolean = false;
  // 当前难度的最佳用时（-1 = 暂无记录）
  @Local bestSeconds: number = -1;
  @Local records: GameRecord[] = [];
  @Local showRecords: boolean = false;
  @Local isNewRecord: boolean = false;
  // 已结算的局号，防止同一局重复写入
  private settledGeneration: number = -1;

  aboutToAppear(): void {
    this.useMouse = DeviceUtil.isMouseDevice();
    this.vm.newGame();
    this.initStorage();
  }

  aboutToDisappear(): void {
    this.vm.dispose();
  }

  private async initStorage(): Promise<void> {
    await StorageUtil.getInstance().init(getContext(this));
    await this.refreshRecords();
  }

  private async refreshRecords(): Promise<void> {
    this.bestSeconds = await RecordService.bestSeconds(this.difficulty);
    this.records = await RecordService.list();
  }

  /** 状态一旦离开 PLAYING 就结算一次（按 generation 去重） */
  private maybeSettle(): void {
    if (this.vm.status === GameStatus.PLAYING) {
      return;
    }
    if (this.settledGeneration === this.vm.generation) {
      return;
    }
    this.settledGeneration = this.vm.generation;
    this.persistRecord();
  }

  private async persistRecord(): Promise<void> {
    const cfg = this.vm.config;
    const rec = new GameRecord();
    rec.difficulty = this.difficulty;
    rec.rows = cfg.rows;
    rec.cols = cfg.cols;
    rec.mines = cfg.mines;
    rec.seconds = this.vm.elapsedSeconds;
    rec.won = this.vm.status === GameStatus.WON;
    rec.at = Date.now();
    const before = await RecordService.bestSeconds(this.difficulty);
    await RecordService.save(rec);
    const after = await RecordService.bestSeconds(this.difficulty);
    this.isNewRecord = rec.won && after !== before;
    this.bestSeconds = after;
    this.records = await RecordService.list();
  }

  private difficultyName(level: number): string {
    switch (level) {
      case 1:
        return '基础';
      case 2:
        return '中级';
      case 3:
        return '专家';
      case 4:
        return '满屏';
      default:
        return '自定义';
    }
  }

  private screenVpWidth(): number {
    const info = display.getDefaultDisplaySync();
    const density = info.densityPixels > 0 ? info.densityPixels : 1;
    return info.width / density;
  }

  private screenVpHeight(): number {
    const info = display.getDefaultDisplaySync();
    const density = info.densityPixels > 0 ? info.densityPixels : 1;
    return info.height / density;
  }

  private applyDifficulty(level: number): void {
    this.difficulty = level;
    this.showCustom = level === 5;
    this.isNewRecord = false;
    switch (level) {
      case 1:
        this.vm.newGame(new GameConfig(9, 9, 10));
        break;
      case 2:
        this.vm.newGame(new GameConfig(16, 16, 40));
        break;
      case 3:
        // 与原站一致：竖屏 16列x30行，横屏 30列x16行
        if (this.screenVpWidth() < this.screenVpHeight()) {
          this.vm.newGame(new GameConfig(30, 16, 99));
        } else {
          this.vm.newGame(new GameConfig(16, 30, 99));
        }
        break;
      case 4: {
        const cols = Math.max(9, Math.min(40, Math.floor((this.screenVpWidth() - 32) / 25)));
        const rows = Math.max(9, Math.min(40, Math.floor((this.screenVpHeight() - 280) / 25)));
        this.vm.newGame(new GameConfig(rows, cols, DifficultyPresets.fullScreenMines(rows * cols)));
        break;
      }
      case 5:
        this.showCustom = true;
        break;
      default:
        this.vm.newGame(DifficultyPresets.EASY);
        break;
    }
    this.refreshRecords();
  }

  private playAgain(): void {
    if (this.difficulty === 5) {
      this.startCustom();
      return;
    }
    this.applyDifficulty(this.difficulty);
  }

  private startCustom(): void {
    const rows = Math.max(3, Math.min(40, this.customHeight));
    const cols = Math.max(3, Math.min(60, this.customWidth));
    const mines = Math.max(1, Math.min(rows * cols - 9, this.customMines));
    this.showCustom = true;
    this.isNewRecord = false;
    this.vm.newGame(new GameConfig(rows, cols, mines));
    this.refreshRecords();
  }

  private rowFromIndex(index: number): number {
    return (index / this.vm.getGridWidth()) | 0;
  }

  private colFromIndex(index: number): number {
    return index % this.vm.getGridWidth();
  }

  // 统一出口：二选一终局时任何点击都当"猜雷"
  private handleAction(index: number, reveal: boolean): void {
    if (this.vm.isChoiceCandidate(index)) {
      this.vm.applyChoiceAt(index);
      this.maybeSettle();
      return;
    }
    if (reveal) {
      this.vm.reveal(this.rowFromIndex(index), this.colFromIndex(index));
    } else {
      this.vm.toggleFlag(this.rowFromIndex(index), this.colFromIndex(index));
    }
    this.maybeSettle();
  }

  // 主操作（鼠标通道）：决策见 DeviceUtil.primaryReveals（2in1 鼠标固定翻开，非鼠标设备跟随工具）
  private onPrimary(index: number): void {
    this.handleAction(index, DeviceUtil.primaryReveals(this.useMouse, false, this.toolFlag));
  }

  // 触摸主操作：永远跟随当前工具——2in1 触屏选旗时点按必须插旗，选铲时才翻开
  private onTouchPrimary(index: number): void {
    this.handleAction(index, DeviceUtil.primaryReveals(this.useMouse, true, this.toolFlag));
  }

  // 次操作（鼠标右键）：固定插旗
  private onSecondary(index: number): void {
    this.handleAction(index, false);
  }

  // 触摸长按：与主操作相反
  private onLong(index: number): void {
    this.handleAction(index, this.toolFlag);
  }

  private onNumberTap(index: number): void {
    this.vm.chord(this.rowFromIndex(index), this.colFromIndex(index));
    this.maybeSettle();
  }

  build() {
    Column({ space: 14 }) {
      Text($r('app.string.app_name'))
        .fontSize($r('app.float.title_font_size'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ top: 4 })

      if (this.vm.status !== GameStatus.PLAYING) {
        Row({ space: 10 }) {
          Text(this.vm.status === GameStatus.WON
            ? $r('app.string.won_message') : $r('app.string.lost_message'))
            .fontSize($r('app.float.status_font_size'))
            .fontColor($r('app.color.banner_text'))
          if (this.isNewRecord) {
            Text('🏆 新纪录')
              .fontSize($r('app.float.status_font_size'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.banner_text'))
          }
          Button($r('app.string.play_again'))
            .fontSize($r('app.float.status_font_size'))
            .fontColor($r('app.color.text_light'))
            .backgroundColor($r('app.color.accent'))
            .borderRadius(8)
            .onClick(() => {
              this.playAgain();
            })
        }
        .width('100%')
        .padding(12)
        .backgroundColor($r('app.color.banner_background'))
        .borderRadius(14)
      }

      // 最佳用时 + 记录入口
      Row({ space: 10 }) {
        Text(this.bestSeconds >= 0
          ? `${this.difficultyName(this.difficulty)}最佳 ${this.bestSeconds}s`
          : `${this.difficultyName(this.difficulty)}暂无最佳`)
          .fontSize($r('app.float.status_font_size'))
          .fontColor($r('app.color.text_secondary'))
        Blank()
        Text(this.showRecords ? '收起记录' : '记录')
          .fontSize($r('app.float.status_font_size'))
          .fontColor($r('app.color.accent'))
          .onClick(() => {
            this.showRecords = !this.showRecords;
          })
      }
      .width('100%')

      if (this.showRecords) {
        Column({ space: 6 }) {
          if (this.records.length === 0) {
            Text('还没有记录，赢一局试试')
              .fontSize($r('app.float.status_font_size'))
              .fontColor($r('app.color.text_secondary'))
          }
          ForEach(this.records.slice(0, 10), (r: GameRecord, idx: number) => {
            Row({ space: 8 }) {
              Text(this.difficultyName(r.difficulty))
                .fontSize($r('app.float.status_font_size'))
                .fontColor($r('app.color.text_primary'))
              Text(`${r.rows}×${r.cols}`)
                .fontSize($r('app.float.status_font_size'))
                .fontColor($r('app.color.text_secondary'))
              Blank()
              Text(r.won ? `${r.seconds}s` : '踩雷')
                .fontSize($r('app.float.status_font_size'))
                .fontColor(r.won ? $r('app.color.number_2') : $r('app.color.number_3'))
            }
            .width('100%')
          }, (r: GameRecord, idx: number) => `${r.at}_${idx}`)
        }
        .width('100%')
        .padding(10)
        .backgroundColor($r('app.color.board_background'))
        .borderRadius(12)
      }

      if (this.vm.totalCells() > 256) {
        Text($r('app.string.scroll_hint'))
          .fontSize($r('app.float.status_font_size'))
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .textAlign(TextAlign.Center)
      }

      if (this.vm.canChoose) {
        Text($r('app.string.choose_hint'))
          .fontSize($r('app.float.status_font_size'))
          .fontColor($r('app.color.banner_text'))
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding(12)
          .backgroundColor($r('app.color.banner_background'))
          .borderRadius(14)
      }

      GameHeader({
        vm: this.vm,
        onNewGame: (): void => {
          this.playAgain();
        }
      })

      // Scroll 直接子元素就是 BoardView（BoardView 根节点为数值宽高 = 棋盘实际尺寸），
      // 其尺寸即滚动范围；切勿再包一层 width/height('100%') 的容器把范围截到视口大小
      Scroll() {
        BoardView({
          vm: this.vm,
          onPrimary: (i: number): void => {
            this.onPrimary(i);
          },
          onTouchPrimary: (i: number): void => {
            this.onTouchPrimary(i);
          },
          onSecondary: (i: number): void => {
            this.onSecondary(i);
          },
          onLong: (i: number): void => {
            this.onLong(i);
          },
          onNumberTap: (i: number): void => {
            this.onNumberTap(i);
          }
        })
      }
      .scrollable(ScrollDirection.Free)
      .scrollBar(BarState.Off)
      .width('100%')
      .layoutWeight(1)

      DifficultyBar({
        selected: this.difficulty,
        onSelect: (level: number): void => {
          this.applyDifficulty(level);
        }
      })

      if (this.showCustom) {
        Row({ space: 10 }) {
          Text($r('app.string.grid_rows'))
            .fontSize($r('app.float.status_font_size'))
            .fontColor($r('app.color.text_secondary'))
          TextInput({ text: `${this.customHeight}` })
            .type(InputType.Number)
            .width(56)
            .fontSize($r('app.float.status_font_size'))
            .backgroundColor($r('app.color.input_background'))
            .borderRadius(8)
            .border({ width: 1, color: $r('app.color.input_border') })
            .onChange((value: string) => {
              const parsed = Number.parseInt(value);
              this.customHeight = Number.isNaN(parsed) ? 15 : parsed;
            })
          Text($r('app.string.grid_cols'))
            .fontSize($r('app.float.status_font_size'))
            .fontColor($r('app.color.text_secondary'))
          TextInput({ text: `${this.customWidth}` })
            .type(InputType.Number)
            .width(56)
            .fontSize($r('app.float.status_font_size'))
            .backgroundColor($r('app.color.input_background'))
            .borderRadius(8)
            .border({ width: 1, color: $r('app.color.input_border') })
            .onChange((value: string) => {
              const parsed = Number.parseInt(value);
              this.customWidth = Number.isNaN(parsed) ? 15 : parsed;
            })
          Text($r('app.string.grid_mines'))
            .fontSize($r('app.float.status_font_size'))
            .fontColor($r('app.color.text_secondary'))
          TextInput({ text: `${this.customMines}` })
            .type(InputType.Number)
            .width(56)
            .fontSize($r('app.float.status_font_size'))
            .backgroundColor($r('app.color.input_background'))
            .borderRadius(8)
            .border({ width: 1, color: $r('app.color.input_border') })
            .onChange((value: string) => {
              const parsed = Number.parseInt(value);
              this.customMines = Number.isNaN(parsed) ? 20 : parsed;
            })
          Button($r('app.string.confirm'))
            .fontSize($r('app.float.status_font_size'))
            .fontColor($r('app.color.text_light'))
            .backgroundColor($r('app.color.accent'))
            .borderRadius(8)
            .onClick(() => {
              this.startCustom();
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
      }

      Row({ space: 10 }) {
        // 点按模式：两段式，高亮那段 = 点按格子会发生什么（明显是二选一，不会再被当成普通按钮）
        Row({ space: 2 }) {
          Text($r('app.string.tool_reveal'))
            .fontSize($r('app.float.status_font_size'))
            .fontColor(this.toolFlag ? $r('app.color.diff_normal') : $r('app.color.text_light'))
            .backgroundColor(this.toolFlag ? Color.Transparent : $r('app.color.accent'))
            .borderRadius(9)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .onClick(() => {
              this.toolFlag = false;
            })
          Text($r('app.string.tool_flag'))
            .fontSize($r('app.float.status_font_size'))
            .fontColor(this.toolFlag ? $r('app.color.text_light') : $r('app.color.diff_normal'))
            .backgroundColor(this.toolFlag ? $r('app.color.accent') : Color.Transparent)
            .borderRadius(9)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .onClick(() => {
              this.toolFlag = true;
            })
        }
        .padding(4)
        .backgroundColor($r('app.color.input_background'))
        .borderRadius(12)
        .border({ width: 1, color: $r('app.color.input_border') })

        Blank()

        // 标签紧贴开关左侧，避免被当成工具切换
        Text($r('app.string.auto_flag'))
          .fontSize($r('app.float.status_font_size'))
          .fontColor($r('app.color.text_secondary'))
        Toggle({ type: ToggleType.Switch, isOn: this.autoFlagOn })
          .selectedColor($r('app.color.accent'))
          .onChange((isOn: boolean) => {
            this.autoFlagOn = isOn;
            this.vm.autoFlag = isOn;
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)

      Text($r('app.string.operation_hint'))
        .fontSize($r('app.float.status_font_size'))
        .fontColor($r('app.color.text_secondary'))
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .padding($r('app.float.page_margin'))
    .backgroundColor($r('app.color.page_background'))
    .width('100%')
    .height('100%')
  }
}
