extends SceneTree

## 主界面冒烟测试（决策 #252）：新背景、**只有一个「开始游戏」**、按钮落在背景预留带内，
## 「山海录 / 设置 / 退出游戏」已从主界面移出（改由 ESC 菜单提供）。
## 运行：godot --headless --script res://tests/main_menu_smoke.gd


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	assert(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/MainMenu.tscn")

	# 启动即全屏（需求：游戏打开时进入全屏模式）。3 = Window.MODE_FULLSCREEN。
	# 默认窗口启动（0 = Window.MODE_WINDOWED）；全屏由「画面设置」按存档套用（决策 #232）。
	assert(ProjectSettings.get_setting("display/window/size/mode") == 0)

	var settings := load("res://data/menu_settings.tres") as MenuSettings
	assert(settings != null)
	assert(settings.buttons.size() == 1,
		"主界面只该有「开始游戏」一个按钮（实际 %d 个）" % settings.buttons.size())
	var start_definition := settings.buttons[0]
	assert(start_definition.button_id == "StartButton")
	assert(start_definition.text == "开始游戏", "按钮文案应改为「开始游戏」")
	assert(start_definition.action == MenuButtonDefinition.MenuAction.START_GAME)
	assert(start_definition.target_scene_path == "res://scenes/MapScreen.tscn")

	# ---- 背景：换成正式美术，不再是 1920×1080 的 10 KB 占位图 ----
	var background_texture := settings.background_texture
	assert(background_texture != null, "缺少主界面背景")
	assert(background_texture.get_width() >= 1600,
		"背景应是正式美术（宽度应 ≥1600，实际 %d）" % background_texture.get_width())
	var ratio := float(background_texture.get_width()) / float(background_texture.get_height())
	assert(absf(ratio - 16.0 / 9.0) <= 0.02,
		"背景宽高比应接近 16:9（实际 %.4f）" % ratio)

	# ---- 预留带：位置与尺寸来自配置，且位于画面下方、水平居中 ----
	var area_rect := settings.button_area_rect
	assert(area_rect.size.x > 0.0 and area_rect.size.y > 0.0, "预留带不能是空矩形")
	assert(area_rect.size == Vector2(436, 146),
		"开始游戏按钮换成新贴图后应为 436×146（实际 %s）" % str(area_rect.size))
	assert(is_equal_approx(area_rect.get_center().y, 852.0),
		"按钮加高后应保持中心 y=852（实际 %.1f）" % area_rect.get_center().y)
	assert(absf(area_rect.get_center().x - 960.0) <= 30.0,
		"预留带应大致居中于 1920 设计空间（背景美术里那块横匾本身略偏右，实测中心 969，故留 30px 容差；实际中心 x=%.1f）"
		% area_rect.get_center().x)
	assert(area_rect.position.y > 1080.0 * 0.6,
		"预留带应在画面下方（实际 y=%.1f）" % area_rect.position.y)
	assert(area_rect.end.y <= 1080.0, "预留带不该超出画面底部")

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

	# ---- 结构：ButtonArea（配置矩形）→ Center → ButtonList ----
	var area := menu.get_node_or_null("ButtonArea") as Control
	assert(area != null, "缺少按钮区域 ButtonArea")
	assert(area.position == area_rect.position and area.size == area_rect.size,
		"ButtonArea 的位置与尺寸应取自配置（实际 %s / %s）" % [area.position, area.size])
	var button_list := menu.get_node_or_null("ButtonArea/Center/ButtonList") as VBoxContainer
	assert(button_list != null, "缺少按钮列")
	assert(button_list.get_child_count() == 1,
		"按钮列应只有「开始游戏」（实际 %d 个）" % button_list.get_child_count())

	# ---- 其余入口已挪走：主界面不该再有 山海录 / 设置 / 退出游戏 ----
	assert(button_list.get_node_or_null("ShanhaiLuButton") == null, "主界面不该再有「山海录」")
	assert(button_list.get_node_or_null("SettingsButton") == null, "主界面不该再有「设置」")
	assert(button_list.get_node_or_null("QuitButton") == null, "主界面不该再有「退出游戏」")

	# ---- 按钮本身：单贴图 SmartButton、铺满预留带、文字来自配置 ----
	var start_button := button_list.get_node_or_null("StartButton") as TextureButton
	assert(start_button != null, "缺少「开始游戏」按钮")
	assert(start_button is SmartButton, "「开始游戏」应是单贴图 SmartButton")
	assert(start_button.texture_normal == settings.button_texture_normal)
	assert(settings.button_texture_normal != null)
	assert(settings.button_texture_normal.get_size() == Vector2(384, 129),
		"开始按钮应使用 384×129 的新贴图（实际 %s）" % str(settings.button_texture_normal.get_size()))
	assert(not settings.button_label_visible,
		"开始按钮文字已烘焙进贴图，应关闭 ButtonLabel 显示")
	assert(start_button.texture_hover == null and start_button.texture_pressed == null,
		"不该再设悬停 / 按下态贴图（由 SmartButton 程序化表态）")
	assert(start_button.size.is_equal_approx(area_rect.size),
		"单个按钮应铺满预留带（按钮 %s，预留带 %s）" % [start_button.size, area_rect.size])
	assert(start_button.global_position.is_equal_approx(area_rect.position),
		"按钮应正好落在预留带位置（实际 %s，期望 %s）" % [
			start_button.global_position, area_rect.position])

	var label := start_button.get_node_or_null("ButtonLabel") as Label
	assert(label != null)
	assert(label.text == "开始游戏")
	assert(not label.visible, "ButtonLabel 应隐藏，避免与贴图内「开始游戏」重复")
	assert(label.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(label.get_theme_font_size("font_size") == settings.button_font_size)
	assert(label.get_theme_color("font_color") == settings.button_text_color)

	# ---- SmartButton 行为：悬停放大、禁用不放大、pressed 仍可触发 ----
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

	# 「开始游戏」必须跳到地图界面（局外流程的第二步）。
	# 已看过开场（或没有开场标记覆盖）时直接切场景；首次播放由 opening_cinematic_smoke 覆盖（决策 #306）。
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "应注册 SaveManager")
	saves.set_opening_seen(true)
	saves.set_opening_replay_pending(false)
	start_button.pressed.emit()
	await process_frame
	await process_frame
	assert(root.get_node_or_null("MainMenu") == null)
	assert(current_scene != null)
	assert(current_scene.name == "MapScreen")
	saves.set_opening_seen(null)
	saves.set_opening_replay_pending(null)

	print("Main menu smoke test passed.")
	quit()