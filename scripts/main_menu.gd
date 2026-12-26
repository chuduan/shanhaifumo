extends Control

## 启动主界面：全屏背景贴图 + 背景预留带里的按钮。
##
## 主界面**只放「开始游戏」**（决策 #252）；图鉴 / 设置 / 退出游戏都收进 ESC 菜单
## （`scripts/esc_menu.gd`，全局 Autoload，任何场景按 Esc 都能开）。

@export var menu_settings: MenuSettings

## 开场演出（决策 #306）：剧情底色与文字来自山经图鉴的「序章」原文。
const PRELUDE_CONTENT_PATH := "res://data/shanhai_lu_content.tres"
const OPENING_SCRIPT := preload("res://scripts/opening_cinematic.gd")

## 当前正在播放的开场覆层（没有则为 null）。
var _opening: Control


func _ready() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_music("shanjing_ui")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if menu_settings == null:
		push_error("MainMenu requires a MenuSettings resource.")
		return
	_build_background()
	_build_button_list()


func _build_background() -> void:
	var background := TextureRect.new()
	background.name = "Background"
	background.texture = menu_settings.background_texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)


func _build_button_list() -> void:
	# 按钮统一放在背景图下方中央的预留带里（`MenuSettings.button_area_rect`，设计空间坐标）。
	# 主界面只留「开始游戏」；图鉴 / 设置 / 退出游戏都挪进 ESC 菜单（决策 #252）。
	var area := Control.new()
	area.name = "ButtonArea"
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.position = menu_settings.button_area_rect.position
	area.size = menu_settings.button_area_rect.size
	add_child(area)

	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.add_child(center)

	var button_list := VBoxContainer.new()
	button_list.name = "ButtonList"
	button_list.alignment = BoxContainer.ALIGNMENT_CENTER
	button_list.add_theme_constant_override("separation", menu_settings.button_separation)
	center.add_child(button_list)

	var single_button := menu_settings.buttons.size() == 1
	for definition in menu_settings.buttons:
		var button := _create_button(definition)
		if single_button:
			# 只有一个按钮时铺满整个预留带，位置与大小都来自配置，不写死在脚本里。
			button.custom_minimum_size = menu_settings.button_area_rect.size
		button_list.add_child(button)


func _create_button(definition: MenuButtonDefinition) -> TextureButton:
	# 单贴图按钮：悬停 / 按下由 SmartButton 程序化表态，不再需要三态贴图。
	var button := SmartButton.new()
	button.name = definition.button_id
	button.texture_normal = menu_settings.button_texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = menu_settings.button_size
	button.pressed.connect(_on_button_pressed.bind(definition))
	button.add_child(_create_button_label(definition))
	return button


func _create_button_label(definition: MenuButtonDefinition) -> Label:
	# 文字是否由 Label 渲染由 `MenuSettings.button_label_visible` 决定；它必须忽略鼠标，否则会吃掉按钮的点击。
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = definition.text
	label.visible = menu_settings.button_label_visible
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", menu_settings.button_font_size)
	label.add_theme_color_override("font_color", menu_settings.button_text_color)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label


func _on_button_pressed(definition: MenuButtonDefinition) -> void:
	match definition.action:
		MenuButtonDefinition.MenuAction.START_GAME:
			_begin_start_game(definition)
		MenuButtonDefinition.MenuAction.QUIT:
			_quit_game()
		_:
			push_warning("Menu button \"%s\" has no action." % definition.button_id)


## 点击「开始游戏」：从未看过开场、或设置里请求了「下次点击播放」时，先播开场再切场景。
func _begin_start_game(definition: MenuButtonDefinition) -> void:
	if _opening != null and is_instance_valid(_opening):
		return
	if not should_play_opening():
		_change_to_target_scene(definition)
		return
	var content := load(PRELUDE_CONTENT_PATH) as ShanhaiLuContent
	var story := content.preface_text if content != null else ""
	if story.strip_edges().is_empty():
		_change_to_target_scene(definition)
		return
	_opening = OPENING_SCRIPT.new()
	_opening.name = "OpeningCinematic"
	add_child(_opening)
	_opening.finished.connect(_on_opening_finished.bind(definition))
	_opening.start(story)


## 是否该播放开场：设置里请求过「下次点击播放」，或从未看过。
func should_play_opening() -> bool:
	var saves := get_node_or_null("/root/SaveManager")
	if saves == null:
		return false
	if saves.has_method("is_opening_replay_pending") and saves.is_opening_replay_pending():
		return true
	return saves.has_method("is_opening_seen") and not saves.is_opening_seen()


## 开场播完 / 按 Esc 跳过：记「已看过」、清掉待播标记，再进入原目标场景。
func _on_opening_finished(_skipped: bool, definition: MenuButtonDefinition) -> void:
	_opening = null
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null:
		if saves.has_method("mark_opening_seen"):
			saves.mark_opening_seen()
		if saves.has_method("clear_opening_replay"):
			saves.clear_opening_replay()
	_change_to_target_scene(definition)


func _change_to_target_scene(definition: MenuButtonDefinition) -> void:
	if definition.target_scene_path.is_empty():
		push_warning("Menu button \"%s\" has no target scene yet." % definition.button_id)
		return
	get_tree().change_scene_to_file(definition.target_scene_path)


func _quit_game() -> void:
	get_tree().quit()
