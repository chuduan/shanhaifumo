extends SceneTree

## 开场演出冒烟（决策 #306）：
## 首次点击「开始游戏」→ 播放开场（序章字幕 + 旁白）；后续点击不再播放；
## 设置里「播放下次开场」→ 下次点击播放一次；Esc 跳过同样记「已看过」。
## 运行：godot --headless --script res://tests/opening_cinematic_smoke.gd

const OPENING_SCRIPT := preload("res://scripts/opening_cinematic.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var saves := root.get_node_or_null("SaveManager")
	var audio := root.get_node_or_null("AudioManager")
	assert(saves != null, "应有 SaveManager")
	assert(audio != null, "应有 AudioManager")
	# 只用内存覆盖，不碰真实存档。
	saves.set_opening_seen(false)
	saves.set_opening_replay_pending(false)
	saves.set_role_select_tutorial_seen(null)

	# ---- 旁白通道 ----
	assert(audio.narration_path("opening") == "res://assets/audio/voice/opening_narration.mp3",
		"开场旁白资源路径应正确")
	assert(audio.narration_length("opening") > 0.0, "开场旁白音频应可加载且有时长")
	assert(audio.play_narration("opening"), "play_narration 应成功")
	assert(audio.last_narration_id() == "opening", "最近旁白 id 应为 opening")
	audio.stop_narration()
	assert(audio.current_narration_id() == "", "停止后当前旁白 id 应为空")
	assert(not audio.play_narration("missing_narration"), "未知旁白 id 应返回 false")

	# ---- 主菜单：首次点击「开始游戏」→ 播放开场覆层，不直接切场景 ----
	var menu_scene := load("res://scenes/MainMenu.tscn") as PackedScene
	assert(menu_scene != null)
	var menu := menu_scene.instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	assert(menu.has_method("should_play_opening"), "主菜单应提供 should_play_opening()")
	assert(menu.call("should_play_opening"), "从未看过时应播放开场")

	# 用空 target 的按钮定义，避免测试里真的切走场景（空路径只告警）。
	var start_definition := MenuButtonDefinition.new()
	start_definition.button_id = "StartButton"
	start_definition.text = "开始游戏"
	start_definition.action = MenuButtonDefinition.MenuAction.START_GAME
	start_definition.target_scene_path = ""
	menu.call("_begin_start_game", start_definition)
	await process_frame
	await process_frame
	var opening := menu.get_node_or_null("OpeningCinematic")
	assert(opening != null, "点击开始游戏应创建开场覆层")
	assert(opening is Control, "开场覆层应为 Control")
	assert(opening.story_text().strip_edges().length() > 50, "开场字幕应载入序章原文")
	assert(audio.last_narration_id() == "opening", "开场应开始播放旁白")
	assert(opening.is_scrolling(), "开场字幕应进入滚动状态")
	assert(opening.duration_seconds() > 0.0, "开场应有预计时长")

	# 播放中重复点击不应重入
	menu.call("_begin_start_game", start_definition)
	await process_frame
	assert(menu.get_node_or_null("OpeningCinematic") == opening, "播放中重复点击不应重建开场")

	# ---- Esc 跳过 ----
	var skip_result: Array = []
	opening.finished.connect(func(skipped: bool) -> void: skip_result.append(skipped))
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	opening.call("_unhandled_input", esc)
	await process_frame
	await process_frame
	assert(skip_result == [true], "Esc 应跳过开场（实际 %s）" % str(skip_result))
	assert(not is_instance_valid(opening), "跳过后开场覆层应释放")
	assert(audio.current_narration_id() == "", "跳过后旁白应停止")
	assert(saves.is_opening_seen(), "跳过也应记「已看过」")
	assert(not saves.is_opening_replay_pending(), "播完后待播标记应清掉")
	assert(not menu.call("should_play_opening"), "已看过且无待播时不应再播放")

	# ---- 设置里「播放下次开场」→ 只设一次待播 ----
	var overlay := SettingsOverlay.new()
	root.add_child(overlay)
	await process_frame
	var replay_button := overlay.find_child("ReplayOpeningButton", true, false)
	assert(replay_button is Button, "设置页应有「播放下次开场」按钮")
	assert((replay_button as Button).text == "播放下次开场", "按钮文案应正确")
	(replay_button as Button).pressed.emit()
	await process_frame
	assert(saves.is_opening_replay_pending(), "点击按钮应置待播标记")
	assert(saves.is_opening_seen(), "请求重播不应清掉「已看过」")
	assert(menu.call("should_play_opening"), "待播时下次点击应播放")
	var hint := overlay.find_child("OpeningHint", true, false) as Label
	assert(hint != null and hint.text.contains("下次点击"), "应显示已设置的提示")
	overlay.queue_free()

	# ---- 待播：点击播放 → 清标记；again 不播 ----
	menu.call("_begin_start_game", start_definition)
	await process_frame
	await process_frame
	var opening2 := menu.get_node_or_null("OpeningCinematic")
	assert(opening2 != null, "设置重播后点击开始游戏应再次播放开场")
	# 模拟字幕自然滚完（不按 Esc）
	var done_result: Array = []
	opening2.finished.connect(func(skipped: bool) -> void: done_result.append(skipped))
	opening2.call("_on_scroll_finished")
	await process_frame
	await process_frame
	assert(done_result == [false], "滚完应发 finished(false)")
	assert(not saves.is_opening_replay_pending(), "播放后待播标记应清掉")
	assert(not menu.call("should_play_opening"), "播完后不再自动播放")

	# ---- 非自动：已看过 + 无待播 → 点击直接切场景（这里空路径只告警，不建覆层） ----
	menu.call("_begin_start_game", start_definition)
	await process_frame
	assert(menu.get_node_or_null("OpeningCinematic") == null,
		"已看过且无待播时不应创建开场覆层")

	# ---- reset 教程不涉及开场标记 ----
	saves.set_opening_seen(null)
	saves.set_opening_replay_pending(null)
	saves.set_role_select_tutorial_seen(null)
	print("opening_cinematic_smoke: test passed")
	quit()
