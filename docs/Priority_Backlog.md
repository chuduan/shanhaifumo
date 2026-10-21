# 未完成事项（Backlog）

> **这是什么**：把"已经定了但还没做"和"还没定"的事集中列在这里，一份给**人**、也给**AI 协作者**看。
> 目的是让任何接手的人不必把 16 个 Bible 模块的「待定」小节翻一遍才知道下一步做什么。
>
> **与 Bible 的关系**：本文件只做**索引与优先级**，**不定义规则**。每条都指向权威模块——
> 规则冲突时以 Bible 为准。设计一旦落定，先改 Bible 对应模块 + 追加一条决策，再回这里勾掉。
>
> **怎么维护**：做完一项就在该行的「现状 / 缺什么」栏写上 `已完成（决策 #NN）` 并简述做了什么；**不要删行**——
> 保留记录才能看出某个决定是何时、因为什么做的。新发现的事项按同样的编号规则追加。

## 记号

| 记号 | 含义 |
|---|---|
| `P0` | **下一步就该做**：不依赖任何未定设计，做完能让项目"真的能玩" |
| `P1` | 依赖已定规则，规则清楚、只差实现 |
| `P2` | 依赖尚未确定的设计；**先等拍板**，不要自己定 |
| `❓` | **需要项目所有者决定**（AI 不能自行决定，见 [`bible/_index.md`](bible/_index.md) 的工作流） |

编号前缀按系统分组（`LOOP-` 回合、`BATTLE-` 战斗界面、`CARD-` 卡牌、`ROLE-` 角色、`ENEMY-` 敌人、`LEVEL-` 关卡、`FLOW-` 局外流程、`TECH-` 技术债……），全文件唯一，可以放心互相引用。

## 先看这里：接下来最该做的三件事

1. **`ENEMY-1` + `LOOP-10` 让敌人参战**——手牌已经能点、能瞄准、能注入（`BATTLE-1/2` 已完成，决策 #52），但**敌人不掉血**：出牌结算出的伤害只记进 `Battle.total_damage`，场上没有任何变化。这是让"能玩的战斗"成立的最后一块。
2. **`LOOP-4` 弃牌阶段接界面**——四个阶段里唯一还没有任何入口的阶段；`CardPiles.discard_card()` 已就绪，缺"选哪张"的交互。
3. **`ROLE-3` 能量怎么花**——`❓` 云岚的「炁」只定了"怎么得"，没定"怎么花"。「注入」已按"每点扣 1 炁"实现（决策 #52），但**上限、清零、溢出**仍待拍板。

---

## 1. 回合与战斗循环

