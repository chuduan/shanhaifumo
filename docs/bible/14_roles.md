# 角色（玩家可玩角色）

本模块描述**玩家可玩角色**：角色名单、各自的**出牌机制**、起始牌组，以及角色选择界面需要展示的信息。
核心循环见 [`01_core_loop.md`](01_core_loop.md)，牌与牌堆见 [`09_cards.md`](09_cards.md)，角色选择界面在局外流程中的位置见 [`13_outer_flow.md`](13_outer_flow.md)。
角色设定的**草稿**（手写、供 AI 读取的需求输入）在 [`../setting/roles.md`](../setting/roles.md)；本文件是它的权威定义方。

## 分工边界

- 本模块管**玩家可玩角色**的专属内容：名单、出牌机制、起始牌组、选择界面所需信息。
- **牌在哪**归 [`09_cards.md`](09_cards.md)（四个牌堆的流转规则）；本模块只管"这个角色的**卡组**里有哪些牌"，不管牌堆怎么运作。
- 角色与敌人共用的实体约定归 [`02_entities.md`](02_entities.md)；敌人归 [`10_enemy.md`](10_enemy.md)。
- 出牌机制**归角色自身定义**，不要用分支塞进公共流程。
- 角色贴图目录 `assets/textures/roles/` 放角色剪影、海报、秘技图案与**局内形象**（见 [`11_assets.md`](11_assets.md)）；命名以 `role_id` 为前缀（如 `yunlan_cut.png`）。
- 角色的**卡牌外框**不走 `roles/`，而是按角色放在 `assets/textures/cards/<role_id>/` 下（见 [`05_ui_hud.md`](05_ui_hud.md) 的「卡面约定」）。

## 角色定义字段

角色选择界面从 `data/role_select_settings.tres` 的 `roles` 数组读取角色定义资源；**新增角色需创建 `data/roles/<role_id>.tres` 并将其引用加入列表**，不必改脚本。每个资源是一个 `RoleDefinition`：

