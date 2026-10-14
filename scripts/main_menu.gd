extends Control

## 启动主界面：全屏背景贴图加一列由配置驱动的按钮。

@export var menu_settings: MenuSettings


func _ready() -> void:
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
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var button_list := VBoxContainer.new()
	button_list.name = "ButtonList"
	button_list.alignment = BoxContainer.ALIGNMENT_CENTER
	button_list.add_theme_constant_override("separation", menu_settings.button_separation)
	center.add_child(button_list)

	for definition in menu_settings.buttons:
		button_list.add_child(_create_button(definition))


func _create_button(definition: MenuButtonDefinition) -> TextureButton:
	var button := TextureButton.new()
	button.name = definition.button_id
	button.texture_normal = menu_settings.button_texture_normal
	button.texture_hover = menu_settings.button_texture_hover
	button.texture_pressed = menu_settings.button_texture_pressed
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = menu_settings.button_size
	button.pressed.connect(_on_button_pressed.bind(definition))
	button.add_child(_create_button_label(definition))
	return button


func _create_button_label(definition: MenuButtonDefinition) -> Label:
	# 贴图是纯色块、不带字，按钮文字由这个 Label 渲染；它必须忽略鼠标，否则会吃掉按钮的点击。
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = definition.text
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
