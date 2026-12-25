# UI / HUD 文档索引

按任务只读相关页面；共通原则、画布与拉伸策略见 [`../05_ui_hud.md`](../05_ui_hud.md)。

| 界面 / 主题 | 文档 | 内容 |
|---|---|---|
| 主界面 | [`main_menu.md`](main_menu.md) | 背景、按钮与配置驱动约定 |
| 地图界面 | [`map.md`](map.md) | 地图、卷轴、阴阳鱼与关卡按钮 |
| 角色选择 | [`role_select.md`](role_select.md) | 角色槽、描述面板与角色切换 |
| 卡组编辑 | [`deck_editor.md`](deck_editor.md) | 卡牌池、被动 / 主动卡选择、滚动与确认 / 取消 |
| 战斗场景 | [`battle.md`](battle.md) | HUD 布局、手牌、瞄准与炁交互 |
| ESC 菜单 | [`esc_menu.md`](esc_menu.md) | 暂停、遮罩、面板与菜单按钮 |
| 山海录 | [`shanhai_lu.md`](shanhai_lu.md) | 覆盖式书本、四章节分页、人物 / 卡牌 / 妖兽志、页码存档 |
| 卡面组件 | [`card.md`](card.md) | 卡面层级、尺寸、贴图与交互边界 |
| 奇遇弹窗 | [`../15_event_ui.md`](../15_event_ui.md) | 分支、效果、结果三步流程与插画资源位 |
| 未实现事项 | [`status.md`](status.md) | 跨界面的占位与待接入口 |


## 状态图标与悬浮（决策 #175–#183）

- **状态图标 121 个**：`data/in_game_settings.tres` 的 `status_icon_definitions`；每条都要有 `display_name` 与 `description`（否则悬浮只有框没有字）。
- **悬浮文案 = 词条的「局内简介」**（`StatusDefinition.description`），玩家只看得到这一层；该文案必须含具体数值。
- **`description_at_zero`**：数值为 0 时替换文案（例：冬见夏蛰在蛰伏时显示「橐蜚处于蛰伏状态」）。
- **不可叠加状态**：HUD 展开为多条、各显示各的数字（`_apply_stack_display`）。
- 图标资源在 `assets/textures/state/*.svg`（64×64，圆底 + 浅色图形）；替换正式美术时保持同名同尺寸即可。


## 新角色 HUD（决策 #201/#202）

- **一念觉醒条**：占用能量位置显示 `X%`，悬浮显示「觉醒程度 X%」。
- **网瘾电量**：能量位置显示电量；卡面左上角圆圈内常驻显示当前实际耗电（养龙虾=0、省电模式=减半），状态变化后即时刷新。
- **路线选择入口**：角色选择界面顶部只给网瘾三套卡组按钮；一念不再有路线按钮，改由卡组编辑里选被动卡自动绑定路线。
- **神化/魔化**：一念局内玩家状态栏显示对应路线标记（仅展示）。

## 选卡覆盖层（现世本我 / 来生预取 / 往生溯回，决策 #209 / #279）

- `InGame` 的现世本我（抽 2 选 1 弃）与来生预取、往生溯回（3 选 1）共用 `CardChoiceOverlay`，运行时节点名 `CardChoiceLayer`；z=70，在 `CardPlayFxLayer`（z=60）之上，整层 `MOUSE_FILTER_STOP`，打开时 `_input` 不响应选卡之外的操作。
- 抽出的候选牌用真实 `CardView` 居中横排（基础卡面 242×372、读取当前角色卡框贴图、基础缩放 1.15、间距 64）；描述由 `InGame` 传入当前路线文案，直接调用覆盖层时缺省显示 `description_short`（再回落 `description`），避免完整三路文案挤出卡面（决策 #288）；顶部标题分别为「现世本我：选择一张弃掉」与「选择一张牌打出」。
- 其余画面覆盖 72% 黑色遮罩；**点击卡牌只做选中**：选中项加 4px 金色边框并放大到 1.08，其余候选项不变暗；未选时确认按钮禁用。
- 屏幕中心偏下的「确认」按钮使用 `SmartButton` + 羊皮卷金框底图（`(810, 780) 300×84`）；点击后只提交一次选中序号，由 `InGame` 关闭本层并调用原有 `Battle.resolve_xianshi()` / `resolve_play_choice()`，不在本层直接改牌堆或结算。
- 三选一确认后仍进入原有瞄准/打出流程；右键取消瞄准时 `Battle` 重新发 `play_choice_required`，会回到本层且选中态清空。未选中的牌仍按原规则回来源牌堆。
- 所有尺寸、遮罩、颜色、间距、缩放与文案在 `data/card_choice_settings.tres`。重新打开前先关闭旧层；开战、战斗结束、退出场景时清理。
- 已知既存问题不在本层处理：现世本我另一张牌当前仍留在手牌（与卡面“置于抽牌堆顶”不一致）；网瘾三张抽牌卡误用 `XIANSHI_DRAW_CHOOSE` 编号，会进入本选卡层。

