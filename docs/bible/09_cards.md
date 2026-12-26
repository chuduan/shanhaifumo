# 卡牌与牌堆

本模块定义**卡牌与牌堆**：卡牌数据结构、**四个牌堆**，以及牌在牌堆之间的流转规则。
出牌与弃牌的**时机**在 [`01_core_loop.md`](01_core_loop.md)（回合阶段）；战斗开始与结束见 [`04_combat.md`](04_combat.md)；各角色的**卡组**与出牌机制见 [`14_roles.md`](14_roles.md)。
卡牌设定的**草稿**（手写、供 AI 读取的需求输入）在 [`../setting/cards.md`](../setting/cards.md)。

## 分工边界

- 本模块管**牌在哪里、怎么流转**（牌堆机制）、卡牌定义与被动卡的保存边界。
- **卡牌的费用、类型与稀有度尚未定**；主动卡效果已结构化并接入战斗，包括伤害、流血、常规 / 临时炁、延迟获得炁、降低污染、玩家护盾、伤害减免、属性增强与随机移除负面状态。数值按不变量 2 落 [`03_rules.md`](03_rules.md) 与 `data/`；被动卡的两条常驻效果也已接入战斗（决策 #94）。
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
- **有序抽牌（例外，仅教程）**（决策 #243）：`CardPiles.draw_in_order = true` 时改为 `CardPile.take_next()` **按顺序取最前一张**，牌序 = 卡组 `entries` 的书写顺序（`DeckDefinition.expand()` 按 entries 顺序展开）。弃牌堆搬回抽牌堆时按原顺序接到尾部，**全程不重洗**，所以同一套卡组每次都抽到同样的牌。开关由 `Battle.force_ordered_draw` 在 `start()` 之前设置；正式战斗恒为 `false`，规则 3 的随机抽牌不受影响。
- **战斗结束后牌堆全部清空、所有战斗牌回到卡组**——含**被消耗的**牌，对应 `CardPiles.end_battle()`（清空四堆并把这一场的卡交回调用方）；单独保存的被动卡不进入牌堆流转。牌堆是**战斗期**的结构，不跨战斗保留；下一场战斗再用 `start_battle(卡组)` 重新洗入抽牌堆。

## 卡牌数据结构

`CardDefinition` 定义身份、效果与卡牌类别（资源放 `data/cards/<card_id>.tres`）：

| 字段 | 含义 |
|---|---|
| `card_id` | 卡牌标识，同时用作引用键与资源文件名；蛇形小写（见 [`08_naming.md`](08_naming.md)） |
| `role_id` | 所属角色标识 |
| `display_name` | 卡面显示名 |
| `description` | 卡面文字（效果说明）。**效果本身在 `effects` 里**；描述文字以 [`../setting/cards.md`](../setting/cards.md) 的「效果」原文为准（决策 #120）——不另行补写持续回合数、上限等附加说明，数值以实现与 `03_rules.md` 为准。无极的卡把它当作**兜底描述** |
| `description_short` | **简化描述**：卡组编辑里卡面只显示这一条（决策 #138），鼠标悬停时右侧弹出「特殊名词」介绍框；留空时回落到 `description` |
| `description_yang` / `description_yin` / `description_both` | **无极专属**：只注入阳 / 只注入阴 / 阴阳同时注入时各自显示的卡面描述（决策 #137）。局内手牌按「当前要打出的那一路」取其中一条（`Battle.card_display_mode()` + `description_for_mode()`）；缺哪一条就回落到 `description` |
| `fx_name_yang` / `fx_name_yin` / `fx_name_both` | **多形态卡**的卡牌特效名（决策 #280）；`fx_name_for_mode(mode)` 按当前结算形态取，空串回落 `display_name`。无极 8 卦均已填写三形态名 |
| `effects` | **效果列表**（`CardEffectDefinition`），按数组顺序结算 |
| `is_passive` | 是否为被动卡；被动卡不进入四个战斗牌堆 |
| `route_id` | 路线被动卡的路线标识（一念：伏魔罗刹 = `demon`、法天象地 = `god`）；普通卡留空。路线被动卡用它与 `UltimateDefinition.route_id` 匹配并限制对应路线的秘技选择（决策 #290） |
| `polarity` | **无极专属**的阴阳标记（枚举 `Polarity`：`NONE` / `YIN` / `YANG`）。既是卡牌的固有阴阳，也是「未注入能量时按当前阴阳状态结算」的依据；卡框在战斗内另按当前路取三态（`CardDefinition.frame_state_for_mode()`，决策 #287），局外才用固有阴阳；**不写进 `description`**（决策 #112） |
| `element` | **无极专属**的五行标记（枚举 `Element`：`NONE` / `METAL` / `WOOD` / `WATER` / `FIRE` / `EARTH`）。卡面上那枚透明大字用它；**不写进 `description`**（决策 #112） |
| `target` | **需不需要指定目标**（枚举 `Target`：`NONE` / `ENEMY`）。`ENEMY` = 出牌前必须先瞄准一个敌人；`needs_target()` 就是 `target != NONE` |