| 编号 | 事项 | 优先级 | 现状 / 缺什么 | 权威 |
|---|---|---|---|---|
| `LOOP-1` | 局内**回合循环**（8 个阶段） | `P0` | **骨架已完成（决策 #51）**：`scripts/battle.gd` 驱动全部 8 个阶段。仍未实现：结算阶段（无持续效果）、弃牌阶段（无选择）、敌人回合（占位不驱动敌人） | [`bible/01_core_loop.md`](bible/01_core_loop.md) |
| `LOOP-2` | 同一阶段内**多个效果的结算顺序** | `P2` `❓` | 拟定顺序（角色机制 → 卡牌效果 → 状态 → 敌人意图）但未定稿。定下来必须写进 [`bible/04_combat.md`](bible/04_combat.md) | [`bible/04_combat.md`](bible/04_combat.md) |
| `LOOP-3` | 抽牌阶段接 `CardPiles.draw_up_to(draw_count)` | `P1` | **已完成（决策 #51）**：每次进入抽牌阶段把手牌补到 4 | [`bible/01_core_loop.md`](bible/01_core_loop.md) |
| `LOOP-4` | **弃牌阶段**（回合末可选丢弃任意数量手牌） | `P1` | `CardPiles.discard_hand()` / `discard_card()` 已就绪，界面无入口 | [`bible/01_core_loop.md`](bible/01_core_loop.md) |
| `LOOP-5` | **手牌上限**要不要、超过怎么办 | `P2` `❓` | 抽牌数是"补到手牌数"，玩家不弃牌就能囤到超过它，之后抽牌阶段一直空转。要不要独立上限未定 | [`bible/01_core_loop.md`](bible/01_core_loop.md)、[`bible/09_cards.md`](bible/09_cards.md) |
| `LOOP-6` | 状态层数在哪个阶段递减 / 「持续 N 回合」的到期口径 | `P2` `❓` | 完全没有状态系统，连字段都没有 | [`bible/01_core_loop.md`](bible/01_core_loop.md)、[`bible/02_entities.md`](bible/02_entities.md) |
| `LOOP-7` | 一场战斗的**胜负判定与善后** | `P1` | 规则"污染值满即失败"已定，但判定时机与"战斗结束后做什么"（含 `CardPiles.end_battle()` 的调用点）没有实现 | [`bible/03_rules.md`](bible/03_rules.md)、[`bible/04_combat.md`](bible/04_combat.md) |
| `LOOP-8` | 连锁 / 打断 / 入场效果 / 死亡离场的结算时机 | `P2` `❓` | 未定 | [`bible/04_combat.md`](bible/04_combat.md) |
| `LOOP-9` | 弃牌是否有收益或限制；能否"弃到手牌为 0 强制" | `P2` `❓` | 未定 | [`bible/01_core_loop.md`](bible/01_core_loop.md) |
| `LOOP-10` | **让敌人真正参战**（意图 → 效果 → 施加伤害 / 加污染值） | `P0` | 敌人回合 3 个阶段照常经过但**不驱动任何敌人**；卡牌伤害只累计到 `Battle.total_damage`，不施加给目标 | [`bible/10_enemy.md`](bible/10_enemy.md)、[`bible/04_combat.md`](bible/04_combat.md) |

## 2. 战斗场景（界面）

设计文档的阶段一（静态布局）**已完成**（决策 #47–#49）。剩下的是阶段二 / 三。

| 编号 | 事项 | 优先级 | 现状 / 缺什么 | 权威 |
|---|---|---|---|---|
| `BATTLE-1` | 手牌区接**真实卡面**（`Card.tscn` / `CardView`） | `P0` | **已完成（决策 #52）**：手牌是真实卡面 `HandCard0…N`（缩放 0.8 = 176×256）；占位卡槽只在战斗未启动时出现 | [`bible/05_ui_hud.md`](bible/05_ui_hud.md)、[`bible/09_cards.md`](bible/09_cards.md) |
| `BATTLE-2` | 手牌**点击出牌**、悬停抬起、选中 | `P0` | **已完成（决策 #52、#70、#74）**：悬停上浮并吸附炁图标；选卡时卡与炁一起飞向屏幕中央，取消时卡牌飞回手牌、炁飞回鼠标；逐点退款；**未做**：拖拽出牌 | [`bible/05_ui_hud.md`](bible/05_ui_hud.md) |
| `BATTLE-3` | 三个牌堆的**数量**接 `CardPiles.get_sizes()` | `P0` | **已完成（决策 #51）**：数字跟着牌堆实时变 | [`bible/09_cards.md`](bible/09_cards.md) |
| `BATTLE-4` | **回合结束按钮**接逻辑 | `P1` | **已完成（决策 #51）**：点击 → `Battle.end_turn()`，文字显示当前回合数 | [`bible/01_core_loop.md`](bible/01_core_loop.md) |
| `BATTLE-5` | 能量数字接角色的 `starting_energy` / `energy_per_turn` | `P1` | **已完成（决策 #51）**：圆圈下方数字 = `Battle.energy` | [`bible/03_rules.md`](bible/03_rules.md)、[`bible/14_roles.md`](bible/14_roles.md) |
| `BATTLE-6` | **污染值**接真实状态 | `P1` | 悬浮显示的是配置里的 `100/100` 死值；局内没有污染值状态。另见 `TECH-4`（上限是字符串） | [`bible/03_rules.md`](bible/03_rules.md) |
| `BATTLE-7` | 敌人接 `EnemyBehavior`（意图、行动） | `P1` | 战斗场景右侧是**占位剪影**，与 `enemies/` 里的敌人本体没有关系 | [`bible/10_enemy.md`](bible/10_enemy.md) |
| `BATTLE-8` | 奥义的**禁用态** | `P2` `❓` | 占位阶段刻意不做禁用观感（否则图案被压暗）；等奥义规则定了再接 `dimmed` | [`bible/05_ui_hud.md`](bible/05_ui_hud.md)、[`bible/03_rules.md`](bible/03_rules.md) |
| `BATTLE-9` | **角色 / 关卡 / 阶段在选择界面 → 局内的传递** | `P1` | `InGame.show_role()` 已留口，但**没人调用**；背景与地面固定用 `level0_1` / `battle_ground_0_1` | [`bible/13_outer_flow.md`](bible/13_outer_flow.md) |
| `BATTLE-10` | 中央战场的**特效与伤害数字** | `P2` | 区域是空的（这是设计意图，但目前连占位实现都没有） | [`bible/05_ui_hud.md`](bible/05_ui_hud.md) |

