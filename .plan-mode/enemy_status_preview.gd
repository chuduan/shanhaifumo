extends SceneTree

## 敌人状态层级验收截图：让一张悬浮手牌覆盖敌人状态图标，确认状态仍在最上层。
## 运行：godot --path <工程> --script res://.plan-mode/enemy_status_preview.gd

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
	screen.call("start_battle", role, PackedStringArray(["changyou", "huaihuai"]))
	await process_frame
	await process_frame
	var battle := screen.call("battle") as Battle
	battle.enemy_state(0).shield = 16
	battle.enemy_state(0).bleed = 4
	battle.enemy_state(0).burn = 3
	screen.call("_refresh_enemy_displays")
	await process_frame

	var health_button := screen.get_node(
		"HUD/HUDTopRight/EnemyHealthBarButton") as TextureButton
	assert(health_button != null)
	health_button.set_pressed_no_signal(true)
	health_button.pressed.emit()
	await process_frame
	screen.call("_refresh_enemy_displays")
	await process_frame

	var enemy := screen.get_node_or_null("Battlefield/Enemies/Enemy0") as Control
	assert(enemy != null)
	var status_icons := enemy.get_node("StatusIcons") as Control
	assert(status_icons != null and status_icons.visible)
	var hand_area := screen.get_node("HUD/HandArea") as Control
	var card: CardView = null
	for child in hand_area.get_children():
		if child is CardView and (child as CardView).visible:
			card = child
			break
	assert(card != null, "需要至少一张可见手牌做遮挡验证")
	# 模拟悬浮手牌：卡面顶边对齐状态图标，并把 z_index 提到手牌悬浮层 1。
	# 这样只让状态图标压在卡面上，血条仍留在上方可见。
	var visual_size := card.size * card.scale
	card.global_position = Vector2(
		status_icons.global_position.x + (status_icons.size.x - visual_size.x) / 2.0,
		status_icons.global_position.y - 2.0)
	card.z_index = 1
	await process_frame
	await _save_full("visual_enemy_status_over_hand.png")
	await _save_crop("visual_enemy_status_over_hand_crop.png",
		Rect2i(950, 560, 760, 470))
	screen.queue_free()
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
