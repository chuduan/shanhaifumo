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

角色选择界面从 `data/role_select_settings.tres` 的 `roles` 数组读取角色定义资源；**新增角色需创建 `data/roles/<role_id>.tres` 并将其引用加入列表**，不必改脚本。每个资源是一个 `RoleDefinition`：

| 字段 | 含义 | 云岚的值 | 占位角色的值 |
|---|---|---|---|
| `role_id` | 角色标识，同时用作引用键与贴图前缀；蛇形小写 | `yunlan` | `role_1` … `role_3` |
| `display_name` | 角色名（界面上的「名字」） | 云岚 | 空 |
| `pollution_max_text` | 污染值**上限**的显示文案（描述面板顶部一行里、污染值图标旁的数字）；只负责显示 | `100` | 空 |
| `pollution_max` | 战斗使用的污染值**数值上限**；`0` 表示尚未配置，不能启动遭遇 | `100` | `0` |
| `draw_count` | **抽牌数**：抽牌阶段会一直抽牌直到手牌数量等于它（见 [`01_core_loop.md`](01_core_loop.md)）。**0 表示尚未设置** | `4` | `0` |
| `energy_name` | **能量的叫法**（云岚 = 「炁」）。留空表示该角色的能量还没有定 | `炁` | 空 |
| `progress_name` | 能量**进度**的叫法 | `进度` | 空 |
| `starting_energy` | **开局能量**：战斗开始时拥有几点（挂点：战斗开始，见 [`04_combat.md`](04_combat.md)）。0 表示尚未设置 | `3` | `0` |
| `energy_per_turn` | **每回合回复的能量**（挂点：玩家回合的**回合开始阶段**，见 [`01_core_loop.md`](01_core_loop.md)） | `1` | `0` |
| `progress_per_damage` | **每 1 点伤害获得的进度**（造成或受到都算） | `1` | `0` |
| `progress_per_energy` | **多少点进度换 1 点能量** | `10` | `0` |
| `secondary_energy_name` | **第二种能量**的叫法（无极 = 「阳」）。留空表示该角色**只有一种能量** | 空（只有炁） | 空 |
| `secondary_starting_energy` | 第二种能量的**开局点数** | `0` | `0` |
| `secondary_energy_per_turn` | 第二种能量**每回合回复**的点数 | `0` | `0` |
| `secondary_energy_texture` | 第二种能量的**图标**（战斗场景第二个能量圆圈）；留空回落占位圆圈 | 空 | 空 |
| `required_active_card_count` | 卡组里**必须携带的非被动卡种数**；`0` 表示沿用 `DeckEditorSettings.target_active_card_count`（全局 10） | `10` | `0` |
| `max_cards_per_turn` | 角色**出牌数**：每个玩家回合最多打出的非被动卡张数，同时是「能量枯竭」状态每回合恢复到的层数；`0` 表示不限制（也就没有这个状态） | `3` | `3` |
| `skip_discard_phase` | **跳过弃牌阶段**（决策 #116）：为真时点「回合结束」直接进入敌人回合，不停在弃牌选择界面 | `false`（云岚保留弃牌） | `true`（无极） |
| `intro_text` | 简介 | 气功师 | 空 |
| `ability_text` | 能力 | 能量灌注：能将能量注入卡牌引发特殊效果 | 空 |
| `poster_texture` | 角色海报，选中时作整屏背景；留空则用 `RoleSelectSettings.poster_fallback_texture` 兜底 | `yunlan_poster.png` | 空（回落兜底） |
| `silhouette_texture` | 角色剪影，显示在下方方框里 | `yunlan_cut.png` | 空（方框内为空） |
| `ingame_texture` | 角色在**局内界面**的形象（屏幕左侧那一个） | `yunlan_ingame.png` | 空（局内角色区留空） |
| `ultimate_texture` | 奥义按钮上的图案；留空则用圆形底衬 | `yunlan_ultimate.png` | 空（回落圆形底衬） |
| `ultimate_name` | 奥义名称 | 无尽炁海 | 空 |
| `ultimate_description` | 奥义说明；角色选择与局内悬停奥义图标时显示 | 获得等同于当前非临时炁数量的临时炁；玩家回合结束后消失；冷却 0 回合，每个玩家回合最多一次 | 空 |
| `ultimate_temporary_energy_multiplier` | 每点当前非临时能量转化为临时能量的倍率；`0` 表示无此奥义 | `1` | `0` |
| `ultimate_cooldown_rounds` | 奥义再次可用前需要经过的玩家回合数；`0` 表示下一玩家回合即可再次使用 | `0` | `0` |
| `energy_texture` | **能量图标**：战斗场景手牌区左下角圆圈里的图案；留空则回落到配置里的占位圆圈。无极用它当**整条旋转的阴阳鱼**（决策 #151） | `yunlan_energy.png` | 空（回落占位圆圈） |
| `energy_pair_halves` | 无极旧方案：两半鱼贴图（决策 #150）。**现在不再使用**（能量改成单按钮旋转整鱼，决策 #151），字段保留以便回退 | 空 | 空 |
| `card_frame_textures` | 该角色的**卡面**：**卡面状态 → 贴图**的字典，用 `card_frame_texture_for(state)` 查（查不到回落 `default`）。状态来自卡自己的 `polarity`：云岚只有 `default`；无极有 `yin` / `yang` / `neutral`（决策 #112）。字典为空时用兜底卡面 `CardSettings.default_frame_texture` | `{ "default": cards/yunlan_cardframe_default.png }` | 空（回落到兜底卡面） |
| `deck` | 该角色的**默认卡组**（`DeckDefinition`，放 `data/decks/<role_id>.tres`）。**云岚的默认卡组留空**（决策 #95），实际卡组由运行期卡组编辑产出；战斗开始时主动卡全部进抽牌堆（见 [`09_cards.md`](09_cards.md)） | `decks/yunlan.tres`（**空**） | 空（还没有卡组） |