## 伤害数字（决策 #215）

- 每个伤害段都会出数字：被护盾挡下显示「格挡」，实际掉血显示「-X」，回血显示「+X」。伤害数字用亮金 `#FFD966`，与格挡 / 回血的冷蓝 / 绿色一起分别由 `combat_number_damage_color` / `combat_number_block_color` / `combat_number_heal_color` 配置；同一次承伤的「格挡」按 `combat_number_block_vertical_offset`（默认 -42px，负数向上）固定错开，不再与伤害数字重叠（98 #1）。
- 文本与颜色集中在 `_combat_number_text()` / `_combat_number_color()`，后续可按 kind 扩展颜色、字号、图标。
- 默认存活时间 `combat_number_default_lifetime`（0.9s）；单独传入 lifetime 时覆盖。
- 敌人多段伤害默认间隔 `combat_number_enemy_hit_interval`（0.12s），每段可传 interval 覆盖。
- 数字从实体中心向上浮动并淡出，结束后自动释放。

## 网瘾少年：卡组选择交互（决策 #225）

- **不再有顶部卡组按钮**（角色选择界面与卡组编辑界面都没有）。
- 在「卡组编辑」里**点击被动卡**即切换对应卡组，选择立即生效。
- 两个分区标题分别为「**选择流派**」与「**改流派卡牌展示**」（`preset_passive_section_text` / `preset_active_section_text`）。
- 当前选中流派的被动卡显示 **√ 勾选标记**；主动卡只展示、不显示勾选，左键单击无效（鼠标为普通箭头）。
- 非预设卡组的角色（云岚 / 无极 / 一念）保持原有选择方式不变。

## 设置浮层版式（决策 #227）

- 面板占屏幕 **75% × 80%**，居中，圆角矩形（圆角 18、2px 描边）。
- **上 10%**：标题「设置·settings」。
- **下 15%**：按钮「恢复默认」「返回游戏」，**靠右排列**（距面板右边 48px）。
- **中间 75%**：左侧导航栏（宽约面板 22%）+ 右侧内容区。
  - 导航选中的按钮为**亮色**（米金底 + 深色字），未选中为暗色。
  - 导航项（自上而下）：**游戏设置**、**音效设置**、**画面设置**；**打开时默认停在「游戏设置」**（决策 #246），点击切换右侧内容页。
  - 页面可见性与选中高亮由 `_on_nav_pressed()` 统一初始化（同一个入口），不要在别处单独写死某页的 `visible`。
  - 游戏设置页：标题 + 「重新观看新手教程」按钮与一句说明（决策 #244 / #246）。
  - 音效设置：标题 + 三行音量（主音量 / 音乐音量 / 音效音量），横向滑块 + 百分比数值。
- 音量写入 `AudioServer` 总线（Master / Music / SFX，缺失时自动创建），并保存到 `user://audio_settings.cfg`。
- 「恢复默认」把三项都恢复 100%；「返回游戏」关闭浮层。

### 画面设置页（决策 #228）

| 项 | 选项 |
|---|---|
| 全屏模式 | 窗口 / 无边框窗口 / 全屏 |
| 分辨率 | 1280×720 / 1600×900 / 1920×1080 / 2560×1440 / 3840×2160（均 16:9） |
| 帧数上限 | 30 / 60 / 120 / 500 / 无上限 |
| 垂直同步 | 勾选框 |
| 显示帧数 | 无 / 左上角 / 右上角 / 左下角 / 右下角 |

- 选项采用**下拉选择框**（OptionButton），点击展开后选择；垂直同步为放大后的勾选框（36px 图标）。
- 画面设置写入 `user://save/settings.cfg` 的 `video` 分区；窗口模式 / 分辨率 / 垂直同步 / 帧数上限由常驻 autoload **`DisplaySettings`** 统一应用（**启动即按存档生效**），帧数显示由 `FpsDisplay` 负责。
- 项目默认**窗口启动**（`display/window/size/mode=0`），窗口初始 1920×1080；是否全屏由「画面设置」按存档套用。
- 全屏模式下分辨率只记录不套用，切回窗口 / 无边框窗口时立即按所选分辨率调整窗口大小并居中。
- 所选分辨率若大于当前显示器，会被**夹到显示器尺寸**后再居中，避免窗口超出屏幕（`effective_resolution()` 可查实际值）。
- 启动时的画面设置延后两帧应用，否则窗口校准阶段的调用会被引擎覆盖。
- 注意：切换全屏时**不要先关掉 borderless**，否则会落到「独占全屏（mode=4）」，之后任何窗口切换都会被系统忽略。
- 「恢复默认」会同时恢复音量与画面设置。