| 字段 | 含义 | 云岚的值 | 占位角色的值 |
|---|---|---|---|
| `role_id` | 角色标识，同时用作引用键与贴图前缀；蛇形小写 | `yunlan` | `role_1` … `role_3`（**早期占位写法**；`roles` 数组现为四个正式角色，已无占位条目，见「角色名单」） |
| `display_name` | 角色名（界面上的「名字」） | 云岚 | 空 |
| `pollution_max_text` | 污染值**上限**的显示文案（描述面板顶部一行里、污染值图标旁的数字）；只负责显示 | `100` | 空 |
| `pollution_max` | 战斗使用的污染值**数值上限**；`0` 表示尚未配置，不能启动遭遇 | `100` | `0` |
| `draw_count` | **抽牌数**：抽牌阶段会一直抽牌直到手牌数量等于它（见 [`01_core_loop.md`](01_core_loop.md)）。**0 表示尚未设置** | `4` | `0` |
| `energy_name` | **能量的叫法**（云岚 = 「炁」）。留空表示该角色的能量还没有定 | `炁` | 空 |
| `uses_energy` | 是否使用可提取能量；`false`（一念）没有能量池，开局与跨战斗能量恒为 0、不能提取，圆钮只显示觉醒程度 | `true` | `true` |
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
| `poster_texture` | 角色海报，选中时作整屏背景；留空则用 `RoleSelectSettings.poster_fallback_texture` 兜底 | `yunlan_poster.png` | `wuji_poster.png` / `wangyin_poster.png` / `yinian_poster.png`（2026-12-26 起四名角色均已换为 1920×1080 选角底片，分支决策 #5） |
| `silhouette_texture` | 角色剪影，显示在下方方框里 | `yunlan_cut.png` | 空（方框内为空） |
| `ingame_texture` | 角色在**局内界面**的形象（屏幕左侧那一个） | `yunlan_ingame.png` | 空（局内角色区留空） |
| `form_awakening_percent` | 进入路线形态（`god` / `demon`）所需的觉醒百分比；0 = 不按觉醒门控 | `0` | `0` |
| `ingame_form_textures` | 形态 id → 局内立绘；键 `default` / `god` / `demon`；缺失回落 `ingame_texture` | 空 | 空 |
| `energy_form_textures` | 形态 id → 能量主图标；缺失回落 `energy_texture` | 空 | 空 |
| `energy_orbit_form_textures` | 形态 id → 环绕能量主图标的能量2 图标；普通态无此项 | 空 | 空 |
| `energy_orbit_count` | 能量2 环绕数量；0 = 不环绕 | `0` | `0` |
| `ultimates` | 角色可选秘技的 `UltimateDefinition` 资源列表；每项含稳定 ID、名称、图案、释放全屏插画（`ultimate_art`）、效果说明、解封描述、释放条件（`release_conditions`）、路线限制（`route_id`）、是否需能量（`requires_energy`）、使用后是否结束回合（`ends_turn_after_use`）、是否本场战斗只能使用一次（`once_per_battle`）与结算配置 | `yunlan_ultimate`：无尽炁海；`yunliu_jueqi`：云流绝炁；`wangyin_duanwang`：断网重连·全服掉线 | `baguaguidao`：八卦归道；`yinyang_daozhuan`：阴阳倒转 |
| `energy_texture` | **能量图标**：战斗场景手牌区左下角圆圈里的图案；留空则回落到配置里的占位圆圈。无极用 `energy.png` 当**整条旋转的阴阳鱼**（决策 #151；2026-12-26 裁掉透明留白并填满 512²，决策 #299） | `yunlan_energy.png` | `wuji`=`energy.png`；`wangyin`=`wangyin_energy.png`；`yinian` 用三形态能量图 |
| `energy_pair_halves` | 无极旧方案：两半鱼贴图（决策 #150）。**现在不再使用**（能量改成单按钮旋转整鱼，决策 #151），字段保留以便回退 | 空 | 空 |
| `card_frame_textures` | 该角色的**卡面**：**卡面状态 → 贴图**的字典，用 `card_frame_texture_for(state)` 查（查不到回落 `default`）。固有状态来自卡自己的 `polarity`；战斗内当前路另按 `Battle.card_display_mode()` + `CardDefinition.frame_state_for_mode()` 取图（决策 #287）：云岚只有 `default`；无极有 `yin` / `yang` / `neutral`（决策 #112）；一念有 `default` / `god` / `demon`，战斗内觉醒达到 50% 后按当前形态优先取 `god` / `demon`（决策 #291）。字典为空时用兜底卡面 `CardSettings.default_frame_texture` | `{ "default": cards/yunlan_cardframe_default.png }` | 空（回落到兜底卡面） |
| `deck` | 该角色的**默认卡组**（`DeckDefinition`，放 `data/decks/<role_id>.tres`）。**云岚的默认卡组是已有 10 张主动卡 + 被动「煞炁五劫」**（决策 #255 修订 #95）；运行期在卡组编辑里确认过的卡组会覆盖它；战斗开始时主动卡全部进抽牌堆（见 [`09_cards.md`](09_cards.md)） | `decks/yunlan.tres`（10 + 1） | 空（还没有卡组） |

- **秘技选择与结算**：角色定义以 `ultimates` 列表提供可选项；`GameSession` 按 `role_id` 保存本次运行选择，未选择时默认当前路线可用列表第一项。带 `route_id` 的秘技受路线过滤与「先确认被动卡」门控（见下），其他角色仍维持原行为。角色选择界面点击秘技按钮展开选择框，选择后装备到该角色本次运行战斗；局内 HUD 图案、说明与 `Battle` 结算读取同一项 `UltimateDefinition`。云岚「无尽炁海」按当前未消耗的非临时炁生成临时炁；「云流绝炁」按秘技效果列表结算 30% 最大生命值伤害、10% 最大生命值生机断绝与自身 10% 本回合属性增强；无极「八卦归道」按本关八卦形态解封进度结算。具体角色效果见各自的资源与 [`03_rules.md`](03_rules.md)。
- **释放条件与冷却**：`UltimateDefinition.release_conditions` 是 `UltimateConditionDefinition` 列表（字段 `condition_kind` / `required_value` / `label_override`），全部满足才可释放；当前支持觉醒、八卦形态、造成伤害、格挡伤害、觉醒后梵音层数。冷却统一按「使用后等待 N 个完整回合」判断，使用当回合不计；`once_per_battle` 秘技每场战斗只能使用一次，用后角标显示「已用」且本场不可再用（新战斗重置）。局内圆钮显示第一个未满足条件，满足后显示冷却进度或「就绪」，悬浮列出全部条件、冷却与不可用原因。具体条件见 [`03_rules.md`](03_rules.md)。
- **卡组编辑**：从角色选择界面进入，**必须**选正好 1 张被动卡与**该角色要求的非被动卡种数**（云岚 10、无极 8，见 `RoleDefinition.required_active_card_count`；不再以掌心雷补足；数量不符时「确定」按钮变灰，区块标题里的「必须选满 N 种」跟着角色变）。确认后仅在当前运行期间覆盖默认卡组；取消不保存。**云岚有默认十张卡，不编辑也能直接开打**（决策 #255）；两张被动卡（炁体源流 / 煞炁五劫）的效果已接入战斗（决策 #94）。