`CardEffectDefinition` 字段为 `kind`、`amount`、`inject_bonus`、`inject_threshold` 与 `inject_hits_per_point`。效果枚举依次包括 `DAMAGE`、`APPLY_BLEED`、`GAIN_ENERGY`、`GAIN_NEXT_TURN_ENERGY`、`REDUCE_POLLUTION`、`GAIN_PLAYER_SHIELD`、`APPLY_UNLOAD`、`REMOVE_PLAYER_WEAK`、`GAIN_TEMPORARY_ENERGY`、`APPLY_PLAYER_ATTRIBUTE_BUFF`、`REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS`；决策 #280 末尾追加 `AMPLIFY_ENEMY_FANIN` 与 `SWAP_EXTRACTED_ENERGY`（新成员只能追加在末尾）。费用、卡牌类型与稀有度仍未定。

云岚的被动卡由 `DeckDefinition.passive_card` 单独保存，不计入 `entries`、`expand()` 或 `total_count()`，因此不会进入本场战斗的四个牌堆。当前被动卡可由编辑器选择并随运行期卡组保存；`Battle.start()` 会读取它并在战斗中生效，效果按 `card_id` 判定（见下表的「效果」列）。

### 有目标的卡怎么出

- **`target = ENEMY` 的卡不能点了就结算**：`Battle.play_card()` 会**拒绝**它，必须走「拿起 → 瞄准 → 释放」
  （`begin_aim()` / `release_aim()`，见 [`01_core_loop.md`](01_core_loop.md) 与 [`05_ui_hud.md`](05_ui_hud.md) 的「手牌与瞄准」）。
- **瞄准期间这张牌仍属于手牌堆**：四堆守恒（上方规则 1）不允许把它挪到别处；卡面从手牌位置飞到屏幕中央并以 0.3 透明度显示，取消时飞回原手牌位置，随后按当前手牌重建卡面；成功释放后进入弃牌堆。
- **`Target` 目前只有"敌人"一种**，因为场上还没有别的可选对象（没有友方、没有格子）。**新目标类型只能追加在末尾**（枚举值存进 `.tres`）。
- **恐惧期间的出牌限制**：玩家处于恐惧时，若主动卡的效果中包含造成伤害的效果，整张卡不可打出；混合伤害与防御 / 功能效果的卡也不可打出，不部分结算；不新增卡牌分类字段。

卡面**长什么样**（外框、五行大字、名称与描述的位置）归 [`05_ui_hud.md`](05_ui_hud.md) 的「卡面约定」；**卡面按角色 + 卡面状态取图**，存在角色身上（`RoleDefinition.card_frame_textures` / `card_frame_texture_for()`，见 [`14_roles.md`](14_roles.md)）。卡面**只有名称 + 描述，没有插画**（决策 #111）。**卡面状态**：云岚用 `default`；无极固有用 `polarity`，战斗内另按当前阴阳路取 `yin` / `yang` / `neutral`（阴阳同调 → 太极 `neutral`；由 `Battle.card_display_mode()` + `CardDefinition.frame_state_for_mode()` 产生，决策 #287）；卡面上的**五行大字**是另一层，只做标识、不进描述。

## 三选一卡（决策 #257）

从某个牌堆取出最多 3 张让玩家选 1 张，三个字段按需求组合（`CardDefinition`）：

| 字段 | 作用 |
|---|---|
| `choice_pile` | 从哪个牌堆取：`draw`（抽牌堆）/ `discard`（弃牌堆） |
| `choice_play` | 选中后**直接打出**（走瞄准 / 释放流程） |
| `choice_to_hand` | 选中后**加入手牌**（与 `choice_play` 互斥；念的「来生预取」用它） |

