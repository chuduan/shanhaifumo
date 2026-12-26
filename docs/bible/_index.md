# 项目 Bible 索引

> 每次开始新对话前，先读这个文件；
> 按任务匹配后只读对应的 1–2 个模块文件。
> 每次任务执行完毕后，按 [`../prompt/update_bible.md`](../prompt/update_bible.md) 的流程同步 Bible。
>
> **在分支上改动时，决策只写 [`98_branch_decisions.md`](98_branch_decisions.md)，不要动 [`99_decisions.md`](99_decisions.md)**；合并回 `main` 时由 main 分支的操作者把分支日志并进 99（规则见 98 的开头）。
>
> **你是不是 main 分支操作者，看仓库根有没有 `.main_operator`**（本机私有、不上传、已进 `.gitignore`）——不要每次问。有它 → 写 99；没有它或不在 `main` → 只写 98。
>
> 另有 `docs/setting/`：那是**手写的设定草稿**（角色、卡牌、怪物数值、关卡、状态、奇遇），是需求输入而不是权威定义。做相关任务前，先读 [`../setting/index.md`](../setting/index.md)（用途 + 更新规范），再连同对应模块一起读。**那里人写的文字不许改写**，新增条目先给草案并确认。敌人的协作规范仍由交接单 `docs/handoff.md` 承载。
>
> **按需读 [`../Priority_Backlog.md`](../Priority_Backlog.md)**：只有任务涉及优先级、未完成事项或未定设计时才查；常规改动按下方速查表读相关模块即可。需要核对某个事项时，优先搜索其编号，不必通读整个 backlog。**标着 `❓` 的问题不要自己决定**，先问项目所有者。

本索引只负责导航与不变量；实现进度和待办以 [`../Priority_Backlog.md`](../Priority_Backlog.md) 为准，领域规则以对应模块为准。产品定位与局外流程分别见 [`00_world.md`](00_world.md) 与 [`13_outer_flow.md`](13_outer_flow.md)。

## 文件索引

`docs/bible/` 中的模块按编号分类；开始任务时先按下方速查表选择 1–2 个相关模块阅读。表中「状态」列标出每个模块是否已写好内容——**标了 `骨架` 的只有文件、还没有内容**，用到时先把内容补上，补前跟我确认范围。

