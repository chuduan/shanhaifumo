extends Control

## 启动主界面：全屏背景贴图加一列由配置驱动的按钮。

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


var _settings_overlay: SettingsOverlay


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

	var inserted_settings := false
	for definition in menu_settings.buttons:
		button_list.add_child(_create_button(definition))
		if not inserted_settings:
			# 图鉴排在设置上方。
			button_list.add_child(_create_text_button("图鉴", "CodexButton", _open_codex))
			button_list.add_child(_create_text_button("设置", "SettingsButton", _open_settings))
			inserted_settings = true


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

## 「设置」按钮：与其它菜单按钮同款（单贴图 + SmartButton 程序化反馈）。
func _create_text_button(text: String, node_name: String, callback: Callable) -> TextureButton:
	var button := SmartButton.new()
	button.name = node_name
	button.texture_normal = menu_settings.button_texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = menu_settings.button_size
	button.pressed.connect(callback)
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", menu_settings.button_font_size)
	label.add_theme_color_override("font_color", menu_settings.button_text_color)
	button.add_child(label)
	return button


func _open_settings() -> void:
	if _settings_overlay == null:
		_settings_overlay = SettingsOverlay.new()
		add_child(_settings_overlay)
	_settings_overlay.open()

## 图鉴入口（决策 #238）：图鉴场景尚未实现，先保留入口并给出提示。
func _open_codex() -> void:
	const CODEX_SCENE_PATH := "res://scenes/Codex.tscn"
	if ResourceLoader.exists(CODEX_SCENE_PATH):
		get_tree().change_scene_to_file(CODEX_SCENE_PATH)
		return
	push_warning("图鉴尚未开放：%s 不存在。" % CODEX_SCENE_PATH)
	_show_codex_hint()


func _show_codex_hint() -> void:
	var layer := get_node_or_null("CodexHint")
	if layer == null:
		layer = Label.new()
		layer.name = "CodexHint"
		layer.text = "图鉴尚未开放"
		layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		layer.add_theme_font_size_override("font_size", 32)
		layer.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82, 1))
		layer.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		layer.offset_left = -200
		layer.offset_right = 200
		layer.offset_top = -160
		layer.offset_bottom = -110
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	layer.visible = true
	var timer := get_tree().create_timer(1.2)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(layer):
			layer.visible = false)