- **出牌机制归角色自定义**：云岚的机制是**注能 X**——往卡里注入 ≥ X 点炁后触发额外效果（见 [`09_cards.md`](09_cards.md) 的「云岚的卡牌机制：注能」）；奥义「无尽炁海」按当前未消耗的非临时炁生成临时炁，基数包含已提取但未注入的常规炁、不包含临时炁；消耗时临时炁优先，玩家回合结束时清除。各角色的能量与奥义参数由角色定义资源提供（见 [`03_rules.md`](03_rules.md)）。
- **卡组编辑**：从角色选择界面进入，**必须**选正好 1 张被动卡与**该角色要求的非被动卡种数**（云岚 10、无极 8，见 `RoleDefinition.required_active_card_count`；不再以掌心雷补足；数量不符时「确定」按钮变灰，区块标题里的「必须选满 N 种」跟着角色变）。确认后仅在当前运行期间覆盖默认卡组；取消不保存。**默认卡组是空的，所以没编辑过就不能开打**；两张被动卡（炁体源流 / 煞炁五劫）的效果已接入战斗（决策 #94）。

## 角色名单

| 位次 | `role_id` | 角色 | 状态 |
|---|---|---|---|
| 1 | `yunlan` | 云岚 | **已接入界面与战斗**：文案、海报 / 剪影 / 奥义图案、抽牌数、出牌数 3、能量与进度、卡牌外框齐备；「无尽炁海」已接入，每玩家回合一次并生成回合末到期的临时炁；**不设固定默认卡组**（决策 #95），卡组由运行期卡组编辑产出，见下方「卡组初始化」 |
| 2 | `wuji` | 无极 | **已接入界面与卡池**：文案、剪影、局内形象与卡面齐备；抽牌数 8、卡组数量 8、出牌数 3、阴 / 阳两池能量都已实现；**8 张八卦主动卡 + 2 张被动卡已进卡池**（决策 #114），卡组编辑可用。**奥义、海报与能量图案仍未给**（见下方「无极的待补项」） |
| 3–4 | `role_2` … `role_3` | —— | 占位：`RoleDefinition.is_placeholder()` 为真，文案全空、三个贴图全为 null，界面上看不到内容（预期状态，不是显示故障） |

