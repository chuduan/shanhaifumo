# 资源文件目录

本模块是**资源文件清单**：逐项记录工程里每一个资源文件（贴图与配置资源）的用途、画布、颜色来源、被谁引用。
目录**放哪里**的规定见 [`07_file_layout.md`](07_file_layout.md)；界面**怎么用**见 [`05_ui_hud.md`](05_ui_hud.md)。
本文件不复写数值，只回答「有这个资源吗、它是干什么的、动它要动谁」。

## 贴图（`assets/textures/`）

贴图为 PNG 或 SVG，由 `data/` 下的配置资源以 `Texture2D` 字段引用，**不在代码里生成**。

贴图**按用途分子目录**，一个界面/系统一个目录。下表「文件」列的路径均相对 `assets/textures/`。

| 子目录 | 放什么 | 当前内容 |
|---|---|---|
| `mainmenu/` | 主界面贴图、主界面按钮贴图，以及 ESC 菜单专用面板与按钮 | `menu_background.png`、`menu_button_normal.png`、`esc_menu_panel.png`（ESC 菜单面板）、`esc_menu_button.png`（ESC 菜单按钮，羊皮纸匾额，**主界面不共用**） |
| `map/` | 地图界面贴图（各张地图的背景、卷轴的**轴体与桌面**、阴阳鱼） | `mountain_map_background.png`、`sea_map_background.png`、`scroll_axle.png`、`scroll_desk.png`、`level_button_normal.png`、`dark_fish_normal.png`、`dark_fish_hover.png`、`dark_fish_pressed.png`、`light_fish_normal.png`、`light_fish_hover.png`、`light_fish_pressed.png` |
| `ui_hud/` | **通用 UI 贴图**：按钮、面板底、方框外框，以及**战斗场景 HUD** 的按钮 / 圆圈 / 牌堆图标 / **准星** | `back_button_normal.png`、`prev_button_normal.png`、`next_button_normal.png`、`deck_edit_button_normal.png`、`start_battle_button_normal.png`、`description_panel.png`、`role_slot_frame.png`；战斗 HUD：`hud_square_button_normal.png`、`hud_settings_button.png`、`hud_deck_button.png`、`hud_circle_normal.png`、`hud_pile_normal.png`、`hud_end_turn_normal.png`、`hand_slot_placeholder.png`、`crosshair_placeholder.png`、`crosshair_snap_placeholder.png`；卡组编辑：`deck_editor_panel.svg`、`deck_editor_selected.svg`、`deck_editor_scroll_track.svg`、`deck_editor_scroll_thumb_normal/hover/pressed.svg` |
| `ending/` | **终章结局演出**各幕背景图（前四幕；第五幕黑屏无图）：`ending_1.png`…`ending_4.png`，由 `data/ending_settings.tres` 引用（题头复用结尾 1） | `ending_settings.tres` 的 `EndingSettings.title_image` / `EndingActDefinition.image`；画布：`ending_1` 1672×941、`ending_2` 2275×1280、`ending_3` / `ending_4` 2048×1152（均 16:9；源 `待加入/结尾1-4.jpg`，转 PNG 入库；决策 #326） |
| `battle/` | **战斗场景专用贴图**（不含 HUD，HUD 在 `ui_hud/`）：**每关一张地面带，领主可再放阶段 / 形态 / 场地变体**，编号与 `levels/` 的背景一致 | `battle_ground_0…battle_ground_6.png`（每关一张，含站立线）；领主变体：`battle_ground_0_5_three_tail/six_tail/nine_tail.png`（九尾狐三阶段）、`battle_ground_1_5_field1/2/3.png`（蜚三个绝境场地）、`battle_ground_2_5_human/tiger.png`（马腹两形态）、`battle_ground_4_5.png`（诸怀）；关卡 6 仍是占位 |
| `cards/` | **卡牌贴图**，**平铺、按角色命名**：`<role_id>_cardframe_<状态>.png` 是该角色的卡面（云岚 `default`；无极 `yin` / `yang` / `neutral`；一念 `default` / `god` / `demon`），`default_cardframe_default.png` 是不属于任何角色的兜底卡面；**没有角色子目录、也没有独立卡插画区**（决策 #111 / #112）。无极三态在 2026-12-24 换成正式装饰美术；2026-12-25 移除整幅阅读底，改由 2px 浅色细描边承托文字、卡框美术完整可见（决策 #287）；同日卡面统一放大到 242×372，并去掉三张无极卡框外侧的白底（决策 #288）。2026-12-25 一念与云岚换成正式卡框：一念三态（`default` / `god` / `demon`）随觉醒 50% 切换，云岚用 `default`；四张源图由 `tools/process_role_card_frames.py` 居中裁切到 242×372（决策 #291）；2026-12-26 起裁切前先去掉四周的底色（外圈透明、画面与几何不变，`tools/card_frame_alpha.py`，决策 #302）。网瘾少年沿用早期短前缀 `wangyin_cardframe_default.png`（决策 #256） | `default_cardframe_default.png`、`yunlan_cardframe_default.png`、`wuji_cardframe_yin.png`、`wuji_cardframe_yang.png`、`wuji_cardframe_neutral.png`、`yinian_cardframe_default.png`、`yinian_cardframe_god.png`、`yinian_cardframe_demon.png`、`wangyin_cardframe_default.png` |
| `enemies/` | 敌人贴图，**一个敌人一个目录**：`<敌人名>/texture.png`；多形态 / 多阶段的敌人再放 `<敌人名>/<变体键>.png` | `enemy_placeholder.png`（**通用占位剪影**，不放进任何敌人目录，缺图时局内自动用它）。七位领主已接入 P0 静态立绘（见 [`17_enemy_art_progress.md`](17_enemy_art_progress.md)）；取图按「显式 `texture_path` → `<变体键>.png` → `texture.png`」解析，变体键由 `EnemyBehavior.art_variant_key()` 给出，所以接新美术**不用改 `data/enemies/*.tres`** |
| `levels/` | 关卡内场景贴图：**每关一张通用背景，领主的阶段 / 形态 / 场地可再加变体** | `level0_background…level5_background.png`（六关正式美术）、`level6_background.png`（占位）；领主变体 `level0_5_three_tail_background.png`（九尾狐三阶段）、`level1_5_field1/2/3_background.png`（蜚）、`level2_5_human/tiger_background.png`（马腹）、`level4_5_background.png`（诸怀）；取图顺序为「关_阶段_变体 → 关_变体 → 关_阶段 → 关」 |
| `roles/` | **角色贴图**：剪影、海报、秘技图案、**能量图标**、局内形象、三态形态图，以及角色还没有美术时的占位；命名以 `role_id` 为前缀 | 云岚：`yunlan_poster.png`（选角底片海报，1920×1080）、`yunlan_cut.png`（剪影）、`yunlan_ultimate.png`（**无尽炁海**秘技图标，512² 圆形透明；覆盖旧螺旋）、`yunlan_energy.png`（**能量图标**，战斗场景能量圆圈）、`yunlan_ingame.png`（局内形象）；无极：`wuji_poster.png`（选角底片海报，1920×1080）、`wuji_cut.png`（剪影）、`wuji_ingame.png`（局内形象）、`energy.png`（**当前能量按钮贴图**：整条旋转阴阳鱼，已裁透明留白并填满 512²）、`wuji_energy.png`（旧整鱼图，保留作历史回退、当前不被引用）、`wuji_energy_yang_half.png` / `wuji_energy_yin_half.png`（整鱼左半 / 右半，两个半鱼按钮拼图）、`wuji_energy_yin.png` / `wuji_energy_yang.png`（全画布分色图，已提取图标）、`baguaguidao.png` / `yinyang_daozhuan.png`（秘技图标）；网瘾少年：`wangyin_poster.png`（选角底片海报，1920×1080）、`wangyin_cut.png`（新头像 1024²）、`wangyin_ingame.png`（去黑底新全身竖图 900×1280）、`wangyin_energy.png`（**电量图标** 512²，挂在 `energy_texture`）、`wangyin_duanwang.png`（秘技图标）；一念：`yinian_poster.png`（选角底片海报，1920×1080）、`yinian_ingame.png`（普通）、`yinian_ingame_god.png` / `yinian_ingame_demon.png`（神 / 魔立绘，600×1000）、`yinian_energy.png`（普通能量 512²）、`yinian_energy_god.png` / `yinian_energy_demon.png`（能量1 512²）、`yinian_energy_god_orbit.png` / `yinian_energy_demon_orbit.png`（能量2 256²）、`yinian_luocha.png` / `yinian_jiushi.png` / `yinian_jingshi_wuliangjie.png`（秘技图标）；另有 `yunliu_jueqi.png`（云流绝炁秘技图标）；8 项秘技图标均 512²、圆形透明边；占位：`ultimate_button.png`（秘技按钮圆形底衬）、`role_poster_placeholder.png`（海报兜底） |
| `shanhai_lu/` | **山海录书本底图**（用户 2026-12-15 提供，原文件 `待加入\山海录.png`）：书桌 + 摊开书本 | `book_background.png`（1672×941，16:9；`STRETCH_SCALE` 铺满 1920×1080，左右书页内容矩形与按钮区域在 `data/shanhai_lu_settings.tres`；决策 #269） |
| `state/` | 战斗状态与敌人意图图标。**状态图标现为 64×64 PNG（决策 #266）**：100 条状态目录图标为 PNG，另 7 张为无极的阴阳/五行分支；仍使用 SVG 的是 7 个意图图标与 `stun.svg`（2026-12-15 之前整组均为 SVG 圆底占位，见决策 #108 / #118 / #183）；换图只需改 `in_game_settings.tres` 里对应的 `Texture2D` | 状态 PNG：100 个目录图标 + 7 张分支图标（见「状态图标」一节）；意图：`intent_attack.svg`、`intent_defense.svg`、`intent_buff.svg`、`intent_debuff.svg`；眩晕意图复用 `stun.svg` |
| `events/common/` | 奇遇弹窗通用素材 | 目录已预留，当前全部用代码样式框绘制 |
| `events/<event_id>/` | 各奇遇的**整场共用全屏底图** `background.png`（一张，三个步骤共用） | 已接入 6 个：`lushu`（1920×1080）、`dangkang`、`longchi`、`qitu`、`xixiyu`、`chenghuang`。`longchi`（第 2 关）与 `qitu`（第 3 关）于分支决策 #2 接入；引用字段是 `EventDefinition.background_texture`，未配底图时仍回退「宣纸兜底」渲染（决策 #254）。旧的步骤 / 结果插画位保留为回退，不再要求配齐 |
| `effects/hit/` | 小怪受击**灵炁特效**素材（正式素材，用户 2026-12-13 提供）：流带、光丝、光尘、光珠、冲击波；统一压到最长边 512 后入库，运行时再按档缩放 | `ribbon_01/02/03.png`（流带）、`filament_gold_01.png` / `filament_blue_02.png`（光丝）、`dust_01/02.png`（光尘）、`orb_gold.png` / `orb_jade.png`（光珠）、`shockwave_blue.png`（冲击波）；引用在 `data/enemy_hit_fx_settings.tres`，全部 `Sprite2D` / `CPUParticles2D` + `BLEND_MODE_ADD`，**不做 2D HDR 辉光** |
| `effects/status/` | **状态特效粒子贴图**（用户 2026-12-15 提供）：燃烧火星与柔光、感电火花（接入惊雷启蛰） | `ember.png`（细火星）、`glow_warm.png`（柔光火点）、`spark_electric.png`（惊雷启蛰的感电特效，98 #1）；由 `scripts/status_burn_fx.gd` / `status_shock_fx.gd` 的回退路径加载，绑定的状态脚本见 `data/status_fx_settings.tres`（决策 #267） |
| `effects/card_play/` | **卡牌打出书法名特效**（用户 2026-12-24 提供 / 扩充，54 张白底书法图）：一念 30 张卡名 + 无极 8 卦 × 3 形态的 24 个形态卡名；由 `tools/process_card_play_fx.py` 去白底、反预乘并缩为 768×768 RGBA | 一念 `<card_id>.png` 30 张；无极 `<card_id>_<yang|yin|both>.png` 24 张；`data/card_play_fx_settings.tres` 按卡牌 `display_name` / 形态特效名引用，`InGame/CardPlayFxLayer` 播放（决策 #278 / #280） |
| `effects/ultimate/` | **秘技释放全屏特写**（用户 2026-12-24 / 2026-12-25 提供）：8 个秘技的 16:9 图，全部转为 1920×1080 PNG；只做释放特写，不改秘技按钮图标 | `baguaguidao.png`、`yunlan_ultimate.png`、`yunliu_jueqi.png`、`wangyin_duanwang.png`、`yinian_luocha.png`、`yinian_jiushi.png`、`yinian_jingshi_wuliangjie.png`、`yinyang_daozhuan.png`；`UltimateDefinition.ultimate_art` 引用，`InGame/UltimatePlayFxLayer` 播放（决策 #282 / #290） |