- **没被选中的牌一律按原顺序放回来源牌堆**（`Battle._return_unchosen_choice_cards()`）。不这么做的话每用一次三选一，卡组就会少两张，违反「卡牌只存在于四个牌堆里」。
- 牌堆不足 3 张时按实际数量给出；牌堆为空则只记日志、卡牌正常进弃牌堆，不吞牌。
- **选中的卡按「正常出牌」完整结算**（`Battle.release_aim()` 的选中卡路径，决策 #305）：先入弃牌堆、放回没选中的牌，再带结算闸门与 `_current_cast_card` 走 `_apply_effects()` → `_finish_card_resolution()`。选中卡自己的效果照常生效——现世本我族卡（往生溯回把自己选出来打）会按 `choice_play` / `choice_to_hand` 再入三选一 / 入手牌，不落回基础「抽2选1弃」分支；外层未选中的牌必须在嵌套选择前归还，否则嵌套的 `_play_choice_cards` 清空会把它们弄丢。

## 已有卡牌

卡牌资源放 `data/cards/<card_id>.tres`（`data/cards/` 目录已建立）。云岚当前卡池有 13 张：

| 卡牌 | `card_id` | 类型 | 效果（结构化） |
|---|---|---|---|
| 炁体源流 | `qi_body_origin_flow` | 被动 | **每玩家回合开始、拿到本回合的炁之后**按当前炁算一次并**锁定整回合**：每 6 点炁造成伤害 +1、每 5 点炁受到的每段伤害 -1（阈值与步长见 `combat_rules.tres`）；回合内出炁 / 提取都不重算；玩家状态栏显示「炁体源流·攻 / ·防」层数 |
| 煞炁五劫 | `five_calamities_of_malignant_qi` | 被动 | 每**使用满 6 点炁**（按卡牌实际注入的点数累计）对随机存活敌人造成 4 点伤害并清空进度；状态栏显示当前进度层数 |
| 炁灵风刃 | `qi_spirit_wind_blade` | 主动 | `DAMAGE 5`（每注入 1 点 +2）+ `APPLY_BLEED 1`（每注入 3 点额外 +1 层）；`target = ENEMY` |
| 炁行丹田 | `qi_circulating_through_dantian` | 主动 | 每注入 3 点炁，在下个玩家回合开始获得 4 点炁 |
| 吐纳术 | `breathing_technique` | 主动 | 获得 1 点炁并降低 2 点污染（每注入 1 点炁额外降低 2 点）；无需目标 |
| 化劲·卸力 | `neutralizing_force_unloading_power` | 主动 | 获得 15% 伤害减免（每注入 1 点炁 +3%，叠加上限 100%）；无需目标。**卡名保留「卸力」，状态名已改为「伤害减免」**（决策 #112） |
| 掌心雷 | `hand_thunder` | 主动 | `DAMAGE 4` + `inject_bonus 3`（每注入 1 点炁 +3）；`target = ENEMY` |
| 源流护体 | `origin_flow_protection` | 主动 | 获得 2 点护盾（每注入 1 点炁 +3）；无需目标 |
| 静炁凝神 | `calming_qi_focusing_spirit` | 主动 | 随机移除 1 层玩家负面状态（每注入 2 点炁额外移除 1 层）；无需目标 |
| 炁刃·无形 | `qi_blade_formless` | 主动 | 每段造成 3 点伤害（每注入 1 点炁 +1 段）；`target = ENEMY` |
| 云露凝炁 | `cloud_dew_condense_qi` | 主动 | 获得 1 点临时炁（每注入 2 点炁额外获得 3 点）；无需目标 |
| 万炁归元 | `myriad_qi_return_to_origin` | 主动 | 获得 20% 伤害与护盾增幅（每注入 1 点炁 +10%，向下取整）；无需目标 |
| 聚炁蓄势 | `gather_qi_charge` | 主动 | 获得 2 点蓄势；每注入 1 点炁额外获得 2 点蓄势。`xushi` 下一张牌每个伤害 / 护盾效果各加层数，随后清空；本牌新获得的蓄势不受旧层消耗影响；无需目标 |

