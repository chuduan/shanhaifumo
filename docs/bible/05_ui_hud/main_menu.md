# 主界面约定

- 主界面无标题文字，只有背景与按钮。
- 背景与按钮都以**贴图**呈现：背景是 `TextureRect`，按钮是 `TextureButton`，贴图由 `data/menu_settings.tres` 以 `Texture2D` 提供，脚本不生成也不写死路径。
- **按钮由配置驱动**：`menu_settings.tres` 的 `buttons` 数组每个条目是一个 `MenuButtonDefinition`（含 `button_id`、`text`、`action`、`target_scene_path`）。**增删条目即增删按钮，加按钮不需要改脚本**；按钮按数组顺序自上而下排列，节点名取自 `button_id`。
- 按钮行为由 `MenuAction` 决定：`START_GAME` 切换到 `target_scene_path`（留空则不跳转，只输出警告），`QUIT` 退出应用，`NONE` 不做任何事。
- 按钮文字由 `TextureButton` 的子节点 `ButtonLabel` 渲染（贴图是纯色块，本身不带字），字号与颜色来自配置；该 `Label` 必须 `MOUSE_FILTER_IGNORE`，否则会吃掉按钮的点击。
- 全部按钮共用**同一张 Normal 贴图**与同一尺寸（悬停 / 按下由 `SmartButton` 程序化表态，见 [`../05_ui_hud.md`](../05_ui_hud.md#按钮交互规范)）；配置里的 `button_texture_hover` / `button_texture_pressed` 字段保留但不再赋给按钮。若要给单个按钮换专属美术，需要先扩展 `MenuButtonDefinition`，不要在脚本里按 `button_id` 写分支。