| 文件 | 用途 | 画布 | 颜色来源 | 引用者 / 节点 |
|---|---|---|---|---|
| `mainmenu/menu_background.png` | 主界面背景（**正式美术**，标题「山海伏魔录」与山水/龙都画在图里） | 1672×941（用户提供的成品，**不做修改**；宽高比 1.7768 ≈ 16:9，按 `STRETCH_SCALE` 铺满 1920×1080） | 用户提供的美术成品 | `MenuSettings.background_texture` → `MainMenu/Background` |
| `mainmenu/menu_button_normal.png` | 主界面「开始游戏」按钮（红金匾额；图内烘焙「开始游戏」） | 436×98 | 从 `ui_hud/start_battle_button_normal.png` 去掉「开始战斗」并重绘「开始游戏」，保留红金匾额、剑与云纹；由 `tools/process_ui_button_art.py` 生成 | `MenuSettings.button_texture_normal` → 主界面按钮；`button_label_visible=false`，不再由 `ButtonLabel` 重复渲染文字 |
| `mainmenu/esc_menu_panel.png` | **ESC 菜单的面板底**（一张贴图，不占满屏幕） | 720×560 | 纯色 `#E9E1D2`（宣纸米白，画在图片内） | `EscMenuSettings.panel_texture` → `EscMenu/Panel` |
| `mainmenu/esc_menu_button.png` | **ESC 菜单按钮**（羊皮纸 + 金/青装饰匾额；图上不带字，文字仍由 `ButtonLabel` 叠加并改用深墨 `#2F2B26`）；单贴图 SmartButton | 400×124 | 原图来自 `素材原件\待加入\01_esc菜单按钮.png`（887×276 透明底），等比缩放 | `EscMenuSettings.button_texture_normal` → `EscMenu` 全部按钮（返回游戏 / 山海录 / 设置 / 返回主菜单 / 退出游戏） |
| `map/mountain_map_background.png` | 「山经」地图背景：一张长卷式山海全景（上为泑泽水渊、右为龙隐竹林、中为枯山荒谷、左为风岩石林、左下为青丘密林） | **1520×1080**（用户后来换的版本；原为 1920×1080） | 用户提供的美术成品，**不做任何修改**；按原始像素**居中**摆放（不缩放、不裁剪，两侧各留 200px 空白） | `MapDefinition.background_texture`（`map_id = "mountain"`）→ `MapScreen/Background` |
| `map/sea_map_background.png` | 「海经」地图背景 | 1920×1080 | 纯色 `#E9E1D2`（**仍是占位**，等海经美术） | `MapDefinition.background_texture`（`map_id = "sea"`）→ `MapScreen/Background` |
| `map/qingqiu_button.png` | **青丘密林的关卡按钮**（画卷式：左侧水墨山景 + 右侧「青丘密林 / 【南山经】」字样 + 金色箭头） | 1282×507 | 用户提供的美术成品，**背景是纸面（不是透明）**；显示时等比缩到 `448×177` | `LevelButtonDefinition.texture_normal`（`level_number = 0`）→ 山经地图的 `LevelButtons/Level1Button`（`hide_number = true`） |
| `map/level_button_level5.png` | **钟山极境的关卡按钮**（黑金卷轴匾额：左侧钟山雷电山景 + 「钟山极境 / 【海经】—终章·天阙」字样 + 金色箭头） | 384×135 | 用户提供（`待加入/钟山极境按钮.png`），透明底；显示时等比放大到 `420×148`（决策 #316） | `LevelButtonDefinition.texture_normal`（`level_number = 5`）→ 海经地图的 `LevelButtons/Level5Button`（`hide_number = true`） |
| `map/level_button_normal.png` | 关卡按钮普通态 | 160×160 | 纯色 `#2F2B26`（圆形，画在图片内） | `MapSettings.button_texture_normal` → 每个关卡按钮的 `texture_normal` |
| `map/scroll_axle.png` | 卷轴的**轴体 + 连续纸底**（新卷轴美术：木轴、金纹与纸边）；左右两条卷轴共用，左侧水平镜像 | 200×1080 | 来自 `素材原件/待加入/卷轴.png` 处理后的连续纸面与木轴区域，去棋盘格 / 水印；`tools/process_map_scroll.py` 生成 | `MapSettings.scroll_axle_texture` → `MapScreen/RightScroll/Axle`（左为 `LeftScroll/Axle`，`flip_h`） |
| `map/scroll_desk.png` | 卷轴的**桌面**（新卷轴美术：带上下金纹的浅色纸面）；左右两条卷轴共用，左侧水平镜像 | 760×1080 | 来自 `素材原件/待加入/卷轴.png` 的纸面区域，去棋盘格 / 水印；`tools/process_map_scroll.py` 生成 | `MapSettings.scroll_desk_texture` → `MapScreen/RightScroll/Desk`（左为 `LeftScroll/Desk`，`flip_h`） |
| `ui_hud/back_button_normal/hover/pressed.png` | 角色选择界面：返回按钮三态（左箭头） | 120×80 | 纯色 `#2F2B26` / `#423C34` / `#1C1916`（画在图片内） | `RoleSelectSettings.back_texture_*` → `RoleSelect/BackButton` |
| `ui_hud/prev_button_normal/hover/pressed.png` | 角色选择界面：上一个角色三态（左箭头） | 180×170 | 同上 | `RoleSelectSettings.prev_texture_*` → `RoleSelect/PrevButton` |
| `ui_hud/next_button_normal/hover/pressed.png` | 角色选择界面：下一个角色三态（右箭头） | 180×170 | 同上 | `RoleSelectSettings.next_texture_*` → `RoleSelect/NextButton` |
| `ui_hud/deck_edit_button_normal.png` | 角色选择界面：卡组编辑按钮（新美术，**「卡组编辑」四字已烘焙在图内**；单贴图 SmartButton） | 180×269 | 原图来自 `素材原件\待加入\05_卡组编辑.png`（440×657），等比缩放 | `RoleSelectSettings.deck_edit_texture_normal` → `RoleSelect/DeckEditButton` |
| `ui_hud/hud_deck_button.png` | 局内右上角「卡组」按钮：从「卡组编辑」按钮美术取出的卡牌图形，图内「卡组编辑」文字已裁掉 | 64×64 | 源自 `ui_hud/deck_edit_button_normal.png` 的 `(10,35)–(170,195)` 区域，由 `tools/process_ui_button_art.py` 生成 | `InGameSettings.find_hud_slot("DeckButton").texture_normal` → `HUD/HUDTopRight/DeckButton` |
| `ui_hud/start_battle_button_normal.png` | 角色选择界面：开始战斗按钮（新美术，**「开始战斗」四字已烘焙在图内**；单贴图 SmartButton） | 240×107 | 原图来自 `素材原件\待加入\03_开始战斗按钮.png`（679×303），等比缩放 | `RoleSelectSettings.start_battle_texture_normal` → `RoleSelect/StartBattleButton` |
| `ui_hud/description_panel.png` | 角色选择界面：角色描述面板底 | 611×484 | 宣纸 `#E9E1D2` 填充 + 墨色描边，单态 | `RoleSelectSettings.description_panel_texture` → `RoleSelect/DescriptionPanel` |
| `ui_hud/role_slot_frame.png` | 角色选择界面：下方方框外框（**正方形**，与 `slot_size` 一致） | 300×300 | 仅墨色描边、内部透明，单态 | `RoleSelectSettings.role_slot_frame_texture` → `RoleSlots/Slot*/Frame` |
| `ui_hud/sinan_disc.png` | **污染司南的圆盘**（局内徽章与角色选择共用）：外圈 + 中心圆盘，**镂空部分抠成透明**（由 `SinanCompass` 画白底与黑色扫过扇区） | 768×768 | 源图 `司南.png` 去白底（外圈外与镂空均透明，圆外遮罩一圈清掉水印）；决策 #308 | `SinanCompassSettings.disc_texture` → `SinanCompass` |
| `ui_hud/sinan_handle.png` | **污染司南的柄**（勺形，转轴在画布中心） | 768×768 | 源图 `司南柄.png` 去白底、裁掉水印，与圆盘同画幅（旋转轴 = 圆心）；决策 #308 | `SinanCompassSettings.handle_texture` → `SinanCompass` |
| `roles/ultimate_button.png` | 秘技按钮占位（圆），各角色可换自己的图案 | 112×112 | 纯色 `#2F2B26`，单态；**交互靠 `modulate` 明暗变化，不用三态** | `RoleSelectSettings.ultimate_backdrop_texture` → `DescriptionPanel/UltimateButton` |
| `roles/yunlan_poster.png` | 云岚：选角界面整屏底片（选中云岚时的背景） | 1920×1080 | Qwen-Image-3.0 生成的选角底片（分支决策 #5）；无界面框线 / 文字水印 | `RoleDefinition.poster_texture`（`role_id = "yunlan"`）→ `RoleSelect/Background` |
| `roles/wuji_poster.png` | 无极：选角界面整屏底片（选中无极时的背景） | 1920×1080 | 同上（分支决策 #5） | `RoleDefinition.poster_texture`（`role_id = "wuji"`）→ `RoleSelect/Background` |
| `roles/yinian_poster.png` | 一念：选角界面整屏底片（选中一念时的背景） | 1920×1080 | 同上（分支决策 #5） | `RoleDefinition.poster_texture`（`role_id = "yinian"`）→ `RoleSelect/Background` |
| `roles/wangyin_poster.png` | **荧惑**（原「网瘾少年」，决策 #316 更名）：选角界面整屏底片（选中荧惑时的背景） | 1920×1080 | 同上（分支决策 #5；沿用 `wangyin_` 短前缀） | `RoleDefinition.poster_texture`（`role_id = "wangyinshaonian"`）→ `RoleSelect/Background` |
| `roles/yunlan_cut.png` | 云岚：剪影（胸像立绘，用在下方方框里） | 1024×1024 | **保留原背景**（光晕与云纹一并保留，用户要求直接用原图，见决策 #104） | `RoleDefinition.silhouette_texture` → `RoleSlots/Slot*/Silhouette` |
| `roles/yunlan_ultimate.png` | 云岚「无尽炁海」秘技按钮图标（2026-12-26 替换旧螺旋占位） | 512×512 | RGB 原图裁圆后加透明边；源 `待加入/秘技图标/无尽炁海.png` | `UltimateDefinition.ultimate_texture`（yunlan 内联）→ 角色选择秘技按钮 / 战斗秘技圆圈；`InGameSettings.character_ultimate_texture` 兜底 |
| `roles/{yunliu_jueqi,baguaguidao,yinyang_daozhuan,wangyin_duanwang,yinian_luocha,yinian_jiushi,yinian_jingshi_wuliangjie}.png` | 其余 7 项秘技按钮图标（云流绝炁 / 八卦归道 / 阴阳倒转 / 全服掉线 / 罗刹焚世炎 / 九转轮回身 / 净世无量劫） | 512×512 | 圆形透明边；源图已裁去白 / 黑底；`全服掉线断网重连.png` 先裁出截图里的圆形徽记 | 8 个 `UltimateDefinition.ultimate_texture`（`data/ultimates/*.tres` 与无极内联「八卦归道」） |
| `roles/energy.png` | 无极当前能量按钮贴图（整条旋转阴阳鱼） | 512×512 | 透明底；原 1280² 按 alpha 内容框 `(52,150,1207,1150)` 裁切并填满画布（2026-12-26，决策 #299） | `RoleDefinition.energy_texture`（wuji）→ `InGame/HUD/HandArea/EnergyButton` |

