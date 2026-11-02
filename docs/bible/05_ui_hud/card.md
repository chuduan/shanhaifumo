# 卡面约定

卡面（一张卡的图像）是**可复用组件** `Card` / `card_view.gd`，布局与外观全部来自 `data/card_settings.tres`。

- **四层自下而上**：外框 → 插画 → 名称 → 描述。后加的盖在上面，所以这个顺序是约定，不能改。
- **卡面尺寸 220×320**（`card_size`）。这套比例来自设计草图（草图卡面 218×315，比例 0.692）：顶部一条名称区，中间一个插画框，下面整块给描述。

| 部分 | 节点 | 位置与尺寸（卡面内坐标） |
|---|---|---|
| 外框 | `Frame` | 铺满整张卡面 `(0, 0) 220×320` |
| 名称 | `Title` | `(4, 0) 212×34`，**横向与纵向都居中** |
| 插画框 | （画在外框贴图上） | `(8, 34) 204×127`，线宽 4px |
| 插画 | `Illustration` | `(12, 38) 196×119` = 插画框**内缩线宽** |
| 描述 | `Description` | `(12, 168) 196×140`，自动换行、从顶部排、默认居中 |

- **外框按角色统一**：一个角色的所有卡**共用同一张外框**，取自 `RoleDefinition.card_frame_texture`（见 [`../14_roles.md`](../14_roles.md)）；角色留空时用共用外框 `CardSettings.default_frame_texture`。**云岚已配自己的外框**（`assets/textures/cards/yunlan/card_frame.png`），其余占位角色留空、回落到共用外框——**共用外框现在与云岚那张是同一个 PNG**（用户把这两张贴图从 `cards/` 移进了 `cards/yunlan/`）。
- **外框贴图里画三样**：宣纸底、外框线、**插画框线**。所以插画贴图填在插画框**线的内侧**（`get_illustration_rect()`），线不会被插画盖掉；换插画不用重画框。
- **插画**来自卡自己的 `CardDefinition.illustration_texture`（见 [`../09_cards.md`](../09_cards.md)）；留空时用**占位纯色块** `illustration_placeholder_texture`。
- **贴图尺寸必须等于显示尺寸**（沿用 [`../11_assets.md`](../11_assets.md) 的约定）：外框贴图一张就是 220×320，插画一张就是 196×119。**换插画要按这个尺寸出图**。
- **贴图路径按角色分子目录**：`assets/textures/cards/<role_id>/card_frame.png` 是该角色的外框，同一目录下放该角色的卡插画 `assets/textures/cards/<role_id>/<card_id>.png`。`cards/` 根目录留给以后真正"全体共用"的贴图（**现在没有**：共用外框与插画占位块也被放进了 `cards/yunlan/`，暂时借用云岚目录）。注意这与 `assets/textures/roles/`（平铺 + `<role_id>_<用途>.png` 前缀）**不一样**。
- **卡面不自带交互**：四个节点全部 `MOUSE_FILTER_IGNORE`，悬停、拖拽、点击都由手牌区决定（见 [`battle.md`](battle.md#手牌与瞄准)）。
- **卡面内容初始化**：调用方可在 `CardView` 加入场景树前调用 `show_card()`；`_ready()` 不得重置已设置的卡牌、外框或插画。未设置卡牌的实例则显示默认外框和插画占位。
- **卡面用预览工具单独看**：`godot --path . --script res://tools/card_preview.gd` 会把三张卡截图到用户数据目录，其中中间那张就是**真实卡牌资源**（`data/cards/` 里的「掌心雷」配云岚的外框）。首张卡牌见 [`../09_cards.md`](../09_cards.md) 的「已有卡牌」。战斗场景的手牌区**已经接的是真实卡面**（`HandCard0…N`），占位卡槽只在战斗未启动时出现。
