extends SceneTree

## 视觉探针（决策 #308）：角色选择界面的司南 + 局内徽章司南（0 / 25 / 50 / 100 污染）。
## 运行：godot --path <工程> --script res://.plan-mode/bugfix308_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var role_settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	var yunlan: RoleDefinition
	for role in role_settings.roles:
		if role != null and role.role_id == "yunlan":
			yunlan = role
	assert(yunlan != null)
	var session := root.get_node("RunSession") as GameSession
	session.select_role(yunlan)
	var screen := (load("res://scenes/RoleSelect.tscn") as PackedScene).instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	await process_frame
	await _save_full("fix308_role_select_sinan.png")
	var icon := screen.get_node_or_null("DescriptionPanel/PollutionIcon") as SinanCompass
	assert(icon != null, "角色选择应有司南")
	print("ROLE sinan size=%s auto=%s angle=%.1f" % [
		str(icon.size), str(icon.is_auto_spinning()), icon.handle_angle_degrees()])
	screen.queue_free()
	await process_frame

	# 局内：四个污染档位分别截图
	for ratio in [0.0, 0.25, 0.5, 1.0]:
		var in_game := (load("res://scenes/InGame.tscn") as PackedScene).instantiate() as Control
		root.add_child(in_game)
		await process_frame
		await process_frame
		var battle: Battle = in_game.call("battle")
		var sinan := in_game.get_node_or_null("HUD/HUDTopLeft/PollutionBadge/Sinan") as SinanCompass
		assert(sinan != null, "局内应有司南")
		battle.pollution = int(ratio * 100)
		in_game.call("_refresh_pollution_value")
		await process_frame
		await process_frame
		await _save_crop("fix308_badge_%d.png" % int(ratio * 100), Rect2i(0, 0, 520, 220))
		print("BATTLE ratio=%.2f angle=%.1f" % [ratio, sinan.handle_angle_degrees()])
		in_game.queue_free()
		await process_frame
	print("P1 308 DONE")
	quit(0)


func _save_full(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name]))
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(), image.get_height(), error])


func _save_crop(file_name: String, design_rect: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var region := Rect2i(
		Vector2i(roundi(design_rect.position.x * scale), roundi(design_rect.position.y * scale)),
		Vector2i(roundi(design_rect.size.x * scale), roundi(design_rect.size.y * scale)))
	var cropped := image.get_region(region)
	var error := cropped.save_png(ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name]))
	print("CROP %s %dx%d err=%d" % [file_name, cropped.get_width(), cropped.get_height(), error])