| 文件名 | 职责 | 状态 |
|---|---|---|
| [`00_world.md`](00_world.md) | 描述游戏世界观、主题与美术调性，含水墨风的调性约束与白盒阶段方向。 | 骨架 |
| [`01_core_loop.md`](01_core_loop.md) | 描述核心循环与**回合的阶段划分**：玩家回合 5 阶段、敌人回合 3 阶段，以及「效果只能挂在阶段上」的挂点原则。 | 已建立 |
| [`02_entities.md`](02_entities.md) | 定义角色与敌人**共用**的实体约定；含状态体系（词条表 112 条、StatusBag、可叠加/不可叠加、三段描述、特殊状态清单、神化/魔化路线标记）。 | 已建立 |
| [`03_rules.md`](03_rules.md) | 记录 P0–P3 规则分档、战斗胜负判定、猾褢 / 长右 / 蛊雕 / 朱獳 / 犨 / 飞鱼 / 犀渠 / 当扈 / 橐蜚 / 耳鼠 / 孟槐 / 山挥 / 猲狙 / 䖺䗤 / 三足鳖 / 凫徯 / 狰 / 天犬 / 兵犬 / 玄蛇 / 相繇 / 烛龙 / 九尾狐 / 蜚 / 马腹 / 鼓 / 钦䲹 / 诸怀数值、状态结算与云岚卡牌数值。 | 已建立 |
| [`04_combat.md`](04_combat.md) | 描述一次战斗的流程与时序：战斗生命周期、阶段原子性、回合边界（含**回合结束的判定/消除两阶段**）、眩晕=意图、状态结算与善后。 | 已建立 |
| [`05_ui_hud.md`](05_ui_hud.md) | 共通 UI 原则、1920×1080 设计空间与拉伸策略；含状态图标（121 个）、状态悬浮局内文案、description_at_zero 与不可叠加多行显示。 | 已建立 |
| [`06_audio.md`](06_audio.md) | 描述音乐与音效：资源与事件清单、总线与音量恢复、AudioManager 接口、统一按钮监听、战斗音效信号。 | 已建立 |
| [`07_file_layout.md`](07_file_layout.md) | 规定工程目录结构与文件放置约定。 | 已建立 |
| [`08_naming.md`](08_naming.md) | 规定变量、函数、节点与文件的命名约定。 | 已建立 |
| [`09_cards.md`](09_cards.md) | 定义卡牌数据结构、**能量/伤害/状态三接口**、三形态文案与一念路线、每形态目标、白名单、四个牌堆与牌流转；实现核对见 16 号文件。 | 已建立 |
| [`10_enemy.md`](10_enemy.md) | 描述敌人名单、意图与行为；含**状态驱动钩子**（starting_statuses / on_status_reached_zero 等）、马腹状态驱动变身、诸怀三器官独立循环。 | 已建立 |
| [`11_assets.md`](11_assets.md) | 资源文件清单：贴图与配置资源的用途、画布、颜色来源、引用者与替换步骤。 | 已建立 |
| [`12_levels.md`](12_levels.md) | 维护关卡与章节名单：每关固定 5 个阶段、山经关卡编号 1–6 与遭遇配置；**关卡进度的权威记录是其中的「关卡状态表」**（设计 / 资源配置 / 场景接入 / 测试四列），其他文档只引用、不重复维护。 | 已建立 |
| [`13_outer_flow.md`](13_outer_flow.md) | 规定局外流程：主界面、地图界面、角色选择界面与局内界面之间的推进、返回与各环节职责；卡组编辑是角色选择的子流程。 | 已建立 |
| [`14_roles.md`](14_roles.md) | 描述玩家可玩角色：角色名单、出牌机制与秘技、默认卡组及运行期卡组编辑；含 `RoleDefinition` 字段与三态外观（决策 #286）。 | 已建立 |
| [`17_enemy_art_progress.md`](17_enemy_art_progress.md) | **敌人美术资源进度表**：每个敌人一个资源目录与 P0–P3 目标；无贴图目标为 P0，完成写「已完成」；通用占位图不放进敌人数目录。 | 已建立 |
| [`16_cards_implementation.md`](16_cards_implementation.md) | **卡牌实现方式**：每张卡每个形态的实际实现（伤害/状态/护盾/系数）。**自动区**由 `tools/generate_card_implementation.gd` 读取 `data/cards/*.tres` 生成，**人工补充区**（`MANUAL` 标记之间）重生成不覆盖；Bug 修复记录写 `../bug解决.md`，不写这里。 | 已建立 |
| [`15_event_ui.md`](15_event_ui.md) | 规定非战斗奇遇的阶段配置、分支 / 效果 / 结果三页流程、**全屏底图 + 底部悬浮叠层**的版式规范与运行时效果结算边界。 | 已建立 |
| [`98_branch_decisions.md`](98_branch_decisions.md) | **分支决策日志**：分支上的改动只写这里，合并回 `main` 时由 main 操作者并进 `99_decisions.md`。记录格式与 99 一致。 | 已建立 |
| [`99_decisions.md`](99_decisions.md) | 以追加方式记录重要设计决策及其背景（**`main` 分支的权威决策日志**）。 | 已建立 |
| `_index.md` | Bible 入口，汇总模块索引、不变量及按任务查阅的速查指引。 | — |

**状态列的含义**：`已建立` = 文件已存在且内容已写；`骨架` = 文件已建、**只放了标题/用途/待定标记，内容待写**——用到这些模块时先把内容补上，补前跟我确认范围。

**决策日志按需查阅**：[`99_decisions.md`](99_decisions.md) 与 [`98_branch_decisions.md`](98_branch_decisions.md) 是只追加的历史记录，不要每次从头读。按事项关键词或决策编号搜索相关条目；需要追加时只查文件末尾的编号和格式。

`docs/bible/` 内已无待建模块。**未完成事项集中**在 [`../Priority_Backlog.md`](../Priority_Backlog.md)（给人看也给 AI 看：优先级、现状、卡在哪个未定问题上）。`docs/` 根目录的 `Core_Loop.md`、`MVP_Scope.md` **仍待创建**；协作流程 [`../prompt/update_bible.md`](../prompt/update_bible.md) 已建立。