- **效果是数据**：`CardDefinition.effects` 是一组 `CardEffectDefinition`，按数组顺序在出牌阶段即时结算。新增已有类型的效果通常只需配置 `.tres`；增加效果类型则需追加枚举并实现结算。
- **卡组**：云岚的**默认卡组是已有 10 张主动卡 + 被动「煞炁五劫」**（`data/decks/yunlan.tres`，决策 #255 修订 #95），由 `RoleDefinition.deck` 引用；玩家不编辑也能直接开打，编辑只在本次运行覆盖默认值。**非被动卡的种数按角色走**：云岚 10 种、无极 8 种（`RoleDefinition.required_active_card_count`，`0` 表示沿用 `DeckEditorSettings.target_active_card_count`，决策 #103）。卡组编辑确认后，`RunSession` 为本次运行保存**正好 1 张被动卡与该角色要求的种数**（每种 1 张，**不再自动补牌**；数量不符时编辑界面的「确定」按钮不可点）。战斗使用此运行期卡组覆盖默认卡组，被动卡仍独立保存、不进入牌堆。
- **牌堆持有的是"卡资源的引用"**：10 张掌心雷指向**同一个** `CardDefinition` 实例。所以 `CardPile.has_card()` 只能回答"这张资源在不在堆里"，**判断张数要用 `size()`**；"再打一次同一张资源"其实是打出另一张同名副本，这是正确行为。
- 卡牌没有独立费用字段；若提取了炁，打出任何卡时都会注入并消耗已提取炁。

## 无极的卡牌（决策 #114）

无极有 **8 张八卦主动卡 + 2 张被动卡**，全部 `role_id = "wuji"`：

| 卡牌 | `card_id` | 阴阳 | 五行 | 目标 |
|---|---|---|---|---|
| 乾 | `qian` | 阳 | 金 | 无 |
| 坤 | `kun` | 阴 | 土 | 无 |
| 巽 | `xun` | 阴 | 木 | 敌人 |
| 震 | `zhen` | 阳 | 木 | 敌人 |
| 坎 | `kan` | 阳 | 水 | 无 |
| 离 | `li` | 阴 | 火 | 敌人 |
| 艮 | `gen` | 阳 | 土 | 敌人 |
| 兑 | `dui` | 阴 | 金 | 敌人 |
| 阴阳无极 | `yinyangwuji` | ——（`neutral` 卡面） | —— | 被动 |
| 道合五行 | `daohewuxing` | ——（`neutral` 卡面） | —— | 被动 |

- **一张牌三套效果**：每条效果带 `mode`（`YANG` / `YIN` / `BOTH`）。打牌时按这次注入的阴 / 阳点数选一路——**只注阳走阳、只注阴走阴、两种都注走阴阳**（前 1 点阴 + 1 点阳是门槛，之后的额外点数才吃加成），**一点没注就按玩家当前的阴阳状态走**。具体口径见 [`../setting/cards.md`](../setting/cards.md) 的通用约定。**当前阴阳状态在每张牌结算后按本次注入更新**（阴点多于阳点 → 阴，阳点多于阴点 → 阳；没注入或阴阳同点保持不变），之后未注入的牌沿用这一状态，直到再次改变（98 #1）。
- 卡面状态与五行大字见 [`05_ui_hud/card.md`](05_ui_hud/card.md)：战斗内无极卡框按当前阴阳取 `yin` / `yang` / `neutral`（阴 / 阳 / 阴阳同调 → 太极），局外与被动牌按固有 `polarity`；五行是卡面上的一枚透明大字，**都不写进 `description`**。
- **效果种类**：`CardEffectDefinition.Kind` 为无极追加了群体伤害、按最大生命百分比伤害、无视护盾直扣、力量 / 敏捷、跨回合护盾、存血、敌人数值降低 / 减伤 / 护盾削减、灼烧与引爆、限时减伤、按分级眩晕、额外打出、残影、回响、事件触发、消除负面并回血、夺取属性、开启反弹等成员；云流绝炁追加了「按各敌人最大生命值百分比施加状态」；断网重连·全服掉线追加了「全体均摊总额伤害」与「施加状态并封顶」。**新成员只能追加在末尾**。
- **两张被动卡的效果已接入战斗**（决策 #115）：「阴阳无极」在能量与卡的五行属性相合时给本张卡 +20%、相反时返还一半注入量到另一种能量（阴阳同时注入不触发）；「道合五行」在上一张卡的五行**生**当前卡五行时，按当前卡的五行触发一次效果（生木降污染 / 生火打随机敌人 / 生土给护盾 / 生金给伤害增幅 / 生水给伤害减免）。数值在 `data/combat_rules.tres`。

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
- **各角色的起始卡组**：云岚**默认十张主动卡 + 被动「煞炁五劫」**（决策 #255），运行期编辑会覆盖它；无极**保留固定的 8 张八卦主动卡 + 1 张自选被动**。两套初始化机制仍是有意设计，口径见 [`14_roles.md`](14_roles.md) 的「卡组初始化」。
- **手牌上限**：抽牌数决定常态手牌量，但玩家可以靠不弃牌囤牌（见 [`01_core_loop.md`](01_core_loop.md) 的待定）；要不要独立上限未定。
- **牌堆的界面呈现**：三个牌堆的数字已经接到界面；点击局内「卡组」或任一牌堆会弹出只读的 `CardCollectionViewer`（决策 #265）——卡组展示 `Battle.opening_deck_cards` 的**开局卡组快照**（被动卡置首 + 按张数展开的主动卡，不受战斗中变化影响），三个牌堆展示**点击当时**各自的牌；空牌堆同样弹出并显示「0 张」与空提示。
- 云岚当前 13 张卡牌的卡面都是「名称 + 描述」，**不配插画**（决策 #111）；插画相关字段与占位图已随这次改造删除。

