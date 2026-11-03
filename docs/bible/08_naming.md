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

## 标识清单

按子系统查找下表；新增或改名时只需在对应子系统、标识类别中维护，不必改写整段清单。

### 主界面与地图界面

| 子系统 / 类别 | 标识与约定 |
|---|---|
| 主界面配置字段 | `background_texture`、`button_texture_normal`、`button_texture_hover`、`button_texture_pressed`、`button_size`、`button_font_size`、`button_text_color`、`button_separation`、`buttons`、`button_id`、`text`、`action`、`target_scene_path` |
| 主界面函数、节点 | 函数：`_build_background`、`_build_button_list`、`_create_button`、`_create_button_label`、`_on_button_pressed`、`_change_to_target_scene`、`_quit_game`。节点：`MainMenu`、`Background`、`Center`、`ButtonList`、`StartButton`、`QuitButton`、`ButtonLabel` |
| 主界面类型 | 全局类 `MenuSettings`、`MenuButtonDefinition`；枚举 `MenuAction`，成员 `NONE`、`START_GAME`、`QUIT` |
| 地图配置与函数 | 字段：`level_number`、`button_position`、`level_buttons`、`encounters`（`LevelButtonDefinition`；每项为 `LevelEncounterDefinition`）、`number_font_size`、`number_text_color`。函数：`_build_level_buttons`、`_create_level_button`、`_on_level_button_pressed` |
| 地图节点与类型 | 节点：`MapScreen`、`Level0Button` 至 `Level5Button`。全局类：`MapSettings`、`LevelButtonDefinition` |
| 地图贴图 | `dark_fish_normal.png` / `dark_fish_hover.png` / `dark_fish_pressed.png`（阴鱼三态）；`light_fish_normal.png` / `light_fish_hover.png` / `light_fish_pressed.png`（阳鱼三态）。用**意译**而非拼音（不用 `yin` / `yang`），与 `mountain_map_background.png`、`sea_map_background.png` 同一口径；三态后缀与 `menu_button_*`、`level_button_*` 保持一致 |
| 地图切换配置 | `scroll_axle_texture`、`scroll_desk_texture`、`scroll_slide_duration`、`dark_fish_texture_normal`、`dark_fish_texture_hover`、`dark_fish_texture_pressed`、`light_fish_texture_normal`、`light_fish_texture_hover`、`light_fish_texture_pressed`、`symbol_size`、`dark_fish_offset_in_symbol`、`light_fish_offset_in_symbol`、`symbol_center`、`fish_open_edge_margin`、`fish_rotation_duration`、`maps`、`map_id`、`entry_fish` |
| 地图切换函数与节点 | 函数：`_build_scrolls`、`_create_scroll`、`_create_scroll_piece`、`_build_fish`、`_create_fish`、`_fish_symbol_position`、`_fish_open_position`、`_apply_closed_layout`、`_apply_open_layout`、`_animate_scrolls_and_fish`、`_animate_half_turn`、`_set_map_content`、`_on_fish_pressed`、`_find_map_index`、`_should_rotate`、`_enter_map`、`_sync_mouse_over`。`MapSettings` 尺寸方法：`get_axle_size`、`get_desk_size`、`get_scroll_size`、`get_scroll_slide_distance`。供测试读取：`is_open`、`get_current_map_index`、`is_animating`。节点：`Background`、`LevelButtons`、`LeftScroll`、`RightScroll`、`LeftScroll/Axle`、`LeftScroll/Desk`、`RightScroll/Axle`、`RightScroll/Desk`、`FishGroup`、`FishGroup/DarkFish`、`FishGroup/LightFish` |
| 地图类型与贴图 | 全局类 `MapDefinition`，枚举 `EntryFish`（`DARK`、`LIGHT`）；`MapScreen` 内枚举 `MapState`（`CLOSED`、`OPEN`）。贴图 `scroll_axle.png`（卷轴轴体）、`scroll_desk.png`（卷轴桌面） |
| 贴图路径规则 | 贴图文件名同样遵循「避免拼音/英文混杂」。工程外或临时素材的原文件名（如 `阴阳鱼.png`、`卷轴.png`）不得直接沿用，须先按本约定改名再放进 `assets/textures/` 对应子目录 |

