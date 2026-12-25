extends SceneTree

## 临时验收工具：真实窗口渲染角色选择与山海录，截图到 .plan-mode/screenshots。
## 运行：godot --path <工程> --script res://.plan-mode/ui_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var saves := root.get_node_or_null("SaveManager")
	if saves != null:
		saves.set_shanhai_lu_page_override(0)

	var role_scene := load("res://scenes/RoleSelect.tscn") as PackedScene
	assert(role_scene != null)
	var screen := role_scene.instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.select_role(1)
	await process_frame
	await process_frame
	await _save("visual_role_select_wuji.png")
	screen.select_role(2)
	await process_frame
	await process_frame
	await _save("visual_role_select_wangyin.png")
	screen.queue_free()
	await process_frame

	var book_scene := load("res://scenes/ShanhaiLu.tscn") as PackedScene
	assert(book_scene != null)
	var book := book_scene.instantiate()
	root.add_child(book)
	await process_frame
	await process_frame
	await _save("visual_shanhai_lu_preface.png")
	if book.page_count() > 2:
		book.next_page()
		await process_frame
		await process_frame
		await _save("visual_shanhai_lu_preface_page2.png")
	book.jump_to_page(book.character_page("wuji"))
	await process_frame
	await process_frame
	await _save("visual_shanhai_lu_character.png")
	quit(0)


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := image.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(), image.get_height(), error])
