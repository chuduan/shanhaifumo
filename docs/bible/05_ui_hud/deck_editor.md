# 卡组编辑界面

卡组编辑是角色选择界面的子流程，不新增局外流程步骤（见 [`../13_outer_flow.md`](../13_outer_flow.md)）。界面由 `DeckEditor.tscn` / `scripts/deck_editor.gd` 实现；布局、卡池、贴图与文案由 `data/deck_editor_settings.tres` 的 `DeckEditorSettings` 提供。

## 布局与节点

- 根节点 `DeckEditor` 覆盖设计画布；面板 `Panel` 位于 `(100, 70)`，大小 `1460×900`，不覆盖整个屏幕。
- 卡牌显示区 `CardViewport` 位于面板内偏移 `(32, 72)`，大小 `1300×800`，超出区域的内容裁切；卡牌按 **5 列网格**排列，单张显示尺寸 **`242×372`**（`card_scale=1.0`，5×242+4×18=1282 ≤ 1300）。无极 8 张主动卡排成 5 + 3 两行（决策 #288）。
- 被动卡单独放在第一组，其他卡牌排列在其下方；两组卡牌各自按卡池顺序从左到右排列。
- 右侧滚动条由 `ScrollTrack` 与三态 `ScrollThumb` 构成；滑块可按住左键拖动，滚轮在卡牌显示区内滚动。
- `ConfirmButton` 与 `CancelButton` 在面板右侧竖向排列。布局、卡牌间距、滚动步长、按钮外观与全部文案均由 `DeckEditorSettings` 配置。

## 选择与保存规则

- 卡池只显示 `role_id` 与当前角色一致的卡牌。左键点击卡牌可选中，再次点击取消；选中的卡牌右上角显示 `SelectionMark`。
- **无极的主动卡固定**（决策 #140）：`RoleDefinition.fixed_active_cards = true` 时，卡池里的**全部非被动卡一律预选、不可取消**，玩家只能更换被动卡；`is_selection_complete()` 对这类角色只检查被动卡。
- **数量固定**：被动卡**必须正好 1 张**（选另一张时自动替换；也可以点掉取消，但那样就不满足要求），非被动卡**必须正好「该角色要求的种数」**、每种 1 张、不能重复。被动卡张数来自 `DeckEditorSettings.required_passive_count`；非被动卡种数**按角色走**（云岚 10、无极 8）——`DeckEditor.required_active_card_count()` 先看 `RoleDefinition.required_active_card_count`，为 0 才回落到 `DeckEditorSettings.target_active_card_count`（决策 #103）。区块标题里的「必须选满 N 种」也由它填充（`active_section_text_template`）。
- **数量不对时「确定」变灰且点不动**：顶部 `SelectionCount` 同时显示「被动卡：N / 1　　非被动卡：N / 10」，任一数量不符就把 `ConfirmButton.disabled` 置真并套用 `confirm_disabled_modulate`；`DeckEditor.is_selection_complete()` 是这个判定的公开入口。
- **不再自动补牌**：原先「非被动卡未满时用掌心雷补足」的规则已取消——只有玩家亲自选满要求的种数才能确认，`build_selected_deck()` 在数量不符时返回 null。
- 确认后把卡组保存到运行期间的 `/root/RunSession`，并返回角色选择界面；之后仍由「开始战斗」按钮进入战斗。确认时还会把卡组中的被动卡写为已确认路线被动卡（`GameSession.select_passive_card()`），供角色选择页的秘技门控使用。取消只返回、不保存本次编辑，也不更新已确认被动卡。再次打开时读取当前运行期卡组。
- 编辑后的卡组只在当前运行期间有效；新选关或清关时清空。**云岚的默认卡组是已有十张 + 被动「煞炁五劫」**（决策 #255 修订 #95），打开编辑界面时会**预选这套默认卡组**，玩家在此基础上改；不编辑也能直接开打。无极没有默认卡组，仍需自己选一次。

## 节点与交互边界

节点名：`DeckEditor`、`Panel`、`SelectionCount`、`CardViewport`、`CardContent`、`ScrollTrack`、`TrackTexture`、`ScrollThumb`、`ConfirmButton`、`CancelButton`；动态卡牌按钮为 `Card0…N`，选中标记为各卡按钮的 `SelectionMark`。

卡牌展示复用 [`card.md`](card.md) 的 `CardView`；每张卡的名称与描述取自其 `CardDefinition`，外框取当前角色配置。编辑页面只负责选择、滚动与保存，不在 `CardView` 中实现卡组状态。

局内只读的卡牌查看弹层 `CardCollectionViewer`（决策 #265，见 [`battle.md`](battle.md)）复用本页的 `DeckEditorSettings`（面板、网格、滚动条、卡面与按钮样式），但不参与选择、计数与保存，只展示传入的卡牌列表并提供一个「关闭」按钮。

**建卡顺序有个坑**（BUG-18）：`_create_card_button()` 是先把 `CardView` 挂到按钮上并调 `show_card()`，**最后**才把按钮挂进 `CardContent`——所以卡面的 `_ready()` 发生在 `show_card()` **之后**。`CardView` 现在会自己重放已画过的卡（见 [`card.md`](card.md) 的「卡面内容初始化」），因此这里不用改调用顺序；但以后给卡面加新的按角色字段时，必须同时写进 `_apply_card_state()` 的重放状态，否则只会在卡组编辑里失效、战斗里看不出来。

## 简化描述与「特殊名词」介绍（决策 #138 / #139）

无极的卡有三路描述（阳 / 阴 / 阴阳），全部塞进卡面会溢出。卡组编辑因此改成「**简洁描述 + 详情介绍**」：

- **卡面只显示 `CardDefinition.description_short`**（留空回落到 `description`），且描述里的**特殊名词加粗**（`CardSettings.description_bold_terms` → BBCode）。无极最长的 `description_short` 为 266px，正好落在 `role_description_rects["wuji"]` 的 266px 安全框内，不裁字、不缩字号（决策 #288）。
- 鼠标在卡上**停留约 0.3s**（`term_panel_show_delay`）后，才在**卡牌右侧紧贴着**竖向列出介绍框；移开立即隐藏。
- **一个名词一块圆角矩形**：上方**居中**显示较大的名词，下方**左对齐**显示简介；框是不透明 `StyleBoxFlat`（颜色 / 边框 / 圆角 / 宽 / 字号全在 `DeckEditorSettings` 的 `term_panel_*` / `term_*_font_size`）。
- 只列这张卡**当前显示的那条描述**里出现的名词，条目来自 `term_glossary`（注能、流血、灼烧、力量、残影、阴阳、五行……）。
- 所有介绍框 `mouse_filter = IGNORE`，不挡点击；卡牌按钮本身**不再设置 `tooltip_text`**。
