# 扫雷项目会话总结

> 日期：2026-12-10
> 工程：`D:\HarmonyOS_WorkSpace\HarmonyOS_HCIP\MineSweeper`
> 参考工程：`D:\HarmonyOS_WorkSpace\HarmonyOS_HCIP\HCIP`（课程骨架，`entry` 仍是 Hello World）

## 一、起点

接手时提供了一份 Claude Code 会话日志（`0a18794f-….jsonl`），内容是「做一个扫雷小游戏」→「按 [minesweeper.cn](https://www.minesweeper.cn/) 复刻」。日志末尾因构建工具不可用，代码改了但**未验证过**。

清理 hvigor 缓存后首次 `assembleHap` 通过，确认代码本身能编译。

## 二、完成的工作

| 阶段 | 内容 |
|---|---|
| UI 重做 | 「现代扁平 + 柔和阴影」重写配色（明/暗双主题）、LCD 风表头、圆形表情按钮、分段胶囊难度条、棋盘投影；数字换成一套扁平配色 |
| 多设备交互 | 手机/平板点按+长按、电脑左键右键；最终用 `DeviceUtil` 按**屏幕宽度断点**判定设备，而非猜事件来源 |
| 多模块架构 | 抽出 `commons` + `features/gamecore`；先做 HSP → 装不上（9568305）→ **改为 HAR 静态库**，单包安装 |
| 代码审查 | 两轴审查（Standards / Spec），发现 5 条硬性规范问题 + 4 个真 bug + 2 处缺失 |
| 修 bug | chord 连锁失效、判负炸错格、自动标雷作弊、工具开关失效、单测 import 断链、仓库卫生 |
| commons 对齐 | 按 Note 规格加 `common/` 子层，新增 **LogUtil** |
| 计划 + 实施 | 计划模式产出四模块方案 → 批准 → 完成 **game-record** 并接入 UI |

## 三、当前状态

### 模块结构

```
entry/                  UI（Index / BoardView / CellView / GameHeader / DifficultyBar）
commons/                Constants、GameUtil、StorageUtil、LogUtil、DeviceUtil
features/gamecore/      GameModel、GameViewModel（476 行）
features/gamerecord/    GameRecord、RecordService     ← 已接入
features/gameaudio/     仅骨架，未注册
features/gametheme/     仅骨架，未注册
features/gameaccount/   仅骨架，未注册
```

### 构建

- 结果：`BUILD SUCCESSFUL`
- 产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`，**329 KB**
- `module.json` 的 `dependencies` 为空 → 单包安装，不会再出现 9568305

### 构建命令

```powershell
$env:PATH = "D:\DevEco\DevEco Studio\tools\node;$env:PATH"
$env:DEVECO_SDK_HOME = "D:\DevEco\DevEco Studio\sdk"

& "D:\DevEco\DevEco Studio\tools\ohpm\bin\ohpm.bat" install --all
& "D:\DevEco\DevEco Studio\tools\hvigor\bin\hvigorw.bat" clean assembleHap -p product=default
```

## 四、修复记录

| # | 问题 | 修法 |
|---|---|---|
| 1 | chord 连锁不展开：先置 `isRevealed` 再 `floodReveal`，泛洪见已翻开直接 return | 0 格交给 `floodReveal` 自己翻并连锁 |
| 2 | 判负把安全格画成爆炸 | `lose(picked)` → `lose(otherIndex)`，炸真正的雷 |
| 3 | 自动标雷按 `isMine` 真值标全部雷（剧透），且让「二选一」永不触发 | 改为只标「旗数 == 数字」可推出来的雷 |
| 4 | 工具开关无效 | `ForEach` key 不含 `toolFlag` → 子组件 `@Param` 不更新 |
| 5 | 一次点击被两条通道各响应一次，插旗被 toggle 两次抵消 | `onPrimary/onSecondary/onLong` 三语义 + 400ms 同格去重 |
| 6 | 单测 import 断链（文件已迁到 gamecore） | 改为 `from 'gamecore'` |
| 7 | `oh_modules` 产物与残留 `features/game-core/` 入仓 | `.gitignore` 改 `**/oh_modules`，`git rm --cached -f` |
| 8 | 死代码 `GameUtil.clamp`、`MIN_GRID`、`MAX_GRID` | 删除 |
| 9 | 魔法数字 `320` | 改用 `GameConstants.LONG_PRESS_MS` |

## 五、踩过的坑

**1. `ForEach` key 不变 → 子组件的 `@Param` 不会更新**
工具开关两次失效都是这个原因。切主题时也要把主题 id 拼进 key。

**2. 同一次点击被两条事件通道各响应一次**
`onMouse` + `onTouch` 都触发；`reveal` 幂等看不出问题，`toggleFlag` 执行两次就**插了又取消**。

**3. 「自动标雷」开关被误认为工具切换**
属于 **UI 歧义**，不是逻辑错。已改成两段式「⛏翻开 / 🚩插旗」，并让自动标雷的标签紧贴自己的开关。

## 六、参考工程对比

| | HCIP/（课程骨架） | MineSweeper |
|---|---|---|
| 模块嵌套 | `commons/common/`（`commons` 只是目录） | `commons/` 本身是模块 |
| feature | `features/game_core/` 下划线 | `features/gamecore/` |
| 工具类 | `DeviceUtil`、`Logger`、`GameUtil`、`StorageUtil` | `LogUtil`、`GameUtil`、`StorageUtil`、`DeviceUtil` |
| 常量 | `DeviceType` 联合类型、断点 600/840/1440、`DIFFICULTY_LIST` | 静态预设类 + 断点常量 |
| 分层 | `GameModel` + `GameService` 分离 | 全在 `GameViewModel` |
| 专家难度 | 16 行 × **40** 列 / 99 雷 | 16 行 × 30 列 / 99 雷 |

参考工程的 `entry/Index.ets` 仍是 Hello World —— 它只提供基础件，交互需自行实现。

## 七、待办

### 近期
1. **验收 game-record**（4 点）：
   - 赢一局出现「🏆 新纪录」，最佳更新
   - 更慢的一局不覆盖最佳
   - 杀进程重进，数据仍在
   - 「记录」列表内容正确
2. `game-audio`（SoundPool + 合成 wav 资源）
3. `game-theme`（3 套预设 + 切换重绘）
4. `game-account`（本地昵称，回填 `GameRecord.player`）

### 可选债务
- `GameViewModel` 476 行，超过规范 400 行上限
- 仅 5 个基础单测，缺 chord / 二选一 覆盖
- 模块命名与参考工程不一致（`commons/common` 嵌套、`game_core` 下划线）

## 八、明确不做

- 不改模块命名（纯改名，动 oh-package 与三条依赖路径）
- 不拆 `GameViewModel`
- 不做联网账号 / 云同步
- 不引入第三方依赖，全部使用系统 Kit
