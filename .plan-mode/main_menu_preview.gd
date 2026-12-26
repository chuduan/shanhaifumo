extends SceneTree

## 主菜单验收截图：确认新的「开始游戏」按钮贴图与隐藏 ButtonLabel。
## 运行：godot --path <工程> --script res://.plan-mode/main_menu_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := load("res://scenes/MainMenu.tscn") as PackedScene
	assert(scene != null)
	var menu := scene.instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	await _save_full("visual_main_menu_start.png")
	await _save_crop("visual_main_menu_start_crop.png", Rect2i(650, 735, 620, 150))
	menu.queue_free()
	await process_frame
	quit(0)


func _save_image(file_name: String, image: Image) -> void:
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := image.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(),
		image.get_height(), error])


func _save_full(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	await process_frame
	_save_image(file_name, root.get_texture().get_image())


func _save_crop(file_name: String, design_rect: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	await process_frame
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var region := Rect2i(
		Vector2i(roundi(design_rect.position.x * scale),
			roundi(design_rect.position.y * scale)),
		Vector2i(roundi(design_rect.size.x * scale),
			roundi(design_rect.size.y * scale)))
	_save_image(file_name, image.get_region(region))
