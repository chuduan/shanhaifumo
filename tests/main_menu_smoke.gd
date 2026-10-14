extends SceneTree

## 主界面冒烟测试：配置资源、场景结构、按钮三态贴图与居中竖排布局。
## 运行：godot --headless --script res://tests/main_menu_smoke.gd


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	assert(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/MainMenu.tscn")

	# 启动即全屏（需求：游戏打开时进入全屏模式）。3 = Window.MODE_FULLSCREEN。
	# 全屏下面布仍是设计尺寸 1920×1080（keep），只是周围可能留黑边，见 05_ui_hud.md。
	assert(ProjectSettings.get_setting("display/window/size/mode") == 3)

	var settings := load("res://data/menu_settings.tres") as MenuSettings
	assert(settings != null)
	assert(settings.buttons.size() == 2)
	assert(settings.buttons[0].button_id == "StartButton")
	assert(settings.buttons[0].action == MenuButtonDefinition.MenuAction.START_GAME)
	assert(settings.buttons[0].target_scene_path == "res://scenes/MapScreen.tscn")
	assert(settings.buttons[1].button_id == "QuitButton")
	assert(settings.buttons[1].action == MenuButtonDefinition.MenuAction.QUIT)

	var menu_scene := load("res://scenes/MainMenu.tscn") as PackedScene
	assert(menu_scene != null)
	var menu := menu_scene.instantiate()
	assert(menu.name == "MainMenu")
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame

	var background := menu.get_node_or_null("Background") as TextureRect
	assert(background != null)
	assert(background.texture == settings.background_texture)
	assert(background.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	var button_list := menu.get_node_or_null("Center/ButtonList") as VBoxContainer
	assert(button_list != null)
	assert(button_list.get_child_count() == settings.buttons.size())

	# 按钮列整体居中：横纵中心都贴合视口中心。
	var list_center_x := button_list.global_position.x + button_list.size.x * 0.5
	assert(absf(list_center_x - menu.size.x * 0.5) <= 2.0)
	var list_center_y := button_list.global_position.y + button_list.size.y * 0.5
	assert(absf(list_center_y - menu.size.y * 0.5) <= 2.0)

	# 逐项核对配置与场景：贴图三态、尺寸、文案与文字样式必须来自配置。
	var previous_bottom := -INF
	for definition in settings.buttons:
		var button := button_list.get_node_or_null(NodePath(definition.button_id)) as TextureButton
		assert(button != null)
		assert(button.texture_normal == settings.button_texture_normal)
		assert(button.texture_hover == settings.button_texture_hover)
		assert(button.texture_pressed == settings.button_texture_pressed)
		assert(button.size.is_equal_approx(settings.button_size))
		assert(button.position.y > previous_bottom)
		previous_bottom = button.position.y + button.size.y

		var label := button.get_node_or_null("ButtonLabel") as Label
		assert(label != null)
		assert(label.text == definition.text)
		assert(label.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(label.get_theme_font_size("font_size") == settings.button_font_size)
		assert(label.get_theme_color("font_color") == settings.button_text_color)

	# 「开始」必须跳到地图界面（局外流程的第二步）。
	var start_button := button_list.get_node_or_null("StartButton") as TextureButton
	assert(start_button != null)
	start_button.pressed.emit()
	await process_frame
	await process_frame
	assert(root.get_node_or_null("MainMenu") == null)
	assert(current_scene != null)
	assert(current_scene.name == "MapScreen")

	print("Main menu smoke test passed.")
	quit()
