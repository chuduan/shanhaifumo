# 工程目录结构与放置约定

## 当前目录结构

```text
project/
├── project.godot
├── export_presets.cfg（Windows 发布导出预设，排除 docs/tests/tools/.plan-mode 等开发文件）
├── .gitignore
├── agents.md
├── readme.md
├── scenes/
│   ├── Card.tscn
│   ├── CardCollectionViewer.tscn
│   ├── EscMenu.tscn
│   ├── EventPopup.tscn
│   ├── InGame.tscn
│   ├── MainMenu.tscn
│   ├── MapScreen.tscn
│   ├── RoleSelect.tscn
│   └── ShanhaiLu.tscn
├── scripts/
│   ├── battle_enemy_state.gd
│   ├── battle.gd
│   ├── button_hint.gd
│   ├── card_collection_viewer.gd
│   ├── card_collection_viewer_settings.gd
│   ├── card_definition.gd
│   ├── card_effect_definition.gd
│   ├── card_pile.gd
│   ├── card_piles.gd
│   ├── card_settings.gd
│   ├── card_view.gd
│   ├── click_mask.gd
│   ├── combat_indicator_definition.gd
│   ├── combat_rules.gd
│   ├── deck_definition.gd
│   ├── deck_entry_definition.gd
│   ├── enemy_behavior.gd
│   ├── enemy_combat_action.gd
│   ├── enemy_combat_definition.gd
│   ├── enemy_hit_feedback.gd
│   ├── enemy_hit_fx.gd
│   ├── enemy_hit_fx_preview.gd
│   ├── enemy_hit_fx_settings.gd
│   ├── enemy_hit_fx_tier.gd
│   ├── event_branch_definition.gd
│   ├── event_definition.gd
│   ├── event_option_definition.gd
│   ├── event_popup.gd
│   ├── event_popup_settings.gd
│   ├── esc_menu.gd
│   ├── esc_menu_settings.gd
│   ├── game_session.gd
│   ├── hud_slot_definition.gd
│   ├── in_game.gd
│   ├── in_game_settings.gd
│   ├── level_button_definition.gd
│   ├── level_event_definition.gd
│   ├── level_encounter_definition.gd
│   ├── main_menu.gd
│   ├── map_definition.gd
│   ├── map_screen.gd
│   ├── map_settings.gd
│   ├── menu_button_definition.gd
│   ├── menu_settings.gd
│   ├── sinan_compass.gd
│   ├── sinan_compass_settings.gd
│   ├── ending_act_definition.gd
│   ├── ending_cinematic.gd
│   ├── ending_settings.gd
│   ├── role_definition.gd
│   ├── role_select.gd
│   ├── role_select_settings.gd
│   ├── shanhai_lu.gd
│   ├── shanhai_lu_catalog.gd
│   ├── shanhai_lu_content.gd
│   ├── shanhai_lu_settings.gd
│   ├── standing_sprite.gd
│   ├── status_bleed_fx.gd
│   ├── status_buff_fx.gd
│   ├── status_burn_fx.gd
│   ├── status_fx_binding.gd
│   ├── status_fx_controller.gd
│   ├── status_fx_node.gd
│   ├── status_fx_settings.gd
│   ├── status_heal_fx.gd
│   ├── status_poison_fx.gd
│   ├── status_shock_fx.gd
│   └── status_weak_fx.gd
├── enemies/
│   ├── changyou.gd
│   ├── example.gd
│   ├── gudiao.gd
│   └── huaihuai.gd
├── data/
│   ├── cards/
│   │   └── hand_thunder.tres
│   ├── decks/
│   │   └── yunlan.tres
│   ├── enemies/
│   │   ├── changyou.tres
│   │   └── huaihuai.tres
│   ├── events/
│   │   └── lushu.tres
│   ├── roles/
│   │   └── yunlan.tres
│   ├── card_collection_viewer_settings.tres
│   ├── card_settings.tres
│   ├── combat_rules.tres
│   ├── esc_menu_settings.tres
│   ├── event_popup_settings.tres
│   ├── in_game_settings.tres
│   ├── map_settings.tres
│   ├── menu_settings.tres
│   ├── sinan_compass_settings.tres
│   ├── ending_settings.tres
│   ├── role_select_settings.tres
│   ├── shanhai_lu_content.tres
│   ├── shanhai_lu_settings.tres
│   └── status_fx_settings.tres
├── assets/
│   ├── audio/
│   │   ├── music/
│   │   │   ├── ambient/（16 首 .ogg）
│   │   │   ├── haijing_ui.mp3
│   │   │   └── shanjing_ui.mp3
│   │   ├── sfx/
│   │       ├── menu_button.wav
│   │       ├── start_battle.wav
│   │       ├── ultimate_click.wav
│   │       ├── gain_shield.wav
│   │       └── attack_hit.wav
│   │   └── voice/
│   │       ├── opening_narration.mp3
│   │       └── ending/
│   │           （46 条结局旁白 mp3：ending_title / ending_prologue / ending_<幕>_heading / ending_<幕>_<行>；决策 #326）
│   ├── shaders/
│   │   ├── circular_mask.gdshader
│   │   ├── enemy_hit_flash.gdshader
│   │   └── hit_ribbon_flow.gdshader
│   └── textures/
│       ├── battle/
│       │   ├── battle_ground_0.png … battle_ground_6.png
│       │   │   （每关一张通用地面带，命名 battle_ground_{关卡号}.png）
│       │   └── battle_ground_0_5_three_tail.png 等领主变体
│       │       （{关卡号}_{阶段号}_{变体键}.png：九尾狐三阶段 / 蜚三场地 / 马腹两形态 / 诸怀）
│       ├── cards/
│       │   ├── default_cardframe_default.png
│       │   ├── wangyin_cardframe_default.png
│       │   ├── yinian_cardframe_default.png
│       │   ├── yinian_cardframe_god.png
│       │   ├── yinian_cardframe_demon.png
│       │   ├── yunlan_cardframe_default.png
│       │   ├── wuji_cardframe_yin.png
│       │   ├── wuji_cardframe_yang.png
│       │   └── wuji_cardframe_neutral.png
│       ├── enemies/
│       │   ├── enemy_placeholder.png
│       │   │   （通用占位剪影，不放进任何敌人目录）
│       │   └── <敌人名>/texture.png 与 <变体键>.png
│       │       （领主立绘：单形态 texture.png，多形态 three_tail / human / …）
│       ├── effects/
│       │   ├── hit/
│       │   │   （小怪受击灵炁：ribbon_01…03 / filament_* / dust_* / orb_* / shockwave_blue）
│       │   ├── status/
│       │   │   （状态特效：ember / glow_warm；spark_electric 为感电备用）
│       │   └── card_play/
│       │       （卡牌打出书法名特效：<card_id>.png ×30）
│       ├── ending/
│       │   ├── ending_1.png
│       │   ├── ending_2.png
│       │   ├── ending_3.png
│       │   └── ending_4.png
│       ├── events/
│       │   ├── common/
│       │   └── lushu/
│       ├── levels/
│       │   ├── level0_background.png … level5_background.png
│       │   │   （每关一张通用背景，命名 level{关卡号}_background.png）
│       │   ├── level6_background.png（占位，海经关卡尚无美术）
│       │   └── level0_5_three_tail_background.png 等领主变体
│       │       （{关卡号}_{阶段号}_{变体键}_background.png）
│       ├── mainmenu/
│       │   ├── esc_menu_button.png
│       │   ├── menu_background.png
│       │   └── menu_button_normal.png
│       ├── map/
│       │   ├── dark_fish_hover.png
│       │   ├── dark_fish_normal.png
│       │   ├── dark_fish_pressed.png
│       │   ├── level_button_normal.png
│       │   ├── level_button_level5.png
│       │   ├── light_fish_hover.png
│       │   ├── light_fish_normal.png
│       │   ├── light_fish_pressed.png
│       │   ├── mountain_map_background.png
│       │   ├── scroll_axle.png
│       │   ├── scroll_desk.png
│       │   └── sea_map_background.png
│       ├── roles/
│       │   ├── role_poster_placeholder.png
│       │   ├── ultimate_button.png
│       │   ├── yinian_energy.png
│       │   ├── yinian_energy_demon.png
│       │   ├── yinian_energy_demon_orbit.png
│       │   ├── yinian_energy_god.png
│       │   ├── yinian_energy_god_orbit.png
│       │   ├── yinian_ingame.png
│       │   ├── yinian_ingame_demon.png
│       │   ├── yinian_ingame_god.png
│       │   ├── yunlan_cut.png
│       │   ├── yunlan_energy.png
│       │   ├── yunlan_ingame.png
│       │   ├── yunlan_poster.png
│       │   └── yunlan_ultimate.png
│       ├── shanhai_lu/
│       │   └── book_background.png
│       ├── state/  （106 张 64×64 PNG 状态图标 + 7 个 intent_*.svg + stun.svg）
│       ├── ui_hud/
│       │   ├── back_button_normal.png
│       │   ├── crosshair_placeholder.png
│       │   ├── crosshair_snap_placeholder.png
│       │   ├── hand_slot_placeholder.png
│       │   ├── hud_circle_normal.png
│       │   ├── hud_deck_button.png
│       │   ├── hud_end_turn_normal.png
│       │   ├── hud_pile_normal.png
│       │   ├── hud_settings_button.png
│       │   ├── hud_square_button_normal.png
│       │   ├── sinan_disc.png
│       │   ├── sinan_handle.png
│       │   ├── deck_edit_button_normal.png
│       │   ├── start_battle_button_normal.png
│       │   ├── description_panel.png
│       │   ├── next_button_normal.png
│       │   ├── prev_button_normal.png
│       │   └── role_slot_frame.png
├── docs/
│   ├── bible/
│   │   ├── 00_world.md、01_core_loop.md、02_entities.md、03_rules.md、04_combat.md
│   │   ├── 05_ui_hud.md
│   │   ├── 05_ui_hud/
│   │   │   ├── index.md
│   │   │   ├── main_menu.md
│   │   │   ├── map.md
│   │   │   ├── role_select.md
│   │   │   ├── battle.md
│   │   │   ├── esc_menu.md
│   │   │   ├── card.md
│   │   │   ├── shanhai_lu.md
│   │   │   └── status.md
│   │   ├── 06_audio.md、07_file_layout.md、08_naming.md、09_cards.md
│   │   ├── 10_enemy.md、11_assets.md、12_levels.md、13_outer_flow.md、14_roles.md、15_event_ui.md
│   │   ├── 98_branch_decisions.md
│   │   ├── 99_decisions.md
│   │   └── _index.md
│   ├── prompt/
│   │   └── update_bible.md
│   ├── setting/
│   │   ├── index.md
│   │   ├── roles.md
│   │   ├── cards.md
│   │   ├── enemies.md
│   │   ├── levels.md
│   │   ├── states.md
│   │   └── events/
│   │       └── lushu.md
│   └── handoff.md
├── tests/
│   ├── audio_manager_smoke.gd
│   ├── battle_smoke.gd
│   ├── card_piles_smoke.gd
│   ├── card_view_smoke.gd
│   ├── combat_indicators_smoke.gd
│   ├── encounter_integration_smoke.gd
│   ├── ending_cinematic_smoke.gd
│   ├── event_popup_smoke.gd
│   ├── enemy_combat_smoke.gd
│   ├── enemy_health_bar_smoke.gd
│   ├── enemy_library_smoke.gd
│   ├── esc_menu_smoke.gd
│   ├── in_game_smoke.gd
│   ├── main_menu_smoke.gd
│   ├── map_screen_smoke.gd
│   ├── map_switch_smoke.gd
│   ├── role_select_smoke.gd
│   ├── shanhai_lu_smoke.gd
│   ├── status_fx_smoke.gd
│   └── ultimate_smoke.gd
├── tools/
│   ├── card_preview.gd
│   ├── hit_region_debug.gd
│   ├── card_frame_alpha.py
│   ├── list_enemies.gd
│   ├── process_audio_sfx.py
│   ├── process_map_scroll.py
│   ├── process_role_card_frames.py
│   ├── process_role_posters.py
│   ├── process_ui_button_art.py
│   ├── process_ultimate_icons.py
│   ├── process_wuji_energy_icon.py
│   └── scene_preview.gd
└── .vscode/
    └── mcp.json
```