| `roles/yunlan_ingame.png` | 云岚：**局内形象**（全身立绘），显示在局内界面屏幕左侧 | 420×640 | **透明底**（已去掉棋盘格假透明与右下角生成水印） | `RoleDefinition.ingame_texture` → 局内 `InGame/Character`（`InGameSettings.character_texture` 是暂定值，见 [`05_ui_hud/battle.md`](05_ui_hud/battle.md)） |
| `roles/wuji_cut.png` | 无极：剪影（胸像立绘，用在下方方框里） | 1024×1024 | **保留原背景**（光环与八卦纹一并保留，见决策 #104） | `RoleDefinition.silhouette_texture`（`role_id = "wuji"`）→ `RoleSlots/Slot*/Silhouette` |
| `roles/wuji_ingame.png` | 无极：**局内形象**（全身立绘），显示在局内界面屏幕左侧 | 420×640 | **透明底**（已抠掉白底） | `RoleDefinition.ingame_texture` → 局内 `InGame/Character` |
| `roles/wuji_energy.png` | 无极：旧整条阴阳鱼（历史回退图，当前不被引用；按钮用 `energy.png`） | 1280×1280 | **透明底**；= 阴 / 阳两张分色图的严格合并、位置不变 | 当前无引用；保留作历史回退 |
| `roles/wuji_taiji_new.png` | 无极**新版**整条阴阳鱼（红 / 深色旋涡），能量按钮贴图，缓慢旋转 | 1280×1280 | 用户提供 / 已去底 |
| `roles/wuji_icon_yin.png` | 无极「阴」能量图标（已提取时显示） | 1280×1280 | 用户提供 / 已去底 |
| `roles/wuji_icon_yang.png` | 无极「阳」能量图标（已提取时显示） | 1280×1280 | 用户提供 / 已去底 |
| `roles/wuji_energy_yin.png` | 无极：**阴鱼全画布**（1280×1280 分色图），已提取的阴图标用（两半缺失时也作按钮回退） | 1280×1280 | **透明底**；与阳鱼同画布对齐、alpha 零重叠（去水印 / 补洞 / 去噪，决策 #141） | `RoleDefinition.energy_kind_textures[0]` → 已提取能量图标（回退时 → `EnergyButton`） |
| `roles/wuji_energy_yang.png` | 无极：**阳鱼全画布**（1280×1280 分色图），已提取的阳图标用（两半缺失时也作按钮回退） | 1280×1280 | 同上 | `RoleDefinition.energy_kind_textures[1]` → 已提取能量图标（回退时 → `SecondaryEnergyButton`） |
| `roles/wuji_energy_yang_half.png` | 无极：**整鱼左半（阳）**，阳按钮 `SecondaryEnergyButton` 的贴图 | 640×1280 | **透明底**；与右半无缝拼成整鱼（决策 #150） | `RoleDefinition.energy_pair_halves[1]` → `SecondaryEnergyButton` 的 `texture_normal` |
| `roles/wuji_energy_yin_half.png` | 无极：**整鱼右半（阴）**，阴按钮 `EnergyButton` 的贴图 | 640×1280 | 同上 | `RoleDefinition.energy_pair_halves[0]` → `EnergyButton` 的 `texture_normal` |
| `roles/yinian_ingame.png` | 一念：**普通态局内形象**（现有） | 335×574 | 透明底 | `RoleDefinition.ingame_texture` → 50% 前的局内左侧立绘 |
| `roles/yinian_ingame_god.png` | 一念：**神化局内立绘**（决策 #286） | 600×1000 | **透明底**；无水印，按 70% 宽度居中裁切后脚底贴边（去白底） | `RoleDefinition.ingame_form_textures["god"]` → 觉醒 50% 后局内立绘 |
| `roles/yinian_ingame_demon.png` | 一念：**魔化局内立绘**（决策 #286） | 600×1000 | 同上 | `RoleDefinition.ingame_form_textures["demon"]` → 觉醒 50% 后局内立绘 |
| `roles/yinian_energy.png` | 一念：**普通态能量 / 觉醒主图标**（决策 #286） | 512×512 | 透明底，边缘连通去白底 | `RoleDefinition.energy_texture` → 普通态 `EnergyButton` |
| `roles/yinian_energy_god.png` | 一念：**神化能量1**（主图标；去白边后重新充满画布） | 512×512 | 透明底；径向淡出 0.46–0.50 + 重裁，白色生成光晕不留边 | `RoleDefinition.energy_form_textures["god"]` → 神化 `EnergyButton` |
| `roles/yinian_energy_demon.png` | 一念：**魔化能量1**（主图标） | 512×512 | 透明底 | `RoleDefinition.energy_form_textures["demon"]` → 魔化 `EnergyButton` |
| `roles/yinian_energy_god_orbit.png` | 一念：**神化能量2**（莲花，环绕主图标的卫星） | 256×256 | 透明底 | `RoleDefinition.energy_orbit_form_textures["god"]`，按 `energy_orbit_count = 3` 复制 |
| `roles/yinian_energy_demon_orbit.png` | 一念：**魔化能量2**（魔焰，环绕主图标的卫星） | 256×256 | 透明底 | `RoleDefinition.energy_orbit_form_textures["demon"]`，按 `energy_orbit_count = 3` 复制 |
| `roles/role_poster_placeholder.png` | 角色海报占位（兜底背景） | 1920×1080 | 纯色 `#E9E1D2` | `RoleSelectSettings.poster_fallback_texture` → `RoleSelect/Background`（角色没有海报时用） |
| `cards/default_cardframe_default.png` | **兜底卡面**：角色还没有自己的卡面时用它 | 242×372 | 宣纸 `#E9E1D2` 底 + 墨 `#2F2B26` 4px 边框（画在图片内） | `CardSettings.default_frame_texture` → 卡面 `Card/Frame` |
| `cards/yunlan_cardframe_default.png` | **云岚的卡面**（`default` 状态，2026-12-25 正式美术）：云岚人物与云雾插画，外围金色云纹 | 242×372 | 源图 `云岚卡面.png`（1024×1536）先去掉四周白底（外圈透明、画面不变）再居中裁切并缩放（决策 #302） | `RoleDefinition.card_frame_textures["default"]`（云岚）→ 卡面 `Card/Frame`；源文件归档 `山海伏魔录_素材原件/已加入/角色卡面/云岚卡面.png`，处理脚本 `tools/process_role_card_frames.py`（决策 #291） |
| `cards/wuji_cardframe_yin.png` | **无极的卡面**（`yin` 状态，2026-12-24 正式美术）：月轮与蓝白云纹 | 242×372 | 三联源图右起第 1 格切出；外侧白底透明、内部不透明；不叠阅读底，文字用 2px 浅色细描边（决策 #287） | `RoleDefinition.card_frame_textures["yin"]`（`role_id = "wuji"`）→ 无极卡的 `Card/Frame`（当前阴路或固有阴状态） |
| `cards/wuji_cardframe_yang.png` | **无极的卡面**（`yang` 状态，正式美术）：日轮与金橙云纹 | 242×372 | 三联源图第 2 格切出；外侧白底透明、内部不透明；同上 | `RoleDefinition.card_frame_textures["yang"]` → 无极卡的 `Card/Frame`（当前阳路或固有阳状态） |
| `cards/wuji_cardframe_neutral.png` | **无极的卡面**（`neutral` 状态，正式美术）：太极与金蓝云纹 | 242×372 | 三联源图第 3 格切出；外侧白底透明、内部不透明；同上 | `RoleDefinition.card_frame_textures["neutral"]` → 无极卡的 `Card/Frame`（当前阴阳同调，或固有 neutral 的被动牌） |
| `cards/yinian_cardframe_default.png` | **一念的普通卡面**（`default` 状态，2026-12-25 正式美术）：竹简与山水、“禅”徽记 | 242×372 | 源图 `一念卡面.png`（1280×1920）先去掉四周米白底（外圈透明）再居中裁切并缩放（决策 #302） | `RoleDefinition.card_frame_textures["default"]`（`role_id = "yinian"`）→ 一念的 `Card/Frame`（局外与觉醒 50% 前）；源文件归档 `山海伏魔录_素材原件/已加入/角色卡面/一念卡面.png`，处理脚本 `tools/process_role_card_frames.py`（决策 #291） |
| `cards/yinian_cardframe_god.png` | **一念的神化卡面**（`god` 状态，2026-12-25 正式美术）：金色莲花与“佛”徽记 | 242×372 | 源图 `一念神化卡面.png`（1280×1920）先去掉上下的桃色 / 米色底再居中裁切并缩放（左右两侧金饰本就贴到画布边，决策 #302） | `RoleDefinition.card_frame_textures["god"]`（`role_id = "yinian"`）→ 战斗内觉醒 50% 后神路线的 `Card/Frame`（决策 #291） |
| `cards/yinian_cardframe_demon.png` | **一念的魔化卡面**（`demon` 状态，2026-12-25 正式美术）：黑紫魔焰与魔纹徽记 | 242×372 | 源图 `一念魔化卡面.png`（1280×1920）先去掉四周黑色底（外圈透明）再居中裁切并缩放（决策 #302）；深紫火焰上的文字用 3px 浅色细描边（决策 #291） | `RoleDefinition.card_frame_textures["demon"]`（`role_id = "yinian"`）→ 战斗内觉醒 50% 后魔路线的 `Card/Frame`（决策 #291） |
| `cards/wangyin_cardframe_default.png` | **网瘾少年的卡面（正式美术）**：透明内部 + 深靛紫霓虹外框 + 金色装饰 + 左上角耗电徽章。**贴图里不烤数字**——那个「6」已擦除，数字由运行时 `BatteryCost` 层按 `battery_cost` 画 | 242×372 | 霓虹紫 `#3B2E8F` / 冰蓝辉光 / 金色 `#C9A227`；**内部底色不烘在图里**，由 `CardSettings.role_card_background_colors` 的 `Background` 层铺 | `RoleDefinition.card_frame_textures["default"]`（`role_id = "wangyinshaonian"`，沿用早期短前缀 `wangyin`）→ 网瘾卡的 `Card/Frame`；源文件 `山海伏魔录_素材原件/待加入/网瘾少年卡面.png`（已归档时读 `已加入/网瘾少年卡面.png`，1024×1536），处理脚本 `tools/bake_wangyin_card_frame.py` |
| `events/lushu/background.png` | 鹿蜀**整场共用的全屏底图**（神兽在上半部，下半部为水面雾气留白） | **1920×1080（16:9）** | 用户提供的美术成品，**不做任何修改**；`STRETCH_KEEP_ASPECT_COVERED` 铺满、不留黑边 | `EventDefinition.background_texture`（`data/events/lushu.tres`）→ `EventPopup/Background` |
| `events/lushu/branch_selection.png` | 鹿蜀分支选择页插画（**回退位**，底图缺失时才用） | 待美术提供 | 水墨调性 | 回退：`EventDefinition.branch_selection_texture` |
| `events/lushu/effect_selection.png` | 鹿蜀效果选择页插画（**回退位**） | 待美术提供 | 水墨调性 | 回退：`EventDefinition.effect_selection_texture` |
| `events/lushu/release_result.png` | 鹿蜀「放走灵兽」结果插画（**回退位**） | 待美术提供 | 水墨调性 | 回退：放走分支 `EventBranchDefinition.result_texture` |
| `events/lushu/consume_result.png` | 鹿蜀「吃掉灵兽」结果插画（**回退位**） | 待美术提供 | 水墨调性 | 回退：吃掉分支 `EventBranchDefinition.result_texture` |
| `roles/yunlan_energy.png` | **云岚的能量图标**（紫金旋涡）：战斗场景手牌区左下角的圆圈里显示它 | 1536×1536 | 用户提供的美术成品（`素材原件\待加入\云岚能量图标-新.png`），白底、**完全不透明**，原样使用（显示时由 `assets/shaders/circular_mask.gdshader` 裁成圆） | `RoleDefinition.energy_texture` → `InGame/HUD/HandArea/EnergyButton` |
| `battle/battle_ground{关卡号}_{阶段号}.png` | **战斗地面带**：远端边界线 + **站立线**（世界坐标 y=770，人物脚底就压在这条线上），一直铺到屏幕底部。**每个关卡阶段一张**，与阶段背景一一对应 | 1920×520 | 淡墨 `#C8BFB0`；站立线以下压深为 `#B3AA9B`（近处地面）；两条线为墨 `#2F2B26`（3px） | `InGameSettings.ground_texture` 是**缺图回退**；`InGame._stage_ground_texture()` 按当前关卡号 / 阶段号取 `battle_ground{关卡号}_{阶段号}.png` |
| `enemies/enemy_placeholder.png` | **敌人占位剪影**（头 + 身，半透明墨色）。敌人美术尚未制作 | 240×360 | 墨 `#2F2B26`、alpha 210（画在图片内） | `InGameSettings.enemy_texture` → `Battlefield/Enemies/Enemy*`；按比例缩进落位框（**立绘类贴图，画布 ≠ 显示尺寸**，与下方「画布尺寸」约定里的例外一致） |
| `ui_hud/hud_square_button_normal/hover/pressed.png` | 战斗 HUD 右上角方形按钮三态（卡组 / 敌人血条共用） | 64×64 | 墨色圆角矩形：`#2F2B26` / `#423C34` / `#1C1916` | `hud_slots` 的 `DeckButton`、`EnemyHealthBarButton` |
| `ui_hud/hud_settings_button.png` | 战斗 HUD 右上角**设置按钮**（金色齿轮新美术；单贴图 SmartButton） | 64×64（原图 227×254 等比适配后左右透明留白） | 原图来自 `素材原件\待加入\04_设置按钮.png`，透明底 | `hud_slots` 的 `SettingsButton`（`texture_normal`，以及同指向的 hover/pressed 字段） |
| `ui_hud/hud_circle_normal/hover/pressed.png` | 战斗 HUD 小圆圈**占位**三态（圆环，内部透明）。**只在角色没有图案时回落到它**——正常显示的是角色图案 | 84×84 | 墨色圆环、线宽 6，三态同上 | `hud_slots` 的 `EnergyButton`、`UltimateButton`（回落用） |
| `ui_hud/hud_pile_normal/hover/pressed.png` | 牌堆小图标三态（抽牌 / 弃牌 / 消耗共用），卡背样式 | 72×100 | 墨色圆角矩形 + 宣纸色内框，三态同上 | `hud_slots` 的 `DrawPile`、`DiscardPile`、`ExhaustPile` |
| `ui_hud/hud_end_turn_normal.png` | 战斗 HUD 回合结束按钮（木板 + 金/青装饰匾额与流苏新美术，图上不带字，回合文字仍由 `Label` 叠加） | 288×112 | 原图来自 `素材原件\待加入\06_回合结束按钮.png`（507×198 透明底），等比缩放 | `hud_slots` 的 `EndTurnButton`（`texture_normal`，以及同指向的 hover/pressed 字段） |
| `ui_hud/hand_slot_placeholder.png` | **手牌占位卡槽**（只在战斗未启动时出现；战斗中的手牌是真实卡面 `Card.tscn`） | 176×256 | 宣纸 `#E9E1D2` 底 + 墨 `#2F2B26` 描边 3px；显示时按 `hand_slot_size` 缩放 | `InGameSettings.hand_slot_texture` → `HUD/HandArea/Slot*` |
| `ui_hud/crosshair_placeholder.png` | **准星占位图**（瞄准时**没吸到目标**，跟随鼠标） | 64×64 | 墨 `#2F2B26` 圆环 + 十字，中心留空 | `InGameSettings.crosshair_texture` → `AimLayer/Crosshair` |
| `ui_hud/crosshair_snap_placeholder.png` | **准星占位图**（瞄准时**已吸附到目标**） | 64×64 | 宣纸色 `#E9E1D2` 圆环 + 墨色十字（与上一张刻意可区分） | `InGameSettings.crosshair_snap_texture` → `AimLayer/Crosshair` |
| `ui_hud/deck_editor_panel.svg` | 卡组编辑界面的圆角面板底，不覆盖整个屏幕；局内只看不改的卡牌查看弹层 `CardCollectionViewer`（决策 #265）复用同一张贴图 | 1460×900 | 淡褐色填充 `#D8CBB0`、描边 `#88755C` | `DeckEditorSettings.panel_texture` → `DeckEditor/Panel`、`CardCollectionViewer/Panel` |
| `ui_hud/deck_editor_selected.svg` | 勾选图标：卡组编辑里显示在已选卡牌右上角；战斗的弃牌阶段复用为手牌选中标记与右侧「√」确认按钮 | 48×48 | 深绿圆底、浅色勾线 | `DeckEditorSettings.selection_mark_texture` → `DeckEditor/Card*/SelectionMark`；`InGameSettings.discard_selected_mark_texture` → `HandCardN/DiscardMark`、`InGameSettings.discard_confirm_texture` → `DiscardLayer/ConfirmButton` |
| `ui_hud/deck_editor_scroll_track.svg` | 卡组编辑界面的滚动条轨道（局内卡牌查看弹层复用） | 22×64 | 墨褐色圆角条 `#574B3F` | `DeckEditorSettings.scroll_track_texture` → `DeckEditor/ScrollTrack/TrackTexture`、`CardCollectionViewer/ScrollTrack/TrackTexture` |
| `ui_hud/deck_editor_scroll_thumb_normal.svg` | 卡组编辑滚动滑块普通态（局内卡牌查看弹层复用） | 22×64 | 宣纸褐色 `#E4D6BA`，褐色描边 | `DeckEditorSettings.scroll_thumb_normal_texture` → `DeckEditor/ScrollTrack/ScrollThumb`、`CardCollectionViewer/ScrollTrack/ScrollThumb` |
| `ui_hud/deck_editor_scroll_thumb_hover.svg` | 卡组编辑滚动滑块悬停态（局内卡牌查看弹层复用） | 22×64 | 暖金色 `#F0CC7A`，褐色描边 | `DeckEditorSettings.scroll_thumb_hover_texture` → 同上 |
| `ui_hud/deck_editor_scroll_thumb_pressed.svg` | 卡组编辑滚动滑块按下态（局内卡牌查看弹层复用） | 22×64 | 深褐色 `#BD8750`，深色描边 | `DeckEditorSettings.scroll_thumb_pressed_texture` → 同上 |
| `state/labor.svg` | 劳役状态图标 | 64×64 | 暗红圆底 + 米色双环锁链 | `InGameSettings.status_icon_definitions` → `labor` |
| `state/weak.svg` | 虚弱状态图标 | 64×64 | 暗紫圆底 + 浅色下箭头 | `InGameSettings.status_icon_definitions` → `weak` |
| `state/shield.svg` | 护盾状态图标（玩家与敌人共用） | 64×64 | 青灰圆底 + 浅色盾牌与横条 | `InGameSettings.status_icon_definitions` → `shield` |
| `state/stun.svg` | 眩晕状态图标（敌人状态行与眩晕意图共用图案） | 64×64 | 褐底 + 双弧旋转纹 + 两点星 | `InGameSettings.status_icon_definitions` → `stun` |
| `state/bleed.svg` | 流血状态图标 | 64×64 | 暗红圆底与血滴图案 | `InGameSettings.status_icon_definitions` → 流血状态 |
| `state/dantian.svg` | 炁行丹田延迟炁状态图标 | 64×64 | 深蓝圆底与金色内环 | `InGameSettings.status_icon_definitions` → 延迟炁状态 |
|  `state/damage_reduction.svg` | 伤害减免状态图标（原「卸力」，决策 #112 改名） | 64×64 | 蓝绿色圆底与浅色三角图案 | `InGameSettings.status_icon_definitions` → 伤害减免状态 |
| `state/myriad_qi_return_to_origin.svg` | 万炁归元状态图标 | 64×64 | 蓝绿色圆底、金色回环与浅色中心 | `InGameSettings.status_icon_definitions` → 万炁归元状态 |
| `state/origin_flow_attack.svg` | 被动「炁体源流 · 攻」状态图标 | 64×64 | 暗红圆底与金色上箭头 | `InGameSettings.status_icon_definitions` → `origin_flow_attack` |
| `state/origin_flow_defense.svg` | 被动「炁体源流 · 防」状态图标 | 64×64 | 深蓝圆底与浅色盾形 | `InGameSettings.status_icon_definitions` → `origin_flow_defense` |
| `state/five_calamities.svg` | 被动「煞炁五劫」进度图标 | 64×64 | 暗紫圆底与浅色闪电 | `InGameSettings.status_icon_definitions` → `five_calamities` |
| `state/energy_depletion.svg` | **「能量枯竭」状态图标**（占位：深褐底 + 虚线圈 + 金色裂痕） | 64×64 | 与其它状态图标同一画布与配图口径；**占位，等美术替换** | `CombatIndicatorDefinition.indicator_id = "energy_depletion"` → 玩家状态行 |
| `state/xushi.png` | **「蓄势」状态图标**（新，决策 #280） | 64×64 | 透明底水墨金「势」字，与其它状态 PNG 同画布 | `in_game_settings.status_icon_definitions` → `xushi` → 玩家状态行 |
| `state/strength.svg` | **「力量」状态图标**（深青底 + 浅青屈臂） | 64×64 | 深青 `#355b69` 底 + 浅青 `#a9d3dc` 图形 | `indicator_id = "strength"` → 玩家状态行（兑·夺取） |
| `state/agility.svg` | **「敏捷」状态图标**（深青底 + 浅青双箭头） | 64×64 | 同上 | `indicator_id = "agility"` → 玩家状态行 |
| `state/temporary_strength.svg` | **「临时力量」**（屈臂 + 虚线圈） | 64×64 | 同上，外加虚线环 | `indicator_id = "temporary_strength"`（状态本身尚未实现） |
| `state/temporary_agility.svg` | **「临时敏捷」**（双箭头 + 虚线圈） | 64×64 | 同上，外加虚线环 | `indicator_id = "temporary_agility"`（尚未实现） |
| `state/powerless.svg` | **「无力」**（深褐底 + 下垂手臂） | 64×64 | 深褐 `#3d2b2b` 底 + 浅褐 `#d9a79a` 图形 | `indicator_id = "powerless"`（尚未实现） |
| `state/fragile.svg` | **「脆弱」**（深褐底 + 裂盾） | 64×64 | 同上 | `indicator_id = "fragile"`（尚未实现） |
| `state/shield_break.svg` | **「破盾」**（深褐底 + 断成两半的盾） | 64×64 | 同上 | `indicator_id = "shield_break"`（尚未实现） |
| `state/stat_reduction.svg` | **「数值降低」**（深褐底 + 下箭头） | 64×64 | 同上 | `indicator_id = "stat_reduction"` → 敌人状态行 |
| `state/thorns.svg` | **「荆棘」**（墨绿底 + 尖刺环） | 64×64 | 墨绿 `#2f4028` 底 + 浅绿 `#a9c48c` 图形 | `indicator_id = "thorns"`（尚未实现） |
| `state/burn.svg` | **「灼烧」**（深棕红底 + 火焰） | 64×64 | 深棕红 `#4a2a1e` 底 + 橙 `#e59a5c` 图形 | `indicator_id = "burn"` → 敌人状态行 |
| `state/yin_yang_yang.svg` | **「阴阳·阳」**（**浅色底的太极**：米白圆底 + 墨色阴鱼与米白阳点） | 64×64 | 米白 `#f2ead8` 底 + 墨 `#2f2b26` 图形 | `indicator_id = "yin_yang_yang"` → 无极的玩家状态行（当前为阳时） |
| `state/yin_yang_yin.svg` | **「阴阳·阴」**（**深色底的太极**：墨底 + 米白阴鱼与墨色阳点） | 64×64 | 墨 `#2f2b26` 底 + 米白 `#f2ead8` 图形 | `indicator_id = "yin_yang_yin"` → 无极的玩家状态行（当前为阴时） |
| `state/five_elements_metal.svg` | **「五行·金」**（墨底 + 浅金菱形） | 64×64 | 墨底 + `#d8c48a` | `indicator_id = "five_elements_metal"` → 当前五行为金时 |
| `state/five_elements_wood.svg` | **「五行·木」**（墨底 + 浅绿叶形） | 64×64 | 墨底 + `#a9c48c` | `indicator_id = "five_elements_wood"` |
| `state/five_elements_water.svg` | **「五行·水」**（墨底 + 浅蓝水滴） | 64×64 | 墨底 + `#9fc4d8` | `indicator_id = "five_elements_water"` |
| `state/five_elements_fire.svg` | **「五行·火」**（墨底 + 橙色火焰） | 64×64 | 墨底 + `#e59a5c` | `indicator_id = "five_elements_fire"` |
| `state/five_elements_earth.svg` | **「五行·土」**（墨底 + 浅褐山形） | 64×64 | 墨底 + `#c9b08a` | `indicator_id = "five_elements_earth"` |
| `state/intent_attack.svg` | 敌人「攻击」意图图标 | 64×64 | 暗红底 + 浅色长剑 | `InGameSettings.intent_icon_definitions` → `attack` |
| `state/intent_defense.svg` | 敌人「防御」意图图标 | 64×64 | 深蓝底 + 浅色盾轮廓与加号 | `InGameSettings.intent_icon_definitions` → `defense` |
| `state/intent_buff.svg` | 敌人「增益」意图图标 | 64×64 | 深绿底 + 浅色上箭头 | `InGameSettings.intent_icon_definitions` → `buff` |
| `state/intent_debuff.svg` | 敌人「减益」意图图标 | 64×64 | 暗紫底 + 浅色倒三角 | `InGameSettings.intent_icon_definitions` → `debuff` |
| `state/event_strength.svg` | 鹿蜀奇遇力量状态图标（占位图） | 64×64 | 简洁色块与力量符号 | `InGameSettings.status_icon_definitions` → `event_strength` |
| `state/event_thorns.svg` | 鹿蜀奇遇荆棘状态图标（占位图） | 64×64 | 简洁色块与荆棘符号 | `InGameSettings.status_icon_definitions` → `event_thorns` |
| `state/burn.svg` | 灼烧状态图标（占位图） | 64×64 | 简洁色块与火焰符号 | `InGameSettings.status_icon_definitions` → `burn` |
| `levels/level{关卡号}_{阶段号}_background.png` | 关卡内**阶段背景**：每个关卡 5 个阶段各一张（1–2 普通敌人、3 精英敌人、4 奇遇、5 领主敌人，见 [`12_levels.md`](12_levels.md)） | 1920×1080 | 纯色 `#E9E1D2`（宣纸米白，画在图片内） | `InGameSettings.background_texture` 是**缺图回退**；`InGame._stage_background_texture()` 按当前关卡号 / 阶段号取 `level{关卡号}_{阶段号}_background.png`，同一局内进入下一阶段时 `start_battle()` 会换图 |
| `map/dark_fish_normal.png`、`map/dark_fish_hover.png`、`map/dark_fish_pressed.png` | 深色龙纹阴鱼三态 | 288×395（三张同画布） | 按切割示意下方红圈左半圆弧分割；普通、暖金悬停、加深按下状态烘焙在图内 | `MapSettings.dark_fish_texture_normal` / `_hover` / `_pressed` → `MapScreen/FishGroup/DarkFish` 的 `texture_normal` / `texture_hover` / `texture_pressed` |
| `map/light_fish_normal.png`、`map/light_fish_hover.png`、`map/light_fish_pressed.png` | 浅色龙纹阳鱼三态 | 291×395（三张同画布） | 按切割示意上方红圈右半圆弧分割；普通、暖金悬停、加深按下状态烘焙在图内 | `MapSettings.light_fish_texture_normal` / `_hover` / `_pressed` → `MapScreen/FishGroup/LightFish` 的 `texture_normal` / `texture_hover` / `texture_pressed` |