`docs/setting/` 是**手写的设定草稿**目录（角色、卡牌、怪物数值、关卡、状态与奇遇事件），与 `bible/` 的分工见下方速查表末行：它是**需求输入**，定下的数值仍以 [`03_rules.md`](03_rules.md) 与 `data/` 为准。**进这个目录前先读 [`../setting/index.md`](../setting/index.md)**——它写明各文件的用途与内容更新规范（AI **不改写人写的文字**，新增条目须先给草案并确认）。

## 不变量

1. 核心循环必须保留：抽牌 → 按角色机制出牌 → 回合末可选丢弃任意数量手牌 → 敌人行动 → 循环。
2. 所有可调数值必须集中：核心数字永远在 03_rules.md 和 data 目录的配置文件，禁止散落在脚本硬编码。
3. 水墨调性：新增美术与 UI 必须保持水墨风，不引入写实、像素等冲突风格。
4. 音效调用统一走 AudioManager：禁止在游戏脚本里直接操作 AudioStreamPlayer。
5. 命名遵循 08_naming.md。
6. 局外流程必须保留：主界面 → 地图界面 → 角色选择界面 → 局内界面。

## 速查表

> 标了「骨架」的模块**只有文件、内容还没写**（见上表状态列）：按提示去读时若发现内容是空的，先跟我确认要不要一并补内容，不要当成"没有约定"。

