# 变量、函数、节点与文件命名

## 基本格式

遵循 GDScript / Godot 常用命名风格，优先让名字表达职责；新代码不得混用另一种格式。

| 对象 | 约定 | 示例 |
|---|---|---|
| 局部变量、成员变量、导出变量 | `snake_case` | `button_size`、`background_texture` |
| 函数与信号 | `snake_case` | `_build_button_list()`、`menu_built` |
| 私有实现细节 | 名称前缀 `_`，主体仍用 `snake_case` | `_create_button()`、`_quit_game()` |
| 常量 | `UPPER_SNAKE_CASE` | `DEFAULT_BUTTON_WIDTH` |
| 类名、全局类名 | `PascalCase` | `MenuSettings` |
| 场景节点名 | `PascalCase`，含义清晰且稳定 | `MainMenu`、`Background`、`StartButton` |
| 脚本文件名 | `snake_case.gd` | `main_menu.gd`、`menu_settings.gd` |
| 资源文件名 | 使用 `snake_case` 并带正确扩展名 | `menu_settings.tres`、`menu_background.png` |
| 枚举类型/成员 | 类型 `PascalCase`；成员 `UPPER_SNAKE_CASE` | `MenuAction.START_GAME` |

## 规则

- 名称与职责对应；避免无语义缩写、拼音/英文混杂及只表达实现细节的名字。
- 同一概念在节点、属性、信号和文档中使用同一英文词；例如统一用 `Button`，不要混用 `Btn`。
- 导出属性使用 `snake_case`，名称应让 Inspector 使用者理解含义和单位；单位可放入后缀，如 `button_width_px`。
- 信号表达已发生的事件，名称描述事件本身；避免用模糊的 `changed`、`done` 等泛化名称。
- 节点名应稳定，因为 NodePath 会依赖其层级和名称；改名时必须同步场景、脚本与配置引用。
- 缩写只用于业内明确且全项目一致的术语；不要为省字符而牺牲可读性。
- 目录名使用 `snake_case`，例如 `assets/textures/ui_hud/`。
- 界面文案（按钮文字等）属于配置资源，不写死在脚本里；文案用简洁、明确的中文，同一操作在全项目使用一致名称。

## 当前兼容性说明

本工程为新建工程，尚无历史脚本，因此**不存在**旧工程那种 PascalCase 与 snake_case 混用的遗留问题：所有新文件一律按上表执行。若将来确实需要重命名既有文件，必须单独迁移并验证 `.tscn`、`.tres` 与 UID 引用，不能顺手改名。

已按本约定落地的标识：