每张 PNG / SVG 旁有 Godot 生成的 `.png.import` / `.svg.import` 旁文件；两者都要保留，导入产物本身在 `.godot/` 内、不手工编辑。

## 贴图约定

- **颜色与状态**：地图阴阳鱼保留原图龙纹细节；普通、暖金悬停、加深按下三个状态分别烘焙为 PNG，不用运行时 `modulate` 覆盖图案。三态 alpha 逐字节一致，`tests/map_screen_smoke.gd` 会校验。
- **占位说明**：地图阴阳鱼已替换为用户提供的龙纹原图；其它贴图仍以白盒占位素材为主。更换状态图时保持三态尺寸及 alpha 一致。
- **阴阳鱼按切割示意拆分**：用上方红圈右半圆弧与下方红圈左半圆弧组成 S 形边界，从原图拆出浅色阳鱼与深色阴鱼。两张透明贴图的画布为 291×395 和 288×395，可见面积差约 0.2%；三态颜色不同但 alpha 一致。
- **拼合尺寸与位置**：配置 `symbol_size = Vector2(400, 395)`；浅色阳鱼偏移 `(0, 0)`，深色阴鱼偏移 `(112, 0)`（对应 `light_fish_offset_in_symbol` 与 `dark_fish_offset_in_symbol`），两块按原分界边缘拼回整图。点击掩码从普通态贴图 alpha 生成，因此透明区域不响应点击。
- **改图后的导入与验证**：替换 PNG 后运行 `godot --headless --editor --quit` 重新导入；地图冒烟测试校验三态 alpha、点击掩码、拼合尺寸与覆盖面积。
- **命中掩码不单独存文件**：阴阳鱼、关卡按钮与秘技按钮的 `texture_click_mask` 都在运行时由**贴图的 alpha** 生成（`ClickMask.from_texture`，阈值 0.5 取在抗锯齿边缘中点），所以不需要额外的 `*_mask.png`；换素材后掩码自动跟着新形状走。前提是多态贴图的三态 alpha 一致（见上一条）。需要掩码的是**可见图形远小于画布**或**控件互相重叠**的情况——鱼贴图有透明边角，关卡按钮与秘技是内切圆（占正方形约 78.5%）；而图标按钮的透明边距**有意**保留为点击余量，不加掩码（见 [`05_ui_hud.md`](05_ui_hud.md) 角色选择界面的「命中区的区别对待」）。
- **卷轴拆成「轴体 + 桌面」两块贴图**：`scroll_axle.png`（200×1080，木轴叠在连续纸底上）与 `scroll_desk.png`（760×1080，带上下金纹的纸面）横向拼成一条 960×1080 的卷轴。左右两条卷轴**共用这两张图**，左侧整条水平镜像（两块都 `flip_h`，位置对调）。闭卷时两条卷轴在屏幕中心相接，完整覆盖 1920×1080；开卷后两侧各留下 200px 轴体，中央露出地图。轴体与桌面取自同一块连续纸面，闭卷不会露出缝隙。
- **卷轴素材来源**：2026-12-25 由 `素材原件/待加入/卷轴.png`（1728×2304）处理，去掉烘焙棋盘格与「豆包AI生成」水印后，取连续纸面 960×1080 并按 200/760 切开，再叠上木轴；原图归档到 `已加入/地图/卷轴.png`，规格报告写 `.plan-mode/map_scroll_report.json`。处理脚本为 `tools/process_map_scroll.py`。
- **卷轴尺寸全部由贴图推出来**（`MapSettings.get_axle_size()` / `get_desk_size()` / `get_scroll_size()` / `get_scroll_slide_distance()`）：卷轴宽度 = 轴体 + 桌面，开卷滑动距离 = 桌面宽度，轴体因此正好停在屏幕边缘。换素材只需按原尺寸换 PNG，不必改配置；若改了轴体宽度，滑动距离随贴图自动跟着变。
- **拆开是为了单独改**：轴体与桌面各是一张 PNG、各是一个节点（`Axle` / `Desk`），替换其中一张不会影响另一张；两者装在同一个卷轴 `Control` 里，开合时一起移动。
- **同一控件的多态贴图必须共用同一画布尺寸**：主菜单按钮当前只使用普通态 `menu_button_normal.png`（436×98，图内已烘焙「开始游戏」），悬停 / 按下由 `SmartButton` 程序化表态；若将来恢复多态文件，三态必须保持同一画布尺寸，避免切换时按钮跳动。
- **圆形贴图用「正方形画布 + 圆形图形」**：`level_button_normal/hover/pressed.png` 同为 160×160，圆形之外的画布**四角是透明的**，这样按钮在矩形点击区域内仍呈现为圆形。换素材时不要填掉四角透明度，否则圆会变成方块。
- **画布尺寸与显示尺寸一致**：主菜单开始按钮贴图 `menu_button_normal.png` 为 436×98，与单按钮铺满的 `button_area_rect` 相同；`level_button_*.png` 画布 160×160，显示时缩到 `MapSettings.button_size`（现为 128×128）；按钮按配置尺寸缩放时不会产生拉伸变形。改显示尺寸时同步检查画布比例。
- **背景画布按设计分辨率**：`sea_map_background.png` 为 1920×1080，与 `project.godot` 的视口尺寸一致。**两处例外**：`mountain_map_background.png` 是用户后换的版本 **1520×1080**，按原始像素**居中**摆放、**不缩放也不修改图片**（决策 #130）；`menu_background.png` 是 **1672×941** 的正式美术，宽高比 1.7768 ≈ 16:9，按 `STRETCH_SCALE` 铺满视口（决策 #252）。
  - 主界面背景**拉伸填满**视口。
  - **地图背景只居中、不缩放**（决策 #106）：`MapScreen/Background` 的尺寸恒等于贴图像素尺寸，位置按设计画布居中；如果以后换一张窄于 1920 的地图，两侧会留空——这是**有意**的，不要改成拉伸。