- 云岚与无极的设定草案在 [`../setting/roles.md`](../setting/roles.md)（**需求输入**，权威定义以本表与 `data/roles/<role_id>.tres` 为准）。
- 云岚的海报文件目前内容与占位底图相同（纯色），换正式美术只需替换 `yunlan_poster.png`，不用改配置。
- **切换是循环的**：首尾相接，所以第 1 位的「上一个」是最后一个；两个切换箭头永远可用，不做禁用态。
- **界面呈现**（布局、方框淡化、奥义明暗变化等）见 [`05_ui_hud.md`](05_ui_hud.md) 的「角色选择界面约定」。

## 无极的待补项

以下都由用户明确确认为「本次先不做 / 先留空、回落到占位」（决策 #103），**不是遗漏**：

| 待补 | 现在的表现 |
|---|---|
| 奥义（名称 / 效果 / 图案） | `ultimate_*` 全空：奥义按钮显示圆形底衬、悬停提示为空、局内奥义不可用 |
| 海报 | `poster_texture` 空 → 用 `RoleSelectSettings.poster_fallback_texture` 兜底底图 |
| 能量图案（阴 / 阳） | 两个能量圆圈都用配置里的占位圆圈，**不共用云岚的螺旋图案** |
| 卡牌与卡组 | **已补齐（决策 #114）**：卡池有 8 张八卦主动卡（`qian` / `kun` / `xun` / `zhen` / `kan` / `li` / `gen` / `dui`，正好等于要求的 8 种）与 2 张被动卡（`yinyangwuji` / `daohewuxing`），卡组编辑可以正常选满。两张被动的效果已接入战斗（决策 #115）；`is_deck_ready()` 只解决「能不能组出卡组」 |

## 待定

- **云岚被动卡效果**已接入战斗（决策 #94）；无极的两张被动也已接入（决策 #115）；无极的起始卡组为**固定的 8 张八卦主动卡 + 1 张自选被动**（见「卡组初始化」），奥义仍未定（用户已确认「先不做」）。
- **能量与进度上限**仍待定；进度换能量的口径已定（扣阈值、余数保留、每场战斗开始 / 结束清零，见 [`03_rules.md`](03_rules.md)）；已提取炁会在卡牌实际打出时注入并消耗，卡牌没有独立费用字段。
- **进度的「攒够一次同时给两种能量」已实现**（决策 #149）：无极的 `progress_per_energy = 10`，攒够 10 点自动兑换 **1 阴 + 1 阳**；兑换扣阈值、余数保留，进度每场战斗从 0 开始。
- **两种能量的注入还没有消费者**：`Battle.extracted_points_of_kind()` 会分别记账（决策 #103），但现有卡牌只看注入**总点数**；无极的卡牌做出来时才会用到「注入的是阴还是阳」。
- 角色名单与人数：第 3–4 位仍是占位，正式名单未定。
- 每个角色的**起始卡组**见下方「卡组初始化」与 [`09_cards.md`](09_cards.md)。
- 角色贴图里 `yunlan_energy.png`（与奥义图案不同的另一个螺旋）**已作为「能量」图标接入**——战斗场景手牌区左下角的圆圈显示它（`energy_texture`）。`yunlan_ingame.png` 已作为**局内形象**接入（`ingame_texture`），`yunlan_ultimate.png` 同时用于角色选择界面的奥义按钮与战斗场景的奥义圆圈。
- 卡组编辑入口已接通；奥义目标 / 行为仍未实现。角色选择与局内界面的细节见 [`05_ui_hud.md`](05_ui_hud.md) 的对应子文档。
- **角色专属卡牌外框**：机制与接线都已就绪（`card_frame_textures` + `card_frame_texture_for()` + 兜底卡面 `default_cardframe_default.png`）；云岚是 `{"default": yunlan_cardframe_default.png}`，无极是 `{"yin" / "yang" / "neutral": ...}` 三张。`default` 是**卡面状态**，后续一个角色可以有多套卡面（`<role_id>_cardframe_<状态>.png`），见 [`05_ui_hud/card.md`](05_ui_hud/card.md)。无极的三态由**每张卡的阴阳标记**决定（决策 #112 / #113）。

