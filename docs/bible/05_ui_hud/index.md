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
| 卡面组件 | [`card.md`](card.md) | 卡面层级、尺寸、贴图与交互边界 |
| 奇遇弹窗 | [`../15_event_ui.md`](../15_event_ui.md) | 分支、效果、结果三步流程与插画资源位 |
| 未实现事项 | [`status.md`](status.md) | 跨界面的占位与待接入口 |


## 状态图标与悬浮（决策 #175–#183）

- **状态图标 72 个**：`data/in_game_settings.tres` 的 `status_icon_definitions`；每条都要有 `display_name` 与 `description`（否则悬浮只有框没有字）。
- **悬浮文案 = 词条的「局内简介」**（`StatusDefinition.description`），玩家只看得到这一层；该文案必须含具体数值。
- **`description_at_zero`**：数值为 0 时替换文案（例：冬见夏蛰在蛰伏时显示「橐蜚处于蛰伏状态」）。
- **不可叠加状态**：HUD 展开为多条、各显示各的数字（`_apply_stack_display`）。
- 图标资源在 `assets/textures/state/*.svg`（64×64，圆底 + 浅色图形）；替换正式美术时保持同名同尺寸即可。
