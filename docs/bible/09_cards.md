# 卡牌与牌堆

本模块定义**卡牌与牌堆**：卡牌数据结构、**四个牌堆**，以及牌在牌堆之间的流转规则。
出牌与弃牌的**时机**在 [`01_core_loop.md`](01_core_loop.md)（回合阶段）；战斗开始与结束见 [`04_combat.md`](04_combat.md)；各角色的**卡组**与出牌机制见 [`14_roles.md`](14_roles.md)。
卡牌设定的**草稿**（手写、供 AI 读取的需求输入）在 [`../setting/cards.md`](../setting/cards.md)。

## 分工边界

- 本模块管**牌在哪里、怎么流转**（牌堆机制）、卡牌定义与被动卡的保存边界。
- **卡牌的费用、类型与稀有度尚未定**；主动卡效果已结构化并接入战斗，包括伤害、流血、常规 / 临时炁、延迟获得炁、降低污染、玩家护盾、卸力、属性增强与随机移除负面状态。数值按不变量 2 落 [`03_rules.md`](03_rules.md) 与 `data/`；被动卡的两条常驻效果也已接入战斗（决策 #94）。
- 效果**触发时机的挂点**归 [`01_core_loop.md`](01_core_loop.md)（只能挂在既有阶段上）；**卡面的长相**归 [`05_ui_hud.md`](05_ui_hud.md)。

## 四个牌堆

战斗中的主动卡牌**只存在于这四个牌堆里**（实现见 `scripts/card_piles.gd` 的 `CardPiles`）；被动卡由卡组单独保存，不进入牌堆。

| 牌堆 | 字段 | 放什么 |
|---|---|---|
| **抽牌堆** | `draw_pile` | 还没抽到的牌；抽牌从这里**随机**取 |
| **弃牌堆** | `discard_pile` | 打出或弃掉的牌 |
| **手牌牌堆** | `hand` | 玩家手上、可以打出的牌 |
| **消耗牌堆** | `exhaust_pile` | 被**消耗**掉的牌，见规则 4；**战斗结束后回到卡组** |

### 四条规则

`CardPiles` 的实现就是这四条，`tests/card_piles_smoke.gd` 逐条钉住：

1. **战斗中的主动卡只在这四个牌堆里**：任何一张进入本场战斗的主动卡在任意时刻**恰好属于其中一个**牌堆（四堆总数守恒）；被动卡不计入。
2. **战斗开始时，卡组 `entries` 中的主动卡全部进抽牌堆**；**打出的、弃掉的牌进弃牌堆**。
3. **抽牌从抽牌堆随机抽取**；**抽牌堆空了，就把整个弃牌堆加回抽牌堆**，然后继续抽。
4. **消耗牌堆是特殊的牌堆**：**不与抽牌堆、弃牌堆交互**——进去的牌在**本场战斗内**不会再回到这两堆；只有极少数卡牌能与它交互。**战斗结束后，消耗的牌回到卡组**（消耗只影响**本场战斗**）。

### 配套行为

- **抽牌阶段**（[`01_core_loop.md`](01_core_loop.md)）把**手牌补到角色的「抽牌数」**——对应 `CardPiles.draw_up_to(draw_count)`；手牌已达/超过抽牌数时**不抽牌**。
- **抽牌堆与弃牌堆都空**时抽不到牌（不做别的）——此时能用的就是手牌里已有的那些。
- 抽牌是**随机取**、不是"从顶上抽"，所以把弃牌堆搬回抽牌堆时**不需要真的打乱顺序**（统计上等价）。
- **战斗结束后牌堆全部清空、所有战斗牌回到卡组**——含**被消耗的**牌，对应 `CardPiles.end_battle()`（清空四堆并把这一场的卡交回调用方）；单独保存的被动卡不进入牌堆流转。牌堆是**战斗期**的结构，不跨战斗保留；下一场战斗再用 `start_battle(卡组)` 重新洗入抽牌堆。