## 角色名单

| 位次 | `role_id` | 角色 | 状态 |
|---|---|---|---|
| 1 | `yunlan` | 云岚 | **已接入界面与战斗**：文案、海报 / 剪影 / 秘技图案、抽牌数、出牌数 3、能量与进度、卡牌外框齐备；「无尽炁海」与「云流绝炁」已作为可选秘技接入并可在角色选择界面切换；云流绝炁造成 30% 最大生命值群体伤害、施加 10% 最大生命值的生机断绝，并给予自身本回合 10% 属性增强（决策 #281）；**默认卡组为已有十张卡 + 被动「煞炁五劫」**（决策 #255），见下方「卡组初始化」 |
| 2 | `wuji` | 无极 | **已接入界面、卡池与秘技结算**：文案、剪影、局内形象与卡面齐备；抽牌数 8、卡组数量 8、出牌数 3、阴 / 阳两池能量都已实现（上限各 5）；**8 张八卦主动卡 + 2 张被动卡已进卡池**（决策 #114），卡组编辑可用；八卦归道按各卦阴 / 阳形态进度解封，使用后重新封印，进度跨同关战斗保留、换关清零；2026-12-24 新增第二项「阴阳倒转」：无解封条件、冷却 1 回合，要求至少 1 个已提取能量，只交换已提取点的阴阳类型，不消耗提取点。海报 `wuji_poster.png` 与两项秘技图标（`baguaguidao.png` / `yinyang_daozhuan.png`）已接入；能量图案 `energy.png` 为整鱼旋转图（已裁透明留白填满按钮）。 |
| 3 | `wangyinshaonian` | **荧惑**（决策 #316 显示名由「网瘾少年」更名；内部 `role_id` 仍是 `wangyinshaonian`） | **已接入界面、三套卡组与战斗**（决策 #201）：文案（`intro_text` / `tagline_text` / `description_text`）、海报 / 剪影 / 局内形象与卡面齐备；抽牌数 5、出牌数**不限**（`max_cards_per_turn = 0`）、非被动卡 13 种；能量「电量」初始 60 / 上限 100 / 每回合 +20，副能量「回合电量」上限 30、回合结束清零；低电（支付后总电量 < 20）时主动与持续伤害减半；三连档位 0 / 20 / 40 电；三个被动（电子包浆 / 断网重连 / 弹幕护体）已接入。卡组由 `deck_options` 三套（A 电子包浆 / B 断网重连 / C 弹幕护体，`data/decks/wangyin_{a,b,c}.tres`）选一套，**不需先编辑卡组即可开打**。**卡面已换正式美术**（决策 #256）：`wangyin_cardframe_default.png` 为霓虹紫外框 + 透明内部，左上角徽章由运行时 `BatteryCost` 显示该卡 `battery_cost`（0 也显示），内部底色与浅色文字按角色配在 `CardSettings`。`ability_text` 已填主人确认的「电量掌控」能力文案（决策 #276）。**新增唯一秘技「断网重连·全服掉线」**（决策 #282）：本场实际支付 200 电解锁、0 冷却、不耗电、使用后立即结束当前回合并跳过敌方；伤害 16（低电 8）均摊、全体麻痹最多 2 层；全屏特写 `ultimate_art` 已接，按钮图标已接入 `wangyin_duanwang.png`。`wangyin_ingame.png` 为去黑底的新全身立绘、`wangyin_cut.png` 为新头像。 |
| 4 | `yinian` | 一念 | **已接入界面、固定卡池与三秘技**（决策 #201）：文案、海报 / 剪影 / 局内形象与卡面齐备；抽牌数 4、出牌数 3、非被动卡 10 种（`fixed_active_cards = true`，卡池 12 张 `card_pool`）；**卡牌无费用**，以觉醒值 0–100% 表现（`uses_energy = false`，无能量池），25 / 50 / 75 / 100% 四阶段已接入；路线由被动卡决定（伏魔罗刹 = 魔 / 法天象地 = 神）；必须先确认被动卡才可选秘技，且只能选当前路线（净世无量劫归神，决策 #290）；三秘技「九转轮回身」「罗刹焚世炎」「净世无量劫」（`data/ultimates/yinian_{jiushi,luocha,jingshi_wuliangjie}.tres`）；九转轮回身觉醒 50% 解封、每场战斗只能使用一次；罗刹焚世炎需觉醒 50% 且本场累计造成 200 伤害解锁，释放后累计伤害清零并重新累计（无固定回合冷却）；净世无量劫需造成伤害 75、格挡伤害 75、觉醒后梵音 20，冷却 3 回合，释放后清零三项进度；罗刹焚世炎的伤害按当前累计污染值（已损失污染值）计算，开局满血只造成基础 20 点；实际释放会执行各秘技自身效果，三秘技 `requires_energy = false`（决策 #277 / #290）；**不需先编辑卡组即可开打**。海报已换 `yinian_poster.png`（2026-12-26），三秘技图标 `yinian_luocha.png` / `yinian_jiushi.png` / `yinian_jingshi_wuliangjie.png` 已接入。**进化禅心悟道打出后「消失」**（决策 #305）：道化菩提 / 道化阎罗（`chanxin_skip`）结算后从弃牌堆搬进**消耗牌堆**（`CardPiles.exhaust_from_discard`），本场不再回到抽牌堆 / 弃牌堆；基础禅心悟道无消失条款，保留循环提供觉醒。三选一选中的卡按其自身效果完整结算（决策 #305，见 [`09_cards.md`](09_cards.md)）。`ability_text` 仍为空，由项目所有者提供。 |

