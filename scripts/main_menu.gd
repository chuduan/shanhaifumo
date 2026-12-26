extends Control

## 启动主界面：全屏背景贴图 + 背景预留带里的按钮。
##
## 主界面**只放「开始游戏」**（决策 #252）；图鉴 / 设置 / 退出游戏都收进 ESC 菜单
## （`scripts/esc_menu.gd`，全局 Autoload，任何场景按 Esc 都能开）。

@export var menu_settings: MenuSettings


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
			_change_to_target_scene(definition)
		MenuButtonDefinition.MenuAction.QUIT:
			_quit_game()
		_:
			push_warning("Menu button \"%s\" has no action." % definition.button_id)


func _change_to_target_scene(definition: MenuButtonDefinition) -> void:
	if definition.target_scene_path.is_empty():
		push_warning("Menu button \"%s\" has no target scene yet." % definition.button_id)
		return
	get_tree().change_scene_to_file(definition.target_scene_path)


func _quit_game() -> void:
	get_tree().quit()