- 配置字段 `background_texture`、`button_texture_normal`、`button_texture_hover`、`button_texture_pressed`、`button_size`、`button_font_size`、`button_text_color`、`button_separation`、`buttons`、`button_id`、`text`、`action`、`target_scene_path`。
- 函数 `_build_background`、`_build_button_list`、`_create_button`、`_create_button_label`、`_on_button_pressed`、`_change_to_target_scene`、`_quit_game`。
- 节点名 `MainMenu`、`Background`、`Center`、`ButtonList`、`StartButton`、`QuitButton`、`ButtonLabel`。
- 全局类名 `MenuSettings`、`MenuButtonDefinition`；枚举 `MenuAction` 及其成员 `NONE`、`START_GAME`、`QUIT`。
- 地图界面的配置字段 `level_number`、`button_position`、`level_buttons`、`number_font_size`、`number_text_color`；函数 `_build_level_buttons`、`_create_level_button`、`_on_level_button_pressed`；节点名 `MapScreen`、`Level0Button` 至 `Level5Button`；全局类名 `MapSettings`、`LevelButtonDefinition`。
- 地图贴图文件名 `dark_fish_normal.png`/`dark_fish_hover.png`/`dark_fish_pressed.png`（阴鱼三态）、`light_fish_normal.png`/`light_fish_hover.png`/`light_fish_pressed.png`（阳鱼三态）：用**意译**而非拼音（不用 `yin`/`yang`），与 `mountain_map_background.png`、`sea_map_background.png` 同一口径；三态后缀与 `menu_button_*`、`level_button_*` 保持一致。
- 注意：贴图文件名同样受「避免拼音/英文混杂」约束。工程外或临时素材的原文件名（如 `阴阳鱼.png`、`卷轴.png`）不得直接沿用，须先按本约定改名再放进 `assets/textures/` 对应子目录。
- 地图切换相关的配置字段 `scroll_texture_right`、`scroll_texture_left`、`scroll_size`、`scroll_slide_distance`、`scroll_slide_duration`、`dark_fish_texture_normal`、`dark_fish_texture_hover`、`dark_fish_texture_pressed`、`light_fish_texture_normal`、`light_fish_texture_hover`、`light_fish_texture_pressed`、`symbol_size`、`dark_fish_offset_in_symbol`、`light_fish_offset_in_symbol`、`symbol_center`、`fish_open_edge_margin`、`fish_rotation_duration`、`maps`、`map_id`、`entry_fish`；函数 `_build_scrolls`、`_create_scroll`、`_build_fish`、`_create_fish`、`_fish_symbol_position`、`_fish_open_position`、`_apply_closed_layout`、`_apply_open_layout`、`_animate_scrolls_and_fish`、`_animate_half_turn`、`_set_map_content`、`_on_fish_pressed`、`_find_map_index`、`_should_rotate`、`_enter_map`、`_sync_mouse_over`，以及供测试读取的 `is_open`、`get_current_map_index`、`is_animating`；节点名 `Background`、`LevelButtons`、`LeftScroll`、`RightScroll`、`FishGroup`、`FishGroup/DarkFish`、`FishGroup/LightFish`；全局类名 `MapDefinition`（枚举 `EntryFish`，成员 `DARK`、`LIGHT`）与 `MapScreen` 内的枚举 `MapState`（成员 `CLOSED`、`OPEN`）；贴图 `scroll.png`（右卷轴）、`scroll_mirrored.png`（左卷轴，镜像版）。
- 角色选择界面的配置字段 `back_texture_normal`、`back_texture_hover`、`back_texture_pressed`、`prev_texture_*`、`next_texture_*`、`deck_edit_texture_*`、`start_battle_texture_*`、`description_panel_texture`、`role_slot_frame_texture`、`pollution_icon_texture`、`poster_fallback_texture`、`ultimate_normal_modulate`、`ultimate_hover_modulate`、`ultimate_pressed_modulate`、`ultimate_backdrop_texture`、`back_button_position`、`back_button_size`、`prev_button_*`、`next_button_*`、`deck_edit_button_*`、`start_battle_button_*`、`ultimate_button_offset`、`ultimate_button_size`、`description_panel_position`、`description_panel_size`、`slot_size`、`slot_positions`、`slot_unselected_opacity`、`slot_silhouette_margin`、`deck_edit_label_text`、`ultimate_label_text`、`start_battle_label_text`、`button_label_font_size`、`button_label_color`、`name_font_size`、`pollution_max_font_size`、`intro_font_size`、`ability_font_size`、`text_color`、`name_offset`、`pollution_icon_offset`、`pollution_max_offset`、`intro_offset`、`ability_offset`、`pollution_icon_size`、`description_text_wrap_width`、`back_target_scene_path`、`deck_edit_target_scene_path`、`ultimate_target_scene_path`、`start_battle_target_scene_path`、`roles`。
  - 注意 `ultimate_button_offset` 与 `pollution_icon_offset` 等一样是**相对容器（描述面板）左上角的偏移**，不是画布坐标；其余 `*_button_position` 是画布坐标。