## 3. 卡牌

| 编号 | 事项 | 优先级 | 现状 / 缺什么 | 权威 |
|---|---|---|---|---|
| `CARD-1` | 卡牌的**费用**体系 | `P2` `❓` | **效果与数值已经有结构化字段**（`effects`，决策 #51），但**费用完全没有**：出牌不扣任何资源 | [`bible/09_cards.md`](bible/09_cards.md) |
| `CARD-2` | 把「掌心雷」的数值抽成字段 | `P2` | **已完成（决策 #51）**：`DAMAGE 6` + `inject_bonus 4`（后者只记录、不参与计算） | [`bible/09_cards.md`](bible/09_cards.md) |
| `CARD-3` | 各角色的**起始牌组** | `P1` `❓` | **云岚已完成（决策 #51）**：`data/decks/yunlan.tres` = 掌心雷 × 10；其余角色还没有卡组 | [`bible/14_roles.md`](bible/14_roles.md) |
| `CARD-4` | 卡牌内容量 | `P2` | `data/cards/` 只有 1 张（掌心雷） | — |
| `CARD-5` | **牌堆查看界面**（点击看牌堆内容） | `P2` `❓` | 三个牌堆图标现在点了没反应；「能不能查看、看的时候显示什么」未定 | [`bible/09_cards.md`](bible/09_cards.md) |
| `CARD-6` | **卡组编辑界面** | `P2` | 角色选择界面的「卡组编辑」按钮目标场景为空（点了只输出警告） | [`bible/13_outer_flow.md`](bible/13_outer_flow.md) |
| `CARD-7` | **注能 X** 的细节 | `P2` `❓` | **已实现**：点卡前逐次提取 1 点；成功释放有目标的卡时全部注入，每积累 1 点炁，攻击 `inject_bonus` 加一次（掌心雷 = +4）；瞄准中不能提取，右键逐点退款，结束回合退还剩余炁。炁图标随悬停/选中卡吸附、飞行。**仍待定**：一张卡能注几次、能量上限、进度换炁的溢出 | [`bible/09_cards.md`](bible/09_cards.md) |
| `CARD-8` | 掌心的插画是**占位样例的复制** | `P2` | `cards/yunlan/hand_thunder.png` 与 `illustration_placeholder.png` 逐字节相同 | [`bible/11_assets.md`](bible/11_assets.md) |

## 4. 角色