## 卡牌实现方式

每张卡每个形态的实际实现（伤害/状态/护盾/系数）见 [`16_cards_implementation.md`](16_cards_implementation.md)，
由 `data/cards/*.tres` **自动生成**；**每次改卡后重新生成并给项目所有者过目**，用于核对「卡面描述 vs 实际实现」。

重生成命令（仓库根目录）：

```
godot --headless --path . --script res://tools/generate_card_implementation.gd
```

该文件分两块：**自动区**（`AUTO-GENERATED` 标记之间，重生成时整块覆盖）与**人工补充区**（`MANUAL` 标记之间，重生成**原样保留**）。
Bug 修复记录**不写进这里**，写在 [`../bug解决.md`](../bug解决.md)（决策 #154 之后的 C10 口径）。


## 卡牌效果的三接口（决策 #154）

局内效果统一为三种接口，数值配置在 `data/cards/*.tres`：

| 接口 | 效果 kind | 说明 |
|---|---|---|
| **能量** | `GAIN_ENERGY` + `energy_mode` / `energy_pool` | 常驻 / 临时 / 下回合；主能量 / 第二能量 / 两者 |
| **伤害** | `DAMAGE` / `DAMAGE_ALL_ENEMIES` / `DAMAGE_PERCENT_MAX_HEALTH_ALL` / `DAMAGE_DIRECT` / `DAMAGE_SELF` | `DAMAGE_SELF` 可取负（回复/降污）；`damage_source` 支持固定 / 按已损生命% / 按存血% |
| **状态** | `APPLY_STATUS` + `status_id` | 负层数 = 移除；复合 id：`negative_random` / `steal_strength` / `cleanse_and_heal` / `burn_detonate` / 各特殊状态 |

- **白名单**：护盾类（`GAIN_*SHIELD`）、召唤残影（`SUMMON_CLONE`）、四张被动卡保留专用实现。
- **每形态参数**：`CardDefinition.target_yang / target_yin / target_both` 与 `needs_target_for_mode()` 决定该形态是否需要选目标（震·阴无、离·阴有等）。
- **实现核对**：每次改卡后用 [`16_cards_implementation.md`](16_cards_implementation.md) 对照 `docs/setting/cards.md` 描述。


## 三形态文案与一念路线（决策 #201/#202）

- `CardDefinition` 三份文案：`description_yang` / `description_yin` / `description_both`；`description_short` 用于卡组编辑 / 牌堆查看 / 山海录，也是选卡覆盖层未传文案时的回落。战斗内手牌、飞行、弃牌选中显示当前路线文案；选卡层由 `InGame` 传入当前路线文案（决策 #288）——完整三路 `description` 不直接铺在 242×372 卡面上。
- 无极：按注入阴阳取 `yang` / `yin` / `both`。
- 一念：`description_yang`=神路线、`description_yin`=魔路线；`card_display_mode()` 对 `role_id == "yinian"` 按当前路线返回 `yang`/`yin`，局内只显示单形态。
- 卡组池：`data/deck_editor_settings.tres` 的 `cards` 现含四个角色共 **68 张**（原 22 + 网瘾 46 张左右，含被动与特殊卡；进化卡不入池）。
- 卡组选择：网瘾用 `RoleDefinition.deck_options`（3 套）；一念按 `card_pool` 临时拼「10 主动 + 1 路线被动」。
