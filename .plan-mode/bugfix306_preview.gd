extends SceneTree

## P1 验收探针（非 headless，决策 #306）：
## A 开场演出：主菜单点击开始游戏 → 字幕滚动画面 + 旁白在播 → Esc 跳过返回。
## B 角色选择新手教程：教程模式首次进入 → 覆盖层高亮按钮。
## C 奇遇界面：顶部污染值 +「卡组」按钮。
## 运行：godot --path <工程> --script res://.plan-mode/bugfix306_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var saves := root.get_node_or_null("SaveManager")
	var audio := root.get_node_or_null("AudioManager")
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(saves != null and audio != null and session != null)

	# ---------- A 开场演出 ----------
	saves.set_opening_seen(false)
	saves.set_opening_replay_pending(false)
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	await process_frame
	await process_frame
	var definition := MenuButtonDefinition.new()
	definition.button_id = "StartButton"
	definition.text = "开始游戏"
	definition.action = MenuButtonDefinition.MenuAction.START_GAME
	definition.target_scene_path = ""
	menu.call("_begin_start_game", definition)
	await process_frame
	await process_frame
	var opening := menu.get_node_or_null("OpeningCinematic")
	assert(opening != null, "开场覆层应创建")
	await create_timer(2.2).timeout
	await process_frame
	await _save_full("fix306_opening_story.png")
	await create_timer(12.0).timeout
	await process_frame
	await _save_full("fix306_opening_story_mid.png")
	print("A opening playing=%s narration=%s duration=%.1f" % [
		str(opening.call("is_playing")), str(audio.is_narration_playing()),
		opening.call("duration_seconds")])
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	opening.call("_unhandled_input", esc)
	await process_frame
	await process_frame
	print("A after esc seen=%s" % str(saves.is_opening_seen()))
	menu.queue_free()
	await process_frame

	# ---------- B 角色选择新手教程 ----------
	saves.set_role_select_tutorial_seen(false)
	session.tutorial_mode = true
	var role_screen := (load("res://scenes/RoleSelect.tscn") as PackedScene).instantiate() as Control
	root.add_child(role_screen)
	await process_frame
	await process_frame
	assert(role_screen.call("is_role_select_tutorial_showing"), "角色选择教程应显示")
	await _save_full("fix306_role_tutorial_1.png")
	# 推进到第 5 步（卡组编辑）再截图
	for i in 4:
		var overlay := role_screen.get_node_or_null("TutorialOverlay") as TutorialOverlay
		overlay.advance_requested.emit()
		await process_frame
	await _save_full("fix306_role_tutorial_5.png")
	print("B step=%s" % [role_screen.call("current_role_select_tutorial_step").step_id])
	role_screen.queue_free()
	await process_frame
	session.tutorial_mode = false
	saves.set_role_select_tutorial_seen(null)

	# ---------- C 奇遇界面 ----------
	var event := load("res://data/events/lushu.tres") as EventDefinition
	var popup := (load("res://scenes/EventPopup.tscn") as PackedScene).instantiate() as EventPopup
	root.add_child(popup)
	await process_frame
	await process_frame
	popup.present_event(event, 4, 85, 100)
	await process_frame
	await process_frame
	var pollution_label := popup.get_node("PollutionLabel") as Label
	var deck_button := popup.get_node("DeckButton") as Button
	print("C pollution='%s' deck='%s'" % [pollution_label.text, deck_button.text])
	await _save_full("fix306_event_ui.png")
	popup.queue_free()
	await process_frame

	saves.set_opening_seen(null)
	saves.set_opening_replay_pending(null)
	print("P1 306 DONE")
	quit(0)


func _save_full(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := image.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(), image.get_height(), error])