| 编号 | 事项 | 优先级 | 现状 / 缺什么 | 权威 |
|---|---|---|---|---|
| `ROLE-1` | 云岚的**奥义效果** | `P2` `❓` | 草案里仍写「待定」；奥义圆圈现在只是显示图案 | [`bible/14_roles.md`](bible/14_roles.md) |
| `ROLE-2` | 云岚的**起始牌组** | `P2` `❓` | 见 `CARD-3` | [`bible/14_roles.md`](bible/14_roles.md) |
| `ROLE-3` | **能量怎么花、有没有上限** | `P2` `❓` | 得了怎么用没定；进度换过炁之后是否清零、溢出怎么算也未定 | [`bible/03_rules.md`](bible/03_rules.md) |
| `ROLE-4` | 角色 2–4 仍是**占位** | `P2` | `role_1`…`role_3` 文案与贴图全空，界面按预期不显示内容 | [`bible/14_roles.md`](bible/14_roles.md) |
| `ROLE-5` | 云岚的**专属卡牌外框** | `P2` | 机制已就绪，但云岚的外框与"共用外框"**指向同一张 PNG**，等于还没有专属样式 | [`bible/14_roles.md`](bible/14_roles.md) |
| `ROLE-6` | 正式角色名单与人数 | `P2` `❓` | 未定 | [`bible/14_roles.md`](bible/14_roles.md) |

## 5. 敌人

| 编号 | 事项 | 优先级 | 现状 / 缺什么 | 权威 |
|---|---|---|---|---|
| `ENEMY-1` | **第一只真正的敌人** | `P1` | 只有 `enemies/example.gd` 示例；`EnemyBehavior` 引擎已可用并有测试 | [`bible/10_enemy.md`](bible/10_enemy.md) |
| `ENEMY-2` | 意图**词表收口** + 「意图 → 效果」映射 | `P2` `❓` | `intent_names` 现在由作者自定（只是种类名），没有统一词表 | [`bible/10_enemy.md`](bible/10_enemy.md) |
| `ENEMY-3` | 一关**各阶段放哪些敌人** | `P2` `❓` | 未定（见 `LEVEL-1`） | [`bible/12_levels.md`](bible/12_levels.md) |
| `ENEMY-4` | 敌人数值（生命、伤害、层数） | `P2` `❓` | 猾褢与长右的数值、状态规则已确认并记录于 `03_rules.md`；蛊雕仍待定，敌人配置资源尚未建立 | [`bible/03_rules.md`](bible/03_rules.md) |
| `ENEMY-5` | 敌人意图提前几个回合预告 | `P2` `❓` | 未定 | [`bible/10_enemy.md`](bible/10_enemy.md) |

## 6. 关卡与局外流程

| 编号 | 事项 | 优先级 | 现状 / 缺什么 | 权威 |
|---|---|---|---|---|
| `LEVEL-1` | 每关 5 个阶段的**具体内容** | `P2` `❓` | 结构已定（两次普通 / 一次精英 / 一次奇遇 / 一次领主），每阶段是谁全部未定 | [`bible/12_levels.md`](bible/12_levels.md) |
| `LEVEL-2` | **奇遇**的形式与结果 | `P2` `❓` | 它是非战斗阶段，有没有选项、给什么都不知 | [`bible/12_levels.md`](bible/12_levels.md) |
| `LEVEL-3` | **解锁 / 通过条件** | `P2` `❓` | 未定；领主战胜利是否等于过关也未定 | [`bible/03_rules.md`](bible/03_rules.md) |
| `LEVEL-4` | 关卡按钮补**全局关卡编号**字段 | `P2` | 现在有两套编号（地图内从 0 开始 vs 全局 0–6），是已知的坑 | [`bible/12_levels.md`](bible/12_levels.md) |
| `LEVEL-5` | 中途退出是否保留阶段进度 / 跨会话保存 | `P2` `❓` | 完全没有进度系统 | [`bible/12_levels.md`](bible/12_levels.md) |
| `FLOW-1` | 地图界面没有「**返回主界面**」控件 | `P2` | 现在只能靠 ESC 菜单的「返回主菜单」绕过去 | [`bible/05_ui_hud.md`](bible/05_ui_hud.md) |
| `FLOW-2` | 角色选择界面的「奥义」按钮目标为空 | `P2` | 点击只输出警告（奥义效果见 `ROLE-1`） | [`bible/13_outer_flow.md`](bible/13_outer_flow.md) |

## 7. 还是骨架、没写内容的模块