- 四个角色（云岚 / 无极 / 网瘾少年 / 一念）的设定草案在 [`../setting/roles.md`](../setting/roles.md)（**需求输入**，权威定义以本表与 `data/roles/<role_id>.tres` 为准）。
- 四名角色的选角海报已于 2026-12-26 统一换为 1920×1080 选角底片（分支决策 #5）：`yunlan_poster.png`、`wuji_poster.png`、`yinian_poster.png`、`wangyin_poster.png`（荧惑沿用原有 `wangyin_` 前缀）；由 `RoleSelect/Background` 按 `STRETCH_SCALE` 铺满。审阅存档在 `docs/art_review/role_plates/`。**荧惑的整屏海报 2026-12-26 换成用户新提供的 `荧惑海报.png`（384×216 放大到 1920×1080）**（决策 #316）。
- **切换是循环的**：首尾相接，所以第 1 位的「上一个」是最后一个；两个切换箭头永远可用，不做禁用态。
- **界面呈现**（布局、方框淡化、秘技明暗变化等）见 [`05_ui_hud.md`](05_ui_hud.md) 的「角色选择界面约定」。
- **下方三个方框不是角色数**：`role_select.gd` 的 `SLOT_COUNT = 3` 是「上一个 / 当前 / 下一个」的**循环窗口**，四名角色共用这三个方框，与角色数量无关（决策 #254）。

## 无极的待补项

以下美术资源仍由用户明确确认为「本次先不做 / 先留空、回落到占位」（决策 #103），**不是遗漏**：

| 待补 | 现在的表现 |
|---|---|
| 能量图案（阴 / 阳） | `energy_texture` 已接入整鱼旋转图（`assets/textures/roles/energy.png`，1280×1280 透明底）；战斗只显示一个 `EnergyButton`，`SecondaryEnergyButton` 隐藏 |
| 卡牌与卡组 | **已补齐（决策 #114）**：卡池有 8 张八卦主动卡（`qian` / `kun` / `xun` / `zhen` / `kan` / `li` / `gen` / `dui`，正好等于要求的 8 种）与 2 张被动卡（`yinyangwuji` / `daohewuxing`），卡组编辑可以正常选满。两张被动的效果已接入战斗（决策 #115）；`is_deck_ready()` 只解决「能不能组出卡组」 |

> 无极的选角海报已由分支决策 #5 补齐（`wuji_poster.png`，1920×1080），不再属于待补项。

## 待定

