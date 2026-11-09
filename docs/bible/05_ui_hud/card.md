# 卡面约定

卡面（一张卡的图像）是**可复用组件** `Card` / `card_view.gd`，布局与外观全部来自 `data/card_settings.tres`。

- **层级自下而上**：外框 → 五行大字（仅无极）→ 名称 → 描述。后加的盖在上面，所以这个顺序是约定，不能改。
- **卡面尺寸 220×320**（`card_size`）。这套比例来自设计草图（草图卡面 218×315，比例 0.692）：顶部一条名称区，下面整块给描述。
- **卡面只有名称 + 描述，没有插画区**（决策 #111）：`CardDefinition` 没有插画字段，`CardSettings` 也没有插画框配置。

| 部分 | 节点 | 位置与尺寸（卡面内坐标） |
|---|---|---|
| 外框 | `Frame` | 铺满整张卡面 `(0, 0) 220×320` |
| 五行大字 | `ElementGlyph` | `(0, 70) 220×180`，文字居中；字号 120、墨色 alpha 0.15（参数在 `CardSettings`）；**仅无极的卡**有这层（决策 #112） |
| 名称 | `Title` | `(4, 0) 212×34`，**横向与纵向都居中** |
| 描述 | `Description` | `(12, 40) 196×268`，**`RichTextLabel`**（BBCode）、自动换行、从顶部排、默认居中；字号 17、行距 -2（`CardSettings.description_font_size` / `CardSettings.description_line_spacing`，后者覆盖 `RichTextLabel` 的 `line_separation`）；`CardSettings.description_bold_terms` 里的**特殊名词会加粗**（决策 #139 / #141） |

- **卡面状态**：`assets/textures/cards/<role_id>_cardframe_<状态>.png`。云岚只有 `default`；**无极按每张卡的阴阳**取 `yin` / `yang`，没有阴阳标记的被动牌用 `neutral`（决策 #112）。同一角色的多套卡面只是同一套布局换图，几何不变。角色侧是 `RoleDefinition.card_frame_textures`（状态 → 贴图）与 `card_frame_texture_for()`（查不到回落 `default`，再没有就回落兜底卡面）。
- **阴阳 / 五行不进描述文字**：阴阳体现在卡面状态，五行体现在 `ElementGlyph` 那枚大字上；`CardDefinition.description` 只写效果（决策 #112）。

- **外框按角色统一**：一个角色的所有卡**共用同一套卡面**，取自 `RoleDefinition.card_frame_textures`（状态 → 贴图，见 [`../14_roles.md`](../14_roles.md)）；角色没配时用兜底卡面 `CardSettings.default_frame_texture`（`default_cardframe_default.png`）。
- **外框贴图只画两样**：宣纸底 + 外框线，**没有插画框线**。
- **贴图尺寸必须等于显示尺寸**（沿用 [`../11_assets.md`](../11_assets.md) 的约定）：卡面贴图一张就是 220×320。
- **贴图平铺、按角色命名**：`assets/textures/cards/<role_id>_cardframe_<状态>.png` 是该角色的卡面，`default` 是卡面的**默认状态**（后续可以为一个角色做多套，如 `<role_id>_cardframe_xxx.png`）；`default_cardframe_default.png` 是**不属于任何角色**的兜底卡面。`cards/` 下**没有角色子目录**。这套命名与 `assets/textures/roles/`（平铺 + `<role_id>_<用途>.png` 前缀）一致。
- **卡面不自带交互**：三个节点全部 `MOUSE_FILTER_IGNORE`，悬停、拖拽、点击都由手牌区决定（见 [`battle.md`](battle.md#手牌与瞄准)）。
- **卡面内容初始化**：调用方可在 `CardView` 加入场景树前调用 `show_card()`；`_ready()` 不得重置已设置的卡牌或外框。未设置卡牌的实例则显示默认外框。
- **卡面用预览工具单独看**：`godot --path . --script res://tools/card_preview.gd` 会把三张卡截图到用户数据目录，其中中间那张就是**真实卡牌资源**（`data/cards/` 里的「掌心雷」配云岚的外框）。首张卡牌见 [`../09_cards.md`](../09_cards.md) 的「已有卡牌」。战斗场景的手牌区**已经接的是真实卡面**（`HandCard0…N`），占位卡槽只在战斗未启动时出现。