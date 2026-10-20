# 角色（玩家可玩角色）

本模块描述**玩家可玩角色**：角色名单、各自的**出牌机制**、起始牌组，以及角色选择界面需要展示的信息。
核心循环见 [`01_core_loop.md`](01_core_loop.md)，牌与牌堆见 [`09_cards.md`](09_cards.md)，角色选择界面在局外流程中的位置见 [`13_outer_flow.md`](13_outer_flow.md)。
角色设定的**草稿**（手写、供 AI 读取的需求输入）在 [`../setting/roles.md`](../setting/roles.md)；本文件是它的权威定义方。

## 分工边界

- 本模块管**玩家可玩角色**的专属内容：名单、出牌机制、起始牌组、选择界面所需信息。
- **牌在哪**归 [`09_cards.md`](09_cards.md)（四个牌堆的流转规则）；本模块只管"这个角色的**卡组**里有哪些牌"，不管牌堆怎么运作。
- 角色与敌人共用的实体约定归 [`02_entities.md`](02_entities.md)；敌人归 [`10_enemy.md`](10_enemy.md)。
- 出牌机制**归角色自身定义**，不要用分支塞进公共流程。
- 角色贴图目录 `assets/textures/roles/` 放角色剪影、海报、奥义图案与**局内形象**（见 [`11_assets.md`](11_assets.md)）；命名以 `role_id` 为前缀（如 `yunlan_cut.png`）。
- 角色的**卡牌外框**不走 `roles/`，而是按角色放在 `assets/textures/cards/<role_id>/` 下（见 [`05_ui_hud.md`](05_ui_hud.md) 的「卡面约定」）。

## 角色定义字段

角色选择界面已经从配置里读取角色，**增加角色只需往 `data/role_select_settings.tres` 的 `roles` 数组里加条目**，不必改脚本。每个条目是一个 `RoleDefinition`：

| 字段 | 含义 | 云岚的值 | 占位角色的值 |
|---|---|---|---|
| `role_id` | 角色标识，同时用作引用键与贴图前缀；蛇形小写 | `yunlan` | `role_1` … `role_3` |
| `display_name` | 角色名（界面上的「名字」） | 云岚 | 空 |
| `pollution_max_text` | 污染值**上限**的显示文案（描述面板顶部一行里、污染值图标旁的数字）。用字符串是为了允许留空；当前值由局内规则维护，不在这里 | `100` | 空 |
| `draw_count` | **抽牌数**：抽牌阶段会一直抽牌直到手牌数量等于它（见 [`01_core_loop.md`](01_core_loop.md)）。**0 表示尚未设置** | `4` | `0` |
| `energy_name` | **能量的叫法**（云岚 = 「炁」）。留空表示该角色的能量还没有定 | `炁` | 空 |
| `progress_name` | 能量**进度**的叫法 | `进度` | 空 |
| `starting_energy` | **开局能量**：战斗开始时拥有几点（挂点：战斗开始，见 [`04_combat.md`](04_combat.md)）。0 表示尚未设置 | `3` | `0` |
| `energy_per_turn` | **每回合回复的能量**（挂点：玩家回合的**回合开始阶段**，见 [`01_core_loop.md`](01_core_loop.md)） | `1` | `0` |
| `progress_per_damage` | **每 1 点伤害获得的进度**（造成或受到都算） | `1` | `0` |
| `progress_per_energy` | **多少点进度换 1 点能量** | `10` | `0` |
| `intro_text` | 简介 | 气功师 | 空 |
| `ability_text` | 能力 | 能量灌注：能将能量注入卡牌引发特殊效果 | 空 |
| `poster_texture` | 角色海报，选中时作整屏背景；留空则用 `RoleSelectSettings.poster_fallback_texture` 兜底 | `yunlan_poster.png` | 空（回落兜底） |
| `silhouette_texture` | 角色剪影，显示在下方方框里 | `yunlan_cut.png` | 空（方框内为空） |
| `ingame_texture` | 角色在**局内界面**的形象（屏幕左侧那一个） | `yunlan_ingame.png` | 空（局内角色区留空） |
| `ultimate_texture` | 奥义按钮上的图案；留空则用圆形底衬 | `yunlan_ultimate.png` | 空（回落圆形底衬） |
| `energy_texture` | **能量图标**：战斗场景手牌区左下角圆圈里的图案；留空则回落到配置里的占位圆圈 | `yunlan_energy.png` | 空（回落占位圆圈） |
| `card_frame_texture` | 该角色的**卡牌外框**——**按角色统一**：这个角色的所有卡共用它（见 [`05_ui_hud.md`](05_ui_hud.md) 的「卡面约定」）。留空时用共用外框 `CardSettings.default_frame_texture` | `cards/yunlan/card_frame.png`（**目前与共用外框是同一张**） | 空（回落到共用外框） |
| `deck` | 该角色的**卡组**（`DeckDefinition`，放 `data/decks/<role_id>.tres`）。战斗开始时全部进抽牌堆（见 [`09_cards.md`](09_cards.md)） | `decks/yunlan.tres`（掌心雷 × 10） | 空（还没有卡组） |