## 卡牌数据结构

`CardDefinition` 定义身份、效果与卡牌类别（资源放 `data/cards/<card_id>.tres`）：

| 字段 | 含义 |
|---|---|
| `card_id` | 卡牌标识，同时用作引用键与资源文件名；蛇形小写（见 [`08_naming.md`](08_naming.md)） |
| `role_id` | 所属角色标识 |
| `display_name` | 卡面显示名 |
| `description` | 卡面文字（效果说明）。**效果本身在 `effects` 里**；面向玩家的描述须写明基础数值、注炁增益 / 阈值、状态持续回合数（护盾除外）及重要上限，不能只写「注入炁可强化」 |
| `illustration_texture` | 卡面**插画**；留空时卡面用占位纯色块。**尺寸必须是 `data/card_settings.tres` 的 `get_illustration_rect()`（196×119）** |
| `effects` | **效果列表**（`CardEffectDefinition`），按数组顺序结算 |
| `is_passive` | 是否为被动卡；被动卡不进入四个战斗牌堆 |
| `target` | **需不需要指定目标**（枚举 `Target`：`NONE` / `ENEMY`）。`ENEMY` = 出牌前必须先瞄准一个敌人；`needs_target()` 就是 `target != NONE` |

`CardEffectDefinition` 字段为 `kind`、`amount`、`inject_bonus`、`inject_threshold` 与 `inject_hits_per_point`。效果枚举依次包括 `DAMAGE`、`APPLY_BLEED`、`GAIN_ENERGY`、`GAIN_NEXT_TURN_ENERGY`、`REDUCE_POLLUTION`、`GAIN_PLAYER_SHIELD`、`APPLY_UNLOAD`、`REMOVE_PLAYER_WEAK`、`GAIN_TEMPORARY_ENERGY`、`APPLY_PLAYER_ATTRIBUTE_BUFF`、`REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS`；新成员只能追加在末尾。费用、卡牌类型与稀有度仍未定。

云岚的被动卡由 `DeckDefinition.passive_card` 单独保存，不计入 `entries`、`expand()` 或 `total_count()`，因此不会进入本场战斗的四个牌堆。当前被动卡可由编辑器选择并随运行期卡组保存；`Battle.start()` 会读取它并在战斗中生效，效果按 `card_id` 判定（见下表的「效果」列）。

### 有目标的卡怎么出

- **`target = ENEMY` 的卡不能点了就结算**：`Battle.play_card()` 会**拒绝**它，必须走「拿起 → 瞄准 → 释放」
  （`begin_aim()` / `release_aim()`，见 [`01_core_loop.md`](01_core_loop.md) 与 [`05_ui_hud.md`](05_ui_hud.md) 的「手牌与瞄准」）。
- **瞄准期间这张牌仍属于手牌堆**：四堆守恒（上方规则 1）不允许把它挪到别处；卡面从手牌位置飞到屏幕中央并以 0.3 透明度显示，取消时飞回原手牌位置，随后按当前手牌重建卡面；成功释放后进入弃牌堆。
- **`Target` 目前只有"敌人"一种**，因为场上还没有别的可选对象（没有友方、没有格子）。**新目标类型只能追加在末尾**（枚举值存进 `.tres`）。
- **恐惧期间的出牌限制**：玩家处于恐惧时，若主动卡的效果中包含造成伤害的效果，整张卡不可打出；混合伤害与防御 / 功能效果的卡也不可打出，不部分结算；不新增卡牌分类字段。

卡面**长什么样**（外框、插画区、名称与描述的位置）归 [`05_ui_hud.md`](05_ui_hud.md) 的「卡面约定」；**外框按角色统一**，存在角色身上（`RoleDefinition.card_frame_texture`，见 [`14_roles.md`](14_roles.md)）。

## 已有卡牌

卡牌资源放 `data/cards/<card_id>.tres`（`data/cards/` 目录已建立）。云岚当前卡池有 12 张：