| 编号 | 模块 | 优先级 | 说明 |
|---|---|---|---|
| `WORLD-1` | [`bible/00_world.md`](bible/00_world.md) | `P2` | 只有标题与占位；题材与世界设定未定 |
| `ENTITY-1` | [`bible/02_entities.md`](bible/02_entities.md) | `P2` | 角色与敌人**共用**的属性 / 状态 / 生命周期约定未写；写之前要先确认它与 `10_enemy.md`、`14_roles.md` 的边界 |
| `AUDIO-1` | [`bible/06_audio.md`](bible/06_audio.md) | `P2` | 内容未写；**工程里没有任何音频资源，`AudioManager` 也不存在**——但[不变量 4](bible/_index.md) 已经要求"音效统一走 AudioManager" |

## 8. 仍是占位实现的地方（能跑，但不是真的）

这一节专门回答"看到的这个东西是真的吗"。**白盒阶段的占位不是缺陷，但容易被误当成已实现。**

| 位置 | 现在是 | 真实来源将来应是 |
|---|---|---|
| 全部美术 | **纯色块**（宣纸 / 墨 / 淡墨），HUD 图标是纯色圆角块 | 正式水墨素材，换 PNG 即可 |
| 战斗场景玩家 | `yunlan_ingame.png`（白底竖排"云岚"） | `RoleDefinition.ingame_texture`（机制已通，缺美术） |
| 战斗场景敌人 | `enemies/enemy_placeholder.png`（剪影）；**可被瞄准，但不掉血、不行动** | 各敌人的贴图（`EnemyBehavior.texture_path`）+ 参战逻辑（`ENEMY-1`、`LOOP-10`） |
| 卡牌伤害 | 只写日志 + 累加 `Battle.total_damage`，场上没有任何变化 | 施加到敌人身上（`LOOP-10`） |
| 手牌 | **真实卡面**（`Card.tscn`，每张 176×256），数量跟着手牌张数走 | — |
| 手牌卡面上的**准星** | `crosshair_placeholder.png` / `crosshair_snap_placeholder.png`（几何圆 + 十字） | 正式准星美术（换 PNG 即可） |
| 牌堆数字 | **真实张数**（已接） | — |
| 能量数字 | **真实能量**（开局 3；第 2 轮起每轮 +1；注入会扣、取消会退回，已接） | — |
| 污染值 | 固定 `100/100` | 局内污染值状态（`BATTLE-6`） |
| 回合结束按钮文字 | 「第 N 回合结束」，**N 是真实回合数**（已接） | — |
| 关卡阶段背景 / 地面 | 固定 `level0_1_background.png` / `battle_ground_0_1.png` | 按当前关卡与阶段取图（`BATTLE-9`） |
| 阶段背景、地面 35 张 | 内容**完全相同**，只是文件名不同 | 每阶段各自的图 |
| 角色 2–4 | 空条目 | 正式角色（`ROLE-4`） |

## 9. 已知的技术债与坑

| 编号 | 事项 | 影响 | 处理 |
|---|---|---|---|
| `TECH-1` | 编辑器保存工程设置时会**删掉等于默认值的行**（`project.godot` 的 `stretch/aspect`、`data/esc_menu_settings.tres` 的 7 个默认值属性都会被省掉，还会加 `uid=`） | 容易误判成"配置丢了" | **不要靠"文件里有没有那行"判断**；靠测试断言**生效值**（决策 #32） |
| `TECH-2` | `InGameSettings.character_texture` 与 `RoleDefinition.ingame_texture` **重复** | 两处可能不一致 | 前者只是暂定值；角色传入后以后者为准（`BATTLE-9` 做完就能删掉暂定值） |
| `TECH-3` | 关卡有**两套编号**（地图内从 0 开始 vs 全局 0–6） | 加关卡时两套表都要改，容易漏 | 见 `LEVEL-4` |
| `TECH-4` | `pollution_max_text` 是**字符串** | 不能参与计算，只能显示 | 局内要维护数值时，需要另加数值字段（`BATTLE-6`） |
| `TECH-5` | 手牌很多时 `hand_slot_gap` 会自动**变负**（卡牌重叠） | 视觉上是"重叠"而非"缩小" | 是否允许、叠多少未定（`LOOP-5` 一起定） |
| `TECH-6` | 角色选择界面的奥义按钮显示**白底方图**，战斗场景已用圆形遮罩裁圆 | 两处风格不一致 | 统一与否待定；遮罩是 `assets/shaders/circular_mask.gdshader`，复用即可 |
| `TECH-7` | `enemies/` 下的敌人文件**不许写数值** | 与"放进去就能用"的交付期待有张力 | 数值只能进 `data/`（决策 #38 已解释） |