- 角色的配置字段 `role_id`、`display_name`、`pollution_max_text`、`draw_count`、`energy_name`、`progress_name`、`starting_energy`、`energy_per_turn`、`progress_per_damage`、`progress_per_energy`、`intro_text`、`ability_text`、`poster_texture`、`silhouette_texture`、`ultimate_texture`、`energy_texture`、`ingame_texture`、`card_frame_texture`；函数 `is_placeholder`。
- 角色选择界面的函数 `_build_background`、`_build_slots`、`_build_description_panel`、`_create_panel_label`、`_build_buttons`、`_create_state_button`、`_add_button_label`、`_refresh`、`_update_slots`、`_update_description`、`_update_ultimate_texture`、`_update_ultimate_modulate`、`_on_prev_pressed`、`_on_next_pressed`、`_on_back_pressed`、`_on_deck_edit_pressed`、`_on_ultimate_pressed`、`_change_to_target`，以及供测试读取的 `get_current_index`、`get_current_role`、`get_slot_opacity`、`select_role`；方法 `RoleSelectSettings.ultimate_color`。
- 角色选择界面的节点名 `RoleSelect`、`Background`、`RoleSlots`、`Slot0`…`Slot2`、`RoleSlots/Slot*/Frame`、`RoleSlots/Slot*/Silhouette`、`DescriptionPanel`、`DescriptionPanel/NameLabel`、`DescriptionPanel/PollutionIcon`、`DescriptionPanel/PollutionMaxLabel`、`DescriptionPanel/IntroLabel`、`DescriptionPanel/AbilityLabel`、`DescriptionPanel/UltimateButton`、`BackButton`、`PrevButton`、`NextButton`、`DeckEditButton`、`StartBattleButton`；全局类名 `RoleSelectSettings`、`RoleDefinition`、`ClickMask`。
- 角色选择界面的贴图名 `back_button_*`、`prev_button_*`、`next_button_*`、`deck_edit_button_*`、`start_battle_button_*`（四类三态，后缀沿用 `*_normal`/`*_hover`/`*_pressed`）、`description_panel.png`、`role_slot_frame.png`、`pollution_icon.png`、`ultimate_button.png`、`role_poster_placeholder.png`。
- 角色专属贴图以 **`role_id` 前缀**命名，后缀表示用途：`yunlan_poster.png`（海报）、`yunlan_cut.png`（剪影）、`yunlan_ultimate.png`（奥义图案）、`yunlan_ingame.png`（局内形象）；`yunlan_energy.png` 同规则（用途见 [`11_assets.md`](11_assets.md)）。`yunlan` 是人名，按专有名词的惯例用拼音，与 `role_id` 一致；用途词仍用意译（不用 `poster` 之外的自造词）。
- 局内界面的标识：配置字段 `background_texture`、`character_texture`、`character_position`、`character_size`、`enemy_texture`、`enemy_position`、`enemy_size`；函数 `show_role`、`_build_background`、`_create_sprite_area`；节点名 `InGame`、`Background`、`Character`、`Enemy`；全局类名 `InGameSettings`；场景 `InGame.tscn`、脚本 `in_game.gd` / `in_game_settings.gd`、配置 `in_game_settings.tres`。
- 敌人的标识：全局类名 `EnemyBehavior`；**`enemies/` 下的文件名（去掉 `.gd`）即敌人名**（小写字母/数字/下划线，例如 `example.gd`、`shanxiao.gd`）；常量 `ENEMY_DIR`；字段 `display_name`、`texture_path`、`intent_names`；方法 `get_enemy_id`、`get_display_name`、`get_texture`、`get_intent`、`on_combat_start`、`on_enemy_turn_start`、`on_enemy_act`、`on_enemy_turn_end`、`load_all`、`load_enemy`、`get_enemy_ids`、`has_enemy`。**敌人名一律用英文小写文件名**，中文名只放在 `display_name` 里（中文/大写文件名在跨平台路径查找上容易出问题）。
- ESC 菜单的标识：Autoload 名 `EscMenu`、场景 `EscMenu.tscn`、脚本 `esc_menu.gd`；配置 `esc_menu_settings.tres` / 全局类名 `EscMenuSettings`；节点名 `EscMenu`、`Dim`、`Panel`、`Panel/Center`、`Panel/Center/ButtonList`、各按钮取自 `button_id`（`ResumeButton`、`MainMenuButton`、`QuitGameButton`）；字段 `dim_color`、`panel_texture`、`panel_size`、`panel_center_offset`、`button_texture_*`、`button_size`、`button_font_size`、`button_text_color`、`button_separation`、`buttons`；方法 `open`、`close`、`is_open`、`panel_position`、`_build`、`_create_button`、`_create_button_label`、`_on_button_pressed`、`_change_to_target_scene`、`_unhandled_input`。
- 卡牌与牌堆的标识：全局类名 `CardDefinition`（卡牌的最小定义）、`CardPile`（**一个**牌堆）、`CardPiles`（**一整套**牌堆，跨堆规则在这里）；`CardDefinition` 字段 `card_id`、`display_name`、`description`、`illustration_texture`；`CardPiles` 字段 `draw_pile`、`discard_pile`、`hand`、`exhaust_pile`；方法 `start_battle`、`draw`、`draw_up_to`、`play_card`、`discard_card`、`exhaust_card`、`discard_hand`、**`end_battle`**、`all_piles`、`get_sizes`；`CardPile` 方法 `add_card`、`add_cards`、`take_random`、`take_card`、`take_at`、`take_all`、`get_cards`、`has_card`、`size`、`is_empty`、`clear`。**四个牌堆的字段名固定为 `draw_pile` / `discard_pile` / `hand` / `exhaust_pile`**（顺序见 `all_piles()`），不要另起别名。
- 卡面资源的路径约定：**卡牌资源** `data/cards/<card_id>.tres`（文件名 = `card_id`）；**卡插画** `assets/textures/cards/<role_id>/<card_id>.png`；**角色外框** `assets/textures/cards/<role_id>/card_frame.png`。
- 卡面的标识：场景 `Card.tscn`、脚本 `card_view.gd` / 全局类名 `CardView`、配置 `card_settings.tres` / 全局类名 `CardSettings`；**节点名固定为 `Frame`、`Illustration`、`Title`、`Description`**（**父节点里的顺序即层级**，见 [`05_ui_hud.md`](05_ui_hud.md) 的「卡面约定」）；`CardSettings` 字段 `card_size`、`default_frame_texture`、`title_rect`、`title_font_size`、`title_color`、`illustration_frame_rect`、`illustration_border_width`、`illustration_placeholder_texture`、`description_rect`、`description_font_size`、`description_color`、`description_alignment`，方法 `get_illustration_rect`；`CardView` 字段 `card_settings`，方法 `show_card`、`apply_layout`。**角色的卡牌外框一律用角色字段 `card_frame_texture`**（按角色统一，见 [`14_roles.md`](14_roles.md)），不要按角色名写分支，也不要另起名字。
- 战斗场景的标识：场景 `InGame.tscn`、脚本 `in_game.gd`、配置 `in_game_settings.tres` / 全局类名 `InGameSettings`；HUD 元素定义 `hud_slot_definition.gd` / 全局类名 `HudSlotDefinition`；脚底贴地的战斗单位 `standing_sprite.gd` / 全局类名 `StandingSprite`。**节点名固定为** `Background`、`Ground`、`Battlefield`、`Battlefield/Player`、`Battlefield/Enemies/Enemy0…N`、`HUD`、`HUD/HUDTopLeft/PollutionBadge`（内含 `Silhouette` / `Icon` / `Value`）、`HUD/HUDTopRight`、`HUD/CardPiles`、`HUD/HandArea`、`HUD/HandArea/Slot0…N`；按钮节点名取自 `HudSlotDefinition.slot_id`（`DeckButton`、`SettingsButton`、`DrawPile`、`DiscardPile`、`ExhaustPile`、`EnergyButton`、`UltimateButton`、`EndTurnButton`），每个按钮下的文字节点固定为 `Label`（元素内部文字）与 `Caption`（下方短标签）。`HudSlotDefinition` 字段 `slot_id`、`group`、`texture_normal/hover/pressed`（角色没有图案时的占位贴图）、`position`、`size`、`label_*`、`caption_*`、`dimmed`、`opens_esc_menu`、**`role_icon`**（枚举 `RoleIcon`：`NONE` / `ULTIMATE` / `ENERGY`，表示这个元素显示**角色的哪个图案**）；`InGameSettings` 字段 `background_texture`、`ground_texture` / `ground_rect`、`character_texture` / `character_foot` / `character_max_size` / **`character_energy_texture` / `character_ultimate_texture`**（能量 / 奥义图案的暂定值）、`enemy_texture` / `enemy_area_rect` / `enemy_max_size` / `enemy_spacing` / `enemy_depth_scale` / `enemy_depth_rise` / `enemy_default_count`、`hand_area_rect` / `hand_slot_texture` / `hand_slot_size` / `hand_slot_gap` / `hand_slot_bottom_margin` / `hand_slot_count`、`pollution_*`、`hud_slots`、`disabled_modulate`、**`hud_icon_hover_modulate` / `hud_icon_pressed_modulate`**，方法 `enemy_layout`、`hand_slot_positions`、`find_hud_slot`；`InGame` 方法 `show_role`、`set_enemies`、`enemy_count`。**注意 `*_foot` 是脚底中心点**，其余坐标都是左上角。
- 菜单动作枚举 `MenuButtonDefinition.MenuAction`：`NONE`、`START_GAME`、`QUIT`、`CLOSE_MENU`、`CHANGE_SCENE`。**新成员只能追加在末尾**——枚举值以整数存进 `.tres`，插在中间会静默改变既有按钮的行为（实测 `menu_settings.tres` 里存的是 `action = 1` / `= 2`）。
- 共用工具 `scripts/click_mask.gd` 的全局类名 `ClickMask`，静态函数 `from_texture`。