## 手牌悬浮提示（决策 #236）

- 鼠标悬浮手牌（含网瘾少年）延时 `term_panel_show_delay` 后，在卡牌右侧弹出**特殊名词**说明面板（`term_glossary` 中命中的术语，如「麻痹」「包浆」「红温」），逐条纵向排列；**不再重复卡牌描述本身**。
- 卡组编辑界面同样使用该术语表：悬浮卡牌即显示其描述中命中的特殊名词说明。
- 卡面描述中命中的特殊名词以**加粗**显示（`CardSettings.description_bold_terms`）。
- 鼠标移出、或进入瞄准状态时立即清除提示。

## 山海录入口（决策 #238 / #269）

- ESC 菜单在「设置」**上方**有「山海录」按钮（`ShanhaiLuButton`，原「图鉴」`CodexButton` 更名而来），按钮外观与「设置」一致（同一底图 + SmartButton）。主界面按决策 #252 只有「开始游戏」，不再放该按钮。
- 点击后由 `EscMenu._open_shanhai_lu()` 把 `scenes/ShanhaiLu.tscn` 作为覆盖层打开，**不切换场景、不丢失局内战斗**；点「合上书籍」或按 Esc 关闭并恢复打开前状态。界面规则见 [`shanhai_lu.md`](shanhai_lu.md)。
- ESC 菜单按钮顺序：返回游戏 → 山海录 → 设置 → 主菜单 → 退出游戏。

## 新手教程提示（决策 #241 / #243 / #245）

山经**第 0 关是新手教程关**，提示挂在**现有 HUD** 上，不新建教学场景。

- **数据**：`data/tutorial_settings.tres`（`TutorialSettings`）——通用提示 `common_steps`、各角色分组 `role_steps`（`TutorialRoleSteps`：`role_id` + 教程卡组 + 专属提示）、有序抽牌阶段 `ordered_draw_stages`、复活次数 `revive_limit`、死亡文案 `death_taunts`、角色选择横幅 `role_select_hint_text`；提示层与死亡弹窗的纸底/墨色/点缀/高亮/字号/间距/按钮文案集中在「提示层视觉」与「死亡弹窗」导出组（决策 #277）。
- **按小关分发**（决策 #245）：`TutorialStep.stage` = `0` 表示「本局首战」（角色专属步骤都是 0），`1–5` 表示只在对应小关播。编排是：**第 1 小关**播关卡总览 / 敌人意图 / 污染值 / 死亡会复活 + 该角色专属教学（云岚/无极/网瘾 12 条、一念 11 条）；**第 3 小关**播精英提示；**第 4 小关**在奇遇弹窗**之前**播「先分支后效果」说明；**第 5 小关**播首领提示。同一个小关只播一次（`_tutorial_shown_stages`），战斗结束时未播完的队列直接收起（`_tutorial_cancel_stage()`）。
- **提示层**：`scripts/tutorial_overlay.gd`（`TutorialOverlay`，节点名 `TutorialOverlay`）——按配置压暗（当前 0.46）、在锚点控件四周**挖洞 + 细墨金边（2px）**，旁边浮浅宣纸气泡；锚点为空时气泡居中。`settings` 未注入时回退加载 `data/tutorial_settings.tres`。
- **气泡可读性**（决策 #245、#277）：结构 `Bubble/Margin/Column`（`PanelContainer` → `MarginContainer(24)` → `VBox`）——标题行朱砂 25px + 步骤计数 20px、细分隔线、深墨正文 28px（无粗描边）、条件提示 20px、右对齐统一样式「下一步」按钮；气泡为浅宣纸底、1px 细墨边、4px 圆角。中文正文用 `AUTOWRAP_ARBITRARY` 逐字换行。
- **不许出屏**（决策 #245、#277）：宽度 `clamp(可用宽 × 0.56, 560, 980)`，正文 `custom_minimum_size.x` 同时扣除左右内边距与左右边框宽度，再 `_bubble.reset_size()` 量高度；位置优先洞下方 → 上方 → 居中，**最后双轴 clamp** 到 `[24, 视口 − 尺寸 − 24]`；`show_step()` 后 `call_deferred("_refit_bubble")` 在下一帧补量一次（容器布局是异步的）。
- **锚点表**（`in_game.gd::_tutorial_anchor_rect()`；`anchor` 字段可用 `|` 连写多个，如 `energy|progress`）：

  | 锚点 | 指向的部件 |
  |---|---|
  | `pollution` / `pollution_value` | 左上污染值徽章 / 里面的「当前/上限」数字（数字没显示时自动回落到整块） |
  | `progress` | 中下的进度/觉醒文字（`ProgressLabel`） |
  | `piles` / `draw_pile` / `discard_pile` / `exhaust_pile` | 手牌区右侧的牌堆组 / 抽牌堆 / 弃牌堆 / 消耗牌堆 |
  | `hand` / `hand_card` | 整排手牌 / 手牌里的**第一张**卡（没牌时回落到整排） |
  | `energy` / `secondary_energy` | 左下主能量圆 / 第二能量圆（无极的「阳」、网瘾的「本回合电量」） |
  | `extracted` | 场上浮着的炁图标（一个都没有时为空，不挖洞） |
  | `ultimate` / `end_turn` | 秘技圆 / 回合结束 |
  | `enemy` / `enemy_intent` | 整个敌群 / 第一个敌人的意图图标 |