| 卡牌 | `card_id` | 类型 | 效果（结构化） | 插画 |
|---|---|---|---|---|
| 炁体源流 | `qi_body_origin_flow` | 被动 | **每玩家回合开始、拿到本回合的炁之后**按当前炁算一次并**锁定整回合**：每 5 点炁造成伤害 +1、每 4 点炁受到的每段伤害 -1（阈值与步长见 `combat_rules.tres`）；回合内出炁 / 提取都不重算；玩家状态栏显示「炁体源流·攻 / ·防」层数 | `assets/textures/cards/yunlan/qi_body_origin_flow.png`（复制掌心雷插画） |
| 煞炁五劫 | `five_calamities_of_malignant_qi` | 被动 | 每**使用满 5 点炁**（按卡牌实际注入的点数累计）对随机存活敌人造成 5 点伤害并清空进度；状态栏显示当前进度层数 | `assets/textures/cards/yunlan/five_calamities_of_malignant_qi.png`（复制掌心雷插画） |
| 炁灵风刃 | `qi_spirit_wind_blade` | 主动 | `DAMAGE 5`（每注入 1 点 +2）+ `APPLY_BLEED 1`（每注入 3 点额外 +1 层）；`target = ENEMY` | `assets/textures/cards/yunlan/qi_spirit_wind_blade.png`（复制掌心雷插画） |
| 炁行丹田 | `qi_circulating_through_dantian` | 主动 | 每注入 3 点炁，在下个玩家回合开始获得 4 点炁 | `assets/textures/cards/yunlan/qi_circulating_through_dantian.png`（复制掌心雷插画） |
| 吐纳术 | `breathing_technique` | 主动 | 获得 1 点炁并降低 3 点污染（每注入 1 点炁额外降低 3 点）；无需目标 | `assets/textures/cards/yunlan/breathing_technique.png`（复制掌心雷插画） |
| 化劲·卸力 | `neutralizing_force_unloading_power` | 主动 | 获得 20% 卸力（每注入 1 点炁 +5%，叠加上限 100%）；无需目标 | `assets/textures/cards/yunlan/neutralizing_force_unloading_power.png`（复制掌心雷插画） |
| 掌心雷 | `hand_thunder` | 主动 | `DAMAGE 4` + `inject_bonus 3`（每注入 1 点炁 +3）；`target = ENEMY` | `assets/textures/cards/yunlan/hand_thunder.png`（暂时是占位样例图的复制） |
| 源流护体 | `origin_flow_protection` | 主动 | 获得 2 点护盾（每注入 1 点炁 +4）；无需目标 | `assets/textures/cards/yunlan/origin_flow_protection.png`（复制掌心雷插画） |
| 静炁凝神 | `calming_qi_focusing_spirit` | 主动 | 随机移除 1 层玩家负面状态（每注入 1 点炁额外移除 1 层）；无需目标 | `assets/textures/cards/yunlan/calming_qi_focusing_spirit.png`（复制掌心雷插画） |
| 炁刃·无形 | `qi_blade_formless` | 主动 | 每段造成 3 点伤害（每注入 1 点炁 +1 段）；`target = ENEMY` | `assets/textures/cards/yunlan/qi_blade_formless.png`（复制掌心雷插画） |
| 云露凝炁 | `cloud_dew_condense_qi` | 主动 | 获得 2 点临时炁（每注入 1 点炁额外获得 2 点）；无需目标 | `assets/textures/cards/yunlan/cloud_dew_condense_qi.png`（复制掌心雷插画） |
| 万炁归元 | `myriad_qi_return_to_origin` | 主动 | 获得 20% 伤害与护盾增幅（每注入 1 点炁 +30%，向下取整）；无需目标 | `assets/textures/cards/yunlan/myriad_qi_return_to_origin.png`（复制掌心雷插画） |

