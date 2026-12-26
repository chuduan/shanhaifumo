extends SceneTree

## P1 探针（决策 #315）：荧惑改名 + 海报 + 海经地图的钟山极境按钮。
## 运行：godot --path <工程> --script res://.plan-mode/bugfix315_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# ---------- 角色选择：荧惑 ----------
	var settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	var index := -1
	for i in settings.roles.size():
		if settings.roles[i] != null and settings.roles[i].role_id == "wangyinshaonian":
			index = i
	var screen := (load("res://scenes/RoleSelect.tscn") as PackedScene).instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.call("select_role", index)
	await process_frame
	await process_frame
	var role := screen.call("get_current_role") as RoleDefinition
	print("ROLE name=%s poster=%s" % [role.display_name, str(role.poster_texture != null)])
	await _save_full("fix315_yinghuo_role_select.png")

	# ---------- 海经地图 ----------
	var map_screen := (load("res://scenes/MapScreen.tscn") as PackedScene).instantiate() as Control
	root.add_child(map_screen)
	await process_frame
	await process_frame
	await map_screen.call("_enter_map", 1, false)
	await process_frame
	await process_frame
	var button := map_screen.get_node_or_null("LevelButtons/Level5Button") as TextureButton
	assert(button != null, "海经应有 Level5Button")
	var center := button.position + button.size * 0.5
	print("SEA button size=%s center=%s hide_label=%s texture=%s" % [
		str(button.size), str(center),
		str(button.get_node_or_null("ButtonLabel") == null), str(button.texture_normal != null)])
	await _save_full("fix315_zhongshan_sea_map.png")
	print("P1 315 DONE")
	quit(0)


func _save_full(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name]))
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(), image.get_height(), error])
