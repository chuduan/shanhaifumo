# 协作者交接单

> 面向**人**：把仓库拿到手之后，怎么跑起来、怎么改、规矩是什么、改完怎么验证。
> 面向 **AI 协作者**的工作流前导是仓库根的 [`../agents.md`](../agents.md)，两者互补：那份管"AI 每次怎么做事"，本文件管"人怎么接手这个工程"。

## 1. 这是什么项目

- **Godot 4.7.2**（GDScript）做的 2D **水墨风回合制卡牌**游戏，工程名「山海伏魔录」。
- 玩法骨架：局外按「主界面 → 地图界面（选关卡）→ 角色选择界面 → 局内界面」依次推进；**一关固定 5 个阶段**（两次普通敌人战斗、一次精英敌人战斗、一次奇遇、一次领主敌人战斗）；战斗内按「玩家回合 5 阶段 + 敌人回合 3 阶段」循环。
- **当前进度**：主界面 / 地图界面 / 角色选择界面 / 战斗场景都可运行；战斗已接通敌人伤害与行动、玩家污染值 / 劳役 / 虚弱 / 流血、胜负判定及遭遇推进。山经关卡号 `1` 阶段 1–3 战斗和阶段 4 鹿蜀奇遇弹窗已接入；奇遇选择目前只记录流程并提示效果未接入战斗，阶段 5 尚未配置；另有一个任何场景按 Esc 都能开的全局菜单。角色目前只有**云岚**一名（已接入界面），猾褢、长右与蛊雕已有战斗数据和行为。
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

## 3. 目录地图

| 路径 | 放什么 |
|---|---|
| `scenes/` | 场景 `.tscn`：`MainMenu`、`MapScreen`、`RoleSelect`、`InGame`、`EscMenu`（Autoload）、`Card`（可复用的**卡面**） |
| `scripts/` | 行为脚本 `.gd` 与配置资源类（含战斗规则 / 敌人战斗数据、`GameSession` `/root/RunSession` Autoload、卡牌与牌堆） |
| `enemies/` | **敌人行为脚本**：一个敌人一个 `.gd`，文件名即 `enemy_id`；战斗数值另放同名 `data/enemies/<enemy_id>.tres` |
| `data/` | **可调数值与外观**（`.tres`），包括 `data/enemies/` 敌人战斗数据与 `combat_rules.tres` 战斗规则 |
| `assets/textures/` | 贴图，按用途分子目录：`mainmenu/`、`map/`、`ui_hud/`（含战斗 HUD 占位图标）、`battle/`（每关每阶段一张地面）、`roles/`、`levels/`、`enemies/`、`state/`（状态 / 意图图标）、`cards/`（里面再按角色分子目录） |
| `assets/shaders/` | 着色器；目前只有 `circular_mask.gdshader`（把方形图案裁成圆形，战斗场景的能量 / 奥义用） |
| `docs/bible/` | **设计权威**：分模块 + `_index.md`（入口）+ `99_decisions.md`（main 的决策记录）+ `98_branch_decisions.md`（**分支**决策记录，合并时并进 99） |
| `docs/prompt/` | 协作流程提示：[`update_bible.md`](prompt/update_bible.md)（改完功能后怎么同步 Bible） |
| `docs/Priority_Backlog.md` | **未完成事项总表**：优先级、现状、卡在哪个未定问题上。**动手前先看它** |
| `docs/setting/` | 手写设定草稿（**需求输入**，不是权威定义） |
| `docs/handoff.md` | 本文件 |
| `tests/` | 冒烟测试（12 个），无窗口运行 |
| `data/decks/` | **卡组**：`<role_id>.tres`（`DeckDefinition` = 若干「卡 + 张数」） |
| `data/roles/` | **角色定义**：`<role_id>.tres`（`RoleDefinition`），供角色选择界面与战斗场景共同引用 |
| `tools/` | 开发期工具，**不参与游戏运行、不打包** |
| `agents.md` | 给 AI 协作者的工作流前导（人可略过） |