- **云岚被动卡效果**已接入战斗（决策 #94）；无极的两张被动也已接入（决策 #115）；无极的起始卡组为**固定的 8 张八卦主动卡 + 1 张自选被动**（见「卡组初始化」）；八卦归道已接入运行时，解封进度跨同关多场战斗保留，开始新关时清零，使用后重新封印。
- **能量与进度上限**：无极的阴 / 阳两池上限已定为 `5`（`energy_max` / `secondary_energy_max`），兑换超出部分丢弃；其它角色能量上限仍待定。进度换能量的口径已定（扣阈值、余数保留、每场战斗开始 / 结束清零，见 [`03_rules.md`](03_rules.md)）；已提取炁会在卡牌实际打出时注入并消耗，卡牌没有独立费用字段。
- **进度的「攒够一次同时给两种能量」已实现**（决策 #149）：无极的 `progress_per_energy = 10`，攒够 10 点自动兑换 **1 阴 + 1 阳**；兑换扣阈值、余数保留，进度每场战斗从 0 开始。
- **两种能量的注入还没有消费者**：`Battle.extracted_points_of_kind()` 会分别记账（决策 #103），但现有卡牌只看注入**总点数**；无极的卡牌做出来时才会用到「注入的是阴还是阳」。
- 角色名单与人数：**四名角色均已接入界面与战斗**（决策 #201、#254）；**正式名单与人数（`ROLE-6`）仍待定**。网瘾少年的 `ability_text` 已填（决策 #276），只有一念仍为空、选人界面「能力」行留白，文案由项目所有者提供（`ROLE-7`）。
- 每个角色的**起始卡组**见下方「卡组初始化」与 [`09_cards.md`](09_cards.md)。
- 角色贴图里 `yunlan_energy.png`（与秘技图案不同的另一个螺旋）**已作为「能量」图标接入**——战斗场景手牌区左下角的圆圈显示它（`energy_texture`）。`yunlan_ingame.png` 已作为**局内形象**接入（`ingame_texture`）；`yunlan_ultimate.png` 现为「无尽炁海」的正式秘技图标（512² 圆形透明），角色选择界面与战斗场景的秘技圆圈共用；「云流绝炁」改用 `yunliu_jueqi.png`（2026-12-26，决策 #297）。
- 卡组编辑入口已接通；无极秘技按 `ultimate_effects` 结算，解封与重新封印进度由 `RunSession` 管理。角色选择与局内界面的细节见 [`05_ui_hud.md`](05_ui_hud.md) 的对应子文档。
- **角色专属卡牌外框**：机制与接线都已就绪（`card_frame_textures` + `card_frame_texture_for()` + 兜底卡面 `default_cardframe_default.png`）；云岚是 `{"default": yunlan_cardframe_default.png}`（2026-12-25 换成正式插画卡框），无极是 `{"yin" / "yang" / "neutral": ...}` 三张，网瘾少年是 `default`（`wangyin_cardframe_default.png`），一念是 `{"default" / "god" / "demon": ...}` 三张正式卡框。四名角色的外框共 8 张，连同兜底卡面共 9 张 PNG，实测**全部为 242×372**，与 `CardSettings.card_size` 及「贴图尺寸 = 显示尺寸」一致（决策 #254 / #288 复核；2026-12-25 新增两张后共 9 张，决策 #291）。`default` 是**卡面状态**，后续一个角色可以有多套卡面（`<role_id>_cardframe_<状态>.png`），见 [`05_ui_hud/card.md`](05_ui_hud/card.md)。无极的**固有**阴阳仍由每张卡的 `polarity` 决定（决策 #112 / #113）；战斗内卡框按当前阴阳动态选三态，局外按固有阴阳（决策 #287）。一念局内觉醒 50% 后按 `god` / `demon` 切换整套卡框，局外仍 `default`（决策 #291）。

## 卡组初始化（两套机制）

云岚与无极的卡组初始化方式**仍然不同**，但云岚已从「默认卡组留空」改为「默认已有十张卡」（决策 #255 修订 #95）。

| | 云岚 `yunlan` | 无极 `wuji` |
|---|---|---|
| 固定默认卡组 | **有**：10 张主动卡 + 被动「煞炁五劫」（决策 #255） | **保留**：固定的 8 张八卦主动卡 |
| 卡组资源 | `data/decks/yunlan.tres`（10 条 entry + `passive_card`） | 无 `data/decks/wuji.tres` |
| 卡池要求 | 非被动卡 **10 种** + 被动 1 张（`required_active_card_count = 10`） | 非被动卡 **8 种**（`required_active_card_count = 8`，`fixed_active_cards = true`）+ 被动 1 张 |
| 玩家可选范围 | 10 种非被动卡里自选 10 种（等于全部）+ 1 张被动 | 8 张八卦**全部预选、不可取消**，只能选 1 张被动（`yinyangwuji` / `daohewuxing`） |

