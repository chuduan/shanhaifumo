# 山海录（书本界面，决策 #269；排版与去重调整见决策 #270）

- **入口**：ESC 菜单中「设置」上方的 `ShanhaiLuButton`（文案「山海录」）；主界面按决策 #252 仍只有「开始游戏」按钮。
- **打开方式**：`EscMenu._open_shanhai_lu()` 把 `res://scenes/ShanhaiLu.tscn` 作为 `EscMenu` 的最后一个子节点覆盖在当前场景上方；**不切换场景、不丢失局内战斗**。打开期间菜单保持打开、游戏保持暂停；书本根节点 `process_mode = ALWAYS`。
- **退出**：点击「合上书籍」或按 Esc，`ShanhaiLu.close_book()` 保存页码、发出 `closed`、释放自己；`EscMenu` 收到后关闭菜单并恢复暂停，回到打开前的界面。Esc 由书本 `_input` 先处理并 `set_input_as_handled()`，不会误触菜单。
- **背景**：`assets/textures/shanhai_lu/book_background.png`（用户 2026-12-15 提供的 `山海录.png`，1672×941，16:9，整屏 `STRETCH_SCALE`）。

## 节点与按钮

| 节点 | 说明 |
|---|---|
| `Background` | 整屏书桌底图 |
| `Pages/LeftPage`、`Pages/RightPage` | 左 / 右书页内容容器，位置与尺寸来自 `left_page_rect` / `right_page_rect`；每次翻页按需重建子节点 |
| `SectionButtons/PrefaceButton`、`CharactersButton`、`BeastsButton`、`EpilogueButton` | 左侧竖排四按钮：`序章`、`人物志`、`妖兽志`、`后记`；点击直接跳到对应章节左页；**当前已在该章节起始页时禁用（变灰）** |
| `PageButtons/PreviousPageButton`、`CloseBookButton`、`NextPageButton` | 下侧横排三按钮：`上一页`、`合上书籍`、`下一页`；首页 `上一页` 禁用，最后跨页 `下一页` 禁用；`合上书籍` 始终可用 |

按钮复用 `assets/textures/mainmenu/esc_menu_button.png` + `SmartButton`，文字来自 `ShanhaiLuContent`；禁用时由 `SmartButton` 压暗底图并把文字换成 `button_disabled_text_color`。

## 页面模型

- 整本书按**跨页**呈现；`current_page` 是左页的 0 基索引，恒为偶数；右页固定为 `current_page + 1`。
- `上一页` / `下一页` 每次使当前页数 **-2 / +2**；`page_count` 恒为偶数。
- 四个章节与各角色页、关卡页、生物详情页都必须从**左页**开始：目录生成时若当前页数为奇数，自动补一个空页。
- 初始页为序章（第 0 页）；页码存入 `SaveManager` 的 `user://save/settings.cfg` → `[shanhai_lu] current_page`。打开时读取并规范化（偶数、不越界）；每次翻页 / 章节跳转 / 合上书籍都会保存。

| 页面 | 左页 | 右页 |
|---|---|---|
| 序章 | 标题 `序` + `preface_text`（现为空），决策 #269 要求 | 空 |
| 人物志目录 | 标题 `人物志` + 2×2 人物剪影田字格与名字；点击剪影跳角色页 | 空 |
| 角色页 | 角色名 + `RoleDefinition.ingame_texture` 局内贴图 | 该角色介绍文本（`character_intro_texts[role_id]`，现为空） |
| 卡牌一览 | 「角色名-卡牌一览」（如 `云岚-卡牌一览`）+ 2×2 大卡网格（4 张/页，卡面比例 0.82 ≈ 180×262）；同角色同名卡只显示一张 | 下一页卡牌一览（若有）；末页右页留空 |
| 妖兽志目录 | 标题 `妖兽志` + 竖向六关入口（`南山-青丘密林` … `钟山极境`） | 空 |
| 关卡页 | 关卡标题 + 每页 2×2 共 4 个生物剪影（缩略图上限 220×220，遭遇敌人去重保序 + 奇遇生物）；点击跳生物页；本关超过 4 个生物时自动续页（续页重复关卡标题，`page_index` / `total_pages` 记在页面数据里） | 空 |
| 生物详情页 | 仅顶部标题＝实体名字（`beast_detail_texts[key]` 预留正文） | 空 |
| 后记 | 标题 `后记` + `epilogue_text`（现为空） | 空 |