- **出牌机制归角色自定义**：云岚的机制是**注能 X**——往卡里注入 ≥ X 点炁后触发额外效果（见 [`09_cards.md`](09_cards.md) 的「云岚的卡牌机制：注能」）。各角色的**能量**用同名规则、各自的叫法与数值（见 [`03_rules.md`](03_rules.md)）。

## 角色名单

| 位次 | `role_id` | 角色 | 状态 |
|---|---|---|---|
| 1 | `yunlan` | 云岚 | **已接入界面**：文案、海报 / 剪影 / 奥义图案、抽牌数、能量与进度、卡牌外框齐备，并已落一张专属卡牌；奥义效果与起始牌组仍待定 |
| 2–4 | `role_1` … `role_3` | —— | 占位：`RoleDefinition.is_placeholder()` 为真，文案全空、三个贴图全为 null，界面上看不到内容（预期状态，不是显示故障） |

- 云岚的设定草案在 [`../setting/roles.md`](../setting/roles.md)（**需求输入**，权威定义以本表与 `data/role_select_settings.tres` 为准）。
- 云岚的海报文件目前内容与占位底图相同（纯色），换正式美术只需替换 `yunlan_poster.png`，不用改配置。
- **切换是循环的**：首尾相接，所以第 1 位的「上一个」是最后一个；两个切换箭头永远可用，不做禁用态。
- **界面呈现**（布局、方框淡化、奥义明暗变化等）见 [`05_ui_hud.md`](05_ui_hud.md) 的「角色选择界面约定」。

## 待定

- 云岚的**出牌机制细节**（注能是否消耗炁、注入上限、判定挂在哪个阶段，见 [`03_rules.md`](03_rules.md) 与 [`09_cards.md`](09_cards.md) 的待定）、**起始牌组**（已经定了「掌心雷 × 10」，但其余牌与各角色的牌组未定）与**奥义效果**（草案里奥义仍写「待定」）。
- **能量与进度的上限、消耗方式**：规则已定（[`03_rules.md`](03_rules.md)），但能量怎么花、有没有上限、进度换过之后怎么算都还没定；局内也还没有能量 HUD。
- 角色名单与人数：第 2–4 位仍是占位，正式名单未定。
- 每个角色的**起始牌组**见 [`09_cards.md`](09_cards.md)。
- 角色贴图里 `yunlan_energy.png`（与奥义图案不同的另一个螺旋）**已作为「能量」图标接入**——战斗场景手牌区左下角的圆圈显示它（`energy_texture`）。`yunlan_ingame.png` 已作为**局内形象**接入（`ingame_texture`），`yunlan_ultimate.png` 同时用于角色选择界面的奥义按钮与战斗场景的奥义圆圈。
- 角色选择界面尚未实现的入口（卡组编辑、奥义、开始战斗的目标场景）见 [`05_ui_hud.md`](05_ui_hud.md) 的「尚未实现的 UI」。
- **角色专属卡牌外框**：机制与接线都已就绪（`card_frame_texture` + 共用外框兜底）；云岚目前与共用外框**指向同一张** PNG，其余角色留空回落共用外框。等各角色出自己的外框时替换即可。
