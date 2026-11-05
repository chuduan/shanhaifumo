# 卡组编辑界面

卡组编辑是角色选择界面的子流程，不新增局外流程步骤（见 [`../13_outer_flow.md`](../13_outer_flow.md)）。界面由 `DeckEditor.tscn` / `scripts/deck_editor.gd` 实现；布局、卡池、贴图与文案由 `data/deck_editor_settings.tres` 的 `DeckEditorSettings` 提供。

## 布局与节点

- 根节点 `DeckEditor` 覆盖设计画布；面板 `Panel` 位于 `(100, 70)`，大小 `1460×900`，不覆盖整个屏幕。
- 卡牌显示区 `CardViewport` 位于面板内偏移 `(32, 72)`，大小 `1300×800`，超出区域的内容裁切；卡牌按 6 列网格排列，单张显示尺寸 `176×256`。
- 被动卡单独放在第一组，其他卡牌排列在其下方；两组卡牌各自按卡池顺序从左到右排列。
- 右侧滚动条由 `ScrollTrack` 与三态 `ScrollThumb` 构成；滑块可按住左键拖动，滚轮在卡牌显示区内滚动。
- `ConfirmButton` 与 `CancelButton` 在面板右侧竖向排列。布局、卡牌间距、滚动步长、按钮外观与全部文案均由 `DeckEditorSettings` 配置。

## 选择与保存规则

- 卡池只显示 `role_id` 与当前角色一致的卡牌。左键点击卡牌可选中，再次点击取消；选中的卡牌右上角显示 `SelectionMark`。
- **数量固定**：被动卡**必须正好 1 张**（选另一张时自动替换；也可以点掉取消，但那样就不满足要求），非被动卡**必须正好「该角色要求的种数」**、每种 1 张、不能重复。被动卡张数来自 `DeckEditorSettings.required_passive_count`；非被动卡种数**按角色走**（云岚 10、无极 8）——`DeckEditor.required_active_card_count()` 先看 `RoleDefinition.required_active_card_count`，为 0 才回落到 `DeckEditorSettings.target_active_card_count`（决策 #103）。区块标题里的「必须选满 N 种」也由它填充（`active_section_text_template`）。
- **数量不对时「确定」变灰且点不动**：顶部 `SelectionCount` 同时显示「被动卡：N / 1　　非被动卡：N / 10」，任一数量不符就把 `ConfirmButton.disabled` 置真并套用 `confirm_disabled_modulate`；`DeckEditor.is_selection_complete()` 是这个判定的公开入口。
- **不再自动补牌**：原先「非被动卡未满时用掌心雷补足」的规则已取消——只有玩家亲自选满要求的种数才能确认，`build_selected_deck()` 在数量不符时返回 null。
- 确认后把卡组保存到运行期间的 `/root/RunSession`，并返回角色选择界面；之后仍由「开始战斗」按钮进入战斗。取消只返回、不保存本次编辑。再次打开时读取当前运行期卡组。
- 编辑后的卡组只在当前运行期间有效；新选关或清关时清空。**默认卡组是空的**（决策 #95），所以没编辑过就没有卡组、也不能开打——打开编辑界面时一张都不会预选。

## 节点与交互边界

节点名：`DeckEditor`、`Panel`、`SelectionCount`、`CardViewport`、`CardContent`、`ScrollTrack`、`TrackTexture`、`ScrollThumb`、`ConfirmButton`、`CancelButton`；动态卡牌按钮为 `Card0…N`，选中标记为各卡按钮的 `SelectionMark`。

卡牌展示复用 [`card.md`](card.md) 的 `CardView`；每张卡的名称、描述、插画取自其 `CardDefinition`，外框取当前角色配置。编辑页面只负责选择、滚动与保存，不在 `CardView` 中实现卡组状态。