### 角色选择与角色定义

| 子系统 / 类别 | 标识与约定 |
|---|---|
| 角色选择配置字段 | `back_texture_normal`、`back_texture_hover`、`back_texture_pressed`、`prev_texture_*`、`next_texture_*`、`deck_edit_texture_*`、`start_battle_texture_*`、`description_panel_texture`、`role_slot_frame_texture`、`pollution_icon_texture`、`poster_fallback_texture`、`ultimate_normal_modulate`、`ultimate_hover_modulate`、`ultimate_pressed_modulate`、`ultimate_backdrop_texture`、`back_button_position`、`back_button_size`、`prev_button_*`、`next_button_*`、`deck_edit_button_*`、`start_battle_button_*`、`ultimate_button_offset`、`ultimate_button_size`、`description_panel_position`、`description_panel_size`、`slot_size`、`slot_positions`、`slot_unselected_opacity`、`slot_silhouette_margin`、`deck_edit_label_text`、`ultimate_label_text`、`start_battle_label_text`、`button_label_font_size`、`button_label_color`、`name_font_size`、`pollution_max_font_size`、`intro_font_size`、`ability_font_size`、`text_color`、`name_offset`、`pollution_icon_offset`、`pollution_max_offset`、`intro_offset`、`ability_offset`、`pollution_icon_size`、`description_text_wrap_width`、`back_target_scene_path`、`deck_edit_target_scene_path`、`ultimate_target_scene_path`、`start_battle_target_scene_path`、`roles` |
| 角色选择配置坐标 | `ultimate_button_offset` 与 `pollution_icon_offset` 等一样是**相对容器（描述面板）左上角的偏移**，不是画布坐标；其余 `*_button_position` 是画布坐标 |
| 角色选择函数 | `_build_background`、`_build_slots`、`_build_description_panel`、`_create_panel_label`、`_build_buttons`、`_create_state_button`、`_add_button_label`、`_refresh`、`_update_slots`、`_update_description`、`_update_ultimate_texture`、`_update_ultimate_modulate`、`_ultimate_tooltip`、`_on_prev_pressed`、`_on_next_pressed`、`_on_back_pressed`、`_on_deck_edit_pressed`、`_on_ultimate_pressed`、`_change_to_target`；测试读取：`get_current_index`、`get_current_role`、`get_slot_opacity`、`select_role`；方法 `RoleSelectSettings.ultimate_color` |
| 角色选择节点与类型 | 节点：`RoleSelect`、`Background`、`RoleSlots`、`Slot0`…`Slot2`、`RoleSlots/Slot*/Frame`、`RoleSlots/Slot*/Silhouette`、`DescriptionPanel`、`DescriptionPanel/NameLabel`、`DescriptionPanel/PollutionIcon`、`DescriptionPanel/PollutionMaxLabel`、`DescriptionPanel/IntroLabel`、`DescriptionPanel/AbilityLabel`、`DescriptionPanel/UltimateButton`、`BackButton`、`PrevButton`、`NextButton`、`DeckEditButton`、`StartBattleButton`。全局类：`RoleSelectSettings`、`RoleDefinition`、`ClickMask` |
| 角色选择贴图 | `back_button_*`、`prev_button_*`、`next_button_*`、`deck_edit_button_*`、`start_battle_button_*`（四类三态，后缀沿用 `*_normal` / `*_hover` / `*_pressed`）、`description_panel.png`、`role_slot_frame.png`、`pollution_icon.png`、`ultimate_button.png`、`role_poster_placeholder.png` |
| 角色字段 | `role_id`、`display_name`、`pollution_max_text`、`pollution_max`、`draw_count`、`energy_name`、`progress_name`、`starting_energy`、`energy_per_turn`、`progress_per_damage`、`progress_per_energy`、`intro_text`、`ability_text`、`poster_texture`、`silhouette_texture`、`ultimate_texture`、`ultimate_name`、`ultimate_description`、`ultimate_temporary_energy_multiplier`、`ultimate_cooldown_rounds`、`energy_texture`、`ingame_texture`、`card_frame_texture`；函数 `is_placeholder` |
| 角色专属贴图 | 以 `role_id` 为前缀命名，后缀表示用途：`yunlan_poster.png`（海报）、`yunlan_cut.png`（剪影）、`yunlan_ultimate.png`（奥义图案）、`yunlan_ingame.png`（局内形象）、`yunlan_energy.png`（能量图案；用途见 [`11_assets.md`](11_assets.md)）。`yunlan` 是人名，按专有名词惯例用拼音，与 `role_id` 一致；用途词仍用意译 |

