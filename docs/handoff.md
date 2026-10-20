# 协作者交接单

> 面向**人**：把仓库拿到手之后，怎么跑起来、怎么改、规矩是什么、改完怎么验证。
> 面向 **AI 协作者**的工作流前导是仓库根的 [`../agents.md`](../agents.md)，两者互补：那份管"AI 每次怎么做事"，本文件管"人怎么接手这个工程"。

## 1. 这是什么项目

- **Godot 4.7.2**（GDScript）做的 2D **水墨风回合制卡牌**游戏，工程名「山海伏魔录」。
- 玩法骨架：局外按「主界面 → 地图界面（选关卡）→ 角色选择界面 → 局内界面」依次推进；**一关固定 5 个阶段**（两次普通敌人战斗、一次精英敌人战斗、一次奇遇、一次领主敌人战斗）；战斗内按「玩家回合 5 阶段 + 敌人回合 3 阶段」循环。
- **当前进度**：主界面 / 地图界面 / 角色选择界面 / 局内界面（**只有布局骨架**）都可运行，另有一个任何场景按 Esc 都能开的全局菜单；**回合循环与出牌尚未实现**。角色目前只有**云岚**一名（已接入界面），敌人只有 `enemies/example.gd` 一只示例。
- **设计的权威全在 [`bible/`](bible/_index.md)**：动手前先读 [`docs/bible/_index.md`](bible/_index.md)，那里有不变量清单与「改什么该查哪个文件」的速查表。本文件不重复设计内容，只讲怎么上手。

## 2. 跑起来

1. 装 **Godot 4.7.2**（版本要与工程一致）。
2. 用 Godot 打开**仓库根目录**（它会认 `project.godot`）。
3. 第一次打开时编辑器会自动扫描导入，等它跑完，按 **F5** 运行。启动场景是 `scenes/MainMenu.tscn`，**启动即全屏**。
4. 走一遍：主界面「开始」→ 地图界面点阴鱼/阳鱼开卷 → 点关卡按钮 → 角色选择界面 →「开始战斗」→ 局内骨架。**任何场景按 Esc** 都能开关全局菜单（打开时暂停游戏）。
5. 命令行方式（跑测试、用工具时用）：

```bash
godot --path <仓库根目录> --headless --script res://tests/main_menu_smoke.gd
```

6. 想在 VS Code 里用 Godot 的 MCP 服务：仓库里带了 `.vscode/mcp.json`，但里面的 `GODOT_PATH` 是**上一个使用者机器上的绝对路径**，把它改成你自己那份 Godot 可执行文件的路径再用。

## 3. 目录地图

| 路径 | 放什么 |
|---|---|
| `scenes/` | 场景 `.tscn`：`MainMenu`、`MapScreen`、`RoleSelect`、`InGame`、`EscMenu`（Autoload）、`Card`（可复用的**卡面**） |
| `scripts/` | 行为脚本 `.gd` 与配置资源类（含卡牌与牌堆：`card_definition.gd`、`card_pile.gd`、`card_piles.gd`） |
| `enemies/` | **敌人本体**：一个敌人一个 `.gd`，**文件名即敌人名** |
| `data/` | **可调数值与外观**（`.tres`），每个界面一份 |
| `assets/textures/` | 贴图，按用途分子目录：`mainmenu/`、`map/`、`ui_hud/`（含战斗 HUD 占位图标）、`battle/`（地面带）、`roles/`、`levels/`、`enemies/`、`cards/`（里面再按角色分子目录） |
| `docs/bible/` | **设计权威**：分模块 + `_index.md`（入口）+ `99_decisions.md`（决策记录） |
| `docs/setting/` | 手写设定草稿（**需求输入**，不是权威定义） |
| `docs/handoff.md` | 本文件 |
| `tests/` | 冒烟测试（8 个），无窗口运行 |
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