完整目录树与逐项用途见 [`bible/07_file_layout.md`](bible/07_file_layout.md)；每个资源文件见 [`bible/11_assets.md`](bible/11_assets.md)。

## 4. 规矩（动手前请先看这节）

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

## 5. 改完怎么验证

17 个无窗口冒烟测试，各自独立：

| 测试 | 覆盖什么 |
|---|---|
| `tests/main_menu_smoke.gd` | 主界面与按钮、**启动全屏** |
| `tests/map_screen_smoke.gd` | 地图界面、拉伸设置、画布恒为 1920×1080 |
| `tests/map_switch_smoke.gd` | 卷轴开合与地图切换 |
| `tests/role_select_smoke.gd` | 角色选择界面、云岚的内容与奥义提示、占位角色的回落 |
| `tests/in_game_smoke.gd` | **战斗场景布局与手牌交互**：16:9、地面与脚底贴地、玩家在左 / 敌群在右、多敌人不重叠、中央战场无 HUD、HUD 位置与三态、手牌是真实卡面且与战斗状态一致、提取炁、瞄准取消保留炁、后续打牌注入 |
| `tests/enemy_health_bar_smoke.gd` | 敌人名称与血条默认隐藏、悬停单体显示、从本体移至血条 / 状态栏时保持显示、状态提示、按钮切换全体、生命值文本与红色填充同步、死亡后隐藏 |
| `tests/combat_indicators_smoke.gd` | 玩家 / 敌人状态图标及分类、敌人意图类别与数值、状态简介提示、眩晕意图覆盖、状态显隐及猾褢破盾眩晕预告 |
| `tests/ultimate_smoke.gd` | 奥义按钮接线、每玩家回合一次、临时炁计量与回合结束清除 |
| `tests/enemy_library_smoke.gd` | 敌人交付机制（文件放进 `enemies/` 就能用） |
| `tests/esc_menu_smoke.gd` | ESC 菜单：开关、暂停、三个按钮 |
| `tests/card_piles_smoke.gd` | **牌堆机制的四条规则**（四堆、开局入堆、随机抽牌与弃牌堆回收、消耗本场不回堆、战斗结束归还卡组） |
| `tests/card_view_smoke.gd` | **卡面**：四层顺序、三区的位置与尺寸、名称与描述取卡的定义、按角色统一的外框与回退 |
| `tests/deck_editor_smoke.gd` | 卡组编辑：卡池筛选、被动单选、主动卡去重与上限、掌心雷补足、滚动与保存 / 取消 |
| `tests/card_effects_smoke.gd` | 云岚卡牌效果：流血、多段伤害、延迟炁、吐纳、卸力、护盾、临时炁、万炁归元与随机移除负面状态 |
| `tests/battle_smoke.gd` | **战斗模块**：阶段顺序、能量与奥义、抽牌、出牌、瞄准与注入、敌人伤害 / 行动、护盾 / 状态、污染值与胜负判定 |
| `tests/enemy_combat_smoke.gd` | 猾褢 / 长右 / 蛊雕战斗数值、行为效果、流血状态及关卡阶段配置 |
| `tests/encounter_integration_smoke.gd` | 地图遭遇加载、首场战斗炁与跨战斗保留 / 增加、临时炁清除、关卡阶段胜利推进及未配置阶段阻断 |

一条命令跑全部：

```bash
# bash / zsh
for t in main_menu map_screen map_switch role_select in_game enemy_library enemy_combat encounter_integration esc_menu card_piles card_view battle; do
  godot --path . --headless --script "res://tests/${t}_smoke.gd" || break
done
```

```powershell
# PowerShell
foreach ($t in 'main_menu','map_screen','map_switch','role_select','in_game','enemy_library','enemy_combat','encounter_integration','esc_menu','card_piles','card_view','battle') {
  godot --path . --headless --script "res://tests/${t}_smoke.gd"
}
```