Godot 可能为脚本生成 `.uid` 文件，并会为每张贴图生成 `.png.import` 旁文件；两者都要保留。`.godot/` 是导入/编辑器缓存目录，由 Godot 管理，不作为手写游戏逻辑存放位置。

**`.godot/` 是纯派生数据，可以整个删掉**：下次 `--import` 或打开编辑器会自动重建（2026-12-08 实测：582 个文件 / 219 MB / 8.6 秒）。而且删一次还能回收残留——Godot **从不清理**历次改导入设置留下的旧 `.ctex`，本次清出 **313 MB 死条目**（旧缓存 535.66 MB，重建只有 219.32 MB）。仓库变大、要交接或打包发人之前，先删它是最省事的一刀（决策 #253）。

## 目录职责

| 路径 | 放置内容 |
|---|---|
| `scenes/` | 可复用或可运行的 `.tscn` 场景；当前启动场景为 `MainMenu.tscn`，局外流程第二至四步依次为 `MapScreen.tscn`、`RoleSelect.tscn`、`InGame.tscn`；`EscMenu.tscn` 是注册成 **Autoload** 的全局覆盖层（任何场景下都能开）；`Card.tscn` 是**可复用的卡面**；`ShanhaiLu.tscn` 是 ESC 菜单打开的**山海录书本覆盖层**（决策 #269）；`EventPopup.tscn` 是局内复用的奇遇弹窗（见 [`15_event_ui.md`](15_event_ui.md)）。 |
| `scripts/` | GDScript 行为脚本与资源类；脚本职责保持单一，场景实例通过明确引用挂载。`game_session.gd` 注册为 `/root/RunSession` Autoload，在局外场景间暂存所选地图、关卡、角色、遭遇进度与已完成奇遇阶段。 |
| `assets/textures/` | 游戏内贴图（PNG），**按用途分子目录**：`mainmenu/` 主界面、`map/` 地图界面、`ending/` 终章结局幕背景、`ui_hud/` 通用 UI、`events/common/` 奇遇共用 UI、`events/<event_id>/` 事件专属底图（`background.png`）、`battle/` 战斗场景地面、`cards/` 卡牌、`enemies/` 敌人、`effects/hit/` 小怪受击灵炁特效、`effects/status/` 状态特效粒子（含感电备用贴图）、`effects/card_play/` 卡牌打出书法名特效、`levels/` 关卡内场景、`roles/` 角色、`shanhai_lu/` 山海录书本底图、`state/` 状态与意图图标。由 `data/` 下的配置资源以 `Texture2D` 引用，**不在代码里生成**；逐个文件的用途、画布、颜色来源与引用者见 [`11_assets.md`](11_assets.md)。 |
| `assets/shaders/` | 着色器（`.gdshader`）：`circular_mask.gdshader`（把方形贴图裁成圆形，战斗场景的能量 / 秘技圆圈用）、`enemy_hit_flash.gdshader`（小怪受击闪白，保留 alpha）、`hit_ribbon_flow.gdshader`（小怪受击灵炁流带流动扰动）、逐项说明见 [`11_assets.md`](11_assets.md)。 |
| `assets/audio/` | 音乐与音效：`music/`（界面曲 2 首、`ambient/` 16 首、Boss 曲待补）与 `sfx/`（5 个事件 WAV，文件名 = `AudioManager` 事件 id）、`voice/`（旁白朗读 `opening_narration.mp3`，开场演出用，决策 #306）。源资源处理与归档见 [`11_assets.md`](11_assets.md)，事件、按钮与战斗信号规则见 [`06_audio.md`](06_audio.md)。 |
| `shields/` | **护盾特效素材模块目录**：`jinguang/`（金色）、`jinguang_white/`（白色）、`jinguang_purple/`（紫色）、`qi_barrier/`（云岚气流屏障）、`bagua_shield/`（无极八卦）、`cube_shield/`（网瘾少年立方体）；每个子目录自带场景、脚本、贴图与说明，由 `ShieldFxSettings` 按角色 / 形态 / 单位类型引用（决策 #4）。 |
| `enemies/` | **敌人行为脚本目录**：一个敌人一个 `.gd`，**文件名即 `enemy_id`**。战斗可用敌人还必须有同名 `data/enemies/<enemy_id>.tres` 数值定义；基线在 [`../../scripts/enemy_behavior.gd`](../../scripts/enemy_behavior.gd)（行为引擎 + 基类 `EnemyBehavior`）。 |
| `data/` | 集中存放可调数值、文案与外观配置资源；`card_choice_settings.tres` 管理选卡覆盖层的标题/确认文案、遮罩、卡牌排布与选中/确认外观；新增 `event_popup_settings.tres` 管理奇遇叠层外观（底图铺满、底部渐变、卡片四态、字号与尺寸），`data/events/<event_id>.tres` 保存事件叙事、整场共用底图（`background_texture`）、分支与选项；地图配置的 `LevelButtonDefinition.encounters` 与 `events` 分别保存战斗遭遇和非战斗奇遇阶段。 |
| `docs/` | 文档根目录。`bible/` 是长期有效的设计约束、领域定义、数值基线与决策记录（模块清单见 [`_index.md`](_index.md)，奇遇 UI 规范见 [`15_event_ui.md`](15_event_ui.md)，资源文件清单见 [`11_assets.md`](11_assets.md)）；`prompt/` 存放协作流程提示；`setting/` 是**手写的设定草稿**，奇遇事件文档统一放在 `setting/events/`，作为需求输入而非权威定义；`setting/index.md` 是本目录入口，写明各文件的用途与**内容更新规范**（AI 不改写已有文字、新增条目先给草案并确认）；根目录的 `handoff.md` 是**给人看的协作者交接单**。 || `docs/bible/98_branch_decisions.md` | **分支决策日志**。在分支上改动时，决策记录**只写这里**；合并回 `main` 时由 main 分支的操作者把它并进 [`99_decisions.md`](99_decisions.md)。**两个文件都在 `bible/` 里、格式完全一致**，方便直接搬。编号规则：**清空后从 `#1` 重新开始，没清空就接着最新号往后排**（与 99 的最大号无关）。 |
| `tests/` | 无窗口冒烟测试（`*_smoke.gd`）；以 `godot --headless --script res://tests/<name>.gd` 运行。当前 63 个测试覆盖音频管理器（5 个音效 / 8 路播放池 / 三条总线 / 按钮规则）、主界面、地图界面与切换、关卡解锁、角色选择、局内界面、敌人血条与状态 / 意图图标、小怪受击表现与灵炁特效、状态特效、护盾特效、卡牌打出书法特效、山海录书本、角色秘技与秘技图标、难度倍率、多存档、敌人交付与战斗行为、遭遇推进、奇遇弹窗、ESC 菜单、牌堆、卡面、战斗模块与终章结局演出（`ending_cinematic`）。 |
| `tools/` | **只给开发期用的调试工具，不参与游戏运行、不被打包**。`hit_region_debug.gd`：把每个可交互控件的**命中区**描边画在屏幕上（绿=真命中区、品红=节点矩形、黄十字=引擎鼠标），用来核对「可点击区域」与「可见图形」是否一致；`list_enemies.gd`：列出 `enemies/` 里识别到的敌人并跑 4 个回合，供交付方自检；`card_preview.gd`：把三张示例卡面画在窗口里并截图；`scene_preview.gd`：把整个场景按 **1:1 设计分辨率**截图（默认截战斗场景），用来核对静态布局。`process_role_card_frames.py`：把四张角色卡面（一念三态 / 云岚）先去掉四周底色、再居中裁切为 242×372，归档原件并写处理报告（去底算法在同目录的 `card_frame_alpha.py`，决策 #302）；`process_map_scroll.py`：把新卷轴处理成轴体 / 桌面并归档原件；`process_ui_button_art.py`：生成主菜单「开始游戏」按钮与局内「卡组」图标；`process_audio_sfx.py`：导入 5 个新音效、校验非静音并归档原件；`process_ultimate_icons.py`：把 8 张秘技图标裁圆、加透明边、缩到 512² 并归档；`process_role_posters.py`：一念 / 无极海报去水印并缩到 1920×1080；`process_wuji_energy_icon.py`：把无极 `energy.png` 裁掉透明留白并填满 512²。以 `godot --path <工程> --headless --script res://tools/<name>.gd` 运行（两个截图工具要开窗口）；Python 工具在项目根目录用 `python tools/<name>.py` 运行；不需要时整个目录删掉即可，游戏不受影响。 |
| `.vscode/` | VS Code 工作区配置，包括项目级 MCP 配置。 |
| `.gitignore` | 忽略引擎生成物（`.godot/` 等）与**本机私有标识**（`.main_operator`）。**不要把 `.godot/` 提交进仓库**——它是各机器各自生成的导入/编辑器缓存；**`.main_operator` 同理，它是身份标识、不是工程内容**。 |
| `.main_operator` | **本机私有、不上传**（已进 `.gitignore`，各机器各自一份、**目录树里没有它**）：文件存在即表示**当前工作区属于 main 分支操作者**。存在 → 决策写 `99_decisions.md`；不存在、或当前不在 `main` → 决策只写 [`98_branch_decisions.md`](98_branch_decisions.md)。换人 / 换机器时删掉即可，下次会重新询问。**判断结果不写进任何上传的文件。** |
| `agents.md` | 仓库根的**工作流前导**：约束「AI 协作者怎么做事」（先读 Bible、跨模块先确认范围、命名与数值规矩等），不写设计内容。面向**人**的接手说明是 [`../handoff.md`](../handoff.md)。 |
| `readme.md` | 仓库根的**版本时间戳**：整份文件只有一行 `版本：yyyy年mm月dd日 hh:mm`。**只在推送（上传）时改成推送那一刻的时间**，日常改动与合并都不动它。 |
| `export_presets.cfg` | Windows 发布导出预设（`Windows Desktop`，x86_64，`export_filter="all_resources"`，`exclude_filter` 排除 docs / tests / tools / .plan-mode / readme / 启动游戏.bat / export_templates）；发布导出的目标目录在工程外 `D:\Program Files (x86)\godot\山海伏魔录打包\`，只留 exe + pck（决策 #327）。 |
| `.godot/` | Godot 自动生成的缓存/导入数据（`.ctex` / `.oggvorbisstr` / `*.md5` 等）；不手动编辑或提交生成内容，除非项目另有约定。**纯派生、可整体删除后自动重建**；仓库变大或交接、打包之前可先删它（决策 #253）。 |
| `.venv/` | **已删除**（2026-12-08，决策 #253）。原是本机 Python 3.13 虚拟环境（10.55 MB / 869 个文件），未入库、工程内零引用；需要时用 `python -m venv .venv` 重建。 |
| `待加入/`、`已加入/` | **已迁出工程**（2026-12-08，决策 #253），现位于工程外的 `..\山海伏魔录_素材原件\`。接素材时从 `待加入/` 复制到 `assets/` 对应子目录，不要往工程里堆；已接入的原稿移入同目录下的 `已加入/`（按原相对路径，伴随 `.import` 一并移动），未接入素材继续留在 `待加入/`。截至 2026-12-26（本轮接入 8 张秘技图标 + 2 张海报后）：待加入剩余 19 个未接入非导入文件，已加入 160 个；图集类素材归档在 `已加入/图集/秘技图`、`已加入/图集/网瘾少年图稿设计` 与 `已加入/秘技图标`，本轮两张海报归档在 `已加入/` 根目录。该路径仍在 `.gitignore` 里。 |

## 文件组织规则

- 新场景放在 `scenes/`；行为脚本放在 `scripts/`；资源按用途放入相应资源目录。
- 贴图文件放在 `assets/textures/` 下与用途对应的子目录里，由 `data/` 下的配置资源以 `Texture2D` 引用，不在代码里生成贴图；换素材只需替换 PNG 或改配置引用，不改脚本。**移动贴图会同时打断配置资源里的 `path=` 和 `.import` 旁文件的 `source_file=`**（共两处），必须在编辑器内用 FileSystem 面板移动、或移动后同步修正这两处引用，否则整个资源加载失败。清单与替换步骤见 [`11_assets.md`](11_assets.md)。
- 不把可调数值、界面文案或贴图路径硬编码进脚本；其权威定义放在 `data/` 的配置资源里，命名按 [`08_naming.md`](08_naming.md)。
- 新增目录前先检查是否已有承担相同职责的目录，避免出现 `data`、`config` 等重复配置源。
- 删除或移动脚本/资源前，先搜索 `.tscn`、`.tres`、代码与配置中的引用，并保留必要 UID/资源映射。
- Bible 文件新增、改名或职责变化后，必须同步更新 [`_index.md`](_index.md) 的文件索引和速查表。
- **文本文件一律 LF**：仓库根 `.gitattributes` 固定 `* text=auto eol=lf`，图片 / 音频 / 字体等二进制资源标为 `binary`、不做行尾转换（决策 #142）；**不要依赖个人的 `core.autocrlf` 设置**——新文件按 LF 保存，若行尾又变回 CRLF，先确认 `.gitattributes` 是否生效，不要靠改本机 Git 配置绕过。

## 存档目录（决策 #230）

- 运行期持久化统一放 **`user://save/`**（首次启动自动创建）。
- 设置文件：`user://save/settings.cfg`，分区 `audio`（master/music/sfx）、`video`（window_mode/resolution/fps_cap/vsync/fps_position）、`game`（difficulty：easy/normal/hard/hell，默认 normal）、`progress`（tutorial_seen）与 `shanhai_lu`（current_page）。
- 多存档文件：`user://save/saves.json`（决策 #301），`{"version":1,"current":"save_1","saves":[{"id","name","cleared_levels"}]}`；可无限新建，删空自动重建「存档1」；损坏时备份为 `saves.json.corrupt` 并重建。
- 旧版分散在 `user://` 根下的 `audio_settings.cfg`、`video_settings.cfg` 会在启动时自动合并进 `settings.cfg` 并删除。
- 统一入口：autoload **`SaveManager`**（`scripts/save_manager.gd`），提供 `save_dir()`、`settings_path()`、`load_settings()`、`save_settings()`、`get_setting()`、`set_setting()`，以及难度 / 多存档 / 通关解锁接口；测试通过内存覆盖或临时路径隔离，不碰真实存档。
- 开发机实际路径：`%APPDATA%\Godot\app_userdata\山海伏魔录\save\`。

