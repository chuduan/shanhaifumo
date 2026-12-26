extends SceneTree

## P1 探针（决策 #326）：结局演出各阶段截图。
## 运行：godot --path <工程> --script res://.plan-mode/bugfix326_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const CINEMATIC_SCRIPT := preload("res://scripts/ending_cinematic.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var cinematic := CINEMATIC_SCRIPT.new() as EndingCinematic
	root.add_child(cinematic)
	await process_frame
	cinematic.start()
	await process_frame
	await _shot("fix326_ending_title.png")

	cinematic.call("_advance_step")
	await process_frame
	await _shot("fix326_ending_prologue.png")

	# 第 1 幕标题、第一行
	cinematic.call("_advance_step")
	await process_frame
	await _shot("fix326_ending_act1_heading.png")
	cinematic.call("_advance_step")
	await process_frame
	await _shot("fix326_ending_act1_line1.png")

	# 快进到第 4 幕某行
	var guard := 0
	while guard < 200:
		var step := cinematic.current_step()
		if step.get("kind") == "line" and String(step.get("heading")) == "【烛龙降浊·制衡天道】":
			break
		cinematic.call("_advance_step")
		guard += 1
	await process_frame
	await _shot("fix326_ending_act4_line.png")

	# 快进到第 5 幕（黑屏）
	guard = 0
	while guard < 200:
		var step2 := cinematic.current_step()
		if step2.get("kind") == "line" and String(step2.get("heading")) == "【终章真相·烛龙道白】":
			break
		cinematic.call("_advance_step")
		guard += 1
	await process_frame
	await _shot("fix326_ending_act5_black.png")

	# 走完 → 等继续
	guard = 0
	while not cinematic.is_waiting_for_continue() and guard < 200:
		cinematic.call("_advance_step")
		guard += 1
	await process_frame
	await _shot("fix326_ending_continue.png")
	print("P1 326 DONE steps=%d" % cinematic.step_count())
	quit(0)


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name]))
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(), image.get_height(), error])