- 云岚的 `data/decks/yunlan.tres` 由 `RoleDefinition.deck` 引用，现在是**可用的默认卡组**：10 张主动卡（掌心雷、源流护体、炁刃无形、吐纳法、云露凝炁、炁行周天、炁灵风刃、化力卸劲、万炁归元、静炁凝神）+ 被动「煞炁五劫」。教程关仍用 `data/decks/tutorial/yunlan.tres`（固定牌序），两者互不影响。
- 无极没有默认卡组资源：它的「固定」体现在**卡组编辑的预选规则**（8 张八卦不可取消），而不是一份 `DeckDefinition`。
- **运行期流程（现状）**：`RunSession.deck_for_role()` 依次取「本次运行编辑确认过的卡组 → `deck_options` 里选中的那套 → `fixed_active_cards` 的固定卡池 → `RoleDefinition.deck`」。`RunSession.is_deck_ready()` 的判定：教程模式直接返回真；网瘾少年与一念按 `role_id` 直接返回真（走 `deck_options` / 固定卡池，决策 #201）；其余角色**有编辑过的卡组就用它，没有就退回 `RoleDefinition.deck` 并按「1 被动 + N 主动」校验**——所以云岚现在不编辑也能开打，无极仍必须先在卡组编辑里点一次「确定」。
- **待确认**（不在本次擅自改动范围）：是否需要为无极新增一份默认卡组资源、让它在不编辑的情况下也能开战。

## 无极的能量图案与固定卡组（决策 #140）

- `energy_texture` = `assets/textures/roles/energy.png`（整条红 / 青旋涡，透明背景，1280×1280）：战斗里作为能量按钮贴图**缓慢旋转**，鼠标悬停暂停；点击按**红 / 深色分区**判定阳 / 阴，透明角无效，白 / 金高光由近到远采样红 / 暗区兜底（决策 #151 / #285）。
- `energy_kind_textures` = [`wuji_icon_yin.png`, `wuji_icon_yang.png`]：`[0]` 阴、`[1]` 阳，**只用于已提取的能量图标**（绕鼠标 / 吸附卡牌时显示）。
- `energy_pair_halves`：旧的两半拼图方案，**已停用**（决策 #151 改成单按钮旋转整鱼），字段保留以便回退。
- 两池上限各 `5`；进度兑换给两池各 +1 时同样按上限夹取。下方 5+5 圆点按上限生成。
- `fixed_active_cards = true`：卡组编辑里 8 张八卦卡**固定为选中**，玩家只能选被动卡。


## 新增可玩角色：网瘾少年与一念（决策 #201）

### 网瘾少年（`wangyinshaonian`）

- **电量**：主能量=电量（初始 60 / 上限 100 / 每回合 +20）；副能量=本回合电量（上限 30 / 每回合 +20，回合结束清零）。
- **局内能量显示**：电量 / 回合电量两个普通能量按钮都显示并带数字角标；电量图标保持静止，不进入无极的旋转整鱼模式。
- **消耗**：出牌先扣本回合电量，再扣普通电量；普通电量内临时电量优先于永久电量，不足不可出牌。
- **低电**：支付后总电量 <20 时，主动伤害与**持续伤害**都 ×0.5 向下取整、最低 1。
- **三连**：右键切档 0/20/40 电，对应三段总伤 2/5/10（`role_action_values`）；三段按总伤害均分、余数给前几段（合计不变）；低电先把总伤害折半再分段；有「养龙虾」时锁 20 档且免费。
- **被动**：电子包浆（施加负面叠层，满 5 层强化下张主动并返 10 电）、断网重连（累计消耗 25 电得缓存减伤，首次致命保 1 血清负面；层数显示在 HUD 左下角被动卡槽的状态行上，决策 #259）、弹幕护体（命中带负面目标叠弹幕，满 4 回 20 电 + 5 护盾）。
- **卡组**：三套 13 张（A 电子包浆 / B 断网重连 / C 弹幕护体），由 `RoleDefinition.deck_options` 提供，在角色选择界面或卡组编辑界面选择。
- **2026-12-24 降污卡**：A「滤芯回田·包浆归种」（10 电 / 冷却 1）、B「缓存清道·断网排污」（20 电 / 冷却 2）、C「弹幕除污·净屏护体」（15 电 / 冷却 1），分别在各自体系中追加 1 张；均为 `requires_pollution = true`、污染值为 0 时不可使用。