- **专属按钮贴图不要求画布等于显示尺寸**：`qingqiu_button.png` 画布 1282×507，显示为 448×177（同一比例 2.53），所以不会变形。换素材时保持长宽比一致。

## 着色器（`assets/shaders/`）

| 文件 | 用途 | 参数 | 引用者 |
|---|---|---|---|
| `circular_mask.gdshader` | 把**方形贴图裁成圆形**（四角透明、边缘羽化）。战斗场景的能量 / 秘技圆圈用它，因为角色图案是白底方图（见 [`05_ui_hud.md`](05_ui_hud.md) 的「战斗场景约定」） | 无对外参数；羽化范围写死在着色器里 | `InGame._icon_mask()` → `HUD/HandArea/EnergyButton`、`UltimateButton` 的 `material`（只在显示图案时套上） |
| `enemy_hit_flash.gdshader` | 小怪受击**闪白**：把贴图 rgb 插值到纯色、**保留原 alpha**（透明区域不会变成白方块） | `flash_color`（默认白；格挡用冷白）、`flash_strength`（0–1，脚本驱动衰减） | `EnemyHitFeedback` → 敌人节点 `Enemy%d` 的 `material` |
| `hit_ribbon_flow.gdshader` | 小怪受击**灵炁流带**：在贴图自身 alpha 上做小幅正弦 UV 扰动 + 采样偏移叠亮，制造流动感；不平铺、无接缝 | `tint`、`flow_speed`、`distort`、`brightness`、`phase` | `EnemyHitFx._ribbon_material()` → `EffectsBack` 里的流带 `Sprite2D` |

