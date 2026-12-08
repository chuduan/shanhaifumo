# 主界面约定

- 主界面**无标题文字**，只有背景与**唯一的「开始游戏」按钮**——标题、龙与山水的排版都画在背景图里（决策 #252）。
- **其余入口一律在 ESC 菜单**：图鉴、设置、退出游戏、返回主菜单都从 `EscMenu` 进（它是全局 Autoload，任何场景按 Esc 都能开）。主界面上不要再加按钮；要加入口就加到 ESC 菜单。
- 背景与按钮都以**贴图**呈现：背景是 `TextureRect`，按钮是 `TextureButton`，贴图由 `data/menu_settings.tres` 以 `Texture2D` 提供，脚本不生成也不写死路径。
- **按钮位置由配置决定**：`menu_settings.tres` 的 `button_area_rect`（设计空间 1920×1080）是背景图上预留的那块**米色横匾**；**只有一个按钮时它铺满整个矩形**，配多个按钮时在区域内竖排居中。换背景图后只调这一行，不改脚本。
  当前值 `Rect2(754, 803, 436, 98)` 来自对 `menu_background.png` 的实测：横匾的**暖褐填充体**在 1920 空间是 x 750–1189、y 803–901（中心 969,852；比画面正中略偏右，测试里留了 30px 容差）。
  **量的时候必须量填充体、不要量两侧的云纹角饰外沿**——按角饰量会宽出一百多像素，按钮左右都会溢出匾外，看上去就像"按钮掉到匾下面去了"（决策 #254）。
- **按钮由配置驱动**：`menu_settings.tres` 的 `buttons` 数组每个条目是一个 `MenuButtonDefinition`（含 `button_id`、`text`、`action`、`target_scene_path`）。**增删条目即增删按钮，加按钮不需要改脚本**；按钮按数组顺序自上而下排列，节点名取自 `button_id`。当前只有一项：`StartButton`（文案「开始游戏」→ `MapScreen.tscn`）。
- 按钮行为由 `MenuAction` 决定：`START_GAME` 切换到 `target_scene_path`（留空则不跳转，只输出警告），`QUIT` 退出应用，`NONE` 不做任何事。
- 按钮文字由 `TextureButton` 的子节点 `ButtonLabel` 渲染（贴图是纯色块，本身不带字），字号与颜色来自配置；该 `Label` 必须 `MOUSE_FILTER_IGNORE`，否则会吃掉按钮的点击。
- 全部按钮共用**同一张 Normal 贴图**与同一尺寸（悬停 / 按下由 `SmartButton` 程序化表态，见 [`../05_ui_hud.md`](../05_ui_hud.md#按钮交互规范)）；配置里的 `button_texture_hover` / `button_texture_pressed` 字段保留但不再赋给按钮。若要给单个按钮换专属美术，需要先扩展 `MenuButtonDefinition`，不要在脚本里按 `button_id` 写分支。