### 一念（`yinian`）

- **费用**：无费用（现有卡牌体系本就没有通用能量费用）。
- **出牌数**：每回合 3 次，超过后进入「能量枯竭」并在再次出牌时受伤。
- **路线**：**由卡组中选择的被动卡绑定**——`yinian_passive_luocha`（伏魔罗刹，`route_id = demon`）= 魔路线，`yinian_passive_fati`（法天象地，`route_id = god`）= 神路线；不再提供独立路线按钮。罗刹焚世炎只属魔，九转轮回身与净世无量劫属神（决策 #290）。
- **秘技选择**：必须在卡组编辑点「确定」确认被动卡后才开放；选择框只列当前路线项，切换路线会清除不兼容选择并回退到该路线首项（决策 #290）。
- **觉醒**：0–100%；符合条件的伤害每累计 10 点 +3%（余数保留）。神路线计「卡牌直接伤害 + 实际格挡」，魔路线计「卡牌直接伤害 + 实际生命损失」；持续伤害/反噬/自伤不计。
- **阶段**：25% 属性增幅；50% 全卡组进化 + 解锁奥义；75% 额外增幅（神路线每回合对敌 20% 属性削减）；100% 终极形态（神：全体攻击、单体 +50%；魔：无视护盾、25% 吸血）。
- **卡牌文案**：`description_yang`=神、`description_yin`=魔、`description_short`=基础/神/魔三行简版；局内按路线取单形态。
- **奥义**：九转轮回身（9 回合防御累积，每场战斗只能使用一次）、罗刹焚世炎（释放瞬间生命快照计算，觉醒 50% + 本场累计造成 200 伤害解锁，释放后清零累计伤害）、净世无量劫（20% 最大生命值全体伤害 + 梵音翻倍，至少施加 5 层；释放后三项进度清零）。
- **三态外观（决策 #286）**：`form_awakening_percent = 50`；`Battle.current_form_id()` 在 50% 前返回 `default`，达到后按路线返回 `god` / `demon`。普通态立绘沿用现有 `yinian_ingame.png`；神 / 魔态用新 600×1000 图（`ingame_form_textures`）。能量主图由 `energy_texture_for_form()` 取：普通 `yinian_energy.png`，神 / 魔对应能量1；`energy_orbit_count = 3`，用能量2 绕主图旋转（`energy_orbit_form_textures`）。所有查询缺失时回落到旧字段，不改变能量与卡牌规则。卡框同样随 50% 切换：一念 `card_frame_textures` 的 `default` / `god` / `demon` 三张，战斗内达到 50% 后按 `Battle.current_form_id()` 优先取形态框，局外与 50% 前用 `default`；魔化框深紫火焰上的文字配 3px 浅色描边（决策 #291）。
- **路线标记**：觉醒达到 50% 后，局内才显示「神化 / 魔化」状态标签（决策 #286）；仅用于标明本局路线，无数值效果。
- **能量**：`uses_energy = false`；不能提取，开局与跨战斗能量恒为 0，能量圆钮只显示觉醒程度（决策 #290）。

## 角色简介三段文本（决策 #235）

选人界面右侧面板按四段显示，字段都在 `data/roles/<role_id>.tres`：

| 字段 | 内容 | 示例（无极） |
|---|---|---|
| `intro_text` | 定位｜称号 | `符道师｜符宗天骄` |
| `tagline_text` | 一句诗 | `“八卦分阴阳，五行定符章”` |
| `description_text` | 简介段落（自动换行） | 符宗天骄的来历与修行 |
| `ability_text` | 能力说明 | `阴阳道法：…` |

布局偏移与字号在 `data/role_select_settings.tres`：`intro_offset`(44,150)、`tagline_offset`(44,196)、`description_offset`(44,236)、`ability_offset`(44,368)、`ability_font_size` 20（为网瘾少年长文案留足高度）。

- **四名角色的填写现状（决策 #254、#276 核对）**：`intro_text` / `tagline_text` / `description_text` 四个角色都已填；`ability_text` 已填云岚、无极、**网瘾少年**，只有**一念为空**（`ROLE-7`）。