- 改了**设计**（规则、界面约定、字段、数值口径）→ 同步 [`docs/bible/`](bible/_index.md) 对应模块，并在 [`bible/99_decisions.md`](bible/99_decisions.md) **追加**一条决策（编号递增，写清「决策内容 / 理由 / 影响 / 验证」）。**已发布的决策条目不改写、不删除**。
- 改了**文件的增删移动** → 同步 [`bible/07_file_layout.md`](bible/07_file_layout.md)；改了**资源** → 同步 [`bible/11_assets.md`](bible/11_assets.md)。
- **提交前跑一遍冒烟测试**（见第 5 节），全绿再提交。
- **不要提交 `.godot/`**（引擎的导入与编辑器缓存）：仓库根的 `.gitignore` 已经忽略它。
- 提交信息写清「改了什么 + 为什么」；一次提交只做一件事。

## 5. 改完怎么验证

9 个无窗口冒烟测试，各自独立：

| 测试 | 覆盖什么 |
|---|---|
| `tests/main_menu_smoke.gd` | 主界面与按钮、**启动全屏** |
| `tests/map_screen_smoke.gd` | 地图界面、拉伸设置、画布恒为 1920×1080 |
| `tests/map_switch_smoke.gd` | 卷轴开合与地图切换 |
| `tests/role_select_smoke.gd` | 角色选择界面、云岚的内容、占位角色的回落 |
| `tests/in_game_smoke.gd` | **战斗场景静态布局**：16:9、地面与脚底贴地、玩家在左 / 敌群在右、多敌人（1/2/3/5/7 与 5 个实例）互不重叠不越界、中央战场无 HUD、HUD 位置与三态、手牌槽不压能量/奥义、污染值悬浮显示、以及"没接战斗逻辑" |
| `tests/enemy_library_smoke.gd` | 敌人交付机制（文件放进 `enemies/` 就能用） |
| `tests/esc_menu_smoke.gd` | ESC 菜单：开关、暂停、三个按钮 |
| `tests/card_piles_smoke.gd` | **牌堆机制的四条规则**（四堆、开局入堆、随机抽牌与弃牌堆回收、消耗本场不回堆、战斗结束归还卡组） |
| `tests/card_view_smoke.gd` | **卡面**：四层顺序、三区的位置与尺寸、名称与描述取卡的定义、按角色统一的外框与回退 |

一条命令跑全部：

```bash
# bash / zsh
for t in main_menu map_screen map_switch role_select in_game enemy_library esc_menu card_piles card_view; do
  godot --path . --headless --script "res://tests/${t}_smoke.gd" || break
done
```

```powershell
# PowerShell
foreach ($t in 'main_menu','map_screen','map_switch','role_select','in_game','enemy_library','esc_menu','card_piles','card_view') {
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
2. 往 `data/role_select_settings.tres` 的 `roles` 数组加一条 `RoleDefinition`，填 `role_id`、`display_name`、`pollution_max_text`、**`draw_count`（抽牌数）**、四段文案与四张贴图。
3. **不需要改脚本**——界面按配置渲染，切换是循环的。字段含义见 [`bible/14_roles.md`](bible/14_roles.md)。
4. 角色设定草案写在 `docs/setting/roles.md`（需求输入），定下来的值再同步进配置与 Bible。

### 加 / 改一只敌人

1. 在 `enemies/` 新建 `<敌人名>.gd`（小写英文文件名，**文件名即敌人名**）：

```gdscript
extends EnemyBehavior


func _init() -> void:
	display_name = "山魈"
	intent_names = PackedStringArray(["attack", "attack", "defend"])
	texture_path = ""   # 美术可选：放 assets/textures/enemies/<敌人名>.png 后填这里
