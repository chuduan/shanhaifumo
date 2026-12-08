# 卡面约定

卡面（一张卡的图像）是**可复用组件** `Card` / `card_view.gd`，布局与外观全部来自 `data/card_settings.tres`。

- **层级自下而上**：内部底色（按角色，可选）→ 外框 → 五行大字（仅无极）→ 名称 → 描述 → 耗电数字（仅网瘾）。后加的盖在上面，所以这个顺序是约定，不能改。
- **卡面尺寸 220×320**（`card_size`）。这套比例来自设计草图（草图卡面 218×315，比例 0.692）：顶部一条名称区，下面整块给描述。
- **卡面只有名称 + 描述，没有插画区**（决策 #111）：`CardDefinition` 没有插画字段，`CardSettings` 也没有插画框配置。

| 部分 | 节点 | 位置与尺寸（卡面内坐标） |
|---|---|---|
| 内部底色 | `Background` | 按角色出现（`role_card_background_colors`），默认 `(26, 42) 168×240`、圆角 6、1px 内描边；**画在 `Frame` 下面**，没有配置的角色整层隐藏 |
| 外框 | `Frame` | 铺满整张卡面 `(0, 0) 220×320` |
| 五行大字 | `ElementGlyph` | `(0, 70) 220×180`，文字居中；字号 120、墨色 alpha 0.15（参数在 `CardSettings`）；**仅无极的卡**有这层（决策 #112） |
| 名称 | `Title` | 默认 `(4, 0) 212×34`，**横向与纵向都居中**；按角色可覆盖（`role_title_rects`，网瘾 `(34, 68) 152×28`） |
| 描述 | `Description` | 默认 `(12, 40) 196×268`，按角色可覆盖（`role_description_rects`，网瘾 `(34, 102) 152×168`）；字号按角色可覆盖（`role_description_font_sizes`，网瘾 18）、垂直对齐按角色可覆盖（`role_description_vertical_alignments`，网瘾居中）；**`RichTextLabel`**（BBCode）、自动换行、默认居中；全局字号 17、行距 -2（`CardSettings.description_font_size` / `description_line_spacing`，后者覆盖 `line_separation`）；`description_bold_terms` 里的**特殊名词会加粗**（决策 #139 / #141） |
| 耗电数字 | `BatteryCost` | 网瘾卡专用：`(10, 11) 45×45`、字号 20、颜色按角色（`role_battery_cost_colors`）；绑定卡的 `battery_cost`，**为 0 也显示「0」**；没有 `battery_cost` 字段的卡整层隐藏 |

- **文字对比度**：深色底的卡用 `text_outline_size` + `role_text_outline_colors` 给名称 / 描述加暗描边（网瘾 3px `#0B0A18`，决策 #257）；没有配描边色的角色描边为 0。

- **标题 / 描述 / 耗电数字的颜色**默认用全局字段（`title_color` / `description_color` / `battery_cost_color`），可按角色覆盖（`role_title_colors` / `role_description_colors` / `role_battery_cost_colors`）；深色底的角色必须配浅色，否则字看不见。
- **先改字号再设尺寸**：`Title` 的字号会抬高 `Label` 的最小高度，反过来的话配置的高度会被撑大（`_apply_title_layout()` 里已按这个顺序做）。

- **卡面状态**：`assets/textures/cards/<role_id>_cardframe_<状态>.png`。云岚只有 `default`；**无极按每张卡的阴阳**取 `yin` / `yang`，没有阴阳标记的被动牌用 `neutral`（决策 #112）。同一角色的多套卡面只是同一套布局换图，几何不变。角色侧是 `RoleDefinition.card_frame_textures`（状态 → 贴图）与 `card_frame_texture_for()`（查不到回落 `default`，再没有就回落兜底卡面）。
- **阴阳 / 五行不进描述文字**：阴阳体现在卡面状态，五行体现在 `ElementGlyph` 那枚大字上；`CardDefinition.description` 只写效果（决策 #112）。

- **外框按角色统一**：一个角色的所有卡**共用同一套卡面**，取自 `RoleDefinition.card_frame_textures`（状态 → 贴图，见 [`../14_roles.md`](../14_roles.md)）；角色没配时用兜底卡面 `CardSettings.default_frame_texture`（`default_cardframe_default.png`）。
- **外框贴图只画两样**：宣纸底 + 外框线，**没有插画框线**。**网瘾少年的新卡面是例外**：贴图里只有「透明内部 + 霓虹外框 + 左上角耗电徽章」，底色由 `Background` 层按角色补上（决策 #256），否则深色底没法配浅色字。
- **贴图尺寸必须等于显示尺寸**（沿用 [`../11_assets.md`](../11_assets.md) 的约定）：卡面贴图一张就是 220×320。
- **贴图平铺、按角色命名**：`assets/textures/cards/<role_id>_cardframe_<状态>.png` 是该角色的卡面，`default` 是卡面的**默认状态**（后续可以为一个角色做多套，如 `<role_id>_cardframe_xxx.png`）；`default_cardframe_default.png` 是**不属于任何角色**的兜底卡面。`cards/` 下**没有角色子目录**。这套命名与 `assets/textures/roles/`（平铺 + `<role_id>_<用途>.png` 前缀）一致。**例外**：网瘾少年沿用早期短前缀 `wangyin_cardframe_default.png`（角色 `role_id` 是 `wangyinshaonian`），由 `data/roles/wangyinshaonian.tres` 直接引用，不要按文件名反推。
- **卡面不自带交互**：三个节点全部 `MOUSE_FILTER_IGNORE`，悬停、拖拽、点击都由手牌区决定（见 [`battle.md`](battle.md#手牌与瞄准)）。
- **卡面内容初始化**：调用方可在 `CardView` 加入场景树前调用 `show_card()`；`_ready()` 不得重置已设置的卡牌或外框。未设置卡牌的实例则显示默认外框。**同样不允许把按角色覆盖的坐标 / 字号 / 字色重置回默认值**：`_ready()` 跑完 `apply_layout()` 之后，若这张卡已经画过，必须重放一遍渲染（`_apply_card_state()`），否则「调用方先 `show_card` 再入树」的顺序会把网瘾卡打回墨色默认布局（BUG-18）。
- **卡面用预览工具单独看**：`godot --path . --script res://tools/card_preview.gd` 会把三张卡截图到用户数据目录，其中中间那张就是**真实卡牌资源**（`data/cards/` 里的「掌心雷」配云岚的外框）。首张卡牌见 [`../09_cards.md`](../09_cards.md) 的「已有卡牌」。战斗场景的手牌区**已经接的是真实卡面**（`HandCard0…N`），占位卡槽只在战斗未启动时出现。网瘾卡另有两个 1:1 预览：`tools/wangyin_card_preview.gd`（按 `show_card`→入树的顺序）与 `tools/wangyin_deck_card_preview.gd`（**按卡组编辑的真实顺序**：先画卡再整体入树，0.8 缩放），后者专门用来盯 BUG-18 这类「只在特定入树顺序下才犯」的问题。