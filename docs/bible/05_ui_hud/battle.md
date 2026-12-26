# 战斗场景约定

战斗场景 = **局内界面**（`InGame`），是局外流程的**第四步**（见 [`../13_outer_flow.md`](../13_outer_flow.md)），由角色选择界面的「开始战斗」进入。本节依据设计文档《战斗场景 UI / HUD 布局说明》的验收标准。

- **战斗逻辑已接通**（`scripts/battle.gd`）：阶段循环、牌堆、能量、出牌与瞄准、敌人伤害和行动、玩家污染值 / 劳役 / 虚弱、敌人生命值 / 护盾、胜负判定与战斗结束善后。
- **仍未完成**：中央战场特效与伤害数字；当前敌人仍使用占位剪影，关卡阶段背景与地面已按当前关卡号 / 阶段号取图（缺图回退默认）。

> **实现进度（决策 #51–#52、#72–#74、#76–#77、#80、#82）**：阶段机、牌堆、手牌与瞄准已接通；炁在点卡前逐点提取，有目标卡成功释放或无目标卡实际打出时注入。
> 敌人行为由意图与数值资源共同驱动；污染值达到角色上限会判负，击败全部敌人判胜。
> 卡牌与炁图标在拿起、取消及释放时有对应动画。敌人名称与血条默认隐藏，悬停单个敌人显示；右上角按钮可切换全体显示。

## 区域与节点名

| 区域 | 节点 | 位置与尺寸（设计空间 1920×1080） |
|---|---|---|
| 阶段背景 | `Background` | 铺满整屏。取**关卡阶段背景**（见 [`../12_levels.md`](../12_levels.md)）；关卡与阶段还没在界面之间传递，现在由配置固定一张 |
| 地面 | `Ground` | `(0, 560) 1920×520`，**一路铺到屏幕底部**；贴图里画了远端边界线与**站立线**（世界坐标 y=770）。贴图按关卡阶段取名（`battle_ground_{关卡号}_{阶段号}.png`，现有 16 张），现在固定用 `0_1`。**顶部羽化**：`Ground` 挂 `assets/shaders/ground_feather.gdshader`，把最上面 `ground_feather_height`（设计空间像素，默认 90）做成渐变透明，消除地面与阶段背景之间一刀切的横向接缝；曲线与最顶边透明度也在 `InGameSettings` 里 |
| 战场容器 | `Battlefield` | 铺满整屏，只负责层级 |
| 玩家 | `Battlefield/Player` | **脚底中心** `(250, 770)`、落位框 `300×500`；贴图取自角色的 `ingame_texture` |
| 风像残影 | `Battlefield/PlayerClone` | 角色右侧的半透明立绘（复用当前角色 `ingame_texture`，位置 / 尺寸 / 透明度由 `InGameSettings.clone_shade_*` 配置）；头顶 `HealthBar` 显示名称「风像残影」与「生命 X/Y」（当前 / 最大来自 `Battle.clone_health` / `clone_max_health`）。残影生命 > 0 才显示，召唤 / 替玩家受伤 / 归零随 `player_status_changed` 刷新 |
| 敌群 | `Battlefield/Enemies/Enemy0…N` | 区域 `(1060, 446) 820×300`（脚底线 = 区域底边），单敌落位框上限 `264×396`（2026-12-26 整体放大 20%；决策 #299）；默认 3 个，前后错位；多敌人时按列宽缩小（4 个约 193×290、5 个约 151×227）；**只有两只敌人时左侧（index 0）额外上移 `enemy_two_left_rise = 70`（脚底 676）**，使名 / 血条 / 状态图标（底部 = 脚底 + 86）停在手牌区顶边 770 之上；每个敌人有 `Name` 与 `HealthBar` |
| 护盾特效 | `Battlefield/ShieldEffects` | 纯显示层，位于 `Enemies` 之后、`StatusEffects` 之前；`ShieldFxController` 按单位护盾值动态增删子节点（决策 #4） |
| 状态特效 | `Battlefield/StatusEffects` | 纯显示层，位于 `Enemies` 之后、`EffectsBack` 之前；`StatusFxController` 按状态动态增删子节点（决策 #267） |
| 左上角 | `HUD/HUDTopLeft/PollutionBadge` | `(24, 24) 372×140`：角色剪影 `(8, 38) 64×64` + **高对比度背景蒙版** `IconBackdrop`（圆形暗底 + 浅色描边，包住司南）+ **污染司南** `Sinan` `(80, 6) 128×128`（`SinanCompass`，见下「污染司南」）+ 「污染」`(216, 32)` 与**常显**的「当前 / 上限」`(216, 54) 30px` |
| 右上角 | `HUD/HUDTopRight/DeckButton`、`SettingsButton`、`EnemyHealthBarButton` | `(1680, 20)`、`(1760, 20)`、`(1840, 20)`，各 `64×64`，下方带短标签；**`DeckButton` 使用 `hud_deck_button.png`（从角色选择「卡组编辑」贴图裁出的卡牌图形，保留 64×64 与「卡组」标签），`SettingsButton` 使用齿轮图标 `hud_settings_button.png`**（单贴图 SmartButton，`EnemyHealthBarButton` 仍用 `hud_square_button_normal.png`）；点击 `DeckButton` 打开**开局卡组**只读查看弹层（决策 #265） |
| 敌人血条 | `Battlefield/Enemies/Enemy0…N/HealthBar` | 位于敌人贴图正下方并横向居中；红色填充左边缘固定，生命降低时从右侧缩短，中央显示当前 / 最大生命 |
| 敌人名称 | `Battlefield/Enemies/Enemy0…N/Name` | 位于血条正上方并居中；与对应血条同步显隐，文字来自敌人 `get_display_name()` |
| 左下角 | `HUD/CardPiles/DrawPile`、`DiscardPile` | `(20, 964)` / `(104, 964)`，各 `72×100`，间距 12，**贴住屏幕左下角**；点击打开该牌堆当前内容的只读查看弹层（决策 #265） |
| 右下角 | `HUD/CardPiles/ExhaustPile` | `(1828, 964) 72×100`，**单独放在屏幕右下角**（与抽牌 / 弃牌分居两侧）；点击打开该牌堆当前内容的只读查看弹层（决策 #265） |
| 手牌区 | `HUD/HandArea/HandCard0…N` | 区域 `(350, 770) 1220×310`；每张手牌一个 **`Card.tscn`** 实例，`scale = hand_card_scale`（0.8）后正好 `193.6×297.6`，底边留 12；卡框随 `Battle.card_display_mode()` 的当前阴阳切换，提取 / 退还时原地换框（决策 #287）。战斗没启动时退回占位卡槽 `Slot0…4` |
| 瞄准层 | `AimLayer`、`ExtractedEnergyLayer` | `AimLayer` 铺满整屏、位于 HUD 之上，承载选中卡、准星与伤害预览；最上层的 `ExtractedEnergyLayer` 显示炁图标且忽略鼠标输入。瞄准层仅在瞄准时可见 |
| 能量 | `HUD/HandArea/EnergyButton` | 当前 `(352,872) 118×118`；数值显示在按钮下方（云岚；一念在按钮正下方 `energy_form_caption_rect`），图案通常取 `RoleDefinition.energy_texture`，三态角色用形态解析（见下）。**无极**：同一按钮显示整条缓慢旋转的阴阳鱼（`energy.png` 已按 alpha 内容框裁掉透明留白并填满 512×512，显示时与其他角色同为 118×118 的可见大小；决策 #299），下方改用 5+5 圆点、不显示数字角标，`SecondaryEnergyButton` 隐藏；点击按画面上的红 / 深色分区判定阳 / 阴，透明角无效。**网瘾少年**：电量与回合电量两个普通能量按钮都显示，主按钮不旋转并显示数字角标；悬浮提示框按按钮的实际中心定位，不随旋转 / 悬浮缩放偏移。未瞄准时每次点击提取 1 点，图标环绕鼠标；选卡瞄准时图标改为围绕屏幕中心；瞄准中点击无效；`uses_energy = false` 的一念只显示觉醒百分比，点击 / 长按 / 双击不提取，tooltip 也不再写可用能量 |
| 第二种能量 | `HUD/HandArea/SecondaryEnergyButton` | 默认在主能量圆圈**左边** `(234, 872) 118×118`；只给**有两种能量**的角色用。**无极改成整条旋转阴阳鱼后它一直隐藏**（阴 / 阳都点主能量按钮，见下）；**网瘾少年**显示它并用数字角标显示「回合电量」；云岚下一直隐藏 |
| 被动卡 | `HUD/PassiveSlot`（内含 `Card`、`Hover`）、`HUD/PassiveState`、`HUD/PassiveDetail` | `(20, 776) 92×134`：当前卡组那张被动卡的缩略图（`Card.tscn` × `passive_card_scale` 0.36，约 87×134，槽内水平居中），落在角色贴图下沿与抽牌堆之间、与抽/弃牌堆同列；**没有被动卡时整个槽位隐藏**（不留空框）。缩略卡**只留卡名与外框**——0.36 缩放下描述文字不可读，`Description` 节点显式隐藏。卡正下方 `HUD/PassiveState` `(16, 914) 100×28` 显示短状态：断网重连 `N/3`、煞炁五劫 `N/5`、炁体源流 `+N/-M`；文本为空时这一行隐藏（**电子包浆 / 弹幕护体的层数已经是玩家侧状态图标，不重复显示**）。悬停时弹出 `HUD/PassiveDetail` `(104, 584) 242×372` 的 1:1 卡面 + 名称 / 卡面描述 / 当前数值提示（底边仍 956）。位置 / 缩放 / 字号 / 颜色在 `InGameSettings.passive_*`；短状态与详细文案分别由 `Battle.passive_state_text()` / `Battle.passive_detail_text()` 给（决策 #259） |
| 秘技 | `HUD/HandArea/UltimateButton` | `(1450,872) 118×118`，圆圈里是**当前角色已选择的秘技图案**（从 `GameSession.selected_ultimate_for(role)` 读取其 `UltimateDefinition.ultimate_texture`） |
| 回合结束 | `HUD/HandArea/EndTurnButton` | `(1610, 820) 288×112`：新木板匾额底图 `hud_end_turn_normal.png`（单贴图，图上不带字），文字「第 N 回合结束」由 `Label` 叠加（`label_rect = Rect2(24, 16, 240, 80)`、字号 32）并跟着 `Battle.round_number` 变；按钮中心 x=1754 与弃牌阶段确认按钮对齐；在消耗牌堆**上方**，两者同处右下角但不相撞。**已接战斗逻辑**：点击 → `Battle.end_turn()` |