### 局内界面、战斗与卡牌

| 子系统 / 类别 | 标识与约定 |
|---|---|
| 局内界面基础标识 | `InGame.tscn`、`in_game.gd`、`in_game_settings.gd`、`in_game_settings.tres`；全局类 `InGameSettings`。节点：`InGame`、`Background`、`Character`、`Enemy`。方法：`show_role`、`_build_background`、`_create_sprite_area` |
| HUD 定义 | 脚本 `hud_slot_definition.gd` / 全局类 `HudSlotDefinition`；字段 `slot_id`、`group`、`texture_normal` / `texture_hover` / `texture_pressed`（角色没有图案时的占位贴图）、`position`、`size`、`label_*`、`caption_*`、`dimmed`、`opens_esc_menu`、`role_icon`（枚举 `RoleIcon`：`NONE` / `ULTIMATE` / `ENERGY`，声明元素显示哪个角色图案） |
| 局内配置字段：背景与单位 | `background_texture`、`ground_texture` / `ground_rect`、`character_texture` / `character_foot` / `character_max_size` / `character_energy_texture` / `character_ultimate_texture` / `character_role`、`enemy_texture` / `enemy_area_rect` / `enemy_max_size` / `enemy_spacing` / `enemy_depth_scale` / `enemy_depth_rise` / `enemy_default_count` |
| 局内敌人血条配置字段 | `enemy_health_bar_size` / `enemy_health_bar_gap` / `enemy_health_bar_inset` / `enemy_health_bar_background_color` / `enemy_health_bar_border_color` / `enemy_health_bar_fill_color` / `enemy_health_bar_text_color` / `enemy_health_bar_border_width` / `enemy_health_bar_font_size` |
| 状态与意图图标字段 | `CombatIndicatorDefinition`（`indicator_id` / `display_name` / `description` / `icon_texture` / `category`；枚举 `Category`：`POSITIVE` / `NEGATIVE` / `SPECIAL`）；`InGameSettings` 字段 `status_icon_definitions` / `intent_icon_definitions` / `status_icon_size` / `status_icon_gap` / `player_status_vertical_gap` / `enemy_status_vertical_gap` / `intent_icon_size` / `intent_vertical_gap` / `status_count_font_size` / `intent_count_font_size` / `indicator_count_color` / `indicator_count_outline_color` / `indicator_count_outline_size` |
| 局内配置字段：手牌与 HUD | `hand_area_rect`、`hand_slot_texture`、`hand_slot_size`、`hand_slot_gap`、`hand_slot_bottom_margin`、`hand_slot_count`、`hand_card_scale`、`hand_hover_lift`、`aimed_card_opacity`、`pollution_*`、`hud_slots`、`disabled_modulate`、`hud_icon_hover_modulate`、`hud_icon_pressed_modulate` |
| 局内战斗结果文案 | `turn_end_label_template`、`victory_continue_text`、`victory_return_text`、`defeat_return_text`、`unconfigured_stage_text_template`、`unconfigured_stage_tooltip_text` |
| 局内配置字段：瞄准与能量 | `crosshair_texture`、`crosshair_snap_texture`、`crosshair_size`、`aim_snap_margin`、`aim_release_margin`、`aim_preview_offset`、`aim_preview_font_size`、`aim_preview_color`、`extracted_energy_icon_size`、`extracted_energy_orbit_radius`、`extracted_energy_orbit_speed`、`extracted_energy_flight_duration`、`extracted_energy_transition_duration`、`aimed_card_transition_duration` |
| 局内配置方法与单位 | `enemy_layout`、`hand_slot_positions`、`find_hud_slot`。脚底由 `character_foot` 定位；该字段是**脚底中心点**，其余坐标为左上角 |
| 局内场景节点 | `Background`、`Ground`、`Battlefield`、`Battlefield/Player`、`Battlefield/Enemies/Enemy0…N`（各自含 `Name` 与 `HealthBar/Frame`、`HealthBar/Fill`、`HealthBar/Value`）、`HUD`、`HUD/HUDTopLeft/PollutionBadge`（内含 `Silhouette` / `Icon` / `Value`）、`HUD/HUDTopRight`、`HUD/CardPiles`、`HUD/HandArea`、`HUD/HandArea/HandCard0…N`（真实卡面；未启动战斗时为占位卡槽 `HUD/HandArea/Slot0…N`）、`AimLayer`（内含 `SelectedCardLayer`、`Crosshair`、`DamagePreview`）、`ExtractedEnergyLayer`（在 `AimLayer` 之后且为最上层） |
| HUD 按钮节点 | 按钮名取自 `HudSlotDefinition.slot_id`：`DeckButton`、`SettingsButton`、`EnemyHealthBarButton`、`DrawPile`、`DiscardPile`、`ExhaustPile`、`EnergyButton`、`UltimateButton`、`EndTurnButton`；每个按钮下的文字节点固定为 `Label`（元素内部文字）与 `Caption`（下方短标签） |
| 战斗逻辑类型 | `Battle`（`scripts/battle.gd`，回合阶段机、牌堆、能量、敌人状态与数值结算，**逻辑与界面分离**；常量 `COMBAT_RULES`）、`DeckDefinition`（一个角色的卡组）、`DeckEntryDefinition`（卡 + 张数）、`CardEffectDefinition`（一条卡牌效果） |
| Battle 字段、方法与信号 | 字段 `piles` / `role` / `energy` / `temporary_energy` / `round_number` / `phase` / `total_damage` / `last_damage` / `enemy_states` / `pollution` / `pollution_max` / `player_labor` / `player_weak_turns` / `player_shield` / `player_unload_percent` / `player_attribute_buff_percent` / `pending_energy`；方法 `start` / `play_card` / `begin_aim` / `extract_point` / `cancel_extraction` / `cancel_aim` / `release_aim` / `aimed_card` / `extracted_points` / `aimed_damage` / `damage_of` / `end_turn` / `is_playable` / `can_use_ultimate` / `activate_ultimate` / `hand_size` / `pile_sizes` / `is_victory` / `is_defeat` / `has_encounter` / `enemy_state` / `enemy_intent_action` / `enemy_intent_damage_per_hit` / `enemy_intent_display_value` / `phase_name`；信号 `phase_changed` / `logged` / `hand_changed` / `enemy_states_changed` / `pollution_changed` / `player_status_changed` / `combat_ended`；枚举 `Phase` / `CombatResult`；内部状态 `_encounter_active` / `_combat_result` / `_active_target_index` / `_extracted_temporary_points` / `_extracted_energy_temporary_flags` / `_ultimate_used_round`；战斗结算方法 `_player_turn_start` / `_enemy_turn_end` / `_apply_effect` / `_effect_value` / `_player_damage_after_modifiers` / `_remove_random_player_negative_statuses` / `_player_negative_status_count` / `_apply_enemy_action` / `_gain_labor` / `_damage_enemy` / `_expire_enemy_shields` / `_expire_temporary_energy` / `_check_combat_end` / `_finish_combat` |
| 敌人战斗数据类型 | `EnemyCombatDefinition`（`enemy_id` / `max_health` / `starting_labor_gain` / `actions`；方法 `action_for`）、`EnemyCombatAction`（`intent_name` / `display_name` / `description` / `intent_type` / `intent_value` / `damage_per_hit` / `hit_count` / `labor_gain` / `weak_turns` / `shield_gain` / `shield_expiry` / `required_labor` / `bonus_damage_per_labor` / `clear_labor_after_attack` / `skip_action`；枚举 `IntentType`：`ATTACK` / `DEFENSE` / `BUFF` / `DEBUFF` / `STUN`，`ShieldExpiry`：`NONE` / `AFTER_PLAYER_RESOLVE` / `AFTER_PLAYER_DISCARD`）、`BattleEnemyState`（`behavior` / `definition` / `health` / `shield` / `bleed` / `shield_expiry`；方法 `is_alive`）、`CombatRules`（`energy_per_encounter` / `player_labor_weakness_threshold` / `labor_weakness_duration` / `player_damage_multiplier_while_weak` / `negative_player_status_ids`） |
| 关卡遭遇与局内会话 | `LevelEncounterDefinition`（`stage_number` / `enemy_ids`）；`GameSession`（`selected_map_id` / `selected_level` / `selected_role` / `encounter_index` / `carried_energy` / `_edited_decks`；方法 `select_level` / `select_role` / `deck_for_role` / `save_deck_for_role` / `has_selected_level` / `has_current_encounter` / `current_enemy_ids` / `current_stage_number` / `starting_energy_for_current_encounter` / `record_combat_result` / `clear_level`）；全局节点名 `RunSession` |
| InGame 方法与测试接口 | `show_role` / `start_battle` / `battle` / `finish_battle` / `set_enemies` / `set_enemy_states` / `enemy_count`；常量 `MAP_SCENE` / `ENEMY_HEALTH_BAR_SLOT_ID` / `ULTIMATE_SLOT_ID`；成员 `_enemy_states` / `_completed_stage_number` / `_show_all_enemy_health_bars`；回调 `_on_combat_ended` / `_refresh_enemy_displays` / `_on_enemy_health_bar_button_pressed` / `_on_ultimate_pressed`；血条方法 `_create_enemy_health_bar` / `_refresh_enemy_health_bar` / `_refresh_enemy_health_bar_visibility` / `_enemy_health_bar_content_offset` / `_enemy_health_bar_content_size` / `_enemy_under_pointer` / `_enemy_hovered`；奥义方法 `_connect_ultimate_button` / `_update_energy_button_tooltip` / `_ultimate_tooltip`；供测试与调试：`enemy_at` / `release_aim_on` / `hand_card_count`。`release_aim`（`Battle`）只动规则；`release_aim_on`（`InGame`）是界面壳，会刷新 HUD 与清掉吸附状态。公开测试接口用于无窗口测试；`*_foot` 是脚底中心点，其余坐标是左上角 |
| 手牌、瞄准与提取动画标识 | 函数：`_sync_extracted_energy_views`、`_create_extracted_energy_view`、`_update_extracted_energy_orbit`、`_start_extracted_energy_flight`、`_start_extracted_energy_flight_to`、`_return_aimed_card_to_hand`、`_on_aimed_card_return_finished`、`_energy_orbit_center_global`、`_energy_orbit_position_global`、`_energy_layer_position`、`_energy_button_center_global`、`_animate_extracted_energy_views_to_orbit`、`_tween_energy_icon_to`、`_on_energy_icon_transition_finished`、`_stop_energy_icon_tweens`；成员 `_extracted_energy_layer`、`_extracted_energy_views`、`_flying_energy_views`、`_energy_icon_serial`、`_energy_orbit_angle`、`_preserve_energy_views_during_release`、`_energy_icon_tweens`、`_returning_aimed_card`、`_hovered_card_view`、`_aimed_card_tween` |
| 炁图标节点 | `ExtractedEnergyLayer`、`ExtractedEnergyIcon0…N` |
| 蛊雕条件行动与玩家流血 | `EnemyBehavior`：`conditional_intent_names` / `_pending_conditional_intent` / `queue_conditional_intent`；`EnemyCombatAction`：`player_bleed_gain` / `player_bleed_requires_pollution` / `required_player_bleed` / `heal_per_player_bleed` / `clear_player_bleed` / `self_bleed_reduction`；`Battle`：`player_bleed` / `_gain_player_bleed`；`CombatRules`：`player_bleed_pollution_per_layer` / `enemy_bleed_damage_per_layer` |
| 卡牌与牌堆类型 | `CardDefinition`（卡牌定义）、`DeckDefinition`（卡组，单独保存可选被动卡）、`DeckEntryDefinition`（卡 + 张数）、`CardPile`（**一个**牌堆）、`CardPiles`（**一整套**牌堆，跨堆规则在这里） |
| 卡牌与牌堆字段、方法 | `CardDefinition` 字段 `card_id` / `role_id` / `display_name` / `description` / `illustration_texture` / `effects` / `is_passive` / `target`（枚举 `Target`：`NONE` / `ENEMY`），方法 `needs_target`；`CardEffectDefinition` 字段 `kind`（枚举 `Kind`：`DAMAGE` / `APPLY_BLEED` / `GAIN_ENERGY` / `GAIN_NEXT_TURN_ENERGY` / `REDUCE_POLLUTION` / `GAIN_PLAYER_SHIELD` / `APPLY_UNLOAD` / `REMOVE_PLAYER_WEAK` / `GAIN_TEMPORARY_ENERGY` / `APPLY_PLAYER_ATTRIBUTE_BUFF` / `REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS`）、`amount`、`inject_bonus`、`inject_threshold`、`inject_hits_per_point`；`DeckDefinition` 字段 `deck_id` / `entries` / `passive_card`，方法 `expand` / `total_count`；`CardPiles` 字段 `draw_pile`、`discard_pile`、`hand`、`exhaust_pile`，方法 `start_battle`、`draw`、`draw_up_to`、`play_card`、`discard_card`、`exhaust_card`、`discard_hand`、`end_battle`、`all_piles`、`get_sizes`；`CardPile` 方法 `add_card`、`add_cards`、`take_random`、`take_card`、`take_at`、`take_all`、`get_cards`、`has_card`、`size`、`is_empty`、`clear` |
| 卡组编辑 | 场景 `DeckEditor.tscn`、脚本 / 全局类 `DeckEditor`、配置 `deck_editor_settings.tres` / 全局类 `DeckEditorSettings`；字段 `role_select_scene_path` / `card_scene` / `cards` / `panel_texture` / `selection_mark_texture` / `scroll_track_texture` / `scroll_thumb_normal_texture` / `scroll_thumb_hover_texture` / `scroll_thumb_pressed_texture` / `panel_rect` / `viewport_rect` / `scroll_track_rect` / `selection_label_rect` / `confirm_button_rect` / `cancel_button_rect` / `card_display_size` / `card_scale` / `selection_mark_size` / `selection_mark_inset` / `card_columns` / `card_gap` / `card_row_gap` / `section_header_height` / `section_gap` / `content_top_padding` / `content_bottom_padding` / `scroll_wheel_step` / `scroll_thumb_minimum_height` / `passive_section_text` / `active_section_text` / `selection_count_template` / `confirm_button_text` / `cancel_button_text` / `max_active_selections` / `target_active_card_count` / `filler_card_id` / `section_font_size` / `section_text_color` / `selection_font_size` / `selection_text_color` / `button_font_size` / `button_text_color` / `button_normal_color` / `button_hover_color` / `button_pressed_color` / `button_border_color` / `button_corner_radius` / `button_border_width`；方法 `selected_active_count` / `selected_passive_card` / `get_scroll_offset` / `scroll_to_offset` / `toggle_card` / `build_selected_deck` / `confirm_selection` / `cancel_selection` |
| 卡组编辑节点 | `DeckEditor`、`Panel`、`SelectionCount`、`CardViewport`、`CardContent`、`ScrollTrack`、`TrackTexture`、`ScrollThumb`、`ConfirmButton`、`CancelButton`、动态 `Card0…N` 与其子节点 `SelectionMark` |
| 牌堆字段规则 | 四个牌堆的字段名固定为 `draw_pile` / `discard_pile` / `hand` / `exhaust_pile`（顺序见 `all_piles()`），不要另起别名 |
| 卡面组件标识 | 场景 `Card.tscn`、脚本 `card_view.gd` / 全局类 `CardView`、配置 `card_settings.tres` / 全局类 `CardSettings`；节点固定为 `Frame`、`Illustration`、`Title`、`Description`（父节点里的顺序即层级，见 [`05_ui_hud/card.md`](05_ui_hud/card.md)）；`CardSettings` 字段 `card_size`、`default_frame_texture`、`title_rect`、`title_font_size`、`title_color`、`illustration_frame_rect`、`illustration_border_width`、`illustration_placeholder_texture`、`description_rect`、`description_font_size`、`description_color`、`description_alignment`，方法 `get_illustration_rect`；`CardView` 字段 `card_settings`，方法 `show_card`、`apply_layout` |
| 卡牌资源路径 | 卡牌资源 `data/cards/<card_id>.tres`（文件名 = `card_id`）；卡插画 `assets/textures/cards/<role_id>/<card_id>.png`；角色外框 `assets/textures/cards/<role_id>/card_frame.png`；卡组 `data/decks/<role_id>.tres`；角色定义 `data/roles/<role_id>.tres` |
| 角色卡面规则 | 角色的卡牌外框一律用角色字段 `card_frame_texture`（按角色统一，见 [`14_roles.md`](14_roles.md)），不要按角色名写分支，也不要另起名字 |

