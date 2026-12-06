extends SceneTree

## 主界面冒烟测试：配置资源、场景结构、单贴图按钮与居中竖排布局。
## 运行：godot --headless --script res://tests/main_menu_smoke.gd


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	assert(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/MainMenu.tscn")

	# 启动即全屏（需求：游戏打开时进入全屏模式）。3 = Window.MODE_FULLSCREEN。
	# 全屏下面布仍是设计尺寸 1920×1080（keep），只是周围可能留黑边，见 05_ui_hud.md。
	# 默认窗口启动（0 = Window.MODE_WINDOWED）；全屏由「画面设置」按存档套用（决策 #232）。
	assert(ProjectSettings.get_setting("display/window/size/mode") == 0)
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
	assert(button_list.get_child_count() == settings.buttons.size() + 2)
	var codex_button := button_list.get_child(1) as TextureButton
	var settings_button := button_list.get_child(2) as TextureButton
	assert(codex_button != null and codex_button.name == "CodexButton",
		"主菜单开始游戏下方应依次为「图鉴」「设置」")
	assert(settings_button != null and settings_button.name == "SettingsButton",
		"主菜单「开始游戏」之后应有「设置」按钮")

	# 按钮列整体居中：横纵中心都贴合视口中心。
	var list_center_x := button_list.global_position.x + button_list.size.x * 0.5
	assert(absf(list_center_x - menu.size.x * 0.5) <= 2.0)
	var list_center_y := button_list.global_position.y + button_list.size.y * 0.5
	assert(absf(list_center_y - menu.size.y * 0.5) <= 2.0)

	# 逐项核对配置与场景：单贴图、尺寸、文案与文字样式必须来自配置。
	# 悬停 / 按下改由 SmartButton 程序化表态，按钮不再持有 hover / pressed 贴图（单贴图按钮改造）。
	var previous_bottom := -INF
	for definition in settings.buttons:
		var button := button_list.get_node_or_null(NodePath(definition.button_id)) as TextureButton
		assert(button != null)
		assert(button is SmartButton, "%s 应改成单贴图 SmartButton" % definition.button_id)
		assert(button.texture_normal == settings.button_texture_normal,
			"%s 的普通态贴图应仍是原 Normal" % definition.button_id)
		assert(button.texture_hover == null and button.texture_pressed == null,
			"%s 不该再设悬停 / 按下态贴图" % definition.button_id)
		assert(button.size.is_equal_approx(settings.button_size))
		assert(button.position.y > previous_bottom)
		previous_bottom = button.position.y + button.size.y

		var label := button.get_node_or_null("ButtonLabel") as Label
		assert(label != null)
		assert(label.text == definition.text)
		assert(label.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(label.get_theme_font_size("font_size") == settings.button_font_size)
		assert(label.get_theme_color("font_color") == settings.button_text_color)

	# ---- SmartButton 行为：悬停放大、禁用不放大、pressed 仍可触发（单贴图按钮改造）----
	var probe := SmartButton.new()
	probe.texture_normal = settings.button_texture_normal
	probe.ignore_texture_size = true
	probe.stretch_mode = TextureButton.STRETCH_SCALE
	probe.custom_minimum_size = settings.button_size
	root.add_child(probe)
	await process_frame
	var rest_scale := probe.scale
	probe.mouse_entered.emit()
	await create_timer(probe.hover_duration + 0.1).timeout
	assert(probe.scale.x > rest_scale.x,
		"悬停应放大（实际 %.3f，基准 %.3f）" % [probe.scale.x, rest_scale.x])
	probe.mouse_exited.emit()
	await create_timer(probe.hover_duration + 0.1).timeout
	probe.disabled = true
	await process_frame
	probe.mouse_entered.emit()
	await create_timer(probe.hover_duration + 0.1).timeout
	assert(is_equal_approx(probe.scale.x, rest_scale.x),
		"禁用时悬停不该放大（实际 %.3f，基准 %.3f）" % [probe.scale.x, rest_scale.x])
	var press_count := [0]
	probe.pressed.connect(func() -> void: press_count[0] += 1)
	probe.pressed.emit()
	assert(press_count[0] == 1, "pressed 信号应仍能正常触发")
	probe.queue_free()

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
