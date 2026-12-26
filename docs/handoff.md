# 协作者交接单

> 面向**人**：把仓库拿到手之后，怎么跑起来、怎么改、规矩是什么、改完怎么验证。
> 面向 **AI 协作者**的工作流前导是仓库根的 [`../agents.md`](../agents.md)，两者互补：那份管"AI 每次怎么做事"，本文件管"人怎么接手这个工程"。

## 1. 这是什么项目

- **Godot 4.7.2**（GDScript）做的 2D **水墨风回合制卡牌**游戏，工程名「山海伏魔录」。
- 玩法骨架：局外按「主界面 → 地图界面（选关卡）→ 角色选择界面 → 局内界面」依次推进；**一关固定 5 个阶段**（两次普通敌人战斗、一次精英敌人战斗、一次奇遇、一次领主敌人战斗）；战斗内按「玩家回合 5 阶段 + 敌人回合 3 阶段」循环。
- **当前进度**：以 [`bible/12_levels.md`](bible/12_levels.md) 的「关卡状态表」为**唯一权威记录**（设计状态 / 资源配置状态 / 场景接入状态 / 测试状态四列），本文件不复述进度。上手需要的稳定事实：主界面 / 地图界面 / 角色选择界面 / 战斗场景都可运行；战斗已接通敌人伤害与行动、玩家污染值 / 劳役 / 虚弱 / 流血 / 中毒 / 缠绞 / 旱兆 / 恐惧、护盾 / 荆棘 / 覆甲 / 风压 / 绝境场地、胜负判定与遭遇推进；力量跨战斗保留至本关结束；另有一个任何场景按 Esc 都能开的全局菜单。可选角色是**云岚**与**无极**两名。
- **具体还差什么、下一步做什么**：看 [`Priority_Backlog.md`](Priority_Backlog.md)（按优先级列全，标 `❓` 的是必须等项目所有者拍板的问题）。
- **设计的权威全在 [`bible/`](bible/_index.md)**：动手前先读 [`docs/bible/_index.md`](bible/_index.md)，那里有不变量清单与「改什么该查哪个文件」的速查表。本文件不重复设计内容，只讲怎么上手。

## 2. 跑起来

1. 装 **Godot 4.7.2**（版本要与工程一致）。
2. 用 Godot 打开**仓库根目录**（它会认 `project.godot`）。
3. 第一次打开时编辑器会自动扫描导入，等它跑完，按 **F5** 运行。启动场景是 `scenes/MainMenu.tscn`，**启动即全屏**。
4. 走一遍：主界面「开始」→ 地图界面点阴鱼/阳鱼开卷 → 选择已配置阶段的关卡 → 角色选择界面 →「开始战斗」→ 局内战斗。胜利后自动进入下一已配置战斗阶段；胜利后若下一阶段未配置，则留在局内提示；战败或第 5 阶段胜利后返回地图。**任何场景按 Esc** 都能开关全局菜单（打开时暂停游戏）。
5. 命令行方式（跑测试、用工具时用；事件弹窗与阶段推进分别由以下测试覆盖）：

```bash
godot --path <仓库根目录> --headless --script res://tests/main_menu_smoke.gd
godot --path <仓库根目录> --headless --script res://tests/event_popup_smoke.gd
godot --path <仓库根目录> --headless --script res://tests/encounter_integration_smoke.gd
```

6. 想在 VS Code 里用 Godot 的 MCP 服务：仓库里带了 `.vscode/mcp.json`，但里面的 `GODOT_PATH` 是**上一个使用者机器上的绝对路径**，把它改成你自己那份 Godot 可执行文件的路径再用。
7. 不想开编辑器、只想把游戏跑起来：双击仓库根的 `启动游戏.bat`。引擎按 `GODOT_PATH` → 同目录 `godot_path.txt` → 常见安装目录 → PATH 的顺序找，**都找不到会让你粘贴 / 拖入 exe 路径**并记进 `godot_path.txt`（本机私有，已进 `.gitignore`），所以换电脑只要装了 Godot 4 就能跑，不用手配环境变量。别人刚拿到的副本没有 `.godot/`（它被 gitignore），脚本会先自动跑一次 `--headless --import` 再启动。

## 3. 目录地图

| 路径 | 放什么 |
|---|---|
| `scenes/` | 场景 `.tscn`：`MainMenu`、`MapScreen`、`RoleSelect`、`InGame`、`EscMenu`（Autoload）、`Card`（可复用的**卡面**） |
| `scripts/` | 行为脚本 `.gd` 与配置资源类（含战斗规则 / 敌人战斗数据、`GameSession` `/root/RunSession` Autoload、卡牌与牌堆） |
| `enemies/` | **敌人行为脚本**：一个敌人一个 `.gd`，文件名即 `enemy_id`；战斗数值另放同名 `data/enemies/<enemy_id>.tres` |
| `data/` | **可调数值与外观**（`.tres`），包括 `data/enemies/` 敌人战斗数据与 `combat_rules.tres` 战斗规则 |
| `assets/textures/` | 贴图，按用途分子目录：`mainmenu/`、`map/`、`ui_hud/`（含战斗 HUD 占位图标）、`battle/`（每关每阶段一张地面）、`roles/`、`levels/`、`enemies/`、`state/`（状态 / 意图图标）、`cards/`（里面再按角色分子目录） |
| `assets/shaders/` | 着色器；目前只有 `circular_mask.gdshader`（把方形图案裁成圆形，战斗场景的能量 / 秘技用） |
| `docs/bible/` | **设计权威**：分模块 + `_index.md`（入口）+ `99_decisions.md`（main 的决策记录）+ `98_branch_decisions.md`（**分支**决策记录，合并时并进 99） |
| `docs/prompt/` | 协作流程提示：[`update_bible.md`](prompt/update_bible.md)（改完功能后怎么同步 Bible） |
| `docs/Priority_Backlog.md` | **未完成事项总表**：优先级、现状、卡在哪个未定问题上。**动手前先看它** |
| `docs/setting/` | 手写设定草稿（**需求输入**，不是权威定义）；入口是本目录的 [`index.md`](setting/index.md)，写明各文件的用途与**内容更新规范**（AI 不改写人写的文字、新增条目先给草案并确认） |
| `docs/handoff.md` | 本文件 |
| `tests/` | 冒烟测试（`*_smoke.gd`，数量以目录为准），无窗口运行；统一入口 `tools/run_smoke_tests.ps1` |
| `data/decks/` | **卡组**：`<role_id>.tres`（`DeckDefinition` = 若干「卡 + 张数」） |
| `data/roles/` | **角色定义**：`<role_id>.tres`（`RoleDefinition`），供角色选择界面与战斗场景共同引用 |
| `tools/` | 开发期工具，**不参与游戏运行、不打包** |
| `agents.md` | 给 AI 协作者的工作流前导（人可略过） |

完整目录树与逐项用途见 [`bible/07_file_layout.md`](bible/07_file_layout.md)；每个资源文件见 [`bible/11_assets.md`](bible/11_assets.md)。

## 4. 规矩（动手前请先看这节）

> **第 0 条（强制）**：开始任何任务前，先**完整阅读根目录 [`AGENTS.md`](../AGENTS.md)**，再按它的指引查 Bible。本交接单只是补充说明，**不能代替 `AGENTS.md`**。

### 4.1 不变量（**不可自行增删**）

> 完整解释见 [`bible/_index.md`](bible/_index.md)。

1. 核心循环必须保留：抽牌 → 按角色机制出牌 → 回合末可选丢弃任意数量手牌 → 敌人行动 → 循环。
2. **所有可调数值必须集中**在 [`bible/03_rules.md`](bible/03_rules.md) 与 `data/` 的配置资源里，**禁止散落在脚本硬编码**。
3. 水墨调性：新增美术与 UI 必须保持水墨风。
4. 音效调用统一走 AudioManager，禁止在游戏脚本里直接操作 `AudioStreamPlayer`。
5. 命名遵循 [`bible/08_naming.md`](bible/08_naming.md)。
6. 局外流程必须保留：主界面 → 地图界面 → 角色选择界面 → 局内界面。

**想改不变量请先提出来商量**，不要顺手改掉。

### 4.2 数据与代码的分工