```

2. 需要特殊行为就**重写四个阶段钩子**：`on_combat_start`、`on_enemy_turn_start`、`on_enemy_act`、`on_enemy_turn_end`——**别自创时机**。
3. **不要在敌人文件里写数值**（生命、伤害、层数）：数值属不变量 2，要进 `03_rules.md` 与 `data/`；文件里只写**意图的种类**。
4. 自检：`godot --path . --headless --script res://tools/list_enemies.gd`，应看到你的敌人名与 4 行回合记录。
5. 机制说明见 [`bible/10_enemy.md`](bible/10_enemy.md)；行为引擎是 `scripts/enemy_behavior.gd`（**不要改它**，改了会影响所有敌人）；示例见 `enemies/example.gd`。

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
- 代码入口：`CardPiles`（跨堆规则：`start_battle` / `draw` / `draw_up_to` / `play_card` / `discard_card` / `exhaust_card` / `discard_hand` / `end_battle`）、`CardPile`（单个牌堆）、`CardDefinition`（卡牌身份 + 插画）。字段与方法名见 [`bible/08_naming.md`](bible/08_naming.md)。
- 卡牌的**费用、类型、效果与数值都还没定**——动手前先看 [`bible/09_cards.md`](bible/09_cards.md) 的「待定」；定下来后按不变量 2 写进 [`bible/03_rules.md`](bible/03_rules.md) 与 `data/`。
- **加一张卡**：在 `data/cards/` 新建 `<card_id>.tres`（`CardDefinition`：`card_id`、`display_name`、`description`、`illustration_texture`），插画放 `assets/textures/cards/<role_id>/<card_id>.png` 且**尺寸必须是 196×119**（画布尺寸 = 显示尺寸）。**不要在卡牌资源里写数值字段**：效果的结构化字段还没定，数字暂时写在卡面描述文字里。已有样例见 `data/cards/hand_thunder.tres`（掌心雷，云岚）。
- 抽牌**是随机取**（不是"从顶上抽"），所以搬运弃牌堆时不需要真的打乱顺序。

### 加 / 改角色的数值（污染值上限、抽牌数、能量与进度）

- 数值都在**角色条目**里（`data/role_select_settings.tres` 的 `roles` 数组），**改数值不用改脚本**：`pollution_max_text`（污染值**上限**的显示文案）、`draw_count`（抽牌数）、`energy_name` / `progress_name`（叫法，云岚 = 「炁」/「进度」）、`starting_energy`、`energy_per_turn`、`progress_per_damage`、`progress_per_energy`。全是 **0 / 空 = 尚未设置**。
- 能量的**规则与挂点**见 [`bible/03_rules.md`](bible/03_rules.md) 与 [`bible/01_core_loop.md`](bible/01_core_loop.md)：开局给（战斗开始）、每回合回复（玩家回合的**回合开始阶段**）、伤害换进度（伤害结算时）。**别自己发明新时机**。
- 能量**怎么花**、有没有**上限**都还没定；局内也还没有能量 HUD（见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md)）。
- 云岚的卡牌机制是**注能 X**（见 [`bible/09_cards.md`](bible/09_cards.md)）；细节（是否消耗炁、判定挂在哪个阶段）仍未定。

### 加 / 改卡面（一张卡的图像）

- 卡面是组件 `Card.tscn` / `CardView`，**四层自下而上**：外框 `Frame` → 插画 `Illustration` → 名称 `Title` → 描述 `Description`。布局与外观**全在** `data/card_settings.tres`（卡面尺寸、三区坐标与尺寸、字号、颜色），别改脚本里的数字。
- **外框按角色统一**：一个角色的所有卡共用该角色的外框 `RoleDefinition.card_frame_texture`；留空时回落共用外框 `CardSettings.default_frame_texture`。**目前所有角色都留空、共用同一张**。
- **贴图尺寸必须等于显示尺寸**：外框贴图 = 卡面尺寸 220×320，插画贴图 = `get_illustration_rect()` = 196×119。贴图放 `assets/textures/cards/<role_id>/`（外框叫 `card_frame.png`，卡插画用 `<card_id>.png`）；共用外框与插画占位块直接放在 `assets/textures/cards/` 下。
- 外框贴图里画了**三样**：宣纸底、外框线、插画框线——插画因此填在框线**内侧**，换插画不用重画框。
- 卡面**不自带交互**（四层都 `MOUSE_FILTER_IGNORE`）；手牌区还没做，想单看卡面跑 `godot --path . --script res://tools/card_preview.gd`（截图输出到用户数据目录）。完整约定见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md) 的「卡面约定」。