- 关卡标题由 `LevelButtonDefinition.scripture_name` 去掉末尾「经」后加 `-` + `display_name`；没有分卷名时只用 `display_name`（如 `钟山极境`）。
- 生物顺序：先按 `encounters` 数组顺序、敌人 id 去重，再接 `events` 中的奇遇生物。奇遇生物有 `background_texture` 用其缩略图；缺图（当前 `longchi` 蠪蚳、`qitu` 鵸鵌）用 `assets/textures/enemies/enemy_placeholder.png`。
- 敌人贴图优先 `EnemyBehavior.art_texture_candidates()` 中第一个存在的路径，其次该敌人目录下第一张 PNG，仍无则用占位图；名称取 `EnemyBehavior.get_display_name()`。

## 内容数据与增删方式

- `data/shanhai_lu_content.tres`（`ShanhaiLuContent`）：只放**可编辑文字**——四个章节按钮文案、序章 / 后记标题与正文、`characters_title` / `beasts_title`、卡牌一览标题模板 `card_list_title_format`（`%s` 换成角色名，默认 `%s-卡牌一览`；留空回退 `card_list_title`）、翻页按钮文案、`character_intro_texts`（`role_id → 文本`）、`beast_detail_texts`（`enemy:<id>` / `event:<id> → 文本`）。以后补序章 / 后记 / 人物介绍 / 生物详情只改这份资源。
- `data/shanhai_lu_settings.tres`（`ShanhaiLuSettings`）：底图、左右页内容矩形、按钮区域与字号 / 颜色、人物 / 妖兽 / 卡牌网格参数。卡牌每页数量由 `card_columns × card_rows` 决定（默认 2×2＝4 张，`card_scale = 0.82`）；妖兽每页数量由 `beast_grid_columns × beast_grid_rows` 决定（默认 2×2＝4 个，`beast_thumbnail_size = 220×220`）。`dedupe_cards_by_name`（默认 `true`）控制山海录是否按卡名去重。
- **自动来源（无需改脚本）**：
  - 人物：`data/role_select_settings.tres` 的 `roles` 顺序；名字 / 剪影 / 局内贴图来自 `RoleDefinition`。增删角色即增删人物页。
  - 卡牌：`data/cards/*.tres` 中 `role_id` 等于该角色的全部卡牌（含被动卡），主动在前、被动在后，各自按 `card_id` 排序。增删卡牌 `.tres` 自动更新卡牌一览与分页。**同角色同名卡牌只显示一张**：优先保留被卡组（`data/decks/`）、卡组编辑器卡池（`data/deck_editor_settings.tres`）或其它卡（神魔进化引用）引用的那张，否则保留排序靠前的；**只影响山海录的显示，不删除数据文件**（重复的旧卡资源仍在，由数据维护另行处理）。
  - 关卡 / 敌人 / 奇遇：`data/map_settings.tres` 的 `maps → level_buttons → encounters / events`。

## 文件

- `scripts/shanhai_lu.gd`（`ShanhaiLu`，界面与导航）、`scripts/shanhai_lu_catalog.gd`（`ShanhaiLuCatalog`，页面生成）、`scripts/shanhai_lu_settings.gd`（`ShanhaiLuSettings`）、`scripts/shanhai_lu_content.gd`（`ShanhaiLuContent`）。
- `scenes/ShanhaiLu.tscn`、`data/shanhai_lu_settings.tres`、`data/shanhai_lu_content.tres`、`assets/textures/shanhai_lu/book_background.png`。
- `SaveManager`：`SECTION_SANHAI_LU` / `KEY_SANHAI_LU_PAGE`、`get_shanhai_lu_page()`、`set_shanhai_lu_page()`、`set_shanhai_lu_page_override()`（测试隔离，不写真实存档）。
- 测试：`tests/shanhai_lu_smoke.gd`（37 项全量通过）；临时预览脚本已删除。