- **多框绘制**：`TutorialOverlay.show_step()` 接收 `Array[Rect2]`；压暗只按**并集**挖一个洞（多框分别挖会在重叠处叠两层黑），然后**逐框描金边**。`highlight_rects()` / `highlight_union()` 供测试断言。
- **锚点按视觉矩形算**（`in_game.gd::_control_screen_rect()`）：用控件的 canvas 变换取两个角再归一，**不能用 `global_position + size`**——手牌卡是 0.8 倍缩放（视觉 193.6×297.6、节点仍 242×372），直接相加会让框大一圈。
- **分组容器不能直接框**（决策 #249）：`Battlefield/Enemies`、`HUD/CardPiles`、`HUD/HandArea` 这些分组节点**铺满全屏**（它们只负责层级），直接框等于框住整屏、压暗也会跟着"消失"。因此 `enemy` / `piles` 取**可见子节点的并集**（`_group_content_rect()`）；`hand` 更窄——`HandArea` 里还挂着能量圆、秘技、回合结束，只取名字以 `HandCard` / `Slot` 开头的子节点（`_hand_cards_rect()`）。
- **等动作的提示**：`CONDITION` 步骤先显示「完成这个动作后自动继续」，条件达成后改写成「已经做到了，点「下一步」继续」再放出按钮——避免两种说法同时出现在一个气泡里。
- **手势约定**（教程文案必须与之保持一致）：能量圆**左键提取 1 点、右键放回 1 点、双击全部提取/放回、按住连续**；无极的阴/阳是**两个独立圆**（点哪个提哪个，没有"右键切阴阳"）；「一键三连」靠**右键点那张牌**切档；瞄准中**右键取消**，左键点敌人才释放。
- **角色步骤数**：云岚/无极/网瘾各 12 条、一念 11 条，每条只讲**一个部件**并高亮它；出牌统一拆成「点一张手牌（等 `AIMED`）」+「点敌人释放（等 `CARD_PLAYED`）」两步；通用 7 条按小关分发。
- **推进方式**（`TutorialStep.advance_mode`）：`MANUAL` = 玩家点「下一步」；`CONDITION` = 等玩家做出对应动作（`EXTRACT` / `CARD_PLAYED` / `ULTIMATE`）后才放出「继续」。被动类提示没有统一的可观测触发点，一律用 `MANUAL`。
- **只播一次**：`SaveManager.is_tutorial_seen()` / `mark_tutorial_seen()`（`save/settings.cfg` 的 `[progress] tutorial_seen`）。第一段提示播完、玩家中途放弃、或最后一次死亡时写入；后续小关的提示不受该标记影响（`_tutorial_active` 在进关时就定了），重进第 0 关才会按「已看过」跑普通流程。
- **重看入口**（决策 #244 / #245）：设置浮层导航第一项 **「游戏设置」** 页里有「重新观看新手教程」按钮（`ResetTutorialButton`），点击调 `SaveManager.reset_tutorial_seen()`，下次进第 0 关重新播放。教程模式判定处会打一条 `[教程] …` 日志，说明本次为什么播 / 为什么不播。
- **教程内死亡**：`Battle.defeat_interceptor` → 前 `revive_limit`（3）次清空污染复活并弹一句嘲讽（`TutorialPopup`，38px + 描边），第 4 次真正败北。
- **角色选择界面**：教程关禁用卡组编辑（`DeckEditButton`），并在按钮提示与 tooltip 上给出 `role_select_hint_text`。
- 层级：教程提示层 `z_index = 120`、死亡嘲讽弹窗 `z_index = 140`（都盖在局内 HUD 之上）；ESC 菜单是 `CanvasLayer`（`layer = 100`），始终在所有这些 Control 之上，按 Esc 仍能立即开菜单。