**为什么用着色器而不是改图**：图案是角色自带的、每个角色都会不同（正式美术来了还是白底方图的可能性很高），
裁一次图就要对每个角色重做一遍；着色器在运行时裁，**换任何角色的图案都自动生效，且不改动素材**。

## 配置资源（`data/`）

| 文件 | 类型 | 管什么 | 界面说明 |
|---|---|---|---|
| `menu_settings.tres` | `MenuSettings` | 主界面背景贴图、按钮普通态贴图（当前为烘焙「开始游戏」的 436×98 红金匾额）、按钮尺寸/字号/文字色/文字显隐开关 `button_label_visible`/间距，以及按钮列表（`MenuButtonDefinition` 的 `button_id`、`text`、`action`、`target_scene_path`） | [`05_ui_hud.md`](05_ui_hud.md) |
| `map_settings.tres` | `MapSettings` | 卷轴的**轴体 / 桌面两张贴图**与开合时长（尺寸由贴图推得）、阴阳鱼**三态贴图（6 张）**与拼合布局/开卷间距/旋转时长、关卡按钮三态贴图与尺寸/字号/颜色，以及**地图列表**（`MapDefinition`：`map_id`、`background_texture`、`entry_fish`、关卡按钮列表；每个 `LevelButtonDefinition.encounters` 配置阶段号与敌人 ID） | [`05_ui_hud.md`](05_ui_hud.md)、[`12_levels.md`](12_levels.md) |
| `role_select_settings.tres` | `RoleSelectSettings` | 角色选择界面的全部贴图（四类三态按钮、描述面板底、方框外框、数字小圆、秘技底衬与海报兜底）、**秘技按钮的明暗参数**、全部布局坐标与尺寸、描述面板文字的字号/颜色/偏移，以及**角色列表**（`RoleDefinition`：`role_id` 与四段文案、海报/剪影/秘技图案） | [`05_ui_hud.md`](05_ui_hud.md)、[`14_roles.md`](14_roles.md) |
| `deck_editor_settings.tres` | `DeckEditorSettings` | 卡组编辑界面的卡牌资源池、面板 / 选中标记 / 滚动条贴图、布局 / 滚动 / 字体 / 按钮参数与文案、主动卡选择数量及填充卡 ID；局内只读卡牌查看弹层 `CardCollectionViewer` 也引用它做版式与外观（决策 #265，新贴图无） | [`05_ui_hud/deck_editor.md`](05_ui_hud/deck_editor.md)、[`09_cards.md`](09_cards.md)、[`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `card_collection_viewer_settings.tres` | `CardCollectionViewerSettings` | 局内只读卡牌查看弹层：引用 `DeckEditorSettings` 复用版式与外观，配置全屏压暗遮罩色、标题模板、空牌堆提示与关闭按钮文字（决策 #265） | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `card_settings.tres` | `CardSettings` | **卡面**尺寸（242×372）、兜底卡面贴图、名称/描述两区的坐标与尺寸、名称与描述的字号与颜色、描述的**行距**与水平对齐 | [`05_ui_hud.md`](05_ui_hud.md)（「卡面约定」）、[`09_cards.md`](09_cards.md) |
| `cards/*.tres` | `CardDefinition` | 云岚当前 13 张主动 / 被动卡牌的身份、描述与结构化效果；费用、类型与稀有度尚未定义 | [`09_cards.md`](09_cards.md) |
| `difficulty_settings.tres` | `DifficultySettings` | 四档难度（简单 / 普通 / 困难 / 地狱）的 id、显示名、敌人伤害倍率与敌人生命倍率；默认 `normal`（决策 #300） | [`03_rules.md`](03_rules.md)（「难度倍率」） |
| `in_game_settings.tres` | `InGameSettings` | **战斗场景**的全部布局：背景与地面贴图、玩家脚底中心与落位框、敌群区域 / 间距 / 纵深参数 / 默认数量、**双敌左移量 `enemy_two_left_rise`**、手牌区与占位卡槽、污染值面板（徽章与司南配置引用、背景蒙版）、状态 / 意图图标定义与尺寸、**HUD 元素数组**（`HudSlotDefinition`：三态贴图、位置尺寸、文字、禁用观感），战斗结束文案与未配置阶段提示 | [`05_ui_hud.md`](05_ui_hud.md)（「战斗场景约定」） |
| `sinan_compass_settings.tres` | `SinanCompassSettings` | **污染司南**的外观参数：圆盘 / 司南柄贴图、镂空白色与扫过黑色、镂空外半径比例（0.62）、柄基准角（-90°）、局外自转速度（18°/秒）（决策 #308） | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `shanhai_lu_settings.tres` | `ShanhaiLuSettings` | 山海录界面布局与样式：书桌底图、左右书页内容矩形、章节 / 翻页按钮区域与字号颜色、人物 / 妖兽 / 卡牌网格参数（含卡面场景引用；卡牌 2×2 大卡、妖兽 2×2 大剪影、按卡名去重开关，决策 #269 / #270） | [`05_ui_hud/shanhai_lu.md`](05_ui_hud/shanhai_lu.md) |
| `shanhai_lu_content.tres` | `ShanhaiLuContent` | 山海录可编辑文字：四章节与翻页按钮文案、序章「序」/ 后记标题与正文（序章已接入开篇背景故事）、人物 / 妖兽标题、已补齐四名角色的 `character_intro_texts` 与 29 条 `beast_detail_texts` 字典（决策 #269 / #283） | [`05_ui_hud/shanhai_lu.md`](05_ui_hud/shanhai_lu.md) |
| `shield_fx_settings.tres` | `ShieldFxSettings` | 护盾特效：总开关、角色 / 形态 / 怪物 / 兜底样式映射、六套护盾场景引用、球形罩与前方特效的缩放 / 偏移 / 淡出时长（决策 #4） | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `status_fx_settings.tres` | `StatusFxSettings` | 状态特效总开关、基准身高、缩放上下限、持续状态绑定（`StatusFxBinding`：`status_id` / `effect_script` / `anchor_mode` / `scale_multiplier` / `parameter_overrides`）、回血一次性特效脚本与时长（决策 #267） | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `card_play_fx_settings.tres` | `CardPlayFxSettings` | 卡牌打出书法特效：总开关、54 个 `display_name → Texture2D` 映射（含无极三形态名）、尺寸/中心偏移、总时长/淡入淡出、起止缩放/旋转/上浮距离与同屏数量（决策 #278 / #280） | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `card_choice_settings.tres` | `CardChoiceSettings` | 选卡覆盖层：标题 / 确认文案、72% 遮罩、标题矩形与字号颜色、卡牌基础/悬停/选中缩放与间距、4px 金色选中边框、确认按钮矩形（`(810,780) 300×84`）并复用 `assets/textures/mainmenu/esc_menu_button.png` 单贴图（决策 #279，无新增贴图文件） | [`05_ui_hud/index.md`](05_ui_hud/index.md)、[`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `card_motion_settings.tres` | `CardMotionSettings` | 卡牌飞行 / 角色平移：启用开关、抽牌 / 弃牌时长与错峰、手牌重排时长、受击 / 出牌幅度与角色平移时长（决策 #280） | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `dev_console_settings.tres` | `DevConsoleSettings` | 开发者控制台：全屏压暗、窗口尺寸、内外颜色 / 边框 / 圆角、边距、标题 / 说明 / 秒杀与解锁按钮文案（`unlock_command_title` / `unlock_command_description`）、字号、按钮贴图与尺寸、日志行数（决策 #280 / #289） | [`05_ui_hud/battle.md`](05_ui_hud/battle.md) |
| `combat_rules.tres` | `CombatRules` | 玩家劳役触发虚弱的阈值与持续时间、虚弱期间的伤害倍率，以及鹿蜀力量 / 荆棘 / 灼烧效果的每层伤害参数 | [`03_rules.md`](03_rules.md) |
| `events/lushu.tres` | `EventDefinition` 与分支 / 选项资源 | 鹿蜀叙事、分支与六项效果配置；运行时文案说明污染代价、力量持续至本关结束及其他下一战效果 | [`03_rules.md`](03_rules.md)、[`15_event_ui.md`](15_event_ui.md) |
| `enemies/huaihuai.tres` | `EnemyCombatDefinition` | 猾褢生命值、开战施加的劳役，以及各意图对应的伤害 / 多段数 / 护盾 / 条件字段 | [`03_rules.md`](03_rules.md)、[`10_enemy.md`](10_enemy.md) |
| `enemies/changyou.tres` | `EnemyCombatDefinition` | 长右生命值与各意图对应的伤害 / 多段数 / 虚弱 / 护盾数值 | [`03_rules.md`](03_rules.md)、[`10_enemy.md`](10_enemy.md) |
| `roles/yunlan.tres` | `RoleDefinition` | 云岚的**完整定义**（文案、污染值数值上限、其他玩法数值、六张贴图、卡组引用）。**独立成文件**，这样 `role_select_settings.tres` 与 `in_game_settings.tres`（`character_role`）引用的是同一份 | [`14_roles.md`](14_roles.md) |
| `roles/wuji.tres` | `RoleDefinition` | 无极的**定义**：文案、污染值上限、抽牌数 8、卡组数量 8、每回合出牌上限 3、阴 / 阳两池能量；贴图有海报、剪影、局内形象、卡牌外框与能量图案（整条阴阳鱼保留回退、阴 / 阳各半作拼图按钮、阴 / 阳全图作已提取图标，见 [`14_roles.md`](14_roles.md)；海报 `wuji_poster.png` 由分支决策 #5 接入，两项秘技图标已接入） | 同上 |
| `decks/yunlan.tres` | `DeckDefinition` | 云岚的**默认卡组：10 张主动卡 + 被动「煞炁五劫」**（决策 #255 修订 #95）——运行期在卡组编辑里确认过的卡组会覆盖它 | [`09_cards.md`](09_cards.md)、[`05_ui_hud/deck_editor.md`](05_ui_hud/deck_editor.md) |
| `cards/hand_thunder.tres` | `CardDefinition` | **掌心雷**：卡名、卡面文字、**效果**（`DAMAGE 4` + `inject_bonus 3`） | [`09_cards.md`](09_cards.md) |

