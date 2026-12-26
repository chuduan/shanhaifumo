extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	await process_frame
	var opening: Control = (load("res://scripts/opening_cinematic.gd") as Script).new()
	menu.add_child(opening)
	opening.start("上古时期，天地有灵，山海异兽并存。有些异兽能为大旱之地带来雨水，滋养庄稼。")
	await process_frame
	var hint := opening.get_node("SkipHint") as Label
	print("T0 hint rect=", hint.get_global_rect(), " parent size=", opening.size)
	await create_timer(3.0).timeout
	print("T3 hint rect=", hint.get_global_rect(), " story y=", (opening.get_node("ScrollClip/StoryText") as Control).position.y)
	quit(0)
