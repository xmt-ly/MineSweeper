# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

HarmonyOS Minesweeper （复刻 minesweeper.cn 规格） in ArkTS / ArkUI, targeting HarmonyOS 5.1.1 (API 19), devices `phone` / `tablet` / `2in1`. Bundle name `cn.xiemaotai.minesweeper` (`AppScope/app.json5`). This is a DevEco Studio project — there is **no `hvigorw` wrapper in the repo root**; builds must go through the DevEco-bundled tools (see Build Commands).

Comments in the codebase are predominantly Chinese; match that when editing existing files.

## Build Commands

All commands are PowerShell, from the repo root. Set the toolchain paths first (exact paths verified in `docs/session-summary-2026-12-10.md`):

```powershell
$env:PATH = "D:\DevEco\DevEco Studio\tools\node;$env:PATH"
$env:DEVECO_SDK_HOME = "D:\DevEco\DevEco Studio\sdk"

& "D:\DevEco\DevEco Studio\tools\ohpm\bin\ohpm.bat" install --all
& "D:\DevEco\DevEco Studio\tools\hvigor\bin\hvigorw.bat" clean assembleHap -p product=default
```

- Clean build output: `entry/build/default/outputs/default/entry-default-unsigned.hap` (~329 KB). Modules are **HAR static libraries bundled into a single HAP** (an earlier HSP attempt failed to install with error 9568305 — do not reintroduce HSP/dynamic modules; `entry/src/main/module.json5` intentionally has no module `dependencies`).
- Lint: `code-linter.json5` at the root defines the rulesets (`@performance/recommended`, `@typescript-eslint/recommended`, `@security/no-unsafe-*` errors) and excludes test/mock/build dirs. Run it via DevEco Studio's Code Linter; there is no standalone lint script in the repo.
- Run/install the HAP and run instrumented tests from DevEco Studio against a connected device/emulator.

## Tests

- **Local unit tests** live in `entry/src/test/` (Hypium, `@ohos/hypium`), registered by `entry/src/test/List.test.ets` — that file is the entry point; a new test file that is not registered there will not run. Current real coverage is `GameViewModel.test.ets` (first-click 3×3 safety, exact mine count, flood reveal, flag toggling, losing on a mine). `LocalUnit.test.ets` is the untouched template test.
- **Instrumented tests** live in `entry/src/ohosTest/ets/test/` (`Ability.test.ets`, registered via its own `List.test.ets`).
- There is no npm/test script in the repo: run local unit tests from DevEco Studio's Unit Test runner, filtering by the `it('should_...')` case name for a single case.
- Tests import the game logic as `from 'gamecore'` (the package name), not by relative path — files were moved into the `gamecore` HAR and a bare relative import breaks the test build.
- Always call `vm.dispose()` at the end of a `GameViewModel` test (stops the 1s timer interval).

## Module Architecture

Root `build-profile.json5` registers exactly four modules: `entry`, `commons`, `gamecore`, `gamerecord`. Cross-module deps are declared in each module's `oh-package.json5` as `file:...` paths, and each HAR exposes its public surface only through its root `index.ets`.

```
entry/                 entry module (UI only, no game rules)
  pages/Index.ets        single page; owns GameViewModel + all input policy + record settling
  view/BoardView.ets     layout only: rows of CellView, cell size fit-to-width, event passthrough
  view/CellView.ets      one cell: rendering + raw mouse/touch event reporting + 400ms dedupe
  view/GameHeader.ets    mines-remaining LCD + face button (new game) + timer LCD
  view/DifficultyBar.ets 5-level segmented capsule (1..5)
  entryability/          EntryAbility loads pages/Index; EntryBackupAbility for backup
commons/                 HAR "commons": Constants, GameUtil, StorageUtil, LogUtil, DeviceUtil
features/gamecore/       HAR "gamecore": GameModel (Cell/GameConfig/DifficultyPresets) + GameViewModel
features/gamerecord/     HAR "gamerecord": GameRecord + RecordService (connected to UI)
features/gameaccount/    HAR skeleton only — NOT registered, not a dependency, no index.ets
features/gameaudio/      HAR skeleton only — NOT registered, not a dependency, no index.ets
features/gametheme/      HAR skeleton only — NOT registered, not a dependency, no index.ets
docs/session-summary-2026-12-10.md   session history, bug-fix log, roadmap, known pitfalls
```