界面配置资源由场景或节点的 Inspector 属性引用（如 `MainMenu.menu_settings`）；共用战斗规则由 `Battle` 预加载，敌人战斗数据按 `enemy_id` 从 `data/enemies/` 加载。奇遇的**整场底图**由 `data/events/<event_id>.tres` 的 `background_texture` 引用，叠层布局、颜色、字号、卡片尺寸与遮罩参数由 `data/event_popup_settings.tres` 管理（旧版中央面板字段仍在该资源里，但不再参与渲染）。数值本身仍保存在配置资源中，不写在脚本里。

## 尚未存在的资源目录

- 字体：当前使用 Godot 默认主题字体，`assets/` 下暂无字体文件。

## 新增或替换素材的步骤

1. 图片放进 `assets/textures/` 下与用途对应的子目录（见上表），文件名用 `snake_case`（见 [`08_naming.md`](08_naming.md)）。
2. 在对应的 `data/` 配置资源里挂到相应的 `Texture2D` 字段；若没有合适字段，先加导出字段再挂，不要在脚本里写死路径。
3. 同组多态贴图保持**同一画布尺寸**；按钮贴图的画布比例应与 `MenuSettings.button_size` 一致，否则会拉伸变形。
4. 换图属于资源改动，不需要同步本文件以外的模块；但若同时改了 `MenuSettings` 的字段，要更新上表。
5. 运行工程确认主界面背景与按钮三态显示正常（悬停、按下各试一次）。
6. 需要去底 / 裁切 / 去水印的素材，处理脚本应同时生成规格报告并归档原件；一念三态立绘 / 能量与无极三态卡面由 `tools/process_role_form_assets.py` 处理，8 张原件归档在 `山海伏魔录_素材原件/已加入/角色三态/`，报告在 `.plan-mode/role_form_assets_report.json`（决策 #286）。2026-12-25 一念三态与云岚四张角色卡面由 `tools/process_role_card_frames.py` 处理，原件归档在 `山海伏魔录_素材原件/已加入/角色卡面/`，报告在 `.plan-mode/role_card_frames_report.json`（决策 #291）。