看到 `xxx smoke test passed.` 就是过了。**注意：断言失败时会打印 `Assertion failed` 然后挂住不退出**（Godot 在 headless 下的行为），所以"卡住不动"通常就是测试没过——跑的时候请带超时。

两个开发期自检工具（在 `tools/`，不参与打包）：

| 工具 | 用途 |
|---|---|
| `tools/list_enemies.gd` | 列出 `enemies/` 里识别到的敌人，并让每只走 4 个回合，核对意图循环 |
| `tools/hit_region_debug.gd` | 开窗口把每个可交互控件的**命中区**描边画出来，核对"可点击区域"与"可见图形"是否一致 |

## 6. 常见任务怎么做

### 加 / 改一名角色

1. 贴图放 `assets/textures/roles/`，**以 `role_id` 为前缀**：`<role_id>_poster.png`（海报）、`<role_id>_cut.png`（剪影）、`<role_id>_ultimate.png`（奥义图案）、`<role_id>_ingame.png`（局内形象）。
2. 在 `data/roles/` 新建 `<role_id>.tres`（`RoleDefinition`），填 `role_id`、`display_name`、数值 `pollution_max`、显示文案 `pollution_max_text`、**`draw_count`（抽牌数）**、角色文案 / 贴图及适用的 `ultimate_*` 字段；再把资源引用加入 `data/role_select_settings.tres` 的 `roles` 数组。
3. **不需要改脚本**——界面按配置渲染，切换是循环的。字段含义见 [`bible/14_roles.md`](bible/14_roles.md)。
4. 角色设定草案写在 `docs/setting/roles.md`（需求输入），定下来的值再同步进配置与 Bible。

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
4. **不要在敌人脚本里写战斗数值**：数值先填进 [`setting/enemies.md`](setting/enemies.md)（逐只怪物的生命值与行为数值，缺的写 `X`），定下后同步到 `03_rules.md` 与资源（不变量 2）；脚本负责意图和行为逻辑。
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
- **加一张卡**：在 `data/cards/` 新建 `<card_id>.tres`（`CardDefinition`：`card_id`、`role_id`、`display_name`、`description`、`illustration_texture`、**`effects`**、**`target`**、`is_passive`），插画放 `assets/textures/cards/<role_id>/<card_id>.png` 且**尺寸必须是 196×119**（画布尺寸 = 显示尺寸）。**不要加费用字段**——费用体系未定。已有样例见 `data/cards/hand_thunder.tres`（掌心雷：`DAMAGE 4` + `inject_bonus 3`，`target = 1` = 需要敌人）。
- **`target` 决定这张卡怎么出**：`NONE` = 点了直接结算；`ENEMY` = 先瞄准一个敌人再释放（`Battle.play_card()` 会拒绝这类卡）。**别按 `card_id` 写分支。**
- **让某角色带这张卡**：改它的卡组 `data/decks/<role_id>.tres`（`DeckEntryDefinition` = 卡 + 张数）。**加牌只改配置，不写脚本。**
- **卡组编辑**：从角色选择的 `DeckEditButton` 进入 `DeckEditor.tscn`。云岚当前卡池为 10 张主动卡与 2 张被动卡；可选 1 张被动卡、最多 10 种主动卡，主动卡未满时以掌心雷补足至 10 张。确认保存到本次运行的 `RunSession` 并返回角色选择；取消不保存。被动卡效果暂未接入战斗。规则与布局见 [`bible/05_ui_hud/deck_editor.md`](bible/05_ui_hud/deck_editor.md)。
- **加一种效果**：往 `CardEffectDefinition.Kind` **末尾**追加（枚举以整数存 `.tres`，插在中间会静默改坏已有卡牌），并在 `Battle._apply_effect()` 实现；**效果只能挂在阶段上**。
- **牌堆持有的是卡资源的引用**：同名牌是同一个 `CardDefinition` 实例，判断张数用 `size()`，别比对引用。
- 抽牌**是随机取**（不是"从顶上抽"），所以搬运弃牌堆时不需要真的打乱顺序。