- **效果是数据**：`CardDefinition.effects` 是一组 `CardEffectDefinition`，按数组顺序在出牌阶段即时结算。新增已有类型的效果通常只需配置 `.tres`；增加效果类型则需追加枚举并实现结算。
- **卡组**：云岚的**默认卡组是空的**（`data/decks/yunlan.tres` 无条目、无被动卡，决策 #95），由 `RoleDefinition.deck` 引用；玩家必须先在卡组编辑里组好「1 张被动 + 该角色要求的非被动卡种数」才能开打（角色选择界面的「开始战斗」在此之前是灰色）。**非被动卡的种数按角色走**：云岚 10 种、无极 8 种（`RoleDefinition.required_active_card_count`，`0` 表示沿用 `DeckEditorSettings.target_active_card_count`，决策 #103）。卡组编辑确认后，`RunSession` 为本次运行保存**正好 1 张被动卡与该角色要求的种数**（每种 1 张，**不再自动补牌**；数量不符时编辑界面的「确定」按钮不可点）。战斗使用此运行期卡组覆盖默认卡组，被动卡仍独立保存、不进入牌堆。
- **牌堆持有的是"卡资源的引用"**：10 张掌心雷指向**同一个** `CardDefinition` 实例。所以 `CardPile.has_card()` 只能回答"这张资源在不在堆里"，**判断张数要用 `size()`**；"再打一次同一张资源"其实是打出另一张同名副本，这是正确行为。
- 卡牌没有独立费用字段；若提取了炁，打出任何卡时都会注入并消耗已提取炁。

## 云岚的卡牌机制：注能

- **注能 X**：往卡里**注入 ≥ X 点炁**之后触发额外效果——这是云岚区分"往这张卡里投入多少能量"的方式。
- 云岚的能量叫「**炁**」，能量与进度的规则见 [`03_rules.md`](03_rules.md)，云岚的取值见 [`14_roles.md`](14_roles.md)。
- **已实现的部分**：点卡前每次点击能量圆圈**提取 1 点炁**；有目标的卡点击后进入瞄准，成功释放时注入全部已提取炁；无需目标的卡在实际打出时注入并消耗炁。
  瞄准中不能继续提取；取消瞄准保留炁，未瞄准时每次取消提取只退还 1 点，结束回合退还剩余未使用炁；效果依其配置使用线性加成、注入阈值或额外攻击段数。
  准星上实时显示「预计伤害 N」，有待注入炁时显示「（注入 K 点）」。
- **仍待定**：一张卡能注几次（现在**只受剩余能量限制**）、能量有没有上限、别的角色有没有类似机制。

## 待定

- **卡牌的费用**：没有独立费用字段，费用体系与数值仍未定（`Priority_Backlog.md` 的 `CARD-1`）；提取炁的注入消耗不属于独立费用。
- **被动卡效果已接入**：两张被动卡的触发点固定在「结算阶段 / 卡牌释放」上，数值全部来自 [`03_rules.md`](03_rules.md) 与 `data/combat_rules.tres`，脚本不写死数字。
- **各角色的默认卡组**：云岚的默认卡组**有意留空**，实际卡组由运行期卡组编辑产出；无极的默认卡组同样未定（**卡池里还没有无极的卡牌**，所以它现在无法开打），见 [`14_roles.md`](14_roles.md) 的「无极的待补项」。
- **手牌上限**：抽牌数决定常态手牌量，但玩家可以靠不弃牌囤牌（见 [`01_core_loop.md`](01_core_loop.md) 的待定）；要不要独立上限未定。
- **牌堆的界面呈现**：三个牌堆的数字已经接到界面上，但**点击查看牌堆内容**还没做（要不要能看、看什么未定）。
- 云岚当前 12 张卡牌的插画都已配置；掌心雷插画及其余 11 张卡的同图副本均为占位素材，正式卡牌插画仍待制作（见 [`11_assets.md`](11_assets.md)）。
