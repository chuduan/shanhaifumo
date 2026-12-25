extends SceneTree

## 临时验收工具：真窗口渲染无极战斗，截图状态图标与底部能量 HUD。
## 运行：godot --path <工程> --script res://.plan-mode/battle_ui_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var role_settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	var wuji: RoleDefinition
	for role in role_settings.roles:
		if role.role_id == "wuji":
			wuji = role
	assert(wuji != null)
	var session := root.get_node("RunSession") as GameSession
	assert(session != null)
	session.select_level("battle_ui_preview", LevelButtonDefinition.new())
	session.select_role(wuji)
	assert(session.select_ultimate(wuji, "baguaguidao"))
	var deck := TEST_DECK.thunder_deck(10)
	deck.passive_card = load("res://data/cards/yinyangwuji.tres") as CardDefinition
	assert(deck.passive_card != null)
	assert(session.save_deck_for_role(wuji, deck))

	var scene := load("res://scenes/InGame.tscn") as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.start_battle(wuji, PackedStringArray(["changyou", "huaihuai"]))
	await process_frame
	await process_frame
	var battle: Battle = screen.battle()
	assert(battle != null)
	battle.energy = 3
	battle.secondary_energy = 4
	battle.player_labor = 2
	battle.player_weak_turns = 3
	battle.player_bleed = 2
	battle.player_poison = 3
	battle.player_shield = 8
	battle.player_strength = 2
	battle.element_state = 2
	battle.player_damage_reduction_percent = 20
	battle.player_damage_reduction_turns = 2
	if battle.enemy_states.size() >= 2:
		battle.enemy_state(0).shield = 6
		battle.enemy_state(0).burn = 3
		battle.enemy_state(0).stat_reduction_percent = 20
		battle.enemy_state(0).stat_reduction_turns = 2
		battle.enemy_state(1).bleed = 2
	battle.player_status_changed.emit()
	battle.enemy_states_changed.emit()
	screen.set("_show_all_enemy_health_bars", true)
	screen.call("_refresh_player_status_icons")
	screen.call("_refresh_enemy_displays")
	screen.call("_refresh_enemy_health_bar_visibility", Vector2.ZERO)
	screen.call("_refresh_battle_hud")
	await process_frame
	await process_frame
	await _save_full("visual_status_icons_hud.png")
	# 清掉手下手牌，让能量圆点与秘技计数不被手牌挡住（仅截图用）。
	battle.piles.hand.clear()
	battle.hand_changed.emit()
	await process_frame
	await process_frame
	await _save_crop("visual_wuji_energy_hud.png", Rect2i(300, 800, 1300, 250))
	quit(0)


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