The three skeleton features each have only `build-profile.json5`, `hvigorfile.ts`, `oh-package.json5`, `module.json5` (type `har`), and a `string.json`. To activate one you must do all three: add it to the root `build-profile.json5` `modules`, add a `file:` dependency in `entry/oh-package.json5`, and add `index.ets` exports — then `ohpm install --all`.

### Data flow

`EntryAbility` → `pages/Index` (the only page, `main_pages.json` = `["pages/Index"]`; no router/navigation — single-page app). `Index` holds `@Local vm: GameViewModel` and passes it down as `@Param` to `BoardView`/`GameHeader`, with `@Event` callbacks (`onPrimary`/`onSecondary`/`onLong`/`onNumberTap`) flowing back up. All interaction *policy* lives in `Index` (`handleAction`, `onPrimary`/`onSecondary`/`onLong`); `CellView` only reports raw events; `BoardView` only lays out.

Game state settlement: after every action `Index.maybeSettle()` checks whether `vm.status` left `PLAYING`, dedupes by `vm.generation`, and persists exactly one `GameRecord` via `RecordService` (best time per difficulty updates only on wins). `StorageUtil` (Preferences file `minesweeper`, keys `record_list` / `record_best_<difficulty>`, convention `record_*`/`theme_*`/`account_*`) is initialized once in `Index.aboutToAppear()`; `vm.dispose()` is called in `aboutToDisappear()`.

## Game Rules (in `features/gamecore/.../GameViewModel.ets`, ~480 lines)

Implemented faithfully from minesweeper.cn, including non-obvious behaviors — preserve them:

- **Delayed mine placement**: mines are placed on the *first* reveal, outside the 3×3 around the clicked cell (`placeMinesAvoiding`); the timer also starts at first click.
- **Difficulties** (level → config, owned by `Index.applyDifficulty`): 1 基础 9×9/10， 2 中级 16×16/40, 3 专家 99 mines in 30×16 portrait / 16×30 landscape (orientation from screen vp size), 4 满屏 (grid sized to screen, mine count from `GameUtil.fullScreenMines`: area ≥480 → 20.625% density, else `O²/5760 + O/8`), 5 自定义 (defaults 15×15/20, clamped rows 3–40, cols 3–60, mines 1…rows×cols−9).
- **Chord**: tapping a revealed number reveals hidden unflagged neighbors when surrounding flags ≥ the number. 0-cells must be handed to `floodReveal` (which reveals and cascades) — do **not** pre-set `isRevealed` before calling it, or the flood stops and chord chaining silently breaks.
- **Endgame "二选一" (forced guess)**: when exactly 1 mine + 1 safe cell remain hidden, `canChoose` is set and any tap on a candidate is routed to `applyChoiceAt` instead of reveal/flag. A wrong guess swaps the mine into the picked cell **only if** all revealed numbers stay consistent (`canSwapMines`) and play continues; otherwise the game is lost and the exploded cell must be the *real* mine (`lose(otherIndex)`), not the cell the player mistakenly picked.
- **Auto-flag** (`vm.autoFlag`) must deduce flags only from revealed numbers (flags + hidden neighbors == number ⇒ all remaining hidden neighbors are mines; flags == number alone means the rest are safe) and iterate to fixpoint. It must never read `Cell.isMine` directly — doing so spoils the board and permanently disables the 二选一 state.
- Win = all non-mine cells revealed (`checkWin` auto-flags remaining mines); loss reveals unflagged mines and marks wrong flags (`isWrongFlag`).

## Input Model — Read Before Touching Cell/Index Interaction

Device class is decided **once** in `Index.aboutToAppear()` by screen-width breakpoint via `DeviceUtil.isMouseDevice()` (<600vp phone, 600–840 tablet, ≥840 `2in1` → mouse model), never inferred per-event:

- Mouse model (`2in1`): left click = reveal (or chord on a revealed number), right click = flag.
- Touch model: tap = current tool （铲 reveal / 旗 flag, `toolFlag`), long-press (≥ `GameConstants.LONG_PRESS_MS` = 320ms) = opposite action.
- Touch channel exception: a genuine **touch** tap always follows the current tool, even on `2in1` (`DeviceUtil.primaryReveals(isMouseDevice, fromTouch=true, toolFlag)`); only the mouse channel is pinned to reveal on `2in1`. CellView reports the two channels separately (`onPrimary` vs `onTouchPrimary`) so finger taps on a ≥840vp touchscreen cannot reveal — or detonate — a cell while the flag tool is selected.

`CellView` receives **both** `onMouse` and `onTouch` channels because a single physical click can fire both; `accept()` drops any second action within 400ms on the same cell. Without this, `toggleFlag` runs twice and cancels itself. Revealed-number taps go to `onNumberTap` → `vm.chord` on both channels.

## ArkTS / ArkUI Constraints (hard rules for this codebase)

- **State Management V2 only**: `@ComponentV2`, `@Local`, `@Param`, `@Event`, `@ObservedV2` + `@Trace` on model/viewmodel fields. V1 decorators (`@State`, `@Prop`, `@Link`, `@Observed`, `@Component`…) are prohibited.
- Single page, no `@ohos.router`; do not introduce routing without a Navigation design.
- ArkTS is a strict TS subset: no `any`/`unknown`, no destructuring, no `for...in`, no dynamic `obj[field]` access, no `var`, explicit return/param types, complete type annotations. Object literals only where a named class/interface type is inferable.
- UI constants must be resources referenced via `$r('app.color.…')` / `$r('app.string.…')` / `$r('app.float.…')`, with matching entries under both `base/element/` and `dark/element/` for colors. Strings are in `entry/src/main/resources/base/element/string.json` (Chinese UI copy).
- Comments use the `// @file …` header style at the top of source files; keep that convention.
- `GameViewModel` at ~480 lines exceeds the usual <400-line guideline — this is a **known, explicitly accepted** debt (decision: do not split it). Likewise module/naming deviations from the HCIP reference skeleton (no `commons/common/` nesting, `gamecore` not `game_core`) are intentional; do not rename modules casually — it touches every `oh-package.json5` and import path.

## Known Pitfalls

1. **`ForEach` key generation**: child `@Param` values do not refresh if the `ForEach` key is unchanged. `BoardView` keys include `vm.generation` (`${generation}_row_${row}` etc.) so a new game rebuilds cells; when adding state that changes cell appearance (e.g. theme), include it in the key the same way.
2. **Double-channel clicks**: see Input Model above — never wire the same semantic action to both `onMouse` and `onTouch` without the `accept()` dedupe.
3. **Timer lifecycle**: `GameViewModel.startTimer` uses `setInterval`; every new test/game path must `dispose()`/`stopTimer` or intervals leak and keep incrementing `elapsedSeconds`.
4. **`StorageUtil` before init**: reads/writes before `init()` silently no-op to defaults (no throw). `RecordService` depends on `Index` having awaited `init()` first.
5. **HAR, not HSP**: keep modules as static HARs in one HAP; adding HSP/shared dynamics reintroduces install error 9568305.
6. **`oh_modules` / build artifacts are gitignored** (`**/oh_modules`, `**/build`, `**/BuildProfile.ets`); never commit them.

## Roadmap (from `docs/session-summary-2026-12-10.md`)

Pending, in order: (1) manual acceptance of game-record (new-record banner, best time not overwritten by slower wins, persistence across process kill, record list); (2) `gameaudio` (SoundPool + synthesized wav); (3) `gametheme` (preset themes + re-render on switch — remember the ForEach key); (4) `gameaccount` (local nickname, backfill `GameRecord.player`). Explicit non-goals: no module renames, no splitting `GameViewModel`, no network/cloud accounts, no third-party dependencies — system Kits only.