### 改战斗场景的布局 / HUD

- 全部布局在 `data/in_game_settings.tres`（`InGameSettings`）：地面矩形、**玩家脚底中心点**（`character_foot`，注意是脚底不是左上角）、敌群区域与纵深参数、手牌区与占位卡槽、污染值面板、以及 HUD 元素数组 `hud_slots`。
- **要加一个 HUD 元素**：往 `hud_slots` 加一条 `HudSlotDefinition`（`slot_id` 即节点名、`group` 选 `HUDTopLeft` / `HUDTopRight` / `CardPiles` / `HandArea`、三态贴图、位置尺寸、`label_text` / `caption_text`）。**不用改脚本**。
- **人物必须脚底贴地**：用 `StandingSprite`（`scripts/standing_sprite.gd`），它把贴图底边压到 `foot_center.y`。别改成 `STRETCH_KEEP_ASPECT_CENTERED` 居中放置——那样脚底会随画布留白上下飘。
- **能量 / 奥义圆圈显示角色图案**：`RoleDefinition.energy_texture`（云岚 = `yunlan_energy.png`）/ `ultimate_texture`（`yunlan_ultimate.png`）。取图顺序是 **角色图案 → `InGameSettings.character_energy_texture` / `character_ultimate_texture`（暂定值）→ 元素自己的占位圆圈**。图案是单态贴图，状态靠 `modulate` 明暗；显示图案时会套 `assets/shaders/circular_mask.gdshader` 把白底方图裁成圆形。
- **多个敌人**：`InGame.set_enemies(textures)` 是唯一入口；排布算法在 `InGameSettings.enemy_layout()`（等分 + 前后错位 + 列宽限制贴图宽度）。
- **中央战场（400–1500 × 180–680）不放常驻 UI**，敌人身上**不放常驻血条**——两条都有断言。
- 布局规则见 [`bible/05_ui_hud.md`](bible/05_ui_hud.md) 的「战斗场景约定」；想直接看效果跑 `godot --path . --script res://tools/scene_preview.gd`（截图输出到用户数据目录）。
- **现在只做了静态布局**：回合循环、出牌、结算、牌堆计数都没有；手牌是占位槽，能量/奥义/牌堆/回合结束只是按钮。别把这些占位当成已实现。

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

- **可运行**：主界面、地图界面（含地图切换）、角色选择界面、ESC 菜单；**战斗场景有完整的静态布局**（背景、地面、玩家、多敌人占位、手牌占位槽、全部 HUD 元素就位）。
- **已定规则、有代码骨架**：牌堆机制（四个牌堆与流转规则，`scripts/card_piles.gd` 等三件 + `tests/card_piles_smoke.gd`）——**还没接进局内**。
- **已可用、还没接进局内**：**卡面**（`Card.tscn` + `CardView` + `data/card_settings.tres`）与**首张卡牌「掌心雷」**（`data/cards/hand_thunder.tres`，插画是占位样例的复制）——战斗场景的手牌区**目前还是占位卡槽**。
- **角色数值已齐、玩法还没实现**：云岚的污染值上限、抽牌数、能量（炁）与进度都进了角色条目，规则写在 [`bible/03_rules.md`](bible/03_rules.md)；**能量怎么花、上限多少仍未定**，局内也没有能量 HUD。- **已定规则、尚未实现**：局内的回合循环（8 个阶段）、出牌与结算、抽牌（**补到角色的「抽牌数」**）、污染值、敌人在局内上场。
- **明确待定**：卡牌的费用/类型/效果与数值、各角色的起始牌组、手牌上限、一关各阶段放哪些敌人、奇遇的形式、数值基线、同一阶段内的结算顺序、多敌人排布……详见各模块末尾的「待定」小节，以及 [`bible/99_decisions.md`](bible/99_decisions.md)。