## 卡组初始化（两套机制，**不得统一**）

两个角色**有意**采用不同的卡组初始化方式（项目所有者确认：云岚不设固定默认卡组，无极保留独立固定起始卡组）。这是设计，不是需要消除的架构差异。

| | 云岚 `yunlan` | 无极 `wuji` |
|---|---|---|
| 固定默认卡组 | **不设**（决策 #95） | **保留**：固定的 8 张八卦主动卡 |
| 卡组资源 | `data/decks/yunlan.tres`（`entries` 为空） | 无 `data/decks/wuji.tres` |
| 卡池要求 | 非被动卡 **10 种** + 被动 1 张（`required_active_card_count = 10`） | 非被动卡 **8 种**（`required_active_card_count = 8`，`fixed_active_cards = true`）+ 被动 1 张 |
| 玩家可选范围 | 10 种非被动卡里自选 10 种（等于全部）+ 1 张被动 | 8 张八卦**全部预选、不可取消**，只能选 1 张被动（`yinyangwuji` / `daohewuxing`） |

- 云岚的 `data/decks/yunlan.tres` 仍由 `RoleDefinition.deck` 引用，但**内容为空**；它的用途是「默认卡组占位」，实际卡组由运行期卡组编辑产出。**掌心雷卡牌本身保留**（`data/cards/hand_thunder.tres`），取消固定默认卡组不等于删卡。
- 无极没有默认卡组资源：它的「固定」体现在**卡组编辑的预选规则**（8 张八卦不可取消），而不是一份 `DeckDefinition`。
- **运行期流程（现状）**：`RunSession.deck_for_role()` 优先用本次运行编辑确认过的卡组，否则回落到 `RoleDefinition.deck`；但 `RunSession.is_deck_ready()` **只认编辑确认过的卡组**，`RoleDefinition.deck` 为空或未编辑时「开始战斗」是灰的。因此**两名角色当前都必须先在卡组编辑里点一次「确定」才能开战**。
- **待确认**（不在本次擅自改动范围）：是否需要为无极新增一份默认卡组资源、让它在不编辑的情况下也能开战；以及云岚「不设固定默认卡组」是否意味着允许不编辑就开战。

## 无极的能量图案与固定卡组（决策 #140）

- `energy_texture` = `assets/textures/roles/wuji_taiji_new.png`（新整条旋涡，透明背景，1280×1280）：战斗里作为能量按钮贴图**缓慢旋转**，鼠标悬停暂停；点击按**红 / 深色分区**判定阳 / 阴（决策 #151）。
- `energy_kind_textures` = [`wuji_energy_yin.png`, `wuji_energy_yang.png`]：`[0]` 阴、`[1]` 阳，**只用于已提取的能量图标**（1280×1280 全画布分色图，同画布对齐、alpha 零重叠）；两半贴图缺失时也作按钮回退。
- `energy_kind_textures` = [`wuji_icon_yin.png`, `wuji_icon_yang.png`]：**已提取**的阴 / 阳图标（绕鼠标 / 吸附卡牌时显示）。
- `energy_pair_halves`：旧的两半拼图方案，**已停用**（决策 #151 改成单按钮旋转整鱼），字段保留以便回退。
- `fixed_active_cards = true`：卡组编辑里 8 张八卦卡**固定为选中**，玩家只能选被动卡。