## 10. 需要项目所有者拍板的问题（汇总）

按"卡住多少事"排序。**这些不定，对应的代码就不该写**——每一条都指向受影响的编号。

| # | 问题 | 卡住了什么 | 建议的默认（若你认可可直接采纳） |
|---|---|---|---|
| 1 | **能量怎么花？** 注能是否消耗炁、一次注多少、能量有没有上限、进度换过炁后是否清零 | `ROLE-3`、`CARD-7`、`CARD-2`、`BATTLE-5` | 注能时按点数扣炁、可多次注入；能量无上限；进度换炁后清零并保留余数 |
| 2 | ~~卡牌效果怎么表达？~~ **已定（决策 #51）**：通用 `effects` 列表（`CardEffectDefinition`） | — | 效果是数据，按数组顺序在出牌阶段结算 |
| 3 | **卡牌的费用**：扣什么资源、每张牌多少 | `CARD-1` | 用角色的能量（炁）作费用，每张牌 `cost` 字段；先给掌心雷 1 点 |
| 3 | ~~同一阶段内多效果的结算顺序~~ 目前只有一种效果（伤害），同一张卡内按**数组顺序**结算；**真正需要排序规则要等出现"多来源同时触发"** | `LOOP-2` | 角色机制 → 卡牌效果 → 状态 → 敌人意图 |
| 4 | **手牌上限**要不要 | `LOOP-5`、`TECH-5`、`BATTLE-2` | 不设独立上限，但弃牌阶段允许主动弃到任意张 |
| 5 | **一次战斗怎么算结束**：领主战胜利 = 关卡通过？败北后回哪 | `LOOP-7`、`LEVEL-3`、`FLOW-1` | 领主战胜利即过关；败北回角色选择界面 |
| 6 | **一关里各阶段放哪些敌人**（含奇遇形式） | `LEVEL-1`、`LEVEL-2`、`ENEMY-3` | 先用 2 只普通敌人 + 1 只精英 + 1 只领主占位，奇遇先做"二选一增益" |
| 7 | **进度保存**：中途退出后阶段进度是否保留、跨会话是否保存 | `LEVEL-5` | 先只保存在内存里（一次会话内有效） |
| 8 | **牌堆能不能查看**、看到什么 | `CARD-5` | 抽牌堆只显示数量、弃牌堆可查看内容 |
| 9 | **状态 / 持续效果**要不要做、口径如何 | `LOOP-6`、`LOOP-8` | 先做"本回合内"与"持续 N 回合"两种，在玩家回合开始递减 |
| 10 | **题材与世界设定**（`00_world.md` 是空的） | `WORLD-1`、正式美术方向 | — |

## 11. 怎么核对"真的做完了"

改完任何一项，按下面三步自检（细节见 [`handoff.md`](handoff.md) 第 5 节）：

```powershell
# 1. 十个冒烟测试（改完必须全绿）
foreach ($t in 'main_menu','map_screen','map_switch','role_select','in_game','enemy_library','esc_menu','card_piles','card_view','battle') {
  godot --path . --headless --script "res://tests/${t}_smoke.gd"
}
```

2. **看一眼画面**（静态布局类改动）：`godot --path . --script res://tools/scene_preview.gd`，截图输出到用户数据目录。
3. **同步 Bible + 追加决策 + 回本文件更新状态**。

> 另外：`docs/` 下的 Markdown 链接要求 **0 断链**。改完文档跑一遍链接检查（没有内置脚本时，用编辑器或任意 Markdown 链接检查器即可）。
