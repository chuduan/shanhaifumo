extends SceneTree

## Wanyin 局内验收截图：能量按钮静止、数字角标、提示框居中，卡组按钮换新图标。
## 运行：godot --path <工程> --script res://.plan-mode/wangyin_ui_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run")


func _role_by_id(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _run() -> void:
	var role := _role_by_id("wangyinshaonian")
	assert(role != null)
	var session := root.get_node("RunSession") as GameSession
	assert(session != null)
	session.clear_level()
	session.select_role(role)
	assert(session.save_deck_for_role(role, role.deck_options[0]))

	var scene := load(IN_GAME_SCENE) as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	screen.call("start_battle", role, PackedStringArray(["changyou"]))
	await process_frame
	await process_frame
	await _dismiss_viewer(screen)

	var energy_button := screen.get_node("HUD/HandArea/EnergyButton") as TextureButton
	assert(energy_button != null)
	screen.call("_show_energy_tip", energy_button)
	await process_frame
	await create_timer(0.4).timeout
	await _save_full("visual_wangyin_energy_tip.png")
	await _save_crop("visual_wangyin_hud_crop.png", Rect2i(150, 790, 450, 290))
	await _save_crop("visual_wangyin_deck_button.png", Rect2i(1640, 0, 280, 120))
	screen.queue_free()
	await process_frame
	quit(0)


func _dismiss_viewer(screen: Control) -> void:
	var viewer = screen.get("_card_viewer")
	if viewer != null and is_instance_valid(viewer) and viewer.has_method("close"):
		viewer.call("close")
		await process_frame
		await process_frame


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