### 加 / 改角色的数值（污染值上限、抽牌数、能量与进度）

- 数值都在**角色定义资源**里（`data/roles/<role_id>.tres`），`data/role_select_settings.tres` 只保存角色列表；**改数值不用改脚本**：`pollution_max`（战斗使用的污染值数值上限）、`pollution_max_text`（上限的显示文案）、`draw_count`（抽牌数）、`energy_name` / `progress_name`（叫法，云岚 = 「炁」/「进度」）、`starting_energy`、`energy_per_turn`、`progress_per_damage`、`progress_per_energy`。未填写数值用 `0`，未填写文案用空字符串。
- 能量的**规则与挂点**见 [`bible/03_rules.md`](bible/03_rules.md) 与 [`bible/01_core_loop.md`](bible/01_core_loop.md)：每关首场战斗按角色初始值开局；同关后续战斗保留剩余常规炁并增加 `CombatRules.energy_per_encounter`，临时炁不跨战斗保留；每场战斗第 2 轮起在玩家回合开始阶段回复；伤害换进度在伤害结算时。**别自己发明新时机**。
- 能量**怎么花**已定一条：卡牌实际打出时注入已提取炁（每点扣 1 点）；瞄准取消保留已提取炁，未瞄准时右键逐点退还。**上限、一张牌能注几次、进度换炁的溢出**都还没定。
- 云岚的卡牌机制是**注能 X**（见 [`bible/09_cards.md`](bible/09_cards.md)）；注入已接入多种主动卡效果，不限于伤害。

### 加 / 改卡面（一张卡的图像）

- 卡面是组件 `Card.tscn` / `CardView`，**四层自下而上**：外框 `Frame` → 插画 `Illustration` → 名称 `Title` → 描述 `Description`。布局与外观**全在** `data/card_settings.tres`（卡面尺寸、三区坐标与尺寸、字号、颜色），别改脚本里的数字。
- **外框按角色统一**：一个角色的所有卡共用该角色的外框 `RoleDefinition.card_frame_texture`；留空时回落共用外框 `CardSettings.default_frame_texture`。**目前所有角色都留空、共用同一张**。
- **贴图尺寸必须等于显示尺寸**：外框贴图 = 卡面尺寸 220×320，插画贴图 = `get_illustration_rect()` = 196×119。贴图放 `assets/textures/cards/<role_id>/`（外框叫 `card_frame.png`，卡插画用 `<card_id>.png`）；共用外框与插画占位块直接放在 `assets/textures/cards/` 下。
- 外框贴图里画了**三样**：宣纸底、外框线、插画框线——插画因此填在框线**内侧**，换插画不用重画框。
- 卡面**不自带交互**（四层都 `MOUSE_FILTER_IGNORE`）；悬停与点击由手牌区实现（`InGame._on_hand_card_hover` / `_on_hand_card_input`）。想单看卡面跑 `godot --path . --script res://tools/card_preview.gd`（截图输出到用户数据目录）。完整约定见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md) 的「卡面约定」。

### 改战斗场景的布局 / HUD