## 状态图标（决策 #108 / #118 / #183 / #266）

- **现状（2026-12-15 起，决策 #266；旧 SVG 清理见决策 #272）**：状态图标改为 **64×64 PNG**（透明底），注册在 `data/in_game_settings.tres` 的 `status_icon_definitions`（当前 121 条），词条通过 `icon_id` 引用。
  - **101 张**对应 `data/status_catalog.tres` 的状态图标（含此前新增 `xushi.png` 与本轮新增 `shengji_jueduan.png`），文件名 `<icon_id>.png`；
  - **7 张**为无极的阴阳/五行分支图标：`yin_yang_yin.png`、`yin_yang_yang.png`、`five_elements_metal/wood/water/fire/earth.png`；
  - 仍保留旧 SVG 的只有 7 个敌人意图图标（`intent_attack` / `defense` / `buff` / `debuff` / `field` / `idle` / `summon`）与 `stun.svg`；其余 95 张旧状态 SVG 已在 2026-12-15 清理时删除（决策 #272）。
- **画风**：大多数状态为自由构图的水墨徽记（枯笔、墨点、单一强调色）；**网瘾少年相关的 22 条状态**用现代二次元画风重做（`baojang`、`electronic_baojang`、`red_heat`、`banwei`、`break_defense`、`paralysis`、`confusion`、`taunt`、`silence`、`dodge`、`counter`、`unyielding`、`merit`、`hold`、`blade_shield`、`backlash`、`yanglongxia`、`shengdian`、`jiadu`、`zundu`、`xirang`、`dianzizhacai`）。
- **源文件**：512×512 RGBA 源图与预览原先放在未入库的图像生成工作目录 `dsh-image-gen/status_samples/`；该目录已在 2026-12-15 清理时整体删除（决策 #272），工程内只保留 64×64 的游戏资产。
- 新增状态时必须：加 PNG（64×64）→ 注册图标（带 `display_name` / `description`）→ 词条 `icon_id` 指向它 → 更新 `combat_indicators_smoke` 的数量断言。

## 敌人美术资源（决策 #204）

- 每个敌人一个目录：`assets/textures/enemies/<enemy_id>/`，内部按 `idle/ hurt/ attack/ skill/ death/` 放正式帧。
- **不把占位图放进敌人目录**：通用占位是 `assets/textures/enemies/enemy_placeholder.png`；敌人没有贴图时局内自动回落到它。
- 进度口径：P0（1 张静态贴图）/ P1（待机+受击动画）/ P2（技能动画 1 套）/ P3（每技能独立动画）；**没有贴图的敌人目标为 P0，完成后写「已完成」**。
- 逐敌人目标见 [`17_enemy_art_progress.md`](17_enemy_art_progress.md)。

## 敌人贴图接入（决策 #216）

- 已接入 19 个敌人的静态贴图：`assets/textures/enemies/<enemy_id>/texture.png`；
- 接入方式：敌人脚本 `_init()` 中设置 `texture_path`，战斗内由 `EnemyBehavior.get_texture()` 加载；
- 未提供贴图的敌人继续回落到通用占位图。

## 奇遇底图（决策 #220）

- `events/dangkang/background.png`、`events/longchi/background.png`、`events/qitu/background.png`、`events/xixiyu/background.png`、`events/chenghuang/background.png`；
- `events/lushu/background.png` 已替换为蜀鹿正式图。

## 音频资源（决策 #239 / #295）

### 音乐

| 文件 | 用途 |
|---|---|
| `assets/audio/music/shanjing_ui.mp3` | 主菜单、山经地图、山经选人（循环） |
| `assets/audio/music/haijing_ui.mp3` | 海经地图、海经选人（循环） |

### 音效

| 文件 | 用途 |
|---|---|
| `assets/audio/sfx/menu_button.wav` | 界面普通按钮的菜单点击音 |
| `assets/audio/sfx/start_battle.wav` | 角色选择「开始战斗」 |
| `assets/audio/sfx/ultimate_click.wav` | 角色选择 / 局内 HUD 的「奥义」按钮 |
| `assets/audio/sfx/gain_shield.wav` | 玩家实际获得护盾 |
| `assets/audio/sfx/attack_hit.wav` | 玩家或敌人攻击命中 |
| `assets/audio/voice/opening_narration.mp3` | 开场演出旁白（序章原文；`AudioManager.NARRATION["opening"]`，决策 #306；edge-tts 男声合成，可替换为正式配音） |
| `assets/audio/voice/ending/*.mp3` | 终章结局旁白 46 条：题头 `ending_title`、引子 `ending_prologue`、5 条幕名 `ending_<幕>_heading`、39 条字幕 `ending_<幕>_<行>`；全部登记在 `AudioManager.NARRATION`；edge-tts `zh-CN-YunjianNeural` 男声（rate -8% / pitch -12Hz，决策 #326） |

- 统一入口：autoload **`AudioManager`**（`scripts/audio_manager.gd`），游戏脚本禁止直接操作 `AudioStreamPlayer`；事件、总线与按钮规则见 [`06_audio.md`](06_audio.md)。
- 音效源文件来自工程外 `..\山海伏魔录_素材原件\待加入\`，接入后原稿归档到 `已加入\音效\`；由 `tools/process_audio_sfx.py` 完成复制、非静音校验与哈希登记。5 个 wav 均为 48 kHz / 16-bit PCM。
- 总线：`Music` / `SFX`（缺失自动创建）；设置界面的 `master` / `music` / `sfx` 写入 `user://save/settings.cfg`，`AudioManager._apply_bus_volumes()` 在启动时恢复三条总线的音量与静音。
- 音效以 8 路播放池并行播放，事件 id 即文件名；按钮统一由 `AudioManager` 监听并可用 `sfx_id` 元数据覆盖。
- 切歌带 0.8 秒淡入淡出；同一首正在播放时忽略重复请求。

## 环境音乐队列（决策 #240）

- 目录：`assets/audio/music/ambient/`，16 首 `.ogg`，文件名保留下载时的序号并改成 ASCII 安全形式
  （`01_wind_from_the_east.ogg` … `16_jade_river.ogg`）；原始下载文件已不随工程走：与 `assets/` 内容**逐字节相同**的 16 份副本在去重时删除，其余整目录 `待加入/` 于 2026-12-08 迁到工程外 `..\山海伏魔录_素材原件\待加入\`（决策 #253）。

| 序号 | 文件 | 原名 |
|---|---|---|
| 01 | `ambient/01_wind_from_the_east.ogg` | Wind from the East |
| 02 | `ambient/02_the_dragons_dream.ogg` | The Dragon's Dream |
| 03 | `ambient/03_eyes_of_the_white_tiger.ogg` | Eyes of the White Tiger |
| 04 | `ambient/04_mask_of_the_moon.ogg` | Mask of the Moon |
| 05 | `ambient/05_whispers_of_the_oni.ogg` | Whispers of the Oni |
| 06 | `ambient/06_whispers_from_the_mountain.ogg` | Whispers from the Mountain |
| 07 | `ambient/07_a_wind_from_the_east.ogg` | A Wind from the East |
| 08 | `ambient/08_the_sleeping_mountain.ogg` | The Sleeping Mountain |
| 09 | `ambient/09_garden_of_falling_leaves.ogg` | Garden of Falling Leaves |
| 10 | `ambient/10_tea_beneath_the_pines.ogg` | Tea Beneath the Pines |
| 11 | `ambient/11_echoes_of_the_old_temple.ogg` | Echoes of the Old Temple |
| 12 | `ambient/12_beyond_the_bamboo_gate.ogg` | Beyond the Bamboo Gate |
| 13 | `ambient/13_the_path_of_white_stones.ogg` | The Path of White Stones |
| 14 | `ambient/14_the_village_beyond_the_clouds.ogg` | The Village Beyond the Clouds |
| 15 | `ambient/15_footsteps_through_the_fog.ogg` | Footsteps Through the Fog |
| 16 | `ambient/16_jade_river.ogg` | Jade River |

### 队列规则

- 16 首组成**随机循环队列**：每轮洗牌，每首一轮只播一次；一轮播完重新洗牌，
  且洗牌后第一首不会与刚播完的那首相同（避免连续重复）。
- 单曲**不自身循环**（`loop = false`）：一首播完由 `AudioStreamPlayer.finished`
  立刻接下一首，中间不留静音空档。
- 队列由 autoload `AudioManager` 持有并 `PROCESS_MODE_ALWAYS`，**不受场景切换影响**：
  普通战斗 → 精英战斗 → 奇遇之间切场景继续播当前曲，`play_ambient_queue()`
  在已在播时**不重新洗牌**。
- 音量同样走 `Music` 总线（`audio.music`）。
- 接入点：`scripts/in_game.gd` 的 `start_battle()`（无 Boss 时）、`scripts/event_popup.gd`
  的 `present_event()`。主菜单 / 地图 / 选人仍是 `shanjing_ui` / `haijing_ui`，
  切换到界面曲时局内音乐会淡出（两者互斥，不会叠在一起）。

### Boss 音乐（待补素材）

- 预留常量 `AudioManager.BOSS_TRACK = res://assets/audio/music/boss_battle.ogg`。
- 判定：`enemies/*.tres` 的 `tier == 2`（`EnemyCombatDefinition.Tier.BOSS`）——当前敌人池里
  飞、蛊、九尾狐、马腹、钦䲹、诸怀、烛龙 共 7 个。
- 进入 Boss 战：淡出环境队列 → 播 Boss 曲（循环）；离开 Boss：停 Boss 曲 → 重新洗牌恢复队列。
- **素材缺失时的降级**：`play_boss_music()` 只 `push_warning` 并让环境队列继续播放，不静音。
  补入 `assets/audio/music/boss_battle.ogg` 并 `--import` 后自动生效，无需改代码。