| 修改场景 | 应先读哪个文件 | 一句话提示 |
|---|---|---|
| 修改游戏主题、水墨氛围或美术方向 | [`00_world.md`](00_world.md) | 确认新增内容符合水墨调性与既有世界观。 |
| 修改回合结构、出牌或回合末弃牌 | [`01_core_loop.md`](01_core_loop.md) 与 [`04_combat.md`](04_combat.md) | 回合的 5 + 3 个阶段与「出牌即时生效」是**已定规则**；`scripts/battle.gd` 已结算敌人行动、玩家 / 敌人流血与胜负，弃牌阶段的选择交互也已接通（场景压暗 + 右侧「√」确认）。改动要连相关战斗冒烟测试一起验证。 |
| 给卡牌、状态、角色机制或敌人技能加触发时机 | [`01_core_loop.md`](01_core_loop.md) 与 [`04_combat.md`](04_combat.md) | **效果只能挂在既有阶段上**，不许「随时生效」；同阶段内多效果按 04_combat.md 的固定顺序结算，顺序未定前不要自行决定。 |
| 调整卡面（外框、五行大字、名称 / 描述 / 耗电数字） | [`05_ui_hud/card.md`](05_ui_hud/card.md)、[`09_cards.md`](09_cards.md) 与 `data/card_settings.tres` | 卡面尺寸、各区的坐标与尺寸、字号与颜色全在配置里；**卡面按角色 + 卡面状态取图**（`RoleDefinition.card_frame_textures` + `card_frame_texture_for(state)`；战斗内先由 `Battle.card_display_mode()` + `CardDefinition.frame_state_for_mode()` 取当前阴阳，局外按固有 `frame_state()`；留空回落兜底卡面 `default_cardframe_default.png`）；**卡面只有名称 + 描述、没有插画**（决策 #111）；贴图尺寸必须等于显示尺寸（卡面 242×372，决策 #288；卡组 5 列）。**内部底色、标题 / 描述 / 耗电数字颜色都支持按角色覆盖**（`role_card_background_colors` / `role_title_colors` / `role_description_colors` / `role_battery_cost_colors`，决策 #256）；网瘾卡的耗电数字由 `BatteryCost` 按 `battery_cost` 画，0 也显示。无极卡框不叠整幅阅读底，用按角色的 2px 浅色描边保对比（决策 #287）。 |
| 改卡后核对实现、或怀疑「卡面描述与实际效果不一致」 | [`16_cards_implementation.md`](16_cards_implementation.md) 与 [`09_cards.md`](09_cards.md) | 实现方式由 `data/cards/*.tres` 自动生成（`godot --headless --path . --script res://tools/generate_card_implementation.gd`）；**改完卡必须重新生成并给所有者看**，再对照 `docs/setting/cards.md` 的卡面描述检查是否一致。 |
| 批量试调卡牌 / 敌人 / 秘技 / 规则数值 | `data/` 与 [`07_file_layout.md`](07_file_layout.md) | 数值调整程序在工程外：`../山海伏魔录_素材原件/数值调整/`，双击 `数值调整.bat`（Python + tkinter，只改 `.tres` 的数值与文案，逐行保留原文件、写前校验、自动备份，决策 #303）。状态词条本身没有数值字段，每层流血 / 灼烧 / 力量等在 `combat_rules.tres`。**试调定稿后**要同步：`03_rules.md` 的数值表、重新生成 `16_cards_implementation.md`、更新写死旧数值的冒烟测试。 |
| 给角色配专属卡牌外框 | [`05_ui_hud/card.md`](05_ui_hud/card.md)、[`11_assets.md`](11_assets.md) 与 [`14_roles.md`](14_roles.md) | 贴图平铺放 `assets/textures/cards/<role_id>_cardframe_<状态>.png`（默认状态 `default`），挂到角色的 `card_frame_texture`；**没有角色子目录、没有卡插画**。 |
| 调整战斗场景地面、人物落位、敌群或血条显示 | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) 与 `data/in_game_settings.tres` | 坐标 / 尺寸 / 纵深与血条外观都由配置驱动；人物脚底由 `character_foot` 贴地、敌群走 `enemy_layout()`；敌人名称与血条默认隐藏、悬停单体显示，右上角按钮切换全体，中央战场（400–1500 × 180–680）不放常驻 UI；**风像残影**是 `Battlefield/PlayerClone` 半透明立绘 + 头顶血条「生命 X/Y」（配置项 `clone_shade_*`，决策 #304）。 |
| 调整战斗状态 / 意图图标或敌人行动预告 | [`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md)、[`04_combat.md`](04_combat.md)、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`09_cards.md`](09_cards.md)、[`10_enemy.md`](10_enemy.md) 与 `data/in_game_settings.tres` | 共用状态分类与效果看实体 / 规则模块，卡牌清除状态看卡牌模块；意图预选在玩家回合开始、行动在敌人行动阶段结算；意图数值随属性降低 / 减伤即时重算，多段数字自动量宽不遮挡；状态简介按战斗 HUD 约定显示。状态图标当前 `48×48`、带圆角深色底衬，角标字号 `20`，使用暖金 + 深色描边。**「能量枯竭」的层数来自角色的出牌数**（`RoleDefinition.max_cards_per_turn`），归零后可继续出牌但受到最大污染值 `5%` 的反噬（伤害后牌面效果仍照常结算，只有反噬导致战败才中止）；改出牌数要同时看 [`14_roles.md`](14_roles.md)。 |
| 调整护盾存在时的视觉特效或角色 / 形态对应样式 | [`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`11_assets.md`](11_assets.md) 与 `data/shield_fx_settings.tres` | 护盾 > 0 显示、归零淡出；怪物与武僧普通形态白色、武僧神 / 魔形态金 / 紫、云岚气流屏障（默认亮色版）、无极八卦、网瘾少年立方体；样式映射与缩放系数全在 `ShieldFxSettings`，素材在 `shields/`（决策 #4 / #5）。 |
| 增删战斗场景的 HUD 元素（按钮 / 牌堆 / 圆圈） | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) 与 `data/in_game_settings.tres` 的 `hud_slots` | 加一个元素只加一条 `HudSlotDefinition`（`slot_id` 即节点名、`group` 决定挂在哪个 HUD 分区）；**单张贴图即可**，悬停 / 按下由 `SmartButton` 程序化表态（见 [`05_ui_hud.md`](05_ui_hud.md#按钮交互规范)）；`dimmed` 表示不可用；坐标是设计空间绝对值。 |
| 调整战斗手牌、瞄准或炁注入流程 | [`01_core_loop.md`](01_core_loop.md)、[`03_rules.md`](03_rules.md)、[`05_ui_hud/battle.md`](05_ui_hud/battle.md) 与 [`09_cards.md`](09_cards.md) | 逐点提取 / 退款；悬停时炁吸附卡牌，选卡时卡与炁飞向屏幕中心，取消时各自飞回；目标卡成功释放或无目标卡实际打出时注入并消耗。 |
| 调整关卡内的阶段构成、顺序或阶段背景 | [`12_levels.md`](12_levels.md) 与 [`11_assets.md`](11_assets.md) | 一关固定 5 个阶段（两次普通、一次精英、一次奇遇、一次领主），顺序不可调换；背景是 `level{关卡号}_{阶段号}_background.png`。 |
| 新增或调整关卡奇遇事件 | [`12_levels.md`](12_levels.md)、[`15_event_ui.md`](15_event_ui.md) 与 [`../setting/events/`](../setting/events/) | 奇遇是独立的非战斗阶段；按统一的分支 / 效果 / 结果三页配置（全屏底图一张 + 悬浮叠层，见 `15_event_ui.md`），底图放 `assets/textures/events/<event_id>/background.png`。若效果影响战斗，还须同步 [`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md) 和 `data/`。 |
| 调整某个角色各自的出牌机制或秘技 | [`14_roles.md`](14_roles.md)、[`01_core_loop.md`](01_core_loop.md) 与 [`03_rules.md`](03_rules.md) | 角色机制归角色自身定义，不要用分支塞进公共流程；效果挂点必须落在既有阶段；可选角色由角色选择界面决定。 |
| 加卡组、改某角色的默认牌组 | [`09_cards.md`](09_cards.md) 与 [`14_roles.md`](14_roles.md) | 默认卡组是 `data/decks/<role_id>.tres`（**云岚的默认卡组是已有十张 + 被动「煞炁五劫」**，决策 #255 修订 #95）；运行期编辑卡组保存在 `RunSession` 并覆盖默认值，编辑规则见 [`05_ui_hud/deck_editor.md`](05_ui_hud/deck_editor.md)。 |
| 加一种卡牌效果 | [`09_cards.md`](09_cards.md) 与 [`01_core_loop.md`](01_core_loop.md) | 往 `CardEffectDefinition.Kind` **末尾**追加（枚举以整数存 `.tres`），并在 `Battle._apply_effect()` 实现；**效果只能挂在阶段上**。 |
| 想知道"还有什么没做 / 下一步做什么" | [`../Priority_Backlog.md`](../Priority_Backlog.md) | 未完成事项按优先级集中在那里；标 `❓` 的**必须等项目所有者拍板**，不要自己决定。 |
| 调整角色数值（污染值上限、抽牌数、能量 / 进度与秘技） | [`14_roles.md`](14_roles.md)、[`03_rules.md`](03_rules.md) 与 `data/roles/<role_id>.tres` | 角色数值在角色定义资源里；`pollution_max` 是战斗上限，`pollution_max_text` 仅用于显示；每关首战按角色初始炁开局，同关后续战斗保留剩余常规炁并增加 `CombatRules.energy_per_encounter`；卡牌注入优先消耗临时炁；无极阴 / 阳两池上限已定为 `5`，其它角色能量上限仍待定。 |
| 新增或修改敌人 | [`10_enemy.md`](10_enemy.md)、[`03_rules.md`](03_rules.md)、[`12_levels.md`](12_levels.md) 与 [`../handoff.md`](../handoff.md) | 每只敌人包含 `enemies/<enemy_id>.gd` 与 `data/enemies/<enemy_id>.tres`；脚本实现意图行为，战斗数值写资源、不写进敌人脚本（不变量 2）；并配置对应关卡遭遇。 |
| 调整山海录书本（入口、分页、人物 / 卡牌 / 妖兽页与文案） | [`05_ui_hud/shanhai_lu.md`](05_ui_hud/shanhai_lu.md)、[`05_ui_hud/esc_menu.md`](05_ui_hud/esc_menu.md) 与 `data/shanhai_lu_settings.tres` / `data/shanhai_lu_content.tres` | 页面目录从角色 / 卡牌 / 关卡 / 遭遇 / 奇遇数据自动生成，增删这些资源会自动增删书页；标题与正文在 `shanhai_lu_content.tres`（序章已接入开篇背景故事并按页高自动续页，人物页右页显示角色简介）；页码存 `settings.cfg` 的 `[shanhai_lu] current_page`（决策 #269 / #283）。 |
| 调整 ESC 菜单（面板、遮罩、按钮） | [`05_ui_hud/esc_menu.md`](05_ui_hud/esc_menu.md) 与 `data/esc_menu_settings.tres` | 面板贴图 / 尺寸、遮罩色、按钮外观与按钮列表都在配置里；它是 Autoload（`CanvasLayer`，任何场景都能开）、打开时暂停；**加按钮只改 `buttons` 数组**，加动作要往 `MenuAction` 末尾追加成员。 |
| 调整一次战斗的胜负判定或规则边界 | [`03_rules.md`](03_rules.md) | 可调核心数值集中维护，不散落到脚本硬编码。 |
| 调整局外流程的步骤、顺序或返回路径 | [`13_outer_flow.md`](13_outer_flow.md) | 该流程被不变量 6 锁定；删步骤或改顺序必须先改不变量。 |
| 调整地图界面的关卡按钮、坐标或配色 | [`05_ui_hud/map.md`](05_ui_hud/map.md)、[`11_assets.md`](11_assets.md) 与 `data/map_settings.tres` | 关卡按钮与坐标都在配置里增删；`button_position` 是圆心坐标，不要在脚本里写死位置。某一关有自己的画卷按钮时配 `texture_normal` + `button_size` + `hide_number = true`，不用改脚本；山经 6 关的名字与分卷见 [`12_levels.md`](12_levels.md)（决策 #106、98 #2）。**地图背景只居中、不缩放**，别改成拉伸填满。 |
| 调整地图切换、卷轴开合或阴阳鱼 | [`05_ui_hud/map.md`](05_ui_hud/map.md)、[`11_assets.md`](11_assets.md)、[`13_outer_flow.md`](13_outer_flow.md) 与 `data/map_settings.tres` | 闭卷 / 开卷、旋转与间距全部在配置里；旋转是整体 180° 并保持，首次进入默认地图（山经）不旋转，其余每次都转；阳鱼进入山经、阴鱼进入海经；阴阳鱼按切割示意拆为三态贴图，**换色要改 PNG、不是改代码**。 |
| 新增一张地图或调整地图切换 | [`05_ui_hud/map.md`](05_ui_hud/map.md)、[`13_outer_flow.md`](13_outer_flow.md) 与 [`11_assets.md`](11_assets.md) | 一个 `MapScreen` 场景承载多张地图；每张地图有自己的背景、关卡按钮与 `entry_fish`，在 `map_settings.tres` 的 `maps` 里增删。 |
| 调整角色选择界面的布局、按钮、秘技列表选择或介绍框 | [`05_ui_hud/role_select.md`](05_ui_hud/role_select.md)、[`14_roles.md`](14_roles.md) 与 `data/role_select_settings.tres` | 全部坐标、贴图与秘技选择框 / 介绍框样式参数都在配置里；简介 / 题记 / 描述 / 能力四段按配置字号向下流式排布，圆角简介框随内容自动增高且**不缩小字号**；秘技按钮**不用三态贴图**、靠 `modulate` 明暗变化；选择按角色保存在 `GameSession`，局内图案与结算共用选择；一念的路线秘技必须先确认被动卡、只列当前路线项（决策 #290）；「开始战斗」目标为 `res://scenes/InGame.tscn`，禁用时挂 `ButtonHint` 小字（决策 #283）。 |
| 给灰（禁用）按钮加「为什么点不了」的提示 | [`05_ui_hud/battle.md`](05_ui_hud/battle.md)、相关的 `05_ui_hud/` 子文档与 `scripts/button_hint.gd` | 按钮默认是单贴图 `SmartButton`，禁用态由组件自动降饱和 + 半透明；业务代码仍可用 `*_disabled_modulate` 压淡（组件检测到外部已压暗时只补 alpha，不双重压暗）；小字一律用 `ButtonHint.attach()` 挂 `Hint` 子 `Label`（`mouse_filter = IGNORE`），文案写进配置，别在脚本里硬编码。 |
| 新增或调整按钮的悬停 / 按下 / 禁用反馈 | [`05_ui_hud.md`](05_ui_hud.md)（「按钮交互规范」）与 `scripts/smart_button.gd` | 普通按钮只给一张 `texture_normal`，反馈由 `SmartButton` 用缩放 + `self_modulate` 实现、参数全部 `@export` 可调；不要覆盖业务 `modulate`；阴阳鱼 / 滚动条拇指 / 秘技 / 弃牌确认保留原处理。 |
| 调整卡组编辑界面、卡池或选牌规则 | [`05_ui_hud/deck_editor.md`](05_ui_hud/deck_editor.md)、[`09_cards.md`](09_cards.md) 与 `data/deck_editor_settings.tres` | 卡池与界面参数由配置驱动；**必须**正好 1 张被动卡与 10 种主动卡，数量不符时「确定」变灰不可点；确认只保存到当前运行期。 |
| 调整玩家角色名单、起始牌组或角色选择所需信息 | [`14_roles.md`](14_roles.md) 与 [`13_outer_flow.md`](13_outer_flow.md) | 加角色只需往 `role_select_settings.tres` 的 `roles` 数组加条目，不必改脚本；角色贴图以 `role_id` 为前缀放 `assets/textures/roles/`；共用实体约定在 [`02_entities.md`](02_entities.md)，不要给某个角色在公共流程里开分支。角色的**卡组数量 / 每回合出牌上限 / 第二种能量**都写在 `RoleDefinition` 上（`required_active_card_count` / `max_cards_per_turn` / `secondary_energy_*`），不要往公共流程里加按角色的分支（决策 #103）。 |
| 调整地图界面的关卡解锁规则 | [`12_levels.md`](12_levels.md)、[`13_outer_flow.md`](13_outer_flow.md) 与 `scripts/save_manager.gd` | 已实现（决策 #301）：新档只解锁关卡 0，通关 N 解锁 N+1；进度按存档存 `user://save/saves.json` 的 `cleared_levels`；地图未解锁按钮置灰，切换 / 删除当前档会触发 `save_slots_changed` 重建。 |
| 调整难度选项或敌人倍率 | [`03_rules.md`](03_rules.md)（「难度倍率」）、`data/difficulty_settings.tres` 与 `scripts/battle.gd` / `battle_enemy_state.gd` | 四档倍率在配置资源里；难度全局、开战时由 `InGame` 传入 `Battle.start`，生命走 `current_max_health()`、伤害走 `_enemy_damage_after_modifiers()`；局内设置只读置灰、局外可调；`roundi` 取整、生命最低 1、0 伤害保持 0。 |
| 调整存档数量、存档界面或闯关进度 | [`13_outer_flow.md`](13_outer_flow.md)（「存档与闯关」）、[`05_ui_hud/index.md`](05_ui_hud/index.md)（设置浮层）、[`07_file_layout.md`](07_file_layout.md)（存档目录）与 `scripts/save_manager.gd` / `settings_overlay.gd` | 多存档在 `user://save/saves.json`；可无限新建、删空自动重建存档1；存档行显示下一个可挑战关卡（1 基）；删除有二次确认；**局内存档页只读**；测试用 `set_save_slots_override()` / 临时路径，不碰真实存档。 |
| 调整关卡/章节的推进与通过条件 | [`12_levels.md`](12_levels.md)、[`13_outer_flow.md`](13_outer_flow.md) 与 [`03_rules.md`](03_rules.md) | 关卡名单与通过条件落在 12_levels.md，推进规则先落在 03_rules.md；一关的 5 个阶段属于**局内**，不新增局外界面（不变量 6）。 |
| 修改主界面背景、按钮或按钮列表 | [`05_ui_hud/main_menu.md`](05_ui_hud/main_menu.md)、[`11_assets.md`](11_assets.md) 与 `data/menu_settings.tres` | 背景与按钮都是贴图；按钮列表在配置里增删条目即可，不要在脚本里写死按钮。 |
| 新增或替换美术资源 | [`11_assets.md`](11_assets.md) 与相关的 [`05_ui_hud/`](05_ui_hud/index.md) 子文档 | 素材必须符合水墨调性（不变量 3）；贴图放进 `assets/textures/` 下对应的用途子目录，由 `data/` 以 `Texture2D` 引用，不在代码里生成。 |
| 调整窗口尺寸、画布比例或拉伸设置 | [`05_ui_hud.md`](05_ui_hud.md) 与 [`11_assets.md`](11_assets.md) | 设计空间锁定 1920×1080（`stretch/aspect="keep"`）；所有界面坐标都是按它写死的绝对值，改成 `expand` 会让卷轴盖不住屏幕边缘。 |
| 添加或修改音效、音乐及总线 | [`06_audio.md`](06_audio.md) | 新增音效先登记 `AudioManager.SFX` 并校验非静音；界面按钮默认播 `menu_button`，用 `sfx_id` 元数据覆盖，局内战斗操作按钮静默；战斗音效走 `player_hit_visual` / `player_shield_gained` / `enemy_hit_visual` 信号；启动时按存档恢复 `master` / `music` / `sfx` 三条总线音量。 |
| 新增、移动或整理项目文件 | [`07_file_layout.md`](07_file_layout.md) | 按目录职责放置文件，保持工程结构一致。 |
| 修改节点、变量或信号命名 | [`08_naming.md`](08_naming.md) | 按统一命名约定命名，不要自造格式。 |
| 改新手教程的提示文案 / 锚点 / 固定牌序范围 | [`12_levels.md`](12_levels.md) 的「关卡 0 = 新手教程关」与 [`05_ui_hud/index.md`](05_ui_hud/index.md) 的「新手教程提示」 | 文案、锚点、牌序阶段全在 `data/tutorial_settings.tres`；教程卡组在 `data/decks/tutorial/<role_id>.tres`（每张 `count = 1`，**entries 顺序即牌序**）。改动后跑 `tutorial` 与 `tutorial_flow` 两个冒烟。 |
| 改 ESC 菜单面板尺寸 / 按钮列表 | [`05_ui_hud/esc_menu.md`](05_ui_hud/esc_menu.md) 与 `data/esc_menu_settings.tres` | 面板是 `NinePatchRect`，`panel_size` 是**最小**尺寸、按按钮数自动长高；增删按钮只改 `buttons` 数组，别再把高度写死。 |
| 记录或核对已作出的设计决定 | [`99_decisions.md`](99_decisions.md) | 已确认的决策只追加记录，不覆盖旧条目。 |
| **在分支上做改动，决策记到哪** | [`98_branch_decisions.md`](98_branch_decisions.md) 与 [`../prompt/update_bible.md`](../prompt/update_bible.md) | **先看分支、再看仓库根有没有 `.main_operator`**：不在 `main` 或没有该标识 → 只写 98、不碰 99；在 `main` 且有标识 → 写 99，并在 98 有未合并条目时先问是否清空。格式与 99 完全一致。 |
| 判断功能优先级或 MVP 范围 | [`03_rules.md`](03_rules.md) | 优先级按 P0–P3 记录在 03_rules.md；MVP 清单归 `docs/MVP_Scope.md`（待建）。 |
| 写或改角色 / 卡牌 / 怪物数值设定 | [`../setting/index.md`](../setting/index.md)、[`../setting/roles.md`](../setting/roles.md)、[`../setting/cards.md`](../setting/cards.md)、[`../setting/enemies.md`](../setting/enemies.md) | 那是**手写的设定草稿**（需求输入，不是权威定义），各文件带条目模板；**先读 [`../setting/index.md`](../setting/index.md) 的更新规范**——AI 不改写人写的文字，新增条目先给草案并确认。定下的数值要同步进 03_rules.md 与 `data/`（不变量 2）。敌人的协作规范仍由 [`../handoff.md`](../handoff.md) 承载。 |
| 写或改关卡 / 状态 / 奇遇设定 | [`../setting/index.md`](../setting/index.md)、[`../setting/levels.md`](../setting/levels.md)、[`../setting/states.md`](../setting/states.md)、[`../setting/events/`](../setting/events/) | 同上：**草稿**，且遵守 [`../setting/index.md`](../setting/index.md) 的更新规范；关卡 5 阶段、状态与事件效果按格式记录；奇遇文档统一放在 `docs/setting/events/`；定下的内容同步进 [`12_levels.md`](12_levels.md)、[`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md) 与 `data/`。 |