## 卡组 / 牌堆查看弹层（决策 #265）

点击右上角「卡组」按钮或三个牌堆（`DrawPile` / `DiscardPile` / `ExhaustPile`）会弹出只读的 **`CardCollectionViewer`**（`scenes/CardCollectionViewer.tscn`、`scripts/card_collection_viewer.gd`，按需挂在 `InGame` 最上层，关闭即释放；空闲时不在 `InGame` 子节点里）：

- **来源与内容**：「卡组」展示 `Battle.opening_deck_cards`——开战时带入的整套牌，**被动卡置首**、其后是按张数展开的主动卡（同卡多张显示多张，顺序同卡组条目）；卡组快照不受战斗中抽牌 / 弃牌 / 进化影响。三个牌堆展示**点击那一刻**该牌堆 `get_cards()` 的当前牌（`piles.draw_pile` / `discard_pile` / `exhaust_pile`）。界面里**只有卡牌展示**：没有选择标记、计数文案与确定 / 取消，只有一个「关闭」按钮。
- **版式**：`CardCollectionViewerSettings`（`data/card_collection_viewer_settings.tres`）引用 `DeckEditorSettings`，复用卡组编辑页的面板贴图与 `panel_rect`、`CardViewport` / `CardContent`、5 列居中网格（单卡 `242×372`）、`Card.tscn` 卡面与滚动条（滚轮 + 拖拽滑块 / 点击轨道）；卡面外框由 `InGame` 传入的 `frame_state_for_card` 解析（战斗内按当前阴阳取 `yin` / `yang` / `neutral`，缺省才按固有 `frame_state()`，决策 #287）；描述取 `description_short`（为空时回落 `description`）。标题 `TitleLabel` 在面板顶部，文案按 `title_template` 拼上来源名与张数（`InGameSettings.deck_viewer_title` / `draw_pile_viewer_title` / `discard_pile_viewer_title` / `exhaust_pile_viewer_title`，如「抽牌堆（6 张）」）。**空牌堆也弹出**：标题显示「0 张」，视口中央显示 `EmptyHint`（`empty_text`）。
- **交互与遮挡**：`Backdrop` 是铺满整屏的压暗 `ColorRect`（`mouse_filter = STOP`），挡住下层 HUD 与出牌；`Panel` 也 `STOP`，面板内点击不关闭。点面板外空白遮罩、点 `CloseButton`、按 Esc（`ui_cancel`）都能关闭；查看器在 `_input` 里先处理 `ui_cancel` 并 `set_input_as_handled()`，不会同时打开 `EscMenu`；弹层打开时 `InGame._input` 直接返回，屏蔽瞄准 / 出牌 / 开发控制台等局内输入。**不暂停战斗**（不碰 `get_tree().paused`），展示的是打开时的快照。
- **节点**：`CardCollectionViewer`、`Backdrop`、`Panel`、`TitleLabel`、`CardViewport`、`CardContent`、`ScrollTrack`、`TrackTexture`、`ScrollThumb`、`EmptyHint`、`CloseButton`、动态卡牌 `Card0…N`（每个是一张 `Card.tscn` 的 `CardView`）。战斗未开始（`phase == NOT_STARTED`）时点击按钮不弹；已打开时忽略再次点击。

## 布局规则

