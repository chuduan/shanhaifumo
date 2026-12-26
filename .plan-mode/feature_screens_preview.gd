extends SceneTree

## 本轮功能视觉验收截图（只做展示，不改数值）：
## 设置 → 存档页 / 重命名 / 删除确认、双敌局内布局、局内难度置灰、无极能量按钮。
## 运行：godot --path <工程> --script res://.plan-mode/feature_screens_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"
const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run")


func _role_by_id(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _two_save_document() -> Dictionary:
	return {
		"version": 1,
		"current": "save_1",
		"saves": [
			{"id": "save_1", "name": "存档1", "cleared_levels": [0, 1, 2, 3, 4]},
			{"id": "save_2", "name": "存档2", "cleared_levels": [0, 1]},
		],
	}


func _run() -> void:
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null)
	saves.set_save_slots_override(_two_save_document())

	# ---- 设置 → 存档页（主界面背景） ----
	var menu := (load(MAIN_MENU_SCENE) as PackedScene).instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 100
	root.add_child(overlay_layer)
	var overlay := SettingsOverlay.new()
	overlay_layer.add_child(overlay)
	overlay.open()
	await process_frame
	await process_frame
	overlay.call("_on_nav_pressed", "save")
	await process_frame
	await _save_full("visual_settings_save_page.png")

	(overlay.find_child("RenameSave_save_1", true, false) as Button).pressed.emit()
	await process_frame
	await _save_full("visual_settings_save_rename.png")
	(overlay.find_child("NameCancel", true, false) as Button).pressed.emit()
	await process_frame

	(overlay.find_child("DeleteSave_save_2", true, false) as Button).pressed.emit()
	await process_frame
	await _save_full("visual_settings_save_delete.png")
	(overlay.find_child("DeleteCancel", true, false) as Button).pressed.emit()
	await process_frame
	overlay.free()
	overlay_layer.queue_free()
	await process_frame
	menu.queue_free()
	await process_frame

	# ---- 局内：两只敌人 + 全部血条（确认左侧敌人不压手牌） ----
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null)
	var yunlan := _role_by_id("yunlan")
	assert(yunlan != null)
	session.clear_level()
	session.select_role(yunlan)
	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	screen.call("start_battle", yunlan, PackedStringArray(["changyou", "changyou"]))
	await process_frame
	await process_frame
	screen.set("_show_all_enemy_health_bars", true)
	screen.call("_refresh_enemy_displays")
	await process_frame
	await create_timer(0.2).timeout
	await _save_full("visual_two_enemies_layout.png")
	await _save_crop("visual_two_enemies_layout_crop.png", Rect2i(820, 330, 1040, 560))

	# ---- 局内打开设置：难度置灰 ----
	var in_game_layer := CanvasLayer.new()
	in_game_layer.layer = 100
	root.add_child(in_game_layer)
	var in_game_overlay := SettingsOverlay.new()
	in_game_layer.add_child(in_game_overlay)
	in_game_overlay.set_in_game(true)
	in_game_overlay.open()
	await process_frame
	await process_frame
	await _save_full("visual_settings_difficulty_ingame.png")
	await _save_crop("visual_settings_difficulty_ingame_crop.png",
		Rect2i(240, 108, 1440, 460))
	in_game_overlay.free()
	in_game_layer.queue_free()
	await process_frame

	# ---- 无极：能量按钮可见大小（裁切透明留白后） ----
	var wuji := _role_by_id("wuji")
	assert(wuji != null)
	session.clear_level()
	session.select_role(wuji)
	# 预览只关心能量按钮外观：给无极挂一份最小测试卡组，避免预览因空卡组开不了战。
	assert(session.save_deck_for_role(wuji, TEST_DECK.thunder_deck(8)))
	screen.queue_free()
	await process_frame
	var screen2 := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen2)
	current_scene = screen2
	await process_frame
	await process_frame
	screen2.call("start_battle", wuji, PackedStringArray(["changyou"]))
	await process_frame
	await process_frame
	await create_timer(0.2).timeout
	await _save_crop("visual_wuji_energy_hud_unified.png", Rect2i(280, 800, 260, 240))
	screen2.queue_free()
	await process_frame

	saves.set_save_slots_override(null)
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
