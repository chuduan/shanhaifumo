# 角色选择界面约定

- 角色选择界面是局外流程的**第三步**（见 [`../13_outer_flow.md`](../13_outer_flow.md)）：玩家从可选角色中选定一名，角色决定局内使用哪套出牌机制。
- **布局按一张模板草图设计**，全部坐标在 `role_select_settings.tres` 里；口径与其他界面一致——原点为设计分辨率 1920×1080 的左上角，位置一律指节点左上角。**映射规则**：位置按模板的相对比例铺到 1920×1080，元素尺寸按统一系数放大——不能按宽高各自缩放，否则圆会变椭圆、方框会被压扁。
- 元素与节点名：

| 元素 | 节点 | 说明 |
|---|---|---|
| 整屏背景 | `Background` | 当前角色的海报；角色还没有海报时用 `poster_fallback_texture` 兜底，避免整屏空白 |
| 角色描述面板 | `DescriptionPanel` | 统一贴图背景 + 可变内部文字。顶部一行从左到右固定为「名字 → 污染值图标 → 污染值上限 → 秘技按钮」，三者的**视觉中心落在同一条水平线上**（CJK 文字的墨迹中心 ≈ 偏移 + 0.71×字号） |
| 名字 / 污染值上限 / 简介 / 能力 | `NameLabel`、`PollutionMaxLabel`、`IntroLabel`、`AbilityLabel` | 名字与污染值一行保持固定顶部布局；`IntroLabel → TaglineLabel → DescriptionLabel → AbilityLabel` 四段文案按配置字号（**不缩小**）从 `intro_offset.y` 起依次向下流式排布，x 取各自偏移，简介与能力按 `description_text_wrap_width` 折行。`DescriptionPanel` 高度随实际内容自动增大，空间不足时优先向上扩展，并用 `description_panel_slot_gap` 与下方角色方框保持间隔 |
| 污染值司南 | `DescriptionPanel/PollutionIcon` | **司南**（`SinanCompass`：圆盘 + 司南柄），由 `RoleSelectSettings.pollution_sinan_settings` 提供贴图与颜色，**96×96**（决策 #308 从 76×76 放大）。局外不画黑色扫过扇区（`set_sweep_enabled(false)`），司南柄缓慢自转（`set_auto_spin(true)`，`auto_spin_degrees_per_second`）。**污染值相当于传统游戏的生命值，但方向相反：满值即失败**；图标旁的数字是**污染值上限** |
| 返回按钮 | `BackButton` | 左上角 |
| 上一个 / 下一个角色 | `PrevButton`、`NextButton` | 下排两侧的箭头 |
| 卡组编辑 | `DeckEditButton` | 右侧一列顶部的新美术卡片按钮 `180×269`（贴图自带「卡组编辑」文字）；打开 [`deck_editor.md`](deck_editor.md) 描述的卡组编辑界面 |
| 秘技 | `DescriptionPanel/UltimateButton`、`UltimateChooserPanel`、`UltimateDescriptionPanel` | 描述面板**右上角**的圆，点击后在按钮左侧展开圆角选择框，列出当前角色当前路线允许的秘技图标；悬停图标显示名称、效果、解封条件的圆角介绍框，点击图标即选中并装备到本次运行。选择按角色保存在 `GameSession`，局内图案与结算读取相同选择。选择框、介绍框布局与外观参数在 `RoleSelectSettings` 中 |
| 开始战斗 | `StartBattleButton` | 右侧一列下方的横向匾额按钮 `240×107`（贴图自带「开始战斗」文字，水平中心与卡组编辑对齐，均落在 x=1750），目标为 `res://scenes/InGame.tscn`；**卡组没编辑完成时是灰色不可点**（决策 #93） |
| 三个角色方框 | `RoleSlots/Slot0`…`Slot2` | 顺序固定为「上一个 / 目前 / 下一个」，各含 `Frame` 与 `Silhouette` |