- **16:9 靠"画布恒为 1920×1080"实现**，沿用 [共通设计空间规则](../05_ui_hud.md#设计空间与拉伸策略)：全部坐标是**绝对坐标**，`canvas_items` + `keep` 负责等比缩放，非 16:9 时加黑边而不是让元素错位。**`HUDTopLeft` / `HUDTopRight` / `CardPiles` / `HandArea` / `Battlefield` / `Enemies` 是组织层级用的容器，不承担比例换算**——它们的坐标就是子元素的绝对坐标。
- **人物必须脚底贴地**：`StandingSprite`（`scripts/standing_sprite.gd`）按贴图比例算出显示尺寸，再把**底边压到脚底线上**、横向居中。不能用 `STRETCH_KEEP_ASPECT_CENTERED`——那是居中放置，脚底会随画布留白上下飘。判断标准是显示矩形的底边恰等于配置的脚底 y。
- **中央战场（`400–1500 × 180–680`）不放常驻 UI**：所有 HUD 元素的矩形都不得与它相交（有断言）。敌人**本体**可以探进这块区域——它是玩法对象，不是 UI。
- **左下角是被动卡与牌堆的地盘**：抽/弃牌堆贴住左下角，被动卡槽 `HUD/PassiveSlot` 就在它们正上方、同一列（决策 #259）。改这块时要先看 `x 20–112 / y 776–960` 是否已被占；这台位置也是角色贴图（下沿 y=770）与抽牌堆之间的唯一空档。要看实际样子可以用 `godot --path . --script res://tools/passive_slot_preview.gd` 直接出一张整屏图（**必须先 `show_role()` 再 `start_battle()`**，漏了卡面会回落到兜底宣纸卡面）。
- **敌群支持多个**：`InGame.set_enemies(textures)` 是唯一入口，数量由调用方决定；排布见 `InGameSettings.enemy_layout()`——横向等分、偶数位站前排、奇数位后退一层（脚底抬高 `enemy_depth_rise`、整体缩 `enemy_depth_scale`），并且**列宽同时是该列贴图的宽度上限**（只压缩列宽而不缩贴图，人一多就会互相压住）。默认数量在配置里（`enemy_default_count`）。
- **敌人名称与血条按需显示**：平时隐藏；鼠标悬停存活敌人本体时显示其名称、血条与状态图标，本体至名称、血条和可见状态图标的悬停区域连续衔接，离开整体区域后隐藏。右上角 `EnemyHealthBarButton` 可切换全体存活敌人的名称、血条与状态图标。敌人死亡后本体、名称与血条都隐藏。血条读取 `BattleEnemyState.health` 与 `EnemyCombatDefinition.max_health`。
- **玩家状态图标竖排在角色左侧、从上到下**（决策 #108）：有状态时常驻，图标列左沿距角色左沿 `player_status_side_gap`（12px）、顶端距角色顶部 `player_status_vertical_gap`（8px），行距 `status_icon_gap`（6px）；状态图标 `48×48`、角标字号 `status_count_font_size`（20），玩家与敌人共用同一尺寸（决策 #268）；每个图标后加圆角深色底衬 + 细描边（`status_icon_backdrop_*`），角标用暖金 `#FFD966` + 深色描边。顺序固定为 劳役 → 虚弱 → 流血 → 护盾 → 力量 → 敏捷 → 阴阳 → 五行 → 伤害减免 → 炁行丹田 → 万炁归元 → 能量枯竭 → 炁体源流·攻 → 炁体源流·防 → 煞炁五劫（先负面、后正面、被动最末；阴阳 / 五行只在无极这种有两种能量的角色身上出现，且**按当前状态换图标**：阴 / 阳各一张，金木水火土各一张，悬停提示也随之显示当前那一种）。**敌人状态图标**位于血条下方，与名称 / 血条同步显隐；当前显示流血、灼烧、数值降低、护盾与眩晕。图标右下角显示层数 / 百分比；**悬停时不再用系统 tooltip**，而是在图标旁弹出**圆角矩形**（决策 #139）：上方居中显示较大的状态名，下方左对齐显示 `docs/setting/states.md` 里的简介，尺寸与配色由 `InGameSettings.status_tip_*` 配置。状态分类由 `CombatIndicatorDefinition.Category` 标记。敌人状态图标层级高于悬浮手牌（`z_index=2`，悬浮手牌为 1），不会被手牌遮住；仍低于状态提示 / 秘技 / 控制台等高层。

- **敌人的悬浮框已移除**（决策 #139）：敌人本体、意图、角色污染面板都不再设置 `tooltip_text`，避免系统自带的矩形文字框与自定义提示打架；按钮类 HUD（回合结束 / 能量 / 秘技 / 确认）仍保留系统 tooltip。
- **敌人意图图标**：位于存活敌人头顶中央，独立于血条显隐；类别包括**攻击、防御、施加 buff、施加 debuff、眩晕**（另有一格「待定」留给未归类意图，决策 #122）。右下角显示对应数值：攻击显示结算后的每段伤害，多段格式为 `（伤害*段数）`；防御显示护盾量，buff / debuff 显示意图层数。**眩晕意图覆盖原本的行动意图图标**，不显示行动数值。悬停提示显示意图名称与描述；眩晕简介取自状态设定。图标定义与尺寸、间距、数字样式由 `InGameSettings` 配置。攻击数值走 `enemy_intent_damage_per_hit()` → `_enemy_damage_after_modifiers()`，属性降低 / 减伤生效后即时重算并刷新；`Value` 按文本最小尺寸自动量宽并保持右下对齐，多段格式（如「（8*3）」）向左伸展，不会被右侧附加意图图标遮住（98 #1）。**层级**：意图节点 `z_index = 0`（决策 #306）——同 z 时按树序仍在敌人立绘之后、头顶位置不变，但不再盖住 z=0 的 HUD / 瞄准卡 / 选卡覆盖层。**0 伤害隐藏**（决策 #306）：`Value` 文本为空（攻击伤害被压到 0、或非攻击意图）时显式 `visible = false`，不显示 0 也不留旧数字。
- **三个牌堆是小型图标**（`72×100`），不展开成大面板：**抽牌 + 弃牌贴住屏幕左下角**（彼此间距 12px），**消耗牌堆单独放在屏幕右下角**。三个都**贴屏幕底部**（底边留 16px），不要悬在手牌中间的高度。它们的**短标签画在图标上方**——放到下面会被屏幕底边裁掉。
- **右下角有两个元素**：回合结束按钮在消耗牌堆**正上方**（两者不相撞，中间留出短标签的高度）。
- **能量与秘技是小圆圈**（`118×118`，正方形画布上的圆），不许变成矩形大面板。
  - `UltimateButton` 在玩家出牌阶段调用 `Battle.activate_ultimate()`；角色说明与按钮提示来自 `RoleDefinition.ultimate_*`。能量提示同时显示当前临时炁，临时炁在玩家回合结束时清除。全屏特写由 `UltimateDefinition.ultimate_art` 驱动，当前 8 个秘技均有特写（决策 #290）。秘技圆钮的系统 tooltip 由 `_ultimate_dynamic_tooltip()` 生成，并经 `_wrap_ultimate_tooltip()` 按最多 28 字切行（优先在标点处断行）；系统 tooltip 的 Label 不自动换行，不切行时「解封条件」会被屏幕裁掉（98 #1）。`once_per_battle` 秘技用完后按钮禁用、角标显示「已用」，tooltip 追加「本场已使用，无法再次使用。」（决策 #324）。
  - **无极的阴 / 阳两池**：只显示 `EnergyButton` 一条旋转整鱼，`SecondaryEnergyButton` 隐藏；两池**分开计数**，点击 / 长按 / 双击 / 右键都按阴阳鱼落点只操作对应那一池。**网瘾少年的电量 / 回合电量**不是阴阳整鱼：两个普通能量按钮都显示，主按钮静止并显示数字角标。**只有一个能量的角色（云岚）时第二个圆圈一直隐藏**（`Battle.has_secondary_energy()` 决定），主能量仍是完整圆圈。
- **能量与秘技显示"角色图案"**：两个圆圈里的图案不是固定的占位图，而是**当前角色的** `energy_texture` / `ultimate_texture`（见 [`../14_roles.md`](../14_roles.md)），由 `HudSlotDefinition.role_icon`（`ULTIMATE` / `ENERGY`）声明，`InGame.show_role()` 时替换。取图顺序：**角色图案 → 配置里的暂定图案（`InGameSettings.character_energy_texture` / `character_ultimate_texture`）→ 该元素自己的占位圆圈贴图（只取 `texture_normal`）**。无极只显示一个 `EnergyButton`，直接取 `energy_texture` 整鱼；旧的两半 `energy_pair_halves` 已停用。
  - 角色图案是**单态贴图**，按钮只设 `texture_normal`，**悬停 / 按下的反馈靠 `modulate` 明暗**（`hud_icon_hover_modulate` / `hud_icon_pressed_modulate`；`SmartButton` 的亮度设 `1.0` 避免叠加），与角色选择界面的秘技按钮同一套做法。禁用时角色图案按钮只给**图标区域**盖 `DisabledMask`（`icon_disabled_overlay_color`），不压暗下方计数文字；`SmartButton` 的禁用亮度补偿设 `1.0`。
  - 角色图案若是**白底方图**，直接贴上去会盖出一个白方块，所以显示图案时套一层**圆形遮罩**（`assets/shaders/circular_mask.gdshader`）；无极整鱼贴图自带透明底时不套（`material = null`），回落到占位圆圈时也不套。遮罩只作用于贴图，不影响圆圈下方的数值 / 短标签。
- **两个圆圈靠向中间**：它们在手牌区**内侧**、紧贴手牌块两端（各留 18px），并**关于屏幕中线对称**——比贴在屏幕两侧更紧凑，也仍然不压住手牌。
- **无极的整鱼能量按钮（现状）**：单按钮旋转整鱼，`energy_texture` 取整条画面；左键单击提取 1 点、按住连续、双击取空落点那一池；右键单击退回 1 点、按住连续、双击退回落点那一池。**未瞄准时在场景空白处右键一次退回两池全部**；瞄准中右键只取消瞄准、保留已提取炁；指针在能量按钮上时右键交给按钮按池处理。能量点按当前画面红 / 深色分区判定阳 / 阴，透明角点击无效，白 / 金高光由近到远采样红 / 暗区兜底。两池上限各 `5`（`energy_max` / `secondary_energy_max`），下方圆点按上限生成 5+5；无「阴阳无极」时两池仍不能同时提取（决策 #137）。已提取图标按 kind 换成 `energy_kind_textures` 的阴 / 阳全图。
- **手牌区不压人物、不盖能量与秘技圆圈**：卡槽排在 `hand_area_rect` **去掉左右各 `hand_area_side_reserve`（140px）之后的中间段**里横向居中，数量多时自动收紧间距（可以变成负值 = 叠牌），**永远不盖住左下角能量圆圈与右下角秘技圆圈**（决策 #123）。能量与秘技按钮已放大到 **118×118**（决策 #151），所以左右留白由 112 提到 140。
- **悬浮手牌时邻居向外让开**（决策 #137）：鼠标停在哪张手牌上，它就上浮并**提到最上层**，左右两侧的卡各自向边上平移（位移量 = 当前叠牌的遮挡宽度，封顶 96px，且不越过手牌带两端），移出后所有卡回到基准位置；位移用 0.12s 补间。
- **无极的手牌描述按当前要打出的那一路显示**（决策 #137）：有已提取能量就按提取的种类（阴 / 阳 / 阴阳），没提取就按玩家当前的阴阳状态；云岚的卡始终显示唯一的一条描述。
- **「能量枯竭」用满时手牌整体压淡**：角色配了出牌数（`RoleDefinition.max_cards_per_turn`，云岚与无极都是 3）就会常驻这个状态，本回合打满之后所有手牌按 `disabled_modulate` 压淡并**点不动**；「回合结束」仍然可点，下一回合开始（层数恢复为出牌数）手牌恢复原亮度。状态图标显示在玩家身上的状态行里，层数 = 还能打几张牌（决策 #105）。
- **HUD 元素由配置驱动**：`InGameSettings.hud_slots` 是 `HudSlotDefinition` 数组（`slot_id` 即节点名、单张贴图（`texture_normal`；`texture_hover` / `texture_pressed` 字段保留但不再赋给按钮，悬停 / 按下由 `SmartButton` 程序化表态，见 [`../05_ui_hud.md`](../05_ui_hud.md#按钮交互规范)）、位置尺寸、内部文字、下方短标签、`dimmed`、`opens_esc_menu`）。纯显示元素只改配置即可；需要交互行为的按钮还须在 `InGame` 接线。敌人血条的外观参数由 `enemy_health_bar_*` 配置。
- **纯显示节点一律 `MOUSE_FILTER_IGNORE`**：背景、地面、容器、人物、敌人血条及其子节点、占位手牌槽都不吃鼠标；存活敌人本体接收鼠标以支持目标交互与悬浮提示；只有按钮处理 HUD 输入（污染值面板改成常显后也放行鼠标）。
- **左上角污染值面板里的角色剪影跟着角色走**：取 `RoleDefinition.silhouette_texture`，角色没给（占位角色）才回落到 `InGameSettings.pollution_silhouette_texture`（决策 #116）。
- **按钮的 `modulate` 只能由状态推导，不许零散赋值**：唯一入口是 `InGame._refresh_icon_modulate()`，输入只有三个——`disabled`（普通按钮按 `disabled_modulate`；角色图案按钮改用 `DisabledMask` 只压图标，计数文字保持高对比）、是否显示角色图案（是则按绘制状态叠悬停 / 按下明暗）、弃牌阶段是否压暗；由 `_refresh_hud_button_tints()` 在「禁用状态变化」与「压暗开关切换」两处统一调用。**悬停 / 按下的普通反馈不写这里**：普通按钮由 `SmartButton` 的 `self_modulate` 负责（见 [`../05_ui_hud.md`](../05_ui_hud.md#按钮交互规范)）。
  - 「回合结束」等普通按钮的悬停 / 按下由 `SmartButton` 用缩放 + `self_modulate` 表态，不再往 `modulate` 写悬停灰；只有角色图案按钮（能量 / 秘技）的明暗仍走 `modulate`，且把 `SmartButton` 的亮度设 `1.0` 避免叠加。
  - 离开弃牌阶段时压暗必须**无条件重新赋值**（不做「状态没变就早退」）：一旦某条路径漏了复位，按钮会停在弃牌阶段的灰上。
- **灰（禁用）按钮必须说明「为什么点不了」**，两层提示：
  - 立刻能看到的压淡（`disabled_modulate` / `start_battle_disabled_modulate`）——按钮已无三态贴图，`SmartButton` 会自动降饱和 + 半透明；业务代码若再用 `modulate` 压过，组件只补 alpha、不重复压 RGB。
  - 鼠标悬浮时按钮**主文字下方**的一行小字，用 `ButtonHint`（`scripts/button_hint.gd`）挂一个 `Hint` 子 `Label`（`mouse_filter = IGNORE`），只在**禁用**时显示；文案来自配置（`end_turn_disabled_hint_text` 等），要写清缺什么，而不是重复 tooltip。
- **绘制顺序**：背景 → 地面 → 战场（人物）→ HUD → 瞄准层（`AimLayer`）→ 炁图标层（`ExtractedEnergyLayer`）→ 弃牌层（`DiscardLayer`）→ 卡牌飞行层（`CardFlightLayer`，z=50）→ 卡牌打出特效层（`CardPlayFxLayer`，z=60）→ 秘技全屏特写层（`UltimatePlayFxLayer`，z=65）→ 选卡覆盖层（`CardChoiceLayer`，z=70，按需）→ 开发者控制台（`DevConsole`，z=80，按需）。手牌压在敌人脚部之上，是为了保证卡牌**可读、可点**——设计文档的层级说明（"人物与敌人 > 当前手牌 > …"）按**视觉优先级**理解，不是渲染顺序。
- **角色的局内贴图来源**：`RoleDefinition.ingame_texture` 是普通态；配置了 `ingame_form_textures` 的三态角色通过 `ingame_texture_for_form(Battle.current_form_id())` 取当前形态（缺失回落到 `ingame_texture`）。配置里的 `character_texture` 仍是**暂定值**——「角色选择界面的结果」传进局内后改用 `InGame.show_role(role)` 按所选角色取图。
- **关卡与阶段的传递同样未接**：`background_texture` 现在固定指向第 0 关第 1 阶段的背景。

## 一念三态外观与能量轨道（决策 #286）

- **形态判定**：`Battle.current_form_id()` 只读 `RoleDefinition.form_awakening_percent` 与路线；一念 50% 前返回 `default`，达到 50% 后返回 `god` / `demon`，100% 仍保持路线形态。形态只影响视觉，不改觉醒、卡牌或伤害。
- **立绘**：`InGame._refresh_role_form_visuals()` 缓存 `role_id:form_id`，变化时按 `ingame_texture_for_form()` 换立绘，沿用 `StandingSprite` 的脚底对齐；普通态保留 `yinian_ingame.png`，神 / 魔态用 `yinian_ingame_{god,demon}.png`（600×1000）。
- **能量**：主图取 `energy_texture_for_form()`：普通为 `yinian_energy.png`；神 / 魔态为 `yinian_energy_{god,demon}.png`。神 / 魔态另在 `EnergyButton` 下创建 `EnergyFormOrbit` 层（index 0，在计数文字之下），按 `energy_orbit_count = 3` 放三个 `EnergyFormOrbitIcon0…2`；节点和图标均 `MOUSE_FILTER_IGNORE`、`use_parent_material = false`，不参与点击 / 提取手势。图标自身保持竖直，只绕按钮中心公转；参数为 `energy_form_orbit_icon_size`（32×32）、`energy_form_orbit_radius`（60）、`energy_form_orbit_degrees_per_second`（24°/秒），悬停主能量按钮时暂停。
- **角标**：带形态的角色使用 `energy_form_caption_rect`（`(0,140) 118×32`），把觉醒百分比放到按钮正下方，避让三颗卫星。
- **状态标签**：`_refresh_player_status_icons()` 只在 `current_form_id()` 为 `god` / `demon` 时追加 `shenhua` / `mohua`；普通态不显示。
- **清理**：普通态、换角色、清空角色或无形态配置时清掉轨道层并断开悬停连接；Wuji 的整鱼旋转、5+5 圆点、提取能量轨道走各自旧逻辑，不复用新字段。
- **测试**：`tests/yinian_form_visual_smoke.gd`（资源、49/50/100 判定、真实场景 50% 切换、三个卫星、悬停暂停、换角色清理）、`tests/card_view_smoke.gd`（三张无极 242×372 卡面、五层结构与字号）与 `tests/wuji_card_state_smoke.gd`（当前阴阳联动、真实局内换框、局内弹层与局外静态）。
## 污染司南

左上角徽章里的污染值是一条**司南**（司南圆盘 + 司南柄）：`scripts/sinan_compass.gd`（`SinanCompass`），
参数在 `data/sinan_compass_settings.tres`（`SinanCompassSettings`）；贴图 `assets/textures/ui_hud/sinan_disc.png` / `sinan_handle.png`（决策 #308）。
需求（2026-12-26）：用司南圆盘替代污染值图标，司南柄在圆盘上缓慢旋转；局内司南柄随污染值百分比旋转，角度 = 360° × 当前污染 / 上限；司南盘镂空部分为白色，扫过部分变成黑色。

- **局内**：`PollutionBadge/Sinan`（128×128，`pollution_sinan_size`）——`set_pollution(current, max)` 后 `handle_angle_degrees = 基准角(−90°) + 360° × ratio`；`_draw()` 先画白色镂空圆（半径 = 半宽 × `hollow_outer_ratio` 0.62），再从基准角顺时针把已扫过的扇区涂黑（`swept_color`），随后盖圆盘贴图（镂空透明）、最后画绕圆心旋转的司南柄（`handle_base_angle_degrees = −90°`，贴图默认朝右）。**不自动旋转**。
- **局外**：角色选择的 `DescriptionPanel/PollutionIcon`（96×96，`pollution_icon_size`，决策 #308 从 76×76 放大）同一套 `SinanCompass`，`set_sweep_enabled(false)` 不画黑扇区，`set_auto_spin(true)` 以 `auto_spin_degrees_per_second`（18°/秒）缓慢自转。
- **高对比度背景蒙版**：局内 `PollutionBadge/IconBackdrop`（圆形暗底 `pollution_icon_backdrop_color` + 浅色描边，比司南每边大 `pollution_icon_backdrop_padding`），把司南从战场背景里托出来。
- **放大所有污染值图标**（决策 #308）：局内 96→128、角色选择 76→96。
- **数字常显**：`Value` 一直显示「当前 / 上限」；徽章不吃鼠标（`MOUSE_FILTER_IGNORE`）。
- **清理**：原程序化灵核（`PollutionOrb` / `pollution_orb.gdshader` / `pollution_orb_settings.tres` / `PollutionOrb.tscn`）已随决策 #308 被司南替换并删除。

## 敌人受击表现（只对小怪）

需求来自「敌人受击表现程序设计」（2026-12-08）：不新增美术资源、不改战斗逻辑、纯程序化。**只有小怪**（关卡阶段 1、2）；
精英（阶段 3）与领主（阶段 5）不做。门控在 `InGame._hit_feedback_enabled()`（`RunSession.current_stage_number() <= 2`）——
「小怪 / 精英」是关卡阶段的信息，不是敌人属性，所以不写在敌人身上。

实现：`scripts/enemy_hit_feedback.gd`（`class_name EnemyHitFeedback`）挂在每个 `Enemy%d` 下（节点名 `HitFeedback`），
由 `InGame._create_enemy_nodes()` 创建、`Battle.enemy_hit_visual` 信号在命中时触发（`InGame._on_enemy_hit_visual()`；**不再**由伤害数字队列触发）；
四种效果同时开始、各自衰减，总计 `0.32` 秒：

| 效果 | 做法 | 默认时长 |
|---|---|---|
| 闪白 | `assets/shaders/enemy_hit_flash.gdshader` 把贴图 rgb 插值到纯色、**保留原 alpha**（透明区不会变白方块） | 峰值保持 40ms + 衰减 100ms |
| 震动 | **只做水平**位移，往复 3 次 | 130ms |
| 后仰 | 以脚底为轴旋转，方向**背离玩家** | 60ms 到峰值，240ms 回正 |
| 压缩 | 以脚底为轴纵向受压（默认压到 94%） | 50ms 到最低点，120ms 回正 |

- **受击停顿是「视觉停顿」**：闪白在峰值停留 40ms，**不修改 `Engine.time_scale`**，也不延迟伤害数字。
- **只动视觉**：动画结束把 position / rotation / scale / 材质参数全部写回基准；每帧基准都从「脚底中心」重新计算（与 `StandingSprite.apply_layout()` 同一算法），连续命中不漂移。
- **血条 / 名称 / 状态图标 / 意图框不动**：它们是敌人节点的子节点，做反向补偿（位移 + 反向旋转 + 反向缩放），屏幕上保持原位（有测试断言 `get_global_rect()` 不变）。
- **格挡命中更轻**：冷白、55% 强度、不震动、后仰与压缩各减半。
- 参数都在 `data/in_game_settings.tres` 的「敌人受击表现」组；逐怪可在 `EnemyBehavior` 的 `hit_shake_pixels` / `hit_recoil_degrees` / `hit_squash_amount` 覆盖（`-1` = 用全局）。
- 测试：`tests/enemy_hit_feedback_smoke.gd`；决策见 [`../98_branch_decisions.md`](../98_branch_decisions.md)。

## 灵炁命中特效（第一阶段，只对小怪）

需求来自「小怪受击特效实施决策确认」（2026-12-13）。**只有小怪**，与上一节的闪白 / 震动共用同一个门控
（`InGame._hit_feedback_enabled()`，阶段 1、2）；素材缺失时用程序化占位，不伪造美术完成。

- **触发只走一个信号**：`Battle._damage_enemy()` 每次结算最多发一次 `enemy_hit_visual(index, amount, absorbed, health_loss, hit_index, hit_total)`。
  毒 / 灼烧 / 流血 / 旱兆等由敌人回合或状态结算的伤害**不发**该信号；多段攻击在循环里带 `hit_index` / `hit_total`，不靠时间间隔猜连击。
- **分档**（`InGame._hit_visual_tier()`，阈值 `InGameSettings.enemy_hit_heavy_damage_threshold` 默认 12）：
  `hit_total > 1` → 连击；`amount >= 阈值` → 重击；完全被护盾吸收（`health_loss == 0` 且 `absorbed > 0`）→ 护盾吸收；其余 → 普通。
- **层级**：`Battlefield` 内、`Enemies` 之后、HUD 之前新增 `EffectsBack` 与 `EffectsFront` 两个 `Node2D`。
  敌人是 `Control`，特效是 `Node2D`，坐标经 `EffectsFront.get_global_transform().affine_inverse()` 转局部；命中点 = 敌人矩形
  朝玩家一侧 `point_side_ratio` 宽、`point_height_ratio` 高的位置 + 抖动，方向由命中点指向玩家中心。
- **元素**：灵炁流带（`Sprite2D` + `assets/shaders/hit_ribbon_flow.gdshader`，后景）、光丝（前景 additive）、
  光尘（`CPUParticles2D` `one_shot`，后景）、光珠（前景 additive）、冲击波（前景 additive）。不使用 2D HDR 辉光，
  亮度靠**预模糊素材 + `CanvasItemMaterial.BLEND_MODE_ADD`** 叠出来。
- **一敌一控制器**：`EnemyHitFx` 每只敌人最多一个，命中时重启时间轴；同一敌人最多同时存在 `max_groups_per_enemy`（默认 2）组，
  超出清最旧一组；粒子上限靠 `CPUParticles2D.amount` 与组数上限共同约束，不无限累积。
- **清理**：敌人死亡（`_retire_hit_fx`，控制器播完自释放）、`set_enemy_states()` 重建、退出战斗、控制器离开场景树，
  四条路径都会释放节点；控制器 `_exit_tree()` 兜底。
- **只动视觉**：特效不写 `enemy_state`、不改站位 / 碰撞 / 血量 / 护盾 / 意图。
- 参数：`data/enemy_hit_fx_settings.tres`（素材引用、颜色、四档 `EnemyHitFxTier`）；重击 / 连击幅度在 `InGameSettings`。
- 预览：`scenes/EnemyHitFxPreview.tscn`，**只在 Debug 构建**可用（`OS.is_debug_build()`），按 1/2/3/4 播普通 / 重击 / 连击 / 护盾吸收，R 清空。
- 测试：`tests/enemy_hit_visual_smoke.gd`（触发次数、分档、多段、清理、不改战斗数据）；视觉观感只能人工看，headless 不宣称已验证观感。

## 状态特效（决策 #267）

素材来自 `D:\Program Files (x86)\godot\山海伏魔录_素材原件\待加入\特效`；只做视觉，不改战斗数值、不暂停、不占输入。

- **入口与层级**：`Battlefield/StatusEffects` 位于 `Enemies` 之后、`EffectsBack` 之前。特效由 `StatusFxController`（`scripts/status_fx_controller.gd`，`InGame` 持有，`_process` 每帧 `tick()`）直接放到该层，**不挂在 `StandingSprite` 下**，因此敌人受击反馈的震动 / 后仰 / 压缩不会带着状态特效一起动。
- **持续状态（状态存在期间常驻循环，归零即收起）**：`poison` → 中毒、`bleed` → 流血、`burn` → 灼烧、`weak` → 虚弱、`attribute_buff` → 属性增幅。玩家与所有存活敌人都生效，不做小怪门控。
- **回血（一次性）**：`InGame._on_combat_number` 收到 `kind == "heal"` 且 `target == "player"` 时调用 `play_heal()`，在玩家脚底播放；重复回血复用同一节点并重置计时，`heal_duration` 后释放。敌人回血目前没有 `combat_number("heal")` 信号，本期不显示。
- **惊雷启蛰的感电特效**：`thunder_dormancy` 状态已绑定 `status_shock_fx.gd`（`spark_electric.png`）；工程没有单独名为「感电」的状态。状态存在期间循环、移除即收起（98 #1）。
- **位置与缩放**：锚点取 `StandingSprite.foot_center`（`BODY_CENTER` 模式预留给居中特效）；缩放 = `StandingSprite.size.y / reference_body_height × scale_multiplier`，夹在 `min_scale`～`max_scale`；每帧刷新，角色换图 / 敌人重建后自动跟随。
- **流血降级**：素材未提供 `wound.png`；`status_bleed_fx.gd` 在贴图不存在时不加载，`data/status_fx_settings.tres` 用 `parameter_overrides = {"show_wound": false}` 关闭伤口贴图，仅保留血滴。血珠 / 高光 / 血池半径已提为 `drop_radius` / `drop_highlight_radius` / `pool_radius` 三个导出参数，配置取 `2.4 / 0.7 / 2.8`，全局 `min_scale` 0.5 → 0.3，让小体型敌人的流血特效不再显得过大（98 #1）。
- **配置**：`data/status_fx_settings.tres`（总开关、基准身高、缩放上下限、`bindings`、回血脚本与时长）；单条绑定见 `StatusFxBinding`（`status_id` / `effect_script` / `anchor_mode` / `scale_multiplier` / `parameter_overrides`）。特效内部参数保持各脚本 `@export`，需要微调时走 `parameter_overrides`。
- **清理与边界**：状态归零、敌人死亡 / 不可见 / 重建、战斗结束（`FINISHED`）、`start_battle()` 重新开局、`_exit_tree()` 都会释放节点；`enabled = false` 时先清空已有节点；无战斗时不生成节点。
- **测试**：`tests/status_fx_smoke.gd`（配置、映射、锚点 / 缩放、状态归零、死亡 / 结束清理、回血复用与释放、关闭开关）；观感已用临时预览脚本截 `status_fx_preview.png` / `status_fx_preview_heal.png` 人工核对（脚本已删除）。

## 护盾特效（决策 #4）

护盾值大于 0 时在单位身上常驻显示对应风格的能量罩，归零时淡出释放。只做视觉，不改护盾数值、不暂停、不占输入。

- **入口与层级**：`Battlefield/ShieldEffects` 位于 `Enemies` 之后、`StatusEffects` 之前；`InGame` 持有 `ShieldFxController`（`scripts/shield_fx_controller.gd`），每帧 `tick()`，不挂在 `StandingSprite` 下，避免受击震动带着护盾一起动。
- **风格映射**（`data/shield_fx_settings.tres` / `ShieldFxSettings`）：怪物与武僧普通形态用白色 `jinguang_white`；武僧魔形态用紫色 `jinguang_purple`；武僧神形态用金色 `jinguang`；云岚用气流屏障 `qi_barrier`；无极用八卦 `bagua_shield`；网瘾少年用立方体 `cube_shield`。素材在 `res://shields/` 各子目录，由配置引用各场景。
- **锚点与尺寸**：球形罩类（白 / 金 / 紫）按角色当前贴图显示高度缩放并锚定身体中心；气流 / 八卦 / 立方体按高度缩放后放在角色身前偏右；具体系数在 `ShieldFxSettings`（`shell_width_ratio`、`front_height_ratio`、`front_offset_ratio`、`cube_size_ratio`）。
- **云岚气流屏障亮度**：默认 `qi_barrier_use_light = true`，改用 `shields/qi_barrier/art/qi_barrier_bright.png`（白气贴图透明度 ×1.8），避免原墨色贴图在浅色战斗底上过暗、过淡（决策 #5）。
- **触发与清理**：每帧读玩家 / 敌人 `shield`；>0 创建或保持节点，0 时 `deactivate()` 并按 `fade_time` 释放；`start_battle()`、战斗结束、`_exit_tree()` 清空；角色换形态、换角色或敌人重建时刷新样式；受击时调用对应模块的 `hit()`（护盾吸收量参与强度）。
- **测试**：`tests/shield_fx_smoke.gd`（映射、创建 / 消失、形态切换、清理）；观感用临时预览脚本在 `shield_shots/` 截图人工核对（脚本已删除）。

## 卡牌打出特效（决策 #278）

54 张卡名书法图：一念 30 张（10 张基础卡 + 20 张神/魔进化卡）来自 `素材原件/已加入/卡牌打出特效`（原 `待加入/卡牌打出特效`）；无极 8 卦 × 3 形态的 24 张由 2026-12-24 新增原图处理后归档到同一 `已加入` 目录，`待加入/卡牌打出特效` 保留为空目录（决策 #280）。只做视觉，不暂停、不占输入、不改牌序/能量/伤害。

- **映射**：`data/card_play_fx_settings.tres` 用 `display_name → Texture2D` 键接 54 个卡名（一念 30 + 无极 24），贴图在 `assets/textures/effects/card_play/<card_id>.png`。源图由 `tools/process_card_play_fx.py` 去白底、反预乘并缩为 768×768 RGBA；新增 24 个形态名逐张独立，不互相别名。
- **触发**：`Battle.card_resolved(card)` 在一张牌完整结算后（`_finish_card_resolution`）或三选一打出分支发出；取消瞄准、无法打出的牌不发。`InGame._on_card_resolved` 按 `card.fx_name_for_mode(_battle.last_resolved_cast_mode())` 取当前形态名（无极阳 / 阴 / 阴阳），未映射时回落到 `display_name`。
- **呈现**：`InGame/CardPlayFxLayer`（`CardPlayFx`，z=60，整层与子节点 `MOUSE_FILTER_IGNORE`）在屏幕中央显示，默认 620×620、偏移 `(0,-10)`；0.95 秒内 0 透明度→1→0，缩放 0.82→1.06、旋转 -4°→0、上浮 28px。参数全部在配置资源。
- **并发与清理**：默认同屏最多 1 个，新牌立即替换旧牌；`start_battle()`、战斗结束、`_exit_tree()` 与 `clear()` 立即释放；Tween 绑定特效节点本身，提前释放时不会回调失效对象（BUG-27）。
- **测试**：`tests/card_play_fx_smoke.gd` 校验 54 个映射（一念 30 + 无极 24）、RGBA/尺寸、真实出牌信号、无极乾卡阳 / 阴 / 阴阳三形态运行时命中「君临 / 潜龙 / 天行昭临」、取消不触发、贴图对应、居中、输入忽略、替换/到时/重开清理。真窗口截图 `preview_card_play_fx_gold.png` / `preview_card_play_fx_purple.png` 已人工核对无白底、无白边、不挡 HUD；临时脚本已删除。

## 秘技释放全屏特写（决策 #282）

四张 16:9 秘技图（八卦归道 / 无尽炁海 / 云流绝炁 / 网瘾少年秘技）转成 1920×1080 PNG，挂到各自 `UltimateDefinition.ultimate_art`；**只做释放时全屏特写，不改任何秘技按钮图标**。

- **层与配置**：`InGame/UltimatePlayFxLayer`（`CardPlayFx`，z=65，`MOUSE_FILTER_IGNORE`）复用同一套淡入淡出 / 清理逻辑；`data/ultimate_play_fx_settings.tres` 指定 1920×1080、不缩放 / 不旋转 / 不上浮、总时长 1.2 秒、同屏最多 1 个。`CardPlayFx.play_texture(texture)` 直接播放任意贴图；`play(display_name)` 仍给卡牌书法映射使用。
- **触发与清理**：`InGame._on_ultimate_pressed()` 在 `Battle.activate_ultimate()` 成功后读取 `Battle.current_ultimate().ultimate_art` 播放；开战、战斗结束、`_exit_tree()` 与 `clear()` 清理。没有 `ultimate_art` 的秘技保持原样。
- **测试**：`tests/ultimate_play_fx_smoke.gd` 校验四个 `ultimate_art` 数据、按钮图标未被替换、`play_texture`、层 z=65、释放播放与清理。

## 卡牌飞行与角色受击 / 出牌平移（决策 #280）

- **新局基线**：`start_battle()` 清空上一局手牌视图、瞄准卡与飞行状态，避免同 `card_id` 的新旧手牌被误匹配；旧局手牌不参与新一局抽牌 diff。
- **抽牌**：真实手牌先隐藏；`CardFlightLayer`（`InGame/CardFlightLayer`，z=50，全屏 `MOUSE_FILTER_IGNORE`）从 `HUD/CardPiles/DrawPile` 的实际矩形生成幽灵卡面，逐张按 `draw_stagger` 延迟飞向手牌槽位并同步缩放到卡面矩形；落位回调后只显示对应张数的真实手牌。
- **出牌 / 弃牌**：打出的牌从瞄准 / 选卡卡面位置飞向 `HUD/CardPiles/DiscardPile`；弃牌阶段从 `DiscardLayer/SelectedCards` 的选中卡面起飞；手牌区其余牌做位置 / 缩放补间，不瞬移。
- **角色平移**：`InGame._player.position.x` 在 `card_resolved`（出牌）与 `combat_number` 的玩家受伤时做短促左右平移，结束后回到 `StandingSprite` 基准；不参与碰撞 / 伤害结算。
- **配置与测试**：`data/card_motion_settings.tres`（`CardMotionSettings`：启用、时长、错峰、平移幅度）与 `tests/card_motion_smoke.gd`（飞行层源 / 目标矩形、真实抽牌隐藏与恢复、弃牌、出牌 / 受击平移及回位、`is_motion_idle()`）；`hand_card` 的显示 / 隐藏与 `_pending_draw_ids` 由 `InGame` 管理，飞行层只负责视觉。

## 开发者控制台（决策 #280 / #289）

- 保留节点名 `DevConsole`、`ConsoleWindow`、`ConsoleContent`、`ConsoleClose`、`KillAllEnemiesButton`，新增 `UnlockUltimateButton`；改为单页墨金面板：全屏压暗 + 居中 `860×600` 圆角深色窗口、金色边框、标题 / 副标题、左侧快捷指令、右侧战斗摘要与最近日志、底部提示；按钮继续复用项目现有 SmartButton 贴图。
- **配置**：`data/dev_console_settings.tres` / `DevConsoleSettings` 集中窗口尺寸、内外颜色 / 边框 / 圆角、边距、标题与说明文案、秒杀 / 解锁按钮文案（`command_title` / `command_description` / `unlock_command_title` / `unlock_command_description`）、字号、按钮尺寸与日志行数；脚本按配置构建，不硬编码这些值。高度从 520 调到 600，是为了让两个 300×82 按钮和两段说明完整放进命令区。
- **行为**：首次创建时隐藏，按 `` ` `` / `~` 才打开；打开状态接管底层输入，关闭按钮或再次按 `` ` `` / `~` 关闭；`KillAllEnemiesButton` 对当前所有存活敌人造成 999 伤害。`UnlockUltimateButton` 只让**当前选中秘技**在本场战斗内满足 `release_conditions`，不改觉醒、实际支付电量、净世计数或 `GameSession` 卦象进度，不补能量、不重置冷却、不绕过已提取点；无解封条件时只记录“无需解封”。临时解锁只在本场有效，下一场 `Battle.start()` 清空；解锁时条件行改为满进度 / `met=true` / “开发者控制台解锁（仅本场）”，HUD 角标与悬浮同步刷新。控制台打开时读取 `Battle.logged` 的最近日志并刷新摘要（回合、存活敌人、能量 / 觉醒、污染）。
- **测试**：`tests/dev_console_smoke.gd` 校验首次打开、层次 / 居中 / 尺寸不越界、节点名、按钮贴图与文案、860×600 内两个按钮和说明不溢出、摘要与日志、秒杀后刷新、解锁一念觉醒后本场可用且觉醒不变、关闭按钮；`tests/ultimate_smoke.gd` 校验无解封条件时不生效、无极解锁后条件行满进度、真实卦象进度不变、下一场恢复封印。

## 手牌与瞄准

手牌是局内**唯一的出牌入口**（决策 #52）。规则细节（谁在什么阶段能被出、注入怎么算伤害）在
[`../01_core_loop.md`](../01_core_loop.md) 与 [`../03_rules.md`](../03_rules.md)，这里只写**交互与呈现**。

| 操作 | 结果 |
|---|---|
| 鼠标悬浮在手牌上 | 这张卡**上浮** `hand_hover_lift`（28px）；已提取炁图标飞向并环绕卡牌。移出后卡牌落回原位，炁图标飞回鼠标轨道 |
| 左键点**不需要目标**的卡 | **拿起**（`Battle.begin_aim()`）：卡牌与附着炁飞到屏幕中央、半透明停留；**不显示准星**，提示改为「单击释放」 |
| 左键点**需要目标**的卡 | **拿起**（`Battle.begin_aim()`）：卡牌与附着的炁图标一起从手牌位置飞向屏幕中央；卡以 `aimed_card_opacity`（默认 0.3）透明度停留，准星出现并跟随鼠标 |
| 移动鼠标**进入敌人的方框** | **吸附**到该敌人中心（准星换成吸附贴图）。方框 = **人物方框**，即贴图按比例缩进落位框后的显示矩形 |
| 吸附后移开 | **出框立刻脱离**，重新跟随鼠标（吸附与脱离默认是同一个方框） |
| 吸附状态下左键 | 对吸附的敌人**释放**这张卡（`InGame.release_aim_on()`），浮动卡面消失，卡进弃牌堆；全部待注入炁在此时消耗，炁图标同时飞向该敌人 |
| 不需要目标的卡**拿起后左键** | **在空中直接释放**：效果立刻结算、卡进弃牌堆，炁图标飞向屏幕中央的卡面 |
| 需要目标的卡**未吸附时左键** | **什么也不做**（不会误放、也不取消） |
| 右键（能量圆圈之外） | 拿起中时**取消使用**：卡牌飞回原手牌位置，炁图标飞回鼠标轨道且不退款；未瞄准时**一次退回全部已提取能量**（阴 / 阳两池都退，决策 #137），对应图标从当前位置飞回能量按钮 |
| 在能量圆圈上**单击左键** | **提取 1 点炁**：扣 1 点并暂存，可重复点击累积；新图标从能量按钮飞向鼠标轨道，若鼠标悬停卡牌则吸附到卡牌 |
| 在能量圆圈上**单击右键** | **放回 1 点**已提取的炁（与场景右键同一个操作，但不会同时触发两次） |
| 在能量圆圈上**按住**（任一键） | 按住满 `energy_hold_delay_ms`（300ms）后进入**连续**状态，每 `energy_repeat_interval_ms`（100ms）提取 / 放回 1 点，直到松开或没得再走；**松手不再补一次单击** |
| 在能量圆圈上**双击**（任一键） | 一次性**提取 / 放回全部**：左键清空当前炁并全部转为待注入，右键把待注入的炁全部退回 |
| 点击有目标的卡 | 进入瞄准；已提取炁不注入、不消耗，附着卡牌的图标随卡牌一起飞到屏幕中央；瞄准中不能继续提取 |
| 瞄准时点「回合结束」 | 按取消瞄准处理并保留炁，随后退还全部未使用的提取点数，不静默吞资源 |

- **能量圆圈的手势参数**也在 `data/in_game_settings.tres`：`energy_hold_delay_ms`（300）与 `energy_repeat_interval_ms`（100）。手势状态由 `InGame` 自己维护（`_begin_energy_gesture` / `_tick_energy_gesture` / `_finish_energy_gesture`），**不接按钮的 `pressed` 信号**——按钮只当命中区。
- **炁与卡牌动画参数**集中在 `data/in_game_settings.tres`：炁图标尺寸 `32×32`、轨道半径 `64`、角速度 `2.4` 弧度/秒、炁锚点切换时长 `0.25` 秒、使用时飞向目标时长 `0.3` 秒、卡牌拿起/取消往返时长 `0.25` 秒；均可通过 `InGameSettings` 调整。
- **吸附范围就是人物方框**（`_enemy_rect()`）——不是"离中心多少像素"：方框取 `StandingSprite` 的显示矩形（贴图按比例缩进落位框后的尺寸，默认 3 个敌人时约 `220×330`），所以**鼠标在人物轮廓之外的空地上不会吸附**。判定用矩形包含（`Rect2.has_point`），方框重叠时取"离中心最近"的那个。
- **吸附与脱离默认用同一个方框**（`aim_snap_margin` / `aim_release_margin` 都是 `0`）：鼠标在框内就吸附、出框立刻脱离，判定是位置的纯函数、不会自己抖动。若以后发现沿边缘移动时准星跳得太厉害，**只调 `aim_release_margin`** 加一圈滞后即可（不用改代码）。
- **准星中心对准目标中心，不是鼠标尖**：吸附时准星落在 `_enemy_center()`（人物方框的中心），所以看起来是"吸到人身上"，而不是"鼠标停在边缘也算"。
- **吸附贴图与自由贴图是两张**：`crosshair_texture`（自由跟随）/ `crosshair_snap_texture`（已吸附）。两张都还是占位（`assets/textures/ui_hud/crosshair*_placeholder.png`）。
- **准心文案按卡牌实际效果逐行列出**（决策 #151）：`aim_preview_offset` 相对准星定位，内容由 `Battle.aimed_effect_lines()` 生成——**每条行为单独一行、按结算顺序排列**，数值是实际值（含注入 / 力量 / 属性增幅修正），例如「造成 7 点伤害」「施加 2 层流血」「获得 9 点护盾」「给予 25% 属性降低（2 回合）」，多段伤害写「造成 X 点伤害 ×N 段」；有待注入格外加一行「使用后注入 K 点」，未吸附时最后加「右键取消」。
- **所有卡都先"拿起"再"释放"**（决策 #93）：点手牌不再立刻结算，而是把卡浮到屏幕中央；不需要目标的卡再单击一次屏幕即释放，需要目标的卡要吸附到敌人后左键释放。拿起期间右键取消、炁保留。
- **瞄准中的卡仍属于手牌堆**：四堆守恒（见 [`../09_cards.md`](../09_cards.md)）不允许把牌"从手牌挪到别处"；卡面本身移到 `AimLayer/SelectedCardLayer`，以 `aimed_card_opacity`（默认 0.3）透明度显示在屏幕中央。取消时先将卡牌动画送回原手牌位置，再按当前手牌重建卡面；成功释放后卡面消失并进入弃牌堆。
- **手牌排列**沿用 `InGameSettings.hand_slot_positions(count)`：在 `hand_area_rect` 去掉左右 `hand_area_side_reserve` 后的中间段横向居中，数量多时自动收紧间距（可以变成负值 = 叠牌），并把两侧的 112px 留给能量 / 秘技圆圈（决策 #123）。
- **卡面节点名是 `HandCard0…N`**，占位卡槽叫 `Slot0…N`；`HandArea` 下还混着 `EnergyButton` / `UltimateButton` / `EndTurnButton`，所以**取手牌要用名字前缀，不能用 `get_child(0)`**。
- **交互都不在 `CardView` 里**：卡面组件四个子节点全是 `MOUSE_FILTER_IGNORE`（见卡面约定），悬停 / 点击由手牌区连 `mouse_entered` / `mouse_exited` / `gui_input` 实现，卡面本身不知道自己被点。
- **瞄准的输入走 `InGame._input()`**：右键取消与左键释放发生在**鼠标已经不在卡面上**的时候（鼠标正跟着准星跑），所以只能挂在场景级输入上，不能挂 `gui_input`。
- **可测试性**：`InGame.enemy_at(position)` / `release_aim_on(target)` 是公开的——无窗口测试没法真的移动鼠标，只能直接问"这个坐标能吸到谁"、再对那个目标释放。
## 弃牌阶段

回合末的弃牌**不是强制**的（[`../01_core_loop.md`](../01_core_loop.md) 不变量 1），界面只在**进入弃牌阶段且手上还有牌**时接管：

| 元素 | 节点 | 行为 |
|---|---|---|
| 覆盖层 | `DiscardLayer` | 铺满整屏、位于最上层（手牌之上），仅在弃牌阶段可见；内含已选卡、提示与确认按钮，自身不承接鼠标（只让子控件收鼠标） |
| 已选卡 | `DiscardLayer/SelectedCards/SelectedCard0…N` | 选中的手牌**半透明地横向排列在屏幕中心**（透明度 `discard_selected_card_opacity`，默认 0.5）；点击这里的卡牌**取消**该张的选中 |
| 提示 | `DiscardLayer/Prompt` | 屏幕中心偏上（默认 `(560, 190) 800×64`），文字「请选择要丢弃的卡牌」，带描边 |
| 确认 | `DiscardLayer/ConfirmButton` | 「√」按钮，默认放在「回合结束」按钮**正上方、水平居中**（`(1694, 684) 120×120`，与它间距 16px，决策 #109），按下 → `Battle.confirm_discard(选中的下标)` |
| 选中标记 | `HandCardN/DiscardMark` | 被选中的手牌右上角的「√」标记，跟着手牌缩放一起缩 |

- **变暗只压不可用的部分**：进入弃牌阶段时把 `Background` / `Ground` / `Battlefield` / `HUDTopLeft` / `HUDTopRight` 与能量、秘技、回合结束三个按钮按 `discard_dim_modulate` **相乘变暗**；**`HUD/CardPiles` 与手牌保持原样**——它们是这一阶段唯一可交互的 UI。离开阶段立刻恢复，且**每次都重新赋值**（见「按钮的 `modulate` 只能由状态推导」）。
- **变暗不挡交互**：用的是 `modulate` 而不是遮罩层，所以被压暗的部分照旧能点、能悬浮（悬浮敌人仍然显示名称 / 血条 / 状态图标）。
- **点击手牌在这一阶段只切换选中**：左键单击选中、再次单击取消；不会出牌，也不会进入瞄准。可以选任意张（含 0 张）。
- **屏幕中心那排只是显示副本**：选中卡在 `DiscardLayer/SelectedCards` 里按 `discard_selected_card_rect` 横向居中排列（默认区域 `(240, 300) 1440×320`、卡面 `193.6×297.6`、间距 24，放不下时先收紧间距）；卡面描述取当前战斗阴阳路线，与手牌一致。真牌仍在手牌堆里，四堆守恒不破——和瞄准中的卡同一套处理。点这些半透明卡牌就是取消对应那张的选中，手牌上的 `DiscardMark` 会同步消失。
- **没有手牌时整段跳过**：`Battle` 不会停在弃牌阶段，界面也就不会出现（`is_discard_selectable()` 只在阶段内有手牌时为真）。
- **可测试性**：变暗、提示、确认都通过节点名断言；`Battle.confirm_discard(indices)` 是公开接口，无窗口测试直接调用即可推进阶段。

## 选卡覆盖层（现世本我 / 来生预取 / 往生溯回，决策 #279）

- 两条选卡信号共用按需创建的 `CardChoiceLayer`（`CardChoiceOverlay`）：铺满整屏、`MOUSE_FILTER_STOP`、z=70，高于 `CardPlayFxLayer`（z=60）；有选卡层时 `InGame._input()` 不再处理右键退款、三连卡切换等底层输入。
- 候选牌在屏幕中央高亮展示、其余画面压暗；点击只切换选中高亮，确认按钮在未选时禁用，点击后只提交一次。具体布局与文案见 [`05_ui_hud/index.md`](index.md) 的「选卡覆盖层」。
- 确认回调分别走既有 `Battle.resolve_xianshi()` 与 `Battle.resolve_play_choice()`；本层不直接移动牌堆。打开新层前关闭旧层，`start_battle()`、战斗结束、`_exit_tree()` 清理。
- 专项测试：`tests/card_choice_ui_smoke.gd`（`card_choice_ui`）覆盖 2 选 1、3 选 1、选中/确认分离、按钮禁用、重开替换与清理。

## 终章结局演出（决策 #326）

- **触发**：击败第 5 关（钟山极境）第 5 阶段的烛龙后，`InGame._on_combat_ended()` 里的 `_battle_defeated_zhulong()` 命中（`_battle.enemy_states` 含 `enemy_id == "zhulong"`）→ `_play_ending_cinematic()`：创建 `InGame/EndingCinematic`（`scripts/ending_cinematic.gd`，z=200，盖住 HUD 与战场），并静场（`stop_boss_music(false)` / `stop_ambient_queue()` / `stop_music()`）。不再出现「胜利 · 返回地图」。
- **数据**：`data/ending_settings.tres`（`EndingSettings`，决策 #326）——`title_text`（题头大标题）、`prologue_text`（引子）、`acts`（5 个 `EndingActDefinition`：`heading` / `image` / `lines`），以及字幕条字体、颜色、高度、停顿时长等可调项。前四幕配 `assets/textures/ending/ending_1..4.png`；第五幕 `image = null` 走黑屏。
- **播放顺序**（每一步都有旁白）：题头（`ending_title`）→ 引子（`ending_prologue`）→ 第 1 幕幕名（`ending_1_heading`）→ 第 1 幕逐行（`ending_1_1` …）→ … → 第 5 幕。旁白 id 规则见 `EndingSettings.heading_narration_id()` / `line_narration_id()`，全部登记在 `AudioManager.NARRATION`。
- **字幕**：屏幕下方字幕条 `EndingCinematic/SubtitleBand/SubtitleLabel`（锚底、半透明暗底）；每条字幕的显示时长 = 对应旁白音频时长（缺失时按字数 × `fallback_seconds_per_char` 估算），显示完再进下一条。幕名另显示在顶部 `HeadingLabel`（`【…】`），题头大标题在 `TitleLabel`（题头 / 引子两步显示）。
- **不可跳过**：没有跳过按钮；`EndingCinematic._input()` 吞掉 `ui_cancel`（Esc）防止打开全局 Esc 菜单；`InGame._input()` 在结局期间直接 return。
- **播完**：最后一幕结束 → 停在黑屏，显示 `ContinueHint`（「点击继续」）与 `ContinueButton`（「继续」）；点击 / 按 Enter / 点空白 → `finished` → `InGame._on_ending_cinematic_finished()`：`session.clear_level()` → `change_scene_to_file(MainMenu.tscn)`。
- **测试**：`tests/ending_cinematic_smoke.gd`（`ending_cinematic`）覆盖：题头 / 引子 / 五幕结构与字幕行数、46 条旁白登记且可加载出时长、逐步流程、Esc 不可跳过、「继续」发出 `finished`、局内击败烛龙后自动起结局覆层。