- **可调数值、文案、贴图路径一律进 `data/` 的 `.tres`**；新增可调项要 `@export` 成字段，别写死在脚本里。
- **试调数值**可用工程外的数值调整程序 `../山海伏魔录_素材原件/数值调整/`（双击 `数值调整.bat`，决策 #303）：能改卡牌 / 敌人 / 秘技 / 规则数值与文案，只改 `data/` 里对应 `.tres` 的对应行并自动备份；**定稿后**要按 `prompt/update_bible.md` 同步 `bible/03_rules.md` 的数值表、重生成 `16_cards_implementation.md`，并把写死旧数值的冒烟测试一并更新（否则那些断言会按预期失败）。
- **贴图画布尺寸必须等于它的显示尺寸**（不一致就会被拉伸）；改贴图尺寸要同时改配置里的尺寸。
- **贴图改名/移动要同时改两处**：`data/` 里的 `path=` 与 `.png.import` 里的 `source_file=`，改完让编辑器重导入一次。

### 4.3 效果只能挂在回合阶段上

回合的阶段划分是**定死的**（权威定义见 [`bible/01_core_loop.md`](bible/01_core_loop.md)）：玩家回合 5 个阶段（回合开始 → 抽牌 → 出牌 → 结算 → 弃牌）、敌人回合 3 个阶段（回合开始 → 敌人行动 → 回合结束）。

- 卡牌、状态、角色机制、敌人技能的效果，**触发时机必须挂在这 8 个阶段中的某一个上**；不允许"随时生效""看情况触发"。
- 需要新的触发时机，**先改 [`bible/01_core_loop.md`](bible/01_core_loop.md)**（加阶段或明确挂到既有阶段），不要偷偷在代码里插一个时机。
- 「回合开始时」这类说法**必须带主语**（玩家回合 / 敌人回合 / 某个敌人个体）。

### 4.4 提交的规矩

- 改了**设计**（规则、界面约定、字段、数值口径）→ 同步 [`docs/bible/`](bible/_index.md) 对应模块，并**追加一条决策**（编号递增，写清「决策内容 / 理由 / 影响 / 验证」）。**已发布的决策条目不改写、不删除**。
  - **先看当前分支，再看仓库根有没有 `.main_operator`**（本机私有文件，不上传，已进 `.gitignore`）：
    - **不在 `main`** → 决策只写 [`bible/98_branch_decisions.md`](bible/98_branch_decisions.md)，不要动 99。编号：**清空过就从 `#1` 重新开始，没清空就接着最新号往后排**。
    - **在 `main` 且有该标识** → 决策写 [`bible/99_decisions.md`](bible/99_decisions.md)；98 里有未合并条目时**先问要不要现在清空（合并进 99）**，不要自己清。
    - **在 `main` 但没有该标识** → 按分支处理，只写 98。
  - 两个文件的**记录格式完全一致**，否则合并时对不上；合并时分支编号要改成 99 的下一个连续编号，并把原编号记进 98 的「合并记录」表。改完 Bible 按 [`prompt/update_bible.md`](prompt/update_bible.md) 的流程走。
- 改了**文件的增删移动** → 同步 [`bible/07_file_layout.md`](bible/07_file_layout.md)；改了**资源** → 同步 [`bible/11_assets.md`](bible/11_assets.md)。
- **提交前跑一遍冒烟测试**（见第 5 节），全绿再提交。
- **不要提交 `.godot/`**（引擎的导入与编辑器缓存）：仓库根的 `.gitignore` 已经忽略它。
- 提交信息写清「改了什么 + 为什么」；一次提交只做一件事。

## 5. 改完怎么验证（按范围选测试，不要默认跑全量）