### 敌人、菜单与共用工具

| 子系统 / 类别 | 标识与约定 |
|---|---|
| 敌人 | 全局类 `EnemyBehavior`；`enemies/` 下的文件名（去掉 `.gd`）即敌人 ID，使用小写字母 / 数字 / 下划线，例如 `example.gd`、`shanxiao.gd`；常量 `ENEMY_DIR`；字段 `display_name`、`texture_path`、`intent_names`；方法 `get_enemy_id`、`get_display_name`、`get_texture`、`get_intent`、`get_combat_definition`、`on_combat_start`、`prepare_enemy_intent`、`on_enemy_act`、`on_enemy_turn_end`；意图在玩家回合开始时预选，行动仍在敌人行动阶段执行；加载方法 `load_all`、`load_enemy`、`get_enemy_ids`、`has_enemy`。敌人名一律用英文小写文件名，中文名只放在 `display_name` 里（中文 / 大写文件名在跨平台路径查找上容易出问题） |
| ESC 菜单类型与文件 | Autoload 名 `EscMenu`、场景 `EscMenu.tscn`、脚本 `esc_menu.gd`；配置 `esc_menu_settings.tres` / 全局类 `EscMenuSettings` |
| ESC 菜单节点、字段、方法 | 节点 `EscMenu`、`Dim`、`Panel`、`Panel/Center`、`Panel/Center/ButtonList`、各按钮取自 `button_id`（`ResumeButton`、`MainMenuButton`、`QuitGameButton`）；字段 `dim_color`、`panel_texture`、`panel_size`、`panel_center_offset`、`button_texture_*`、`button_size`、`button_font_size`、`button_text_color`、`button_separation`、`buttons`；方法 `open`、`close`、`is_open`、`panel_position`、`_build`、`_create_button`、`_create_button_label`、`_on_button_pressed`、`_change_to_target_scene`、`_unhandled_input` |
| 枚举追加规则 | `MenuButtonDefinition.MenuAction` 成员为 `NONE`、`START_GAME`、`QUIT`、`CLOSE_MENU`、`CHANGE_SCENE`。新成员只能追加在末尾——枚举值以整数存进 `.tres`，插在中间会静默改变既有按钮行为（实测 `menu_settings.tres` 中存的是 `action = 1` / `= 2`） |
| 共用点击掩码工具 | `scripts/click_mask.gd` 的全局类 `ClickMask`，静态函数 `from_texture` |