- 全部布局在 `data/in_game_settings.tres`（`InGameSettings`）：地面矩形、**玩家脚底中心点**（`character_foot`，注意是脚底不是左上角）、敌群区域与纵深参数、手牌区与卡面缩放 / 悬浮上浮量、准星与瞄准半径、污染值面板、以及 HUD 元素数组 `hud_slots`。
- **要加一个纯显示 HUD 元素**：往 `hud_slots` 加一条 `HudSlotDefinition`（`slot_id` 即节点名、`group` 选 `HUDTopLeft` / `HUDTopRight` / `CardPiles` / `HandArea`、三态贴图、位置尺寸、`label_text` / `caption_text`）。若需要交互行为，还需在 `scripts/in_game.gd` 接线。
- **人物必须脚底贴地**：用 `StandingSprite`（`scripts/standing_sprite.gd`），它把贴图底边压到 `foot_center.y`。别改成 `STRETCH_KEEP_ASPECT_CENTERED` 居中放置——那样脚底会随画布留白上下飘。
- **能量 / 奥义圆圈显示角色图案**：`RoleDefinition.energy_texture`（云岚 = `yunlan_energy.png`）/ `ultimate_texture`（`yunlan_ultimate.png`）。取图顺序是 **角色图案 → `InGameSettings.character_energy_texture` / `character_ultimate_texture`（暂定值）→ 元素自己的占位圆圈**。图案是单态贴图，状态靠 `modulate` 明暗；显示图案时会套 `assets/shaders/circular_mask.gdshader` 把白底方图裁成圆形。
- 战斗中的 `UltimateButton` 在玩家出牌阶段调用 `Battle.activate_ultimate()`；奥义名称与说明来自角色资源，能量提示显示临时炁数量。云岚「无尽炁海」按当前未消耗的非临时炁计量（包括已提取但未注入的常规炁），每玩家回合最多一次；卡牌消耗时临时炁优先，剩余临时炁在玩家回合结束时清除。
- **多个敌人**：`InGame.set_enemies(textures)` 是唯一入口；排布算法在 `InGameSettings.enemy_layout()`（等分 + 前后错位 + 列宽限制贴图宽度）。
- **中央战场（400–1500 × 180–680）不放常驻 UI**。敌人名称与血条默认隐藏，悬停本体、血条或状态栏时显示，右上角按钮切换全体；状态图标随血条显隐，意图图标显示在敌人头顶，眩晕时覆盖原意图。玩家状态在角色上方常驻显示；状态提示使用状态设定中的简介。由 `tests/combat_indicators_smoke.gd` 与 `tests/enemy_health_bar_smoke.gd` 覆盖。
- 布局规则见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md) 的「战斗场景约定」；想直接看效果跑 `godot --path . --script res://tools/scene_preview.gd`（截图输出到用户数据目录）。

### 改手牌交互 / 准星瞄准

- **全部交互在 `scripts/in_game.gd`，规则在 `scripts/battle.gd`**——两边不要混：`Battle` 只管"能不能拿、注多少、伤害多少"，`InGame` 只管"鼠标怎么响应、准星画在哪"。
- 参数在 `data/in_game_settings.tres`：`hand_card_scale`（卡面缩放，0.8 → 176×256）、`hand_hover_lift`（悬浮上浮 28）、`crosshair_texture` / `crosshair_snap_texture` / `crosshair_size`、`aim_snap_margin`（吸附判定框在人物方框外放宽多少，0 = 正好是方框）/ `aim_release_margin`（脱离放宽多少，0 = 出框立刻脱离）、`aim_preview_offset` / `aim_preview_font_size` / `aim_preview_color`。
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
- **已实现但仍缺交互 / 内容**：弃牌阶段的选择交互未做；当前配置了山经关卡号 `1` 的阶段 1–3；敌人美术仍为占位剪影，阶段背景 / 地面尚未按所选关卡切换。
- **角色数值已齐、玩法还没实现**：云岚的污染值上限、抽牌数、能量（炁）与进度都进了角色条目；**主动卡效果已接入，被动卡效果、能量上限与进度换炁仍未定 / 未实现**。
- **仍待实现或拍板**：弃牌阶段的选择交互、奇遇与更多关卡阶段；能量上限与进度换炁规则仍待决定。
- **明确待定**：见 [`Priority_Backlog.md`](Priority_Backlog.md) 第 10 节"需要项目所有者拍板的问题"——**别自己决定**。
