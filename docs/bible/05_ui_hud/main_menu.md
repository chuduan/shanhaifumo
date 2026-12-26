# 主界面约定

- 主界面**无标题文字**，只有背景与**唯一的「开始游戏」按钮**——标题、龙与山水的排版都画在背景图里（决策 #252）。
- **其余入口一律在 ESC 菜单**：山海录、设置、退出游戏、返回主菜单都从 `EscMenu` 进（它是全局 Autoload，任何场景按 Esc 都能开）。主界面上不要再加按钮；要加入口就加到 ESC 菜单。
- 背景与按钮都以**贴图**呈现：背景是 `TextureRect`，按钮是 `TextureButton`，贴图由 `data/menu_settings.tres` 以 `Texture2D` 提供，脚本不生成也不写死路径。当前按钮贴图是用户提供的 384×129 卷轴匾额（原图 `开始游戏.png` 去白底）`menu_button_normal.png`，图内已烘焙「开始游戏」（决策 #308）。
- **按钮位置由配置决定**：`menu_settings.tres` 的 `button_area_rect`（设计空间 1920×1080）是背景图上预留的那块**米色横匾**；**只有一个按钮时它铺满整个矩形**，配多个按钮时在区域内竖排居中。换背景图后只调这一行，不改脚本。
  当前值 `Rect2(754, 779, 436, 146)`（按钮区域 436×146；2026-12-26 换新按钮贴图后按 384×129 的比例放大，决策 #308）：按钮以同一中心 y=852 纵向拉伸，背景横匾的暖褐填充体仍在 x 750–1189、y 803–901（中心 969,852；测试里留了 30px 容差）。
  **量的时候必须量填充体、不要量两侧的云纹角饰外沿**——按角饰量会宽出一百多像素，按钮左右都会溢出匾外，看上去就像"按钮掉到匾下面去了"（决策 #254）。
- **按钮由配置驱动**：`menu_settings.tres` 的 `buttons` 数组每个条目是一个 `MenuButtonDefinition`（含 `button_id`、`text`、`action`、`target_scene_path`）。**增删条目即增删按钮，加按钮不需要改脚本**；按钮按数组顺序自上而下排列，节点名取自 `button_id`。当前只有一项：`StartButton`（文案「开始游戏」→ `MapScreen.tscn`）。
- 按钮行为由 `MenuAction` 决定：`START_GAME` 切换到 `target_scene_path`（留空则不跳转，只输出警告），`QUIT` 退出应用，`NONE` 不做任何事。
- **开场演出（决策 #306）**：首次点击「开始游戏」（`should_play_opening()`：`SaveManager` 里 `opening_seen` 为假，或设置页「播放下次开场」置了 `opening_replay_pending`）时，先创建 `MainMenu/OpeningCinematic`（`scripts/opening_cinematic.gd`）播放开场，等 `finished(skipped)` 才切场景：全屏暗底 + `data/shanhai_lu_content.tres` 的 `preface_text` 字幕自下而上滚动 + 旁白朗读（`AudioManager.play_narration("opening")`，资源 `assets/audio/voice/opening_narration.mp3`）+ 底部「按 Esc 跳过」。Esc 跳过或播完后记 `opening_seen`、清 `opening_replay_pending`，之后点击不再播放。字幕裁剪区在底部为提示留空带，提示不压在字幕上。设置「游戏设置」页的「播放下次开场」只置一次性 pending，不改 `opening_seen`。
- 按钮文字是否由 `ButtonLabel` 渲染由 `MenuSettings.button_label_visible` 控制。当前 `menu_button_normal.png` 已烘焙「开始游戏」，该开关为 `false`：`ButtonLabel` 仍保留文本但隐藏，避免文字重复；字号与颜色继续来自配置。该 `Label` 必须 `MOUSE_FILTER_IGNORE`，否则会吃掉按钮的点击。
- 当前只有一个按钮，全部按钮共用 `MenuSettings.button_texture_normal` 这张「开始游戏」贴图与同一尺寸（悬停 / 按下由 `SmartButton` 程序化表态，见 [`../05_ui_hud.md`](../05_ui_hud.md#按钮交互规范)）。若以后增加主界面按钮，需要另行提供不带字的按钮底图、重新开启 `button_label_visible`，或先扩展 `MenuButtonDefinition` 为单个按钮换专属美术；不要在脚本里按 `button_id` 写分支。