冒烟测试在 `tests/*_smoke.gd`，各自独立。**统一入口是 `tools/run_smoke_tests.ps1`**：它自动扫描目录里的
`*_smoke.gd`（**不写死数量**，新增测试不用改脚本），逐个在独立进程里跑、各自超时，结果是
`PASS / FAIL / TIMEOUT / NOT_RUN` 四类：

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -List
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -Only enemy_combat,in_game
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -TimeoutSeconds 240
```

- 判定口径不变：**只认输出里的 `test passed`**，不看退出码。
- `-Only` 之外的测试记为 `NOT_RUN`（不参与通过判定）；有 `FAIL` 或 `TIMEOUT` 时脚本返回 1，但**不会中断其它测试**。
- 日志写到 `%TEMP%`，全绿时自动删除；`-KeepLogs` 可保留。默认 180 秒超时，慢测试用 `-TimeoutSeconds` 放宽。

**默认工作流是「选范围」，不是「跑全量」**：局部改动只跑受影响的测试，只有命中 §5.6 的升级条件才跑全部。
机械地每次都跑全部既慢又没意义——已经通过、且这次改动碰不到的测试，重复跑一遍不会提供新信息。

| 步骤 | 做什么 | 怎么做 |
|---|---|---|
| 1 | 拿到本次改动清单 | `git status --short`、`git diff --name-only`（含 `--cached`） |
| 2 | 按改动位置查测试 | 查 §5.3 的映射表，得到**直接相关**测试 |
| 3 | 判断要不要 `--import` | 见 §5.4：碰了贴图 / `.tres` / `.svg` 就必须先导入 |
| 4 | 扩展到关联测试 | 按 §5.3 的「关联」列与 §5.6 的升级条件加测试 |
| 5 | 执行 | 按 §5.5 的命令，**逐个**跑、逐个超时 |
| 6 | 失败就地修 | 按 §5.7 复跑失败项 + 关联项，并**重新评估范围** |
| 7 | 收尾 | `git diff --check`、`git status`，Bible 同步（§5.9） |

### 5.1 三条不可省的保护（为了"简化"也不能删）

1. **资源先导入**：新增 / 修改贴图、`.tres`、`.svg` 后必须先 `--import`。
2. **结果只看 PASS 标记**：断言失败时 Godot 只打印 `Assertion failed` 然后**挂住不退出**，
   所以**不能看退出码**（挂住的进程退出码为空），只能看输出里有没有 `test passed`。
3. **逐个执行 + 独立超时 + 超时结束进程**：不能并行起多个 Godot 进程。
   `tools/run_smoke_tests.ps1` 已自动做这件事（逐个起进程、各自超时、超时 `Kill()`），手工跑单项时才需要自己盯超时。

判定规则固定为：

- 输出含 `SCRIPT ERROR` / `Parse Error` / `Assertion failed` → **失败**
- 没有 `test passed` → **失败**（即使进程正常退出）
- 超时 → **失败**，并强制结束进程
- 只有「未命中错误关键字 **且** 命中 `test passed`」才算通过

**未执行的测试一律记为「未运行」，绝不能在汇报里写成通过。**

### 5.2 列出本次改动

```powershell
git status --short
git diff --name-only            # 未暂存
git diff --cached --name-only   # 已暂存
```

把路径按下表归类，得到「改了哪些层」：**数据资源（`data/`）→ 脚本（`scripts/`）→ 场景（`scenes/`）→ 敌人（`enemies/`）→ 测试（`tests/`）→ 工程配置（`project.godot`）**。

### 5.3 改动位置 → 测试（映射表）

这张表是按**真实依赖**整理的（测试里实际 `load()` 了哪些场景与资源、脚本里 `preload` / `class_name` 的实际引用），
**不是按文件名猜的**。「关联」列必须一起跑，因为那些测试会间接读到同一份数据。

| 改动位置 | 直接相关（必须跑） | 关联（一起跑） |
|---|---|---|
| `data/cards/<id>.tres` 的**效果 / 数值** | `card_effects` | `battle`（断言掌心雷数值）、`enemy_combat`（用掌心雷破盾）、`in_game`（断言实际伤害） |
| `data/cards/<id>.tres` 的**描述 / 名称**（已无插画字段） | `deck_editor`（**唯一硬编码了 12 张卡文案的测试**，改文案必挂）、`card_view`（断言卡面取自定义） | 若同时改了效果数值，再加 `card_effects` |
| `data/cards/` 新增卡牌资源 | `card_effects`、`deck_editor` | `card_view`、`in_game` |
| `data/deck_editor_settings.tres`（卡池 / 数量要求 / 文案） | `deck_editor` | `role_select`（`is_deck_ready` 读同一份数量要求）、`card_view`、`card_effects` |
| `data/in_game_settings.tres`、`scripts/in_game_settings.gd`（HUD / 血条 / 状态图标 / 弃牌界面 / 敌人落位 / `clone_shade_*` 残影显示） | `in_game` | `enemy_health_bar`、`combat_indicators`、`discard_phase`、`ultimate` |
| `data/difficulty_settings.tres`、`scripts/difficulty_*.gd` | `difficulty` | **SaveManager 预加载 → 按 §5.6 跑全量** |
| `data/ultimates/*.tres`、`assets/textures/roles/*`（秘技图标 / 海报 / 能量） | `ultimate_icons`、`role_select`、`ultimate_play_fx`、`in_game` | `ultimate`、`wangyin_ultimate`、`yunliu_jueqi`、`main_menu`（按钮贴图） |
| `data/combat_rules.tres`（战斗数值） | `enemy_combat` | `battle`、`card_effects`、`encounter_integration`、`ultimate`（`Battle` / `GameSession` 都 `preload` 它） |
| `data/roles/<id>.tres`、`data/deck*.tres` | `role_select` | `battle`、`in_game`、`deck_editor`、`yinian_form_visual`、`yinian_yunlan_card_face_layout` |
| `data/map_settings.tres`、`data/levels*` | `map_switch`、`map_screen` | `encounter_integration`、`enemy_combat`（关卡阶段配置） |
| `data/role_select_settings.tres` | `role_select` | **所有读角色 / 卡组的测试 → 直接按 §5.6 跑全量** |
| `scripts/card_view.gd` + `data/card_settings.tres` | `card_view`、`yinian_yunlan_card_face_layout` | `deck_editor`、`in_game`、`wuji_card_face_layout` |
| `scripts/card_pile.gd` / `card_piles.gd`（含 `exhaust_from_discard`，决策 #305） | `card_piles` | `battle`、`discard_phase`、`card_effects`、`choice_cards` |
| `scripts/battle.gd` 的**单个功能方法**（如弃牌、某条效果） | `battle` | 对应功能测试：弃牌 → `discard_phase`；卡牌效果 → `card_effects`；秘技 → `ultimate`；难度倍率 → `difficulty` |
| `scripts/battle.gd` 的**阶段机 / 信号 / 公共字段 / 结算顺序 / 胜负 / 牌堆守恒** | 见 §5.6 → **全量 18** | — |
| `scripts/enemy_behavior.gd` / `enemy_combat_action.gd` / `enemy_combat_definition.gd` | `enemy_combat`、`enemy_library` | `battle`、`encounter_integration`、`enemy_health_bar`、`combat_indicators` |
| `enemies/<id>.gd`、`data/enemies/<id>.tres` | `enemy_combat`、`enemy_library` | `encounter_integration`、`combat_indicators`（意图图标） |
| `scripts/in_game.gd`（战斗界面 / 手牌 / 瞄准 / 弃牌 UI；含 `PlayerClone` 残影显示、提取后秘技按钮刷新） | `in_game` | `card_choice_ui`、`discard_phase`、`enemy_health_bar`、`combat_indicators`、`ultimate` |
| `scripts/{ending_cinematic,ending_settings,ending_act_definition}.gd`、`data/ending_settings.tres`、`assets/textures/ending/**`、`assets/audio/voice/ending/**`（终章结局演出，决策 #326） | `ending_cinematic`、`in_game` | `opening_cinematic`、`audio_manager` |
| `scripts/{sinan_compass,sinan_compass_settings}.gd`、`data/sinan_compass_settings.tres`、`assets/textures/ui_hud/sinan_{disc,handle}.png`（污染司南，决策 #308） | `in_game`、`role_select` | `combat_indicators`、`tutorial_flow` |
| `scripts/opening_cinematic.gd`、`assets/audio/voice/`（开场演出 / 旁白，决策 #306） | `opening_cinematic`、`main_menu` | `settings_layout`、`audio_manager` |
| `scripts/{audio_manager,save_manager,settings_overlay,main_menu}.gd`（旁白通道 / 开场与教程标志 / 设置重播，决策 #306） | `opening_cinematic`、`main_menu`、`settings_layout`、`audio_manager` | `role_select_tutorial`、`tutorial` |
| `scripts/{event_popup,event_popup_settings}.gd`（奇遇顶部污染值 / 卡组按钮，决策 #306） | `event_popup`、`event_popup_all` | `in_game` |
| `scripts/{role_select,tutorial_settings}.gd`、`data/tutorial_settings.tres`（角色选择教程，决策 #306） | `role_select`、`role_select_tutorial` | `tutorial`、`tutorial_flow` |
| `scripts/card_choice_overlay.gd` / `card_choice_settings.gd` / `data/card_choice_settings.tres` | `card_choice_ui` | `in_game`、`discard_phase`、`card_play_fx` |
| `scripts/audio_manager.gd`、`assets/audio/sfx/**` | `audio_manager` | **Autoload 音频入口 → 按 §5.6 跑全量**；直接关联 `role_select`、`battle`、`in_game`、`enemy_combat` |
| `scripts/role_select.gd`、`scenes/RoleSelect.tscn` | `role_select` | `deck_editor`（从本界面进入）、`main_menu`（返回路径） |
| `scripts/deck_editor.gd`、`scenes/DeckEditor.tscn` | `deck_editor` | `role_select` |
| `scripts/map_screen.gd`、`scenes/MapScreen.tscn` | `map_screen`、`map_switch`、`level_unlock` | `main_menu` |
| `scripts/save_manager.gd`（Autoload：设置 / 难度 / 多存档 `user://save/saves.json`） | `save_slots`、`difficulty` | **Autoload → 按 §5.6 跑全量**（`tutorial`、`shanhai_lu`、`audio_manager`、`level_unlock` 等共用） |
| `scripts/settings_overlay.gd`、`scripts/esc_menu.gd` | `settings_layout`、`save_slots`、`difficulty`、`tutorial`、`esc_menu` | **ESC 菜单是 Autoload → 按 §5.6 跑全量** |
| `scripts/main_menu.gd`、`menu_settings` / `menu_button_definition` | `main_menu` | `esc_menu`、`map_screen` |
| `scripts/esc_menu.gd` / `esc_menu_settings` / `scenes/EscMenu.tscn` | `esc_menu` | **Autoload，见 §5.6 → 全量** |
| `scripts/game_session.gd`（`RunSession` 全局状态） | — | **Autoload，见 §5.6 → 全量** |
| `scripts/standing_sprite.gd`、`click_mask.gd`、`hud_slot_definition.gd` | `in_game` | `role_select`（`ClickMask`）、`enemy_health_bar` |
| `scripts/card_definition.gd`、`card_effect_definition.gd`（公共数据结构） | 见 §5.6 → **全量** | — |
| `tests/*_smoke.gd`、测试执行方式 | 被改的测试 + 见 §5.6 → **全量** | — |
| `data/status_catalog.tres`、`scripts/status_definition.gd` / `status_catalog.gd` | `status_catalog` | — |
| `scripts/status_entry.gd` / `status_bag.gd` | `status_bag` | — |
| `project.godot`（autoload / 拉伸 / 主场景） | 见 §5.6 → **全量** | — |
| 只改 `docs/`、`readme.md`、`.md` 文档 | **不需要跑测试** | 只做 §5.9 收尾检查 |
| 只改 `tools/` | 运行该工具自检 | 不需要跑冒烟测试 |

> 表里没列出、或你不确定归哪一类的文件 → **按 §5.6 当"无法判定影响范围"处理，跑全量**。

### 5.4 需不需要资源导入

| 改动 | `--import` |
|---|---|
| 新增 / 修改 `.png` / `.svg` / 其它贴图 | **必须** |
| 新增 / 修改 `.wav` / `.mp3` / `.ogg` 等音频 | **必须** |
| 新增 / 修改 / 移动 `.tres` | **必须** |
| 新增 / 修改 `.tscn` | 建议（新引用的资源要先导入） |
| **`.godot/` 不存在**（刚清过缓存、或刚克隆下来） | **必须**——缓存是纯派生的，但没它所有读资源的测试会一起报 `No loader found for resource` |
| 只改 `.gd` | 不需要 |
| 只改 `.md` / `project.godot` | 不需要 |

```powershell
& $GODOT --headless --path . --import
```

不导入就开测，典型报错是 `No loader found for resource` 或 `[ext_resource] referenced non-existent resource`，
会让**所有**读这份资源的测试一起失败——所以一旦见到这类报错，先回来补导入再重跑，不要去改测试。

### 5.5 怎么执行（用统一入口，子集也逐个跑、逐个超时）

```powershell
# 只跑本次选中的测试（不带 _smoke）；-Only 之外记为 NOT_RUN
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -Only card_effects,deck_editor,card_view

# 跑全部（测试清单自动扫描，不写死数量）
powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -TimeoutSeconds 240
```

入口脚本会为每项起**独立进程**、各自超时（默认 180 秒）、互不阻塞，并按 `test passed` 判定
PASS / FAIL / TIMEOUT / NOT_RUN；有失败时返回 1 并打印出错行。日志在 `%TEMP%`，全绿自动删除（`-KeepLogs` 保留）。

只跑一个、想看完整输出时直接跑：

```powershell
& $GODOT --headless --path . --script res://tests/card_effects_smoke.gd
```

### 5.6 三个范围与升级规则

| 范围 | 什么时候用 | 规模 |
|---|---|---|
| **A 局部** | 改动只落在一个模块内，且不碰公共数据结构 / Autoload / 场景结构 | 1–3 个测试 |
| **B 关联** | 改动横跨 2–3 个模块，或改了被多处读取的数据资源 | 4–9 个测试（按 §5.3 的「关联」列并集） |
| **C 完整** | 命中下面任意一条 | 全部测试（清单见 §5.8，数量以 `tests/` 目录为准） |

**必须跑完整测试集的情况（命中任一即升级）：**

1. 改 `scripts/battle.gd` 的**阶段机 / 信号 / 公共字段 / 结算顺序 / 胜负判定 / 牌堆守恒**。
2. 改公共基础类：`card_definition.gd`、`card_effect_definition.gd`、`deck_definition.gd`、`deck_entry_definition.gd`、`role_definition.gd`。
3. 改 **Autoload**：`scripts/game_session.gd`（`RunSession`）、`scripts/esc_menu.gd` / `scenes/EscMenu.tscn`（`EscMenu`）、`scripts/audio_manager.gd`（`AudioManager`）——它们在**每个**测试里都会加载。
4. 改 `data/role_select_settings.tres`、`data/combat_rules.tres` 这类被 `preload` 或多个测试共享的资源。
5. 改 `project.godot`（autoload、拉伸、主场景、渲染）。
6. 改 `scenes/InGame.tscn` 的**节点结构**（6 个测试按节点名取值）。
7. 改任何 `tests/*_smoke.gd`，或改测试执行机制本身。
8. 一次改动同时落在 **3 个以上模块**，或无法判断影响范围。
9. 大范围重构：重命名 / 拆分 / 移动脚本或目录、批量替换公共符号。
10. 修完一个失败后，修复动作又碰到了别的模块（**重新计算范围**，不确定就全量）。

**不必跑全量的典型情况：**

- 只改卡牌描述 → `deck_editor` + `card_view`（改了效果数值才需要再加 `card_effects`）
- 只改某张卡的效果数值 → `card_effects` + `battle`（数值断言）+ 相关界面测试；**并重新生成 `docs/bible/16_cards_implementation.md`**（`godot --headless --path . --script res://tools/generate_card_implementation.gd`）
- 只改战斗 HUD 的某个元素 → `in_game` + 该项所属测试（血条 / 状态图标 / 弃牌）
- 只改敌人某个行动的数值 → `enemy_combat`（+ `combat_indicators` 若意图类型变了）
- 只改 `docs/` 或 `readme.md` → 不跑测试，只做 §5.9

### 5.6.1 改测试时的一个前提

**默认卡组 `data/decks/yunlan.tres` 是空的**（决策 #95），所以任何需要手牌 / 需要非空卡组的测试都要自己造卡组：
用 `tests/test_deck.gd` 夹具（**不是测试用例**，不会被 `*_smoke.gd` 收集）。

```gdscript
const TEST_DECK := preload("res://tests/test_deck.gd")
TEST_DECK.thunder_deck()      # 掌心雷 × 10：断言具体伤害 / 扣炁时用（抽牌随机，必须可预测）
TEST_DECK.complete_deck()     # 1 张被动 + 10 种非被动：只要求"战斗能起来"时用
```

走界面（`InGame` / 角色选择）的测试还要先把卡组存进全局会话，否则战斗起不来：

```gdscript
var session := root.get_node_or_null("RunSession") as GameSession
assert(session.save_deck_for_role(role, TEST_DECK.thunder_deck(10)))
```

### 5.7 测试失败怎么办

1. **保存完整日志**（`$env:TEMP\smoke_<名字>.log` 与 `.err`，别只留一句"失败了"）。
2. 看 `Assertion failed` 后紧跟的 `at: _run_test (...:行号)` 定位断言；`Parse Error` 先当**代码写错**处理，不是测试错。
3. 修代码，**不要**通过删断言、改 PASS 标记、跳过测试来"让它绿"。
4. 复跑**失败的那一项**。
5. 再跑**与这次修复相关的关联测试**（修复可能改了别的行为）。
6. 按 §5.6 **重新评估范围**：修复碰到别的模块就升级；不确定 → 全量。

### 5.8 冒烟测试的功能映射

测试清单以 `tests/` 目录为准（自动扫描，数量会随新增测试变化）；下表说明每个测试直接验证什么。

| # | 测试 | 直接验证 | 关联 / 会被什么波及 |
|---|---|---|---|
| 1 | `main_menu` | 主界面按钮、启动全屏、跳转目标存在；开始按钮使用 436×98 新红金贴图、按钮区域加高到 436×124 且 `ButtonLabel` 隐藏 | `menu_settings`、`MapScreen` 路径 |
| 2 | `map_screen` | 地图界面布局、1920×1080 拉伸、画布 | `map_settings`、`menu_settings` |
| 3 | `map_switch` | 卷轴开合与地图切换 | `map_settings`、`map_screen.gd` |
| 4 | `role_select` | 角色切换、云岚内容、秘技提示、占位回落、**卡组未完成时「开始战斗」变灰**、开始战斗 / 奥义 / 菜单按钮音效事件 | `role_select_settings`、`deck_editor_settings`、`GameSession`、`ClickMask` |
| 5 | `in_game` | 战斗场景布局、手牌与两步出牌（拿起 → 释放）、炁提取与瞄准、弃牌界面基础；敌人落位框 264×396 与两只敌人时左侧上移、状态栏不压手牌；无极能量图填满画布；Wanyin 电量 / 回合电量数字、无旋转与提示框；卡组按钮新图标；HUD 按钮音效分类与护盾 / 命中音效接线 | `in_game_settings`、`card_view`、`standing_sprite`、`GameSession` |
| 6 | `enemy_health_bar` | 敌人名称 / 血条显隐、悬浮保持、按钮全体显示、数值同步 | `in_game.gd` 血条部分、`in_game_settings`、`BattleEnemyState` |
| 7 | `combat_indicators` | 玩家 / 敌人状态图标与分类、意图图标与数值、眩晕覆盖、被动状态图标；敌人状态图标层级高于悬浮手牌 | `in_game.gd`、`combat_indicator_definition`、`in_game_settings`、`enemy_combat_action` |
| 8 | `ultimate` | 秘技按钮接线、每回合一次、临时炁与清除、云岚双秘技选择 | `battle.gd`、`role_definition` |
| 9 | `enemy_library` | 敌人交付机制（文件放进 `enemies/` 就能加载） | `enemy_behavior.gd` |
| 10 | `esc_menu` | ESC 菜单开关 / 暂停 / 三个按钮（**Autoload**） | `esc_menu_settings`、`MainMenu` |
| 11 | `card_piles` | 四堆守恒、开局入堆、随机抽牌与重洗、消耗不回堆、结束归还 | `card_pile.gd`、`card_piles.gd` |
| 12 | `card_view` | 卡面五层顺序、文字安全区与尺寸、名称 / 描述来源、按角色 / 状态外框、字号与描边 | `card_settings`、`data/cards`、`RoleDefinition.card_frame_textures` |
| 13 | `deck_editor` | 卡池筛选、被动必选 1 张、主动必选 10 种去重、「确定」变灰、滚动、保存 / 取消 | `deck_editor_settings`、`GameSession`、**逐条断言卡牌描述**、`role_select` |
| 14 | `card_effects` | 云岚卡牌效果（流血 / 多段 / 延迟炁 / 吐纳 / 卸力 / 护盾 / 临时炁 / 属性增强 / 驱散）、两步出牌、**两张被动卡** | `battle.gd` 结算、`card_effect_definition`、`combat_rules`、`deck_editor_settings` |
| 15 | `battle` | 战斗模块：阶段顺序、能量与秘技、抽牌、出牌注入、敌人行动、状态、胜负；能量枯竭超额出牌的反噬后仍结算牌面效果 / 致死中止；护盾 / 敌方命中音效信号 | `battle.gd`、`combat_rules`、`data/cards`、`data/decks` |
| 16 | `enemy_combat` | 猾褢 / 长右 / 蛊雕数值与行为、流血、条件行动、关卡阶段配置 | `enemies/*.gd`、`data/enemies`、`battle.gd`、`map_settings` |
| 17 | `encounter_integration` | 遭遇加载、首战炁与跨战保留、临时炁清除、阶段推进与未配置阻断 | `GameSession`、`map_settings`、`in_game.gd` |
| 18 | `discard_phase` | 弃牌阶段：无手牌跳过、任意张、场景变暗范围、变暗后仍可交互、中心提示与「√」、已选卡横排与点卡取消 | `battle.gd` 弃牌部分、`in_game.gd`、`in_game_settings` |
| 19 | `event_popup` | 奇遇弹窗：场景加载、选项按钮、鹿蜀事件数据 | `scenes/EventPopup.tscn`、`data/events`、`15_event_ui.md` |
| 20 | `status_catalog` | 状态词条表：可加载、id 唯一、特殊/普通划分、非特殊状态都有计量与简介、图标 id 能在 HUD 表里找到 | `data/status_catalog.tres`、`status_catalog.gd`、`in_game_settings` |
| 21 | `status_bag` | 状态栏：可叠加合并数值、不可叠加保留多条、按 id 取值 / 扣减 / 清空 | `status_bag.gd`、`status_entry.gd` |
| 22 | `event_effects` | 第 1–5 关 30 个奇遇选项的配置映射、11 类状态与附属代价/上限结算 | `data/events`、`event_option_definition.gd`、`battle.gd` |
| 23 | `tutorial` | 教程配置完整性、文案、浅宣纸视觉参数、固定牌序与复活 | `tutorial_settings.gd`、`data/tutorial_settings.tres` |
| 24 | `tutorial_flow` | 教程场景流程：提示层推进、锚点高亮、气泡主题/防出屏、死亡弹窗 | `tutorial_overlay.gd`、`tutorial_popup.gd`、`InGame.tscn` |
| 25 | `card_play_fx` | 54 个卡名书法映射（一念 30 + 无极三形态 24）、透明贴图、真实出牌触发、无极三形态运行时命中、居中/输入忽略/替换/清理 | `card_play_fx.gd`、`card_play_fx_settings.tres`、`battle.gd::card_resolved`、`in_game.gd` |
| 26 | `card_choice_ui` | 选卡覆盖层：2 选 1 / 3 选 1 居中高亮、压暗、未选禁用确认、选中不结算、确认才结算、重开/清理 | `card_choice_overlay.gd`、`card_choice_settings.gd`、`card_choice_settings.tres`、`in_game.gd`、`battle.gd` 选卡接口 |
| 27 | `new_cards` | 聚炁蓄势与蓄势、三张网瘾降污卡、污染门槛与成本 / 冷却 / 包浆 / 缓存 / 弹幕 | `battle.gd`、`card_effect_definition.gd`、`data/cards`、`data/decks` |
| 28 | `card_motion` | 抽牌隐藏与恢复、出牌 / 弃牌飞行、角色出牌 / 受击平移与回位、飞行层源 / 目标矩形 | `card_flight_layer.gd`、`card_motion_settings.tres`、`in_game.gd` |
| 29 | `dev_console` | 开发者控制台首次打开、居中 / 层次、摘要 / 日志刷新、秒杀 / 解锁秘技与关闭 | `dev_console_settings.tres`、`in_game.gd`、`battle.gd`（解锁） |
| 30 | `yunliu_jueqi` | 云流绝炁 30% 最大生命伤害、10% 生机断绝叠加/不衰减、10% 属性增强、敌回合开始直接扣血与击杀结算 | `data/ultimates/yunliu_jueqi.tres`、`battle.gd`、`battle_enemy_state.gd`、`data/status_catalog.tres`、`data/in_game_settings.tres`、`card_effect_definition.gd` |
| 31 | `wangyin_ultimate` | 新秘技 200 支付电量解锁、0 电量可用、16/8 均摊、麻痹封顶、立即结束回合、跳过敌方、敌方持续伤害仍结算且污染不增 | `data/ultimates/wangyin_duanwang.tres`、`data/ultimate_conditions/wangyin_paid_200.tres`、`battle.gd`、`card_effect_definition.gd`、`ultimate_condition_definition.gd` |
| 32 | `ultimate_play_fx` | 8 张全屏秘技图数据、8 项秘技按钮图标已接入且与全屏插画不同、`CardPlayFx.play_texture`、InGame z=65 特写层与释放播放 | `card_play_fx.gd`、`ultimate_play_fx_settings.tres`、`ultimate_definition.gd`、`in_game.gd`、`assets/textures/effects/ultimate/`、`assets/textures/roles/*` |
| 33 | `yinian_form_visual` | 一念三态立绘 / 能量 / 轨道 / 紫金卡框在 49%→50% 的切换 | `Battle.current_form_id()`、`data/roles/yinian.tres`、`CardSettings.role_title_rects` |
| 34 | `yinian_yunlan_card_face_layout` | 一念 44 张 / 云岚 13 张卡牌全部文案的真实卡面排版、安全区、字号与 3px 描边 | `CardSettings` 按角色安全区、`data/card_settings.tres`、四张角色卡框贴图 |
| 35 | `audio_manager` | 5 个音效映射 / 文件 / SFX 总线、8 路播放池、`play_sfx`、启动时三条总线按存档恢复、按钮默认 / `sfx_id` / 显式静音规则 | `scripts/audio_manager.gd`、`assets/audio/sfx`、`SaveManager`；所有按钮与战斗音效接线 |
| 36 | `ultimate_icons` | 8 项秘技各有 512×512 圆形透明图标、路径映射正确且互不相同 | `data/ultimates/*.tres`、`data/roles/*.tres`、`assets/textures/roles/*` |
| 37 | `difficulty` | 四档倍率 / 默认普通、敌人生命与伤害倍率、设置面板局内只读 | `data/difficulty_settings.tres`、`SaveManager`、`Battle`、`BattleEnemyState`、`SettingsOverlay` |
| 38 | `save_slots` | 多存档新建 / 选择 / 重命名 / 删除 / 删空重建 / 持久化 / 损坏恢复 / 设置存档页与弹窗 / 局内只读 | `SaveManager`、`SettingsOverlay` |
| 39 | `level_unlock` | 初始只解锁第 0 关、通关后解锁下一关、地图未解锁按钮置灰与提示 | `SaveManager`、`MapScreen`、`SaveManager.save_slots_changed` |
| 40 | `settings_layout` | 设置浮层四个分页的内容面板都收在设置面板内、高度等于设计值（不被自动换行标签的最小尺寸顶开） | `SettingsOverlay._relayout()`、`ContentPanel.minimum_size_changed` |

两套对照关系（便于反查）：

- **只读规则、不碰界面**的测试：`card_piles`、`card_effects`、`battle`、`enemy_combat`、`encounter_integration`、`ultimate`、`enemy_library`
- **会实例化场景**的测试（改 `.tscn` 结构时这些都会受影响）：
  - `InGame.tscn`：`card_choice_ui`、`card_motion`、`card_play_fx`、`combat_indicators`、`dev_console`、`discard_phase`、`enemy_health_bar`、`in_game`、`encounter_integration`、`ultimate`、`ultimate_play_fx`（11 个）
  - `RoleSelect.tscn`：`role_select`、`deck_editor`；`DeckEditor.tscn`：`deck_editor`（经角色选择跳转）
  - `MapScreen.tscn`：`map_switch`、`map_screen`；`MainMenu.tscn`：`main_menu`；`EscMenu.tscn`：`esc_menu`（Autoload，实际每个测试都加载）
  - `Card.tscn`：`card_view`、`deck_editor`、`in_game`、`card_choice_ui`（手牌、卡组编辑与选卡覆盖层都实例化卡面）

### 5.9 收尾检查

1. `git diff --check` → 行尾空白 / 冲突标记必须为空。
2. `git status --short` → 确认没有遗留临时文件（调试用过 `tests/_tmp_*.gd` 的要删掉），也没有误改 `readme.md`。
3. 改了 Bible / 设计规则 → 按 [`prompt/update_bible.md`](prompt/update_bible.md) 同步文档与决策记录（决策文件按 `agents.md` 的分支规则选 98 / 99）。

### 5.10 汇报时怎么写测试结论

- **跑过的**：写「PASS」+ 名字。
- **没跑的**：写「未运行（不在本次影响范围）」，**不要写成通过，也不要用"应该没问题"含糊过去**。
- 跑了子集时，明确写出「本次范围：A 局部，选中 N 项」，并说明为什么没升级到全量。

两个开发期自检工具（在 `tools/`，不参与打包）：

| 工具 | 用途 |
|---|---|
| `tools/list_enemies.gd` | 列出 `enemies/` 里识别到的敌人，并让每只走 4 个回合，核对意图循环 |
| `tools/hit_region_debug.gd` | 开窗口把每个可交互控件的**命中区**描边画出来，核对"可点击区域"与"可见图形"是否一致 |


## 6. 常见任务怎么做

### 加 / 改一名角色

1. 贴图放 `assets/textures/roles/`，**以 `role_id` 为前缀**：`<role_id>_poster.png`（海报）、`<role_id>_cut.png`（剪影）、`<role_id>_ultimate.png`（秘技图案）、`<role_id>_ingame.png`（局内形象）。
2. 在 `data/roles/` 新建 `<role_id>.tres`（`RoleDefinition`），填 `role_id`、`display_name`、数值 `pollution_max`、显示文案 `pollution_max_text`、**`draw_count`（抽牌数）**、角色文案 / 贴图及适用的 `ultimate_*` 字段；再把资源引用加入 `data/role_select_settings.tres` 的 `roles` 数组。
3. **不需要改脚本**——界面按配置渲染，切换是循环的。字段含义见 [`bible/14_roles.md`](bible/14_roles.md)。
4. 角色设定草案写在 `docs/setting/roles.md`（需求输入），定下来的值再同步进配置与 Bible。**改这个文件前先读 [`setting/index.md`](setting/index.md)**：人写的文字不许改写，新增条目先给出原文草案并问「是否这样添加」。

### 加 / 改一只敌人

1. 在 `enemies/` 新建 `<enemy_id>.gd`（小写英文文件名，文件名即敌人 ID）：

```gdscript
extends EnemyBehavior


func _init() -> void:
	display_name = "山魈"
	intent_names = PackedStringArray(["attack", "attack", "defend"])
	texture_path = ""   # 美术可选：放 assets/textures/enemies/<敌人名>.png 后填这里
```

2. 需要特殊行为时只重写现有钩子：`on_combat_start`、`prepare_enemy_intent`、`on_enemy_act`、`on_enemy_turn_end`——**别自创时机**。`prepare_enemy_intent` 在玩家回合开始阶段预选意图；敌人行动仍在敌人行动阶段结算。
3. 在 `data/enemies/<enemy_id>.tres` 新建 `EnemyCombatDefinition`，设置 `enemy_id`、`max_health`、`starting_labor_gain`，并用 `EnemyCombatAction` 的 `intent_name` 对应脚本提供的每种意图；伤害、多段数、劳役、虚弱、护盾及条件数值都写在这里。
4. **不要在敌人脚本里写战斗数值**：数值先填进 [`setting/enemies.md`](setting/enemies.md)（逐只怪物的生命值与行为数值，缺的写 `X`），定下后同步到 `03_rules.md` 与资源（不变量 2）；脚本负责意图和行为逻辑。**写这个文件前先读 [`setting/index.md`](setting/index.md)**：不许改写已有的行为描述，新增怪物 / 行为先给出原文草案并问「是否这样添加」。
5. 在 `data/map_settings.tres` 对应关卡按钮的 `encounters` 数组里配置阶段号与 `enemy_ids`，才会进入实际遭遇。
6. 自检：`godot --path . --headless --script res://tools/list_enemies.gd`，应看到敌人名与 4 行意图记录；再运行 `tests/enemy_combat_smoke.gd` 和 `tests/encounter_integration_smoke.gd`。
7. 机制说明见 [`bible/10_enemy.md`](bible/10_enemy.md)；行为引擎是 `scripts/enemy_behavior.gd`（**不要改它**，改了会影响所有敌人）；示例见 `enemies/example.gd`。

### 加 / 改关卡与阶段

- 一关**固定 5 个阶段、顺序不可调换**；阶段背景是 `assets/textures/levels/level{关卡号}_{阶段号}_background.png`。
- 关卡用**全局连续编号**（山经 0–5、海经 6）。注意 `data/map_settings.tres` 里按钮的 `level_number` 是**每张地图各自从 0 开始**的——加关卡时**两套编号的对应表与贴图都要更新**，见 [`bible/12_levels.md`](bible/12_levels.md)。

### 改界面 / 布局

- 设计空间**锁死 1920×1080**，所有坐标都是按它写死的绝对值（`stretch/aspect="keep"`）；不要假设画布会比设计尺寸大。
- 每个界面的贴图、尺寸、坐标、文案都在 `data/` 对应的 `.tres` 里——**改配置，不要改脚本里的数字**。界面约定见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md)。
- **加按钮**：在 `data/*_settings.tres` 的按钮数组里加一条即可（主界面与 ESC 菜单都是这样）。
- **给按钮加新行为**：往 `MenuButtonDefinition.MenuAction` 的**末尾追加**枚举成员——枚举值以整数存进 `.tres`，插在中间会**静默改变既有按钮的行为**。

### 加 / 改一张卡牌，或调整牌堆机制

- **牌堆机制已经定死**（四个牌堆 + 四条流转规则，见 [`bible/09_cards.md`](bible/09_cards.md)）：战斗开始时卡组全部进**抽牌堆**、打出与弃掉进**弃牌堆**、抽牌堆空了用**整个弃牌堆**补、**消耗牌堆**不与这两堆交互（消耗只影响**本场战斗**，**战斗结束后被消耗的牌回到卡组**）。改动要连 `tests/card_piles_smoke.gd` 一起改。
- 代码入口：`Battle`（阶段机 + 出牌，`play_card` / `end_turn`）、`CardPiles`（跨堆规则）、`CardPile`（单个牌堆）、`DeckDefinition`（卡组）、`CardEffectDefinition`（效果）。字段与方法名见 [`bible/08_naming.md`](bible/08_naming.md)。
- **加一张卡**：在 `data/cards/` 新建 `<card_id>.tres`（`CardDefinition`：`card_id`、`role_id`、`display_name`、`description` / `description_short` / `description_yang` / `description_yin` / `description_both`、**`effects`**、**`target`**、`is_passive` 等）；卡面没有插画字段，由角色外框 + `CardSettings` 的文字安全区实时绘制。**不要加费用字段**——费用体系未定。已有样例见 `data/cards/hand_thunder.tres`（掌心雷：`DAMAGE 4` + `inject_bonus 3`，`target = 1` = 需要敌人）。
- **`target` 决定这张卡怎么出**：`NONE` = 点了直接结算；`ENEMY` = 先瞄准一个敌人再释放（`Battle.play_card()` 会拒绝这类卡）。**别按 `card_id` 写分支。**
- **让某角色带这张卡**：改它的卡组 `data/decks/<role_id>.tres`（`DeckEntryDefinition` = 卡 + 张数）。**加牌只改配置，不写脚本。**
- **卡组编辑**：从角色选择的 `DeckEditButton` 进入 `DeckEditor.tscn`。云岚当前卡池为 10 张主动卡与 2 张被动卡；必须选 1 张被动卡与 10 种主动卡（不再补牌，数量不符时「确定」变灰）。确认保存到本次运行的 `RunSession` 并返回角色选择；取消不保存。**云岚有默认十张卡（10 主动 + 被动「煞炁五劫」，决策 #255），不编辑也能直接开打**；无极仍必须先完成卡组编辑，否则「开始战斗」是灰色不可点。被动卡（炁体源流 / 煞炁五劫）的效果已在 `Battle` 中生效；炁体源流的加成在**玩家回合开始拿到炁之后算一次并锁定整回合**（决策 #96），改它的取值口径时记得同步 `_refresh_passive_qi_snapshot()` 的调用点。规则与布局见 [`bible/05_ui_hud/deck_editor.md`](bible/05_ui_hud/deck_editor.md)。
- **加一种效果**：往 `CardEffectDefinition.Kind` **末尾**追加（枚举以整数存 `.tres`，插在中间会静默改坏已有卡牌），并在 `Battle._apply_effect()` 实现；**效果只能挂在阶段上**。
- **牌堆持有的是卡资源的引用**：同名牌是同一个 `CardDefinition` 实例，判断张数用 `size()`，别比对引用。
- 抽牌**是随机取**（不是"从顶上抽"），所以搬运弃牌堆时不需要真的打乱顺序。

### 加 / 改角色的数值（污染值上限、抽牌数、能量与进度）

- **跨战斗保留**：同一关的多场战斗之间，**常规炁与污染值都保留**（`GameSession.carried_energy` / `carried_pollution`，换关时 `clear_level()` 清零）；临时炁不保留。
- 数值都在**角色定义资源**里（`data/roles/<role_id>.tres`），`data/role_select_settings.tres` 只保存角色列表；**改数值不用改脚本**：`pollution_max`（战斗使用的污染值数值上限）、`pollution_max_text`（上限的显示文案）、`draw_count`（抽牌数）、`energy_name` / `progress_name`（叫法，云岚 = 「炁」/「进度」）、`starting_energy`、`energy_per_turn`、`progress_per_damage`、`progress_per_energy`。未填写数值用 `0`，未填写文案用空字符串。
- 能量的**规则与挂点**见 [`bible/03_rules.md`](bible/03_rules.md) 与 [`bible/01_core_loop.md`](bible/01_core_loop.md)：每关首场战斗按角色初始值开局；同关后续战斗保留剩余常规炁并增加 `CombatRules.energy_per_encounter`，临时炁不跨战斗保留；每场战斗第 2 轮起在玩家回合开始阶段回复；伤害换进度在伤害结算时。**别自己发明新时机**。
- 能量**怎么花**已定一条：卡牌实际打出时注入已提取炁（每点扣 1 点）；瞄准取消保留已提取炁，未瞄准时右键退还能量的规则见 [`bible/03_rules.md`](bible/03_rules.md)。**能量上限、一张牌能注几次**都还没定；**进度换炁已实现**（伤害累积、攒够扣阈值、余数保留，无极一次阴 / 阳各 +1、每场战斗清零）。
- 云岚的卡牌机制是**注能 X**（见 [`bible/09_cards.md`](bible/09_cards.md)）；注入已接入多种主动卡效果，不限于伤害。

### 加 / 改卡面（一张卡的图像）

- 卡面是组件 `Card.tscn` / `CardView`，**五层自下而上**：内部底色 `Background`（按角色可选）→ 外框 `Frame` → 五行大字 `ElementGlyph`（仅无极）→ 名称 `Title` → 描述 `Description`；网瘾卡最后由 `BatteryCost` 画耗电数字。布局与外观**全在** `data/card_settings.tres`（卡面尺寸 242×372、各文字区坐标与尺寸、字号、颜色、按角色覆盖），别改脚本里的数字。
- **外框按角色与状态取图**：`RoleDefinition.card_frame_textures`（状态 → 贴图）；战斗内先由 `Battle.card_display_mode()` + `CardDefinition.frame_state_for_mode()` 取当前阴阳；另有形态卡框的角色（一念觉醒 50% 后的 `god` / `demon`）由 `InGame` 优先取当前形态框，局外按 `card.frame_state()`；留空时回落共用外框 `CardSettings.default_frame_texture`（决策 #291）。
- **贴图尺寸必须等于显示尺寸**：外框贴图 = 卡面尺寸 242×372。贴图平铺放 `assets/textures/cards/<role_id>_cardframe_<状态>.png`（**没有角色子目录、也没有插画区**）；共用兜底卡面是 `default_cardframe_default.png`。无极三态卡框外侧白底为透明、内部不透明；一念三态与云岚卡框四周的底色也已去掉（2026-12-26 起裁切前先去底：外圈透明、画面与几何不变，`tools/process_role_card_frames.py` + `tools/card_frame_alpha.py`，决策 #302；原件归档 `已加入/角色卡面/`），一念魔化框文字配 3px 浅色描边；未配描边色的角色不描边（决策 #291）。
- 卡面**不自带交互**（各绘制节点都 `MOUSE_FILTER_IGNORE`）；悬停与点击由手牌区实现（`InGame._on_hand_card_hover` / `_on_hand_card_input`）。想单看卡面跑 `godot --path . --script res://tools/card_preview.gd`（截图输出到用户数据目录）。完整约定见 [`bible/05_ui_hud/card.md`](bible/05_ui_hud/card.md) 的「卡面约定」。

### 改战斗场景的布局 / HUD

- 全部布局在 `data/in_game_settings.tres`（`InGameSettings`）：地面矩形、**玩家脚底中心点**（`character_foot`，注意是脚底不是左上角）、敌群区域与纵深参数、手牌区与卡面缩放 / 悬浮上浮量、准星与瞄准半径、污染值面板、以及 HUD 元素数组 `hud_slots`。
- **要加一个纯显示 HUD 元素**：往 `hud_slots` 加一条 `HudSlotDefinition`（`slot_id` 即节点名、`group` 选 `HUDTopLeft` / `HUDTopRight` / `CardPiles` / `HandArea`、单张贴图（悬停 / 按下由 `SmartButton` 程序化表态，见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md#按钮交互规范)）、位置尺寸、`label_text` / `caption_text`）。若需要交互行为，还需在 `scripts/in_game.gd` 接线。
- **人物必须脚底贴地**：用 `StandingSprite`（`scripts/standing_sprite.gd`），它把贴图底边压到 `foot_center.y`。别改成 `STRETCH_KEEP_ASPECT_CENTERED` 居中放置——那样脚底会随画布留白上下飘。
- **风像残影显示（决策 #304）**：`Battlefield/PlayerClone` = `StandingSprite` 半透明立绘 + 头顶 `HealthBar`（名称「风像残影」+「生命 X/Y」）；数值取 `Battle.clone_health` / `clone_max_health`，位置 / 尺寸 / 透明度 / 血条在 `InGameSettings.clone_shade_*`；`clone_health <= 0` 隐藏。召唤与替玩家受伤都会发 `player_status_changed`，`InGame._refresh_clone_shade()` 监听它。
- **能量 / 秘技圆圈显示角色图案**：`RoleDefinition.energy_texture`（云岚 = `yunlan_energy.png`；无极 = `energy.png`，已裁透明留白填满 512²）/ `ultimate_texture`（8 项秘技各用 `assets/textures/roles/` 下 512² 圆形透明图标；云岚「无尽炁海」为 `yunlan_ultimate.png`）。取图顺序是 **角色图案 → `InGameSettings.character_energy_texture` / `character_ultimate_texture`（暂定值）→ 元素自己的占位圆圈**。图案是单态贴图，状态靠 `modulate` 明暗；显示图案时会套 `assets/shaders/circular_mask.gdshader` 把白底方图裁成圆形。
- **秘技按钮禁用态刷新（决策 #304）**：提取 / 放回能量走 `InGame._refresh_energy_gesture_hud()`，必须调用 `_refresh_ultimate_button()`（同时更新 `disabled`、冷却计数、tooltip）；否则「阴阳倒转」（要求至少 1 点已提取能量）提取后仍灰着，要举手牌再取消才亮。
- **打出后「消失」的卡与三选一选中卡结算（决策 #305）**：`chanxin_skip`（道化菩提 / 道化阎罗）打出后在 `end_turn()` 前经 `CardPiles.exhaust_from_discard()` 进消耗牌堆（基础禅心悟道保留循环）；`release_aim()` 的三选一选中卡按「正常出牌」完整结算（先入弃牌堆、归还外层未选牌、带 `_current_cast_card` + `_finish_card_resolution()`），否则现世本我族卡落回基础「抽2选1弃」分支。
- 战斗中的 `UltimateButton` 在玩家出牌阶段调用 `Battle.activate_ultimate()`；秘技名称与说明来自角色资源，能量提示显示临时炁数量。云岚「无尽炁海」按当前未消耗的非临时炁计量（包括已提取但未注入的常规炁），每玩家回合最多一次；卡牌消耗时临时炁优先，剩余临时炁在玩家回合结束时清除。云岚「云流绝炁」按效果列表结算 30% 最大生命值伤害、10% 最大生命值「生机断绝」与自身本回合 10% 属性增强；「生机断绝」在敌方回合开始、行动前直接扣血，不衰减、重复施加叠加（决策 #281）。网瘾少年「断网重连·全服掉线」需本场实际支付 200 电解锁，不耗电、立即结束当前回合并跳过敌方；`Battle.current_ultimate().ultimate_art` 由 `InGame/UltimatePlayFxLayer`（z=65）播放全屏特写（决策 #282）。一念三秘技与「阴阳倒转」的全屏特写已补齐，8 个秘技均有特写；一念必须先确认被动卡后才可选对应路线秘技（罗刹焚世炎 = 魔；九转轮回身 / 净世无量劫 = 神），且一念为无能量角色（不能提取、跨战斗不补发，能量圆钮只显示觉醒程度，决策 #290）。
- **多个敌人**：`InGame.set_enemies(textures)` 是唯一入口；排布算法在 `InGameSettings.enemy_layout()`（等分 + 前后错位 + 列宽限制贴图宽度）。
- **中央战场（400–1500 × 180–680）不放常驻 UI**。敌人名称与血条默认隐藏，悬停本体、血条或状态栏时显示，右上角按钮切换全体；状态图标随血条显隐，意图图标显示在敌人头顶，眩晕时覆盖原意图。玩家状态在角色上方常驻显示；状态提示使用状态设定中的简介。由 `tests/combat_indicators_smoke.gd` 与 `tests/enemy_health_bar_smoke.gd` 覆盖。
- 布局规则见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md) 的「战斗场景约定」；想直接看效果跑 `godot --path . --script res://tools/scene_preview.gd`（截图输出到用户数据目录）。

### 改手牌交互 / 准星瞄准

- **全部交互在 `scripts/in_game.gd`，规则在 `scripts/battle.gd`**——两边不要混：`Battle` 只管"能不能拿、注多少、伤害多少"，`InGame` 只管"鼠标怎么响应、准星画在哪"。
- 参数在 `data/in_game_settings.tres`：`hand_card_scale`（卡面缩放，0.8 → 当前卡面 242×372 时显示 193.6×297.6）、`hand_hover_lift`（悬浮上浮 28）、`crosshair_texture` / `crosshair_snap_texture` / `crosshair_size`、`aim_snap_margin`（吸附判定框在人物方框外放宽多少，0 = 正好是方框）/ `aim_release_margin`（脱离放宽多少，0 = 出框立刻脱离）、`aim_preview_offset` / `aim_preview_font_size` / `aim_preview_color`。
- **吸附范围是"人物方框"**（`InGame._enemy_rect()` = `StandingSprite` 的显示矩形），不是"离中心多少像素"——鼠标在人物轮廓之外的空地上不会吸附。方框重叠时取"离中心最近"的那个。**默认吸附与脱离都是这个方框**；真要加滞后只调 `aim_release_margin`。
- **一张卡"需不需要目标"** 由 `CardDefinition.target`（枚举 `Target`：`NONE` / `ENEMY`）决定，**不要按 `card_id` 写分支**。有目标的卡 `Battle.play_card()` 会**拒绝**，必须 `begin_aim()` → `release_aim()`。
- **瞄准中的卡仍属于手牌堆**（四堆守恒）。界面按**张数**少画一张，不要试图用引用比较筛掉"那一个"——同名牌是同一个资源实例。
- **右键取消瞄准不退回已提取的炁**：炁继续环绕鼠标，仍可用于下一张卡；未瞄准时每次右键只退还 1 点，结束回合时退还全部剩余未使用炁。
- **给一种新目标类型**（例如友方）：`Target` 枚举**只能追加在末尾**，并在 `InGame._find_snap_target()` 里加一类候选对象。
- 交互细则见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md) 的「手牌与瞄准」。
- **敌人逻辑已接通、贴图仍是占位**：战斗行为由 `enemies/<enemy_id>.gd` 与 `data/enemies/<enemy_id>.tres` 协作驱动；名称与生命值用隐藏式标签 / 红色血条显示（悬停敌人本体至状态栏或按钮全显），护盾等状态显示在血条下方，下一次敌人行动以分类图标显示在头顶；眩晕时使用眩晕意图图标覆盖原意图。图标数值读取战斗数据，状态提示读取 `docs/setting/states.md` 简介。

### 加一种效果（卡牌 / 状态 / 角色机制 / 敌人技能）

先按 4.3 找到挂点、必要时先改 [`bible/01_core_loop.md`](bible/01_core_loop.md)，再动手；同一阶段内多个效果同时触发时的**结算顺序尚未定**（见 [`bible/04_combat.md`](bible/04_combat.md)），定下来之前不要自行决定。

## 7. 已经踩过的坑（省你时间）

| 坑 | 说明 |
|---|---|
| 新增 `class_name` 后跑 `--script` 报 `Identifier ... not declared` | 全局类名要引擎**扫描工程**后才注册：先跑一次 `godot --path . --headless --editor --quit`。 |
| 断言失败进程挂住不退出 | headless 下 `assert` 失败会打印后**不 quit**，表现为超时——跑测试要带超时。 |
| `--script` 模式不锁帧（跑得飞快） | `await process_frame` 等不到真实时间；要等真实时间用 `create_timer()`。 |
| 等于默认值的设置"消失" | 例如 `window/stretch/aspect="keep"` 正好是默认值，编辑器保存设置时会省略该行——行为不变，不是故障。真正的保护是测试断言**生效值**与画布恒为 1920×1080。 |
| 贴图/脚本改名 | 要同时改 `data/*.tres` 的 `path=` 与 `.png.import` 的 `source_file=`，并让编辑器重导入。 |
| 父节点隐藏 ≠ 子节点 `visible == false` | 判断"在树上可见"要用 `is_visible_in_tree()`。 |

## 8. 现在做到哪了（接手时心里有数）

**想知道"具体还差什么、下一步做什么"，看 [`Priority_Backlog.md`](Priority_Backlog.md)**——那里按优先级列全了，本节只给概览。

- **可运行**：主界面、地图界面（含地图切换）、角色选择界面（含运行期卡组编辑）、战斗场景（布局完整，**可抽牌、出牌、瞄准、注入能量；敌人会行动并受伤，污染值与胜负判定已接通**）、ESC 菜单。
- **已实现但仍缺交互 / 内容**：弃牌阶段的选择交互已接上（决策 #90）；当前配置了山经关卡号 `1` 的阶段 1–3；敌人美术仍为占位剪影，阶段背景 / 地面尚未按所选关卡切换。
- **角色数值已齐、玩法还没实现**：云岚的污染值上限、抽牌数、能量（炁）与进度都进了角色条目；**主动卡效果与进度换炁已接入；被动卡效果、能量上限仍未定 / 未实现**。
- **仍待实现或拍板**：奇遇与更多关卡阶段；能量上限仍待决定（进度换炁已实现）。
- **明确待定**：见 [`Priority_Backlog.md`](Priority_Backlog.md) 第 10 节"需要项目所有者拍板的问题"——**别自己决定**。
