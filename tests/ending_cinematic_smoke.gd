extends SceneTree

## 终章结局演出冒烟（决策 #326）：
## - 结局文案 = 单独题头 + 五幕；前四幕配结尾 1–4 图，第五幕黑屏；
## - 每条字幕都有对应旁白，且 AudioManager 里可查到；
## - 演出顺序：题头 → 引子 → 每幕幕名 → 逐行字幕 → 黑屏等「继续」；
## - 不可跳过：Esc 不结束演出；点「继续」才 finished；
## - 局内：打完烛龙（zhulong）后自动起结局覆层。
## 运行：godot --headless --script res://tests/ending_cinematic_smoke.gd

const SETTINGS_PATH := "res://data/ending_settings.tres"
const CINEMATIC_SCRIPT := preload("res://scripts/ending_cinematic.gd")
const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(SETTINGS_PATH) as EndingSettings
	assert(settings != null, "应有 data/ending_settings.tres")
	var audio := root.get_node_or_null("AudioManager")
	assert(audio != null, "应有 AudioManager")

	# ---- 结构：题头 + 引子 + 五幕 ----
	assert(settings.title_text == "山海伏魔录·终章：烛龙映世，贪妄破太平",
		"题头应是原文标题（实际 %s）" % settings.title_text)
	assert(settings.prologue_text.contains("终战落幕，天地肃静"), "引子应是原文括号段")
	assert(settings.title_image != null, "题头需要有结尾 1 图做背景")
	assert(settings.acts.size() == 5, "结局文案一共五幕（实际 %d）" % settings.acts.size())
	var expected_lines := [8, 9, 5, 8, 9]
	for index in settings.acts.size():
		var act: EndingActDefinition = settings.acts[index]
		assert(act != null)
		assert(not act.heading.is_empty(), "第 %d 幕缺少幕名" % (index + 1))
		assert(act.lines.size() == expected_lines[index],
			"第 %d 幕字幕行数应为 %d（实际 %d）" % [index + 1, expected_lines[index], act.lines.size()])
		for line in act.lines:
			assert(not line.strip_edges().is_empty(), "第 %d 幕不应有空字幕" % (index + 1))
		if index < 4:
			assert(act.image != null, "第 %d 幕应有结尾 %d 图" % [index + 1, index + 1])
			assert(act.image.resource_path.ends_with("ending_%d.png" % (index + 1)),
				"第 %d 幕配图应是 ending_%d.png（实际 %s）" % [index + 1, index + 1, act.image.resource_path])
		else:
			assert(act.image == null, "第五幕应是黑屏（不放图）")
	assert(settings.continue_text == "继续", "黑屏上的按钮应叫「继续」")

	# ---- 每条字幕的旁白都登记在 AudioManager 里，且音频可加载 ----
	var narration_ids: Array[String] = [settings.title_narration_id, settings.prologue_narration_id]
	for index in settings.acts.size():
		narration_ids.append(settings.heading_narration_id(index))
		for line_index in settings.acts[index].lines.size():
			narration_ids.append(settings.line_narration_id(index, line_index))
	assert(narration_ids.size() == 2 + 5 + 39, "旁白 id 数量应与字幕条数一致（实际 %d）" % narration_ids.size())
	for narration_id in narration_ids:
		assert(audio.narration_path(narration_id).ends_with("/%s.mp3" % narration_id),
			"旁白 %s 应登记在 NARRATION 里" % narration_id)
		assert(audio.narration_length(narration_id) > 0.0,
			"旁白 %s 的音频应能加载出时长" % narration_id)

	# ---- 演出流程 ----
	var cinematic := CINEMATIC_SCRIPT.new() as EndingCinematic
	root.add_child(cinematic)
	await process_frame
	assert(not cinematic.is_playing(), "未 start 前不应在演")
	cinematic.start()
	await process_frame
	assert(cinematic.is_playing(), "start 后应进入演出")
	assert(cinematic.step_count() == narration_ids.size(), "步骤数应等于旁白数")
	assert(cinematic.current_step_index() == 0)
	assert(cinematic.current_step().get("kind") == "title", "第 1 步应是题头")
	var title_label := cinematic.get_node_or_null("TitleLabel") as Label
	assert(title_label != null and title_label.visible)
	assert(title_label.text == settings.title_text, "题头应显示总标题")
	assert(cinematic.subtitle_text().is_empty(), "题头这一步不显示底部字幕")

	cinematic.call("_advance_step")
	assert(cinematic.current_step().get("kind") == "prologue", "第 2 步应是引子")
	assert(cinematic.subtitle_text() == settings.prologue_text, "引子应以字幕形式显示")
	var subtitle_label := cinematic.get_node_or_null("SubtitleBand/SubtitleLabel") as Label
	assert(subtitle_label != null and subtitle_label.visible, "字幕应显示在下方字幕条里")
	var band := cinematic.get_node_or_null("SubtitleBand") as ColorRect
	assert(band != null and band.visible, "字幕条底板应可见")
	assert(band.anchor_top == 1.0 and band.anchor_bottom == 1.0, "字幕条应锚在屏幕下方")

	# 第 1 幕：幕名 → 第 1 行
	cinematic.call("_advance_step")
	assert(cinematic.current_step().get("kind") == "heading", "引子之后应是第 1 幕幕名")
	var heading_label := cinematic.get_node_or_null("HeadingLabel") as Label
	assert(heading_label != null and heading_label.visible)
	assert(heading_label.text == "【%s】" % settings.acts[0].heading,
		"幕名应显示在画面上方（实际 %s）" % heading_label.text)
	cinematic.call("_advance_step")
	assert(cinematic.current_step().get("kind") == "line", "幕名之后应是第 1 幕正文行")
	assert(cinematic.subtitle_text() == settings.acts[0].lines[0], "第 1 幕第 1 行应以字幕显示")
	var image := cinematic.get_node_or_null("Background") as TextureRect
	assert(image != null and image.texture == settings.acts[0].image, "第 1 幕背景应是 ending_1")

	# 快进到第 5 幕：应是黑屏（无背景图）
	var guard := 0
	while cinematic.current_step().get("kind") != "heading" \
			or cinematic.current_step().get("image") != null:
		cinematic.call("_advance_step")
		guard += 1
		assert(guard < 200, "步进异常")
	# 此时是第 5 幕幕名步骤：背景为空
	assert((cinematic.get_node("Background") as TextureRect).texture == null,
		"第五幕应是黑屏（背景贴图应为 null）")
	assert((cinematic.get_node("Background") as TextureRect).visible == false,
		"第五幕黑屏时不该显示背景图")
	assert(cinematic.current_step().get("heading") == "【%s】" % settings.acts[4].heading)

	# Esc 不能跳过（不可跳过）
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	cinematic.call("_input", esc)
	await process_frame
	assert(cinematic.is_playing(), "按 Esc 不应结束演出（不可跳过）")

	# 走完剩余步骤 → 等继续
	var finished_signals: Array = []
	cinematic.finished.connect(func() -> void: finished_signals.append(true))
	guard = 0
	while not cinematic.is_waiting_for_continue():
		cinematic.call("_advance_step")
		guard += 1
		assert(guard < 200, "步进异常")
	assert(cinematic.is_waiting_for_continue(), "播完应停在黑屏等「继续」")
	var continue_button := cinematic.get_node_or_null("ContinueButton") as Button
	assert(continue_button != null and continue_button.visible, "黑屏上应显示「继续」按钮")
	assert(continue_button.text == settings.continue_text)
	assert(not (cinematic.get_node("Background") as TextureRect).visible, "等继续时保持黑屏")
	# 再按 Esc 也不结束
	cinematic.call("_unhandled_input", esc)
	await process_frame
	assert(finished_signals.is_empty(), "等继续时按 Esc 不应结束")
	continue_button.pressed.emit()
	await process_frame
	assert(finished_signals == [true], "点「继续」后应发出 finished")
	assert(not is_instance_valid(cinematic), "结束后演出覆层应释放")

	# ---- 局内：击败烛龙后自动起结局覆层 ----
	var in_game_settings := load("res://data/in_game_settings.tres") as InGameSettings
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "应有 RunSession")
	assert(session.save_deck_for_role(in_game_settings.character_role,
		TEST_DECK.thunder_deck(10)), "应能把一份完整卡组存进本次运行")
	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	screen.start_battle(in_game_settings.character_role, PackedStringArray(["zhulong"]))
	await process_frame
	var battle := screen.battle() as Battle
	assert(battle != null and battle.has_encounter(), "应先开一场烛龙战")
	battle._finish_combat(Battle.CombatResult.VICTORY)
	await process_frame
	await process_frame
	var ending := screen.get_node_or_null("EndingCinematic") as EndingCinematic
	assert(ending != null, "击败烛龙后应自动创建结局演出覆层")
	assert(ending.is_playing(), "结局覆层应已开始演出")
	assert(ending.step_count() == narration_ids.size(), "局内结局步骤数应一致")
	# 清理
	screen.queue_free()
	await process_frame
	print("ending_cinematic_smoke: test passed")
	quit()