- **返回 / 切换角色 / 卡组编辑 / 开始战斗四类按钮用单贴图 `SmartButton`**（普通态一张，悬停 / 按下由组件程序化表态，见 [`../05_ui_hud.md`](../05_ui_hud.md#按钮交互规范)）；旧的 hover / pressed 贴图字段已随清理删除（决策 #272）。
- **卡组编辑流程**：点击 `DeckEditButton` 进入 `DeckEditor.tscn`；确认保存当前运行期卡组并返回本界面，取消则不保存；实际进入战斗仍由 `StartBattleButton` 负责。
- **必须先编辑好卡组才能开打**：`GameSession.is_deck_ready(role)` 检查本次运行是否已有「1 张被动卡 + 角色要求的非被动卡种数」的卡组（云岚 10、无极 8，见 `RoleDefinition.required_active_card_count`），不满足就把 `StartBattleButton.disabled` 置真、并显示 `deck_incomplete_tooltip_text` 的提示。
- **灰按钮要「看起来是灰的」并说明原因**（决策 #101）：按钮已无三态贴图，`SmartButton` 在 `disabled` 时会自动降饱和 + 半透明；「开始战斗」另外套 `start_battle_disabled_modulate`（组件检测到外部已压暗时只补 alpha，不会双重压暗）；同时用 `ButtonHint` 在按钮**下方**渲染一行小字（开始战斗按钮 107 高，`button_hint_bottom_margin = -68` 让提示带落到按钮外部下方），鼠标悬浮才出现，文案按原因分三种——`deck_incomplete_hint_text`（卡组没选满）/ `role_unconfigured_hint_text`（角色配置不完整）/ `encounter_unconfigured_hint_text`（关卡阶段未配置）。`tooltip_text` 保留更长的说明，两者分工：小字给「缺什么」，tooltip 给「怎么做」。
- **卡组编辑 / 开始战斗的按钮文字已画在新贴图内**（`deck_edit_label_text` / `start_battle_label_text` 留空，不生成 `ButtonLabel`）；`button_label_color` / `button_label_font_size` 字段仅作历史保留。其它有运行时文字的按钮仍必须用浅色（与墨色底拉开对比）。
- **切换角色是循环的**（首尾相接，`wrapi` 回绕），所以两个箭头永远可用、不做禁用态；左右方框也据此取模。
- **秘技按钮不用三态贴图**：贴图取自**当前角色**的 `ultimate_texture`（角色没有图案时用 `ultimate_backdrop_texture` 圆形底衬），交互一律靠 `modulate` 的**明暗变化**——普通 1.0、悬停 1.7（变亮）、按下 0.6（变暗）。映射规则抽成 `RoleSelectSettings.ultimate_color()`，便于无窗口测试直接断言，不必依赖真实鼠标悬停。尚未确认路线被动卡时按钮禁用，改用 `ultimate_disabled_modulate` 压暗，并显示 `ultimate_passive_required_tooltip_text`。
- **秘技按钮不带文字**：按需求去掉按钮上的「秘技」二字（`ultimate_label_text` 留空即不生成文字节点），图案本身就表明它是什么。
- **秘技列表与选择**：每个角色的 `RoleDefinition.ultimates` 提供候选；带 `route_id` 的秘技只显示当前路线项。一念必须先确认被动卡才可打开选择框：`GameSession.can_select_ultimate(role)` 为假时按钮禁用、`select_ultimate()` 拒绝；教程固定卡组视为已确认。未显式选择时默认当前路线第一项；`selected_ultimate_for()` 不采用失效的旧选择，回退到当前路线第一项。点击 `UltimateButton` 打开选择框，空列表角色不展开；选择列表项通过 `GameSession.select_ultimate(role, ultimate_id)` 保存，并在同一运行中跨界面读取；切换角色不会串用另一角色的选择。点击选择框外关闭面板。
- **秘技介绍框**：悬停图标时按「名称 / 效果 / 解封条件：具体条件」显示；解封条件独立存于 `UltimateDefinition.unlock_description`。面板用圆角矩形样式。
- 秘技名称与说明不放在图案按钮上，按需通过悬停提示与介绍框展示。
- **秘技按钮在描述面板右上角**（`ultimate_button_offset`，**面板内偏移**），尺寸比别的按钮小一圈；因为它排进了面板的顶部一行，**简介与能力必须折行并排在它下方**，否则长文案会排到按钮底下。
- **下方三个方框固定表示「上一个 / 目前 / 下一个」角色**；框内是角色剪影。**未选中的左右两个方框整体淡化**（`slot_unselected_opacity`，0.5），中间保持原样——淡化的是整个方框（含外框），不只是一层内容。
- **增加角色需创建 `data/roles/<role_id>.tres` 并将其引用加入配置的 `roles` 数组**，不必改脚本；每个角色的字段见 [`../14_roles.md`](../14_roles.md)。四名角色现已全部接入界面；海报为 1920×1080 的选角底片（2026-12-26，分支决策 #5）。
- **命中区的区别对待**（承上「命中区」约定）：
  - **秘技按钮**：命中区**跟随当前角色的图案**——按贴图 alpha 生成 `texture_click_mask`，图案随角色变化时掩码随之重建。角色的图案画布往往与按钮尺寸不同，所以生成掩码时**把贴图缩放到按钮尺寸再取样**，让掩码尺寸恒等于按钮矩形：这样无论引擎在「画布 ≠ 控件尺寸」时怎么换算采样点，命中区都落在与视觉一致的位置。图案完全不透明时掩码整块为真（整个按钮可点）；回落到圆形底衬时掩码就是内切圆（四角为死区）。
  - **返回 / 切换角色 / 卡组编辑 / 开始战斗是图标按钮**，贴图透明边距**有意保留为额外的点击余量**——它们不与任何控件相邻重叠，把命中区放大一点更好点，因此**不加掩码**。

## 新手教程（决策 #306）

- 教程模式下**首次**进入角色选择界面（`GameSession.tutorial_mode` 且 `SaveManager.is_role_select_tutorial_seen()` 为假）会在本界面创建 `TutorialOverlay`（节点名 `TutorialOverlay`，步骤来自 `TutorialSettings.role_select_steps`，共 7 步、全为 MANUAL）：角色方框（`slots`，三方框并集）→ 左右切换（`prev|next`）→ 角色信息（`description`）→ 秘技（`ultimate`）→ 卡组编辑（`deck_edit`）→ 开始战斗（`start`）→ 返回（`back`）。每步说明该按钮的作用；卡组编辑一步同时说明教程关卡按钮不可用的原因。
- 走完或跳过（走至结尾）后隐藏并释放覆盖层，`SaveManager.mark_role_select_tutorial_seen()` 记 `role_select_tutorial_seen`；之后不再弹。非教程模式、或已看过时不创建任何节点。
- 设置「游戏设置」页的「重新观看新手教程」经 `SaveManager.reset_tutorial_seen()` 一并重置 `tutorial_seen` 与 `role_select_tutorial_seen`。
- 测试：`tests/role_select_tutorial_smoke.gd`（步骤覆盖全部按钮锚点、锚点解析出非空矩形、推进结束关闭并记看过、已看过/非教程模式不弹）。
