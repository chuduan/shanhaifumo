extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var err := image.save_png(ProjectSettings.globalize_path("res://.plan-mode/screenshots/fix308_main_menu.png"))
	print("SHOT fix308_main_menu.png err=%d" % err)
	quit(0)
