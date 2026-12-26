extends SceneTree

## 验收探针（非 headless）：真实 InGame 渲染「阴阳倒转按钮点亮」与「风像残影立绘 + 血条」。
## 运行：godot --path <工程> --script res://.plan-mode/bugfix_battle_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var role_settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	var wuji: RoleDefinition
	for role in role_settings.roles:
		if role != null and role.role_id == "wuji":
			wuji = role
	assert(wuji != null, "角色列表里应有无极")
	var session := root.get_node("RunSession") as GameSession
	assert(session != null, "应注册 RunSession")
	session.select_role(wuji)
	var deck := TEST_DECK.thunder_deck(10)
	deck.passive_card = load("res://data/cards/yinyangwuji.tres") as CardDefinition
	assert(deck.passive_card != null)
	assert(session.save_deck_for_role(wuji, deck))
	assert(session.select_ultimate(wuji, "yinyang_daozhuan"))

	var scene := load("res://scenes/InGame.tscn") as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.start_battle(wuji, PackedStringArray())
	await process_frame
	await process_frame

	# 1) 阴阳倒转：提取 1 点阴后按钮应直接点亮（不用先举手牌再取消）
	var battle: Battle = screen.battle()
	var energy_button := screen.get_node("HUD/HandArea/EnergyButton") as TextureButton
	var ultimate_button := screen.get_node("HUD/HandArea/UltimateButton") as TextureButton
	battle.energy = 1
	battle.secondary_energy = 1
	screen.call("_refresh_battle_hud")
	await process_frame
	await process_frame
	assert(ultimate_button.disabled, "提取前阴阳倒转应禁用")
	await process_frame
	await process_frame
	await _save_crop("fix_yinyang_button_disabled_hud.png", Rect2i(300, 800, 1300, 250))
	var yin_point: Vector2 = Vector2(0.648 * energy_button.size.x, 0.455 * energy_button.size.y)
	_click_at(energy_button, yin_point)
	await process_frame
	await process_frame
	assert(battle.extracted_points() == 1, "单击阴半区应提取 1 点阴")
	assert(not ultimate_button.disabled, "提取后阴阳倒转按钮应直接点亮")
	await _save_full("fix_yinyang_button_ready.png")
	await _save_crop("fix_yinyang_button_ready_hud.png", Rect2i(300, 800, 1300, 250))

	# 2) 风像残影：巽·阴阳 生成半透明虚影 + 血条
	screen.start_battle(wuji, PackedStringArray())
	await process_frame
	await process_frame
	battle = screen.battle()
	var xun := load("res://data/cards/xun.tres") as CardDefinition
	assert(xun != null)
	battle.piles.hand.add_card(xun)
	battle.hand_changed.emit()
	battle.energy = 5
	battle.secondary_energy = 5
	assert(battle.extract_point(0) and battle.extract_point(1))
	assert(battle.begin_aim(xun))
	assert(battle.release_aim(null, 0))
	screen.call("_refresh_battle_hud")
	await process_frame
	await create_timer(1.4).timeout
	await process_frame
	await _save_full("fix_clone_shade_spawn.png")
	await _save_crop("fix_clone_shade_spawn_crop.png", Rect2i(20, 360, 800, 500))
	print("CLONE spawn health=%d max=%d visible=%s" % [
		battle.clone_health, battle.clone_max_health,
		str((screen.get_node("Battlefield/PlayerClone") as Control).visible)])

	# 3) 残影受击后血量数字和血条同步更新
	var max_hp := battle.clone_max_health
	battle.clone_health = maxi(max_hp - 4, 1)
	battle.player_status_changed.emit()
	await process_frame
	await process_frame
	await _save_full("fix_clone_shade_absorb.png")
	await _save_crop("fix_clone_shade_absorb_crop.png", Rect2i(20, 360, 800, 500))
	var value_label := screen.get_node(
		"Battlefield/PlayerClone/HealthBar/Value") as Label
	print("CLONE absorb health=%d/%d label=%s" % [
		battle.clone_health, max_hp, value_label.text if value_label != null else "null"])
	quit(0)


func _click_at(button: TextureButton, local_point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		var point := button.get_global_rect().position + local_point
		event.position = point
		event.global_position = point
		button.gui_input.emit(event)


func _save_full(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := image.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(), image.get_height(), error])


func _save_crop(file_name: String, design_rect: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var region := Rect2i(
		Vector2i(roundi(design_rect.position.x * scale),
			roundi(design_rect.position.y * scale)),
		Vector2i(roundi(design_rect.size.x * scale),
			roundi(design_rect.size.y * scale)))
	var cropped := image.get_region(region)
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := cropped.save_png(path)
	print("CROP %s %dx%d err=%d" % [file_name, cropped.get_width(), cropped.get_height(), error])
