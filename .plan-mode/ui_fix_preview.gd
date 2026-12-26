extends SceneTree

## 三处显示修复的前后对比截图（只做展示，不改数值）。需要窗口渲染，不能 --headless：
##   godot --path . --script res://.plan-mode/ui_fix_preview.gd -- --tag=before
## 产物（.plan-mode/screenshots/）：
##   visual_yunlan_cards_<tag>.png            云岚描述最长的 4 张卡（1:1，深色底）
##   visual_yunlan_card_zoom_<tag>.png         其中最长的一张，2× 最近邻放大
##   visual_settings_<page>_<tag>.png          设置四个分页（主界面背景）
##   visual_settings_bottom_<tag>.png          设置默认页底部区域裁切
##   visual_hand_frames_<role>_<tag>.png       局内手牌区（一念 / 云岚）

const OUT_DIR := "res://.plan-mode/screenshots"
const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const CARD_DIR := "res://data/cards"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"
const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const PAGES := ["misc", "audio", "video", "save"]

var _tag := "after"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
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


func _yunlan_cards_longest(count: int) -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	var dir := DirAccess.open(CARD_DIR)
	for file_name in dir.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var card := load("%s/%s" % [CARD_DIR, file_name]) as CardDefinition
		if card != null and card.role_id == "yunlan":
			cards.append(card)
	cards.sort_custom(func(a: CardDefinition, b: CardDefinition) -> bool:
		return a.description.length() > b.description.length())
	return cards.slice(0, count)


func _run() -> void:
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null)

	# ---- 云岚卡面：描述最长的 4 张，深色底 1:1 ----
	var yunlan := _role_by_id("yunlan")
	assert(yunlan != null)
	var card_settings := load(CARD_SETTINGS) as CardSettings
	var sheet := ColorRect.new()
	sheet.color = Color(0.14, 0.13, 0.15)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(sheet)
	var cards := _yunlan_cards_longest(4)
	for index in cards.size():
		var view := (load(CARD_SCENE) as PackedScene).instantiate() as CardView
		view.card_settings = card_settings
		sheet.add_child(view)
		view.position = Vector2(300 + index * 330, 150)
		view.show_card(cards[index], yunlan.card_frame_texture_for("default"))
	await process_frame
	await process_frame
	await create_timer(0.2).timeout
	await _save_full("visual_yunlan_cards_%s.png" % _tag)
	await _save_crop("visual_yunlan_card_zoom_%s.png" % _tag, Rect2i(290, 140, 262, 392), 2)
	for card in cards:
		print("CARD %s desc_len=%d name=%s" % [card.card_id, card.description.length(), card.display_name])
	sheet.queue_free()
	await process_frame

	# ---- 设置四个分页（主界面背景） ----
	saves.set_save_slots_override(_two_save_document())
	var menu := (load(MAIN_MENU_SCENE) as PackedScene).instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var overlay := SettingsOverlay.new()
	layer.add_child(overlay)
	overlay.open()
	await process_frame
	await process_frame
	for page in PAGES:
		overlay.call("_on_nav_pressed", page)
		await process_frame
		await process_frame
		await _save_full("visual_settings_%s_%s.png" % [page, _tag])
	overlay.call("_on_nav_pressed", "misc")
	await process_frame
	await process_frame
	await _save_crop("visual_settings_bottom_%s.png" % _tag, Rect2i(200, 760, 1520, 320), 1)
	overlay.free()
	layer.queue_free()
	await process_frame
	menu.queue_free()
	await process_frame

	# ---- 局内手牌：一念（默认形态）与云岚，看卡框在真实手牌区底色上的边缘 ----
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null)
	for role_id in ["yinian", "yunlan"]:
		var role := _role_by_id(role_id)
		assert(role != null)
		session.clear_level()
		session.select_role(role)
		var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
		root.add_child(screen)
		current_scene = screen
		await process_frame
		await process_frame
		screen.call("start_battle", role, PackedStringArray(["changyou"]))
		await process_frame
		await process_frame
		await create_timer(0.3).timeout
		await _save_crop("visual_hand_frames_%s_%s.png" % [role_id, _tag], Rect2i(460, 600, 1000, 480), 1)
		screen.queue_free()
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


func _save_crop(file_name: String, design_rect: Rect2i, zoom: int) -> void:
	await RenderingServer.frame_post_draw
	await process_frame
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var region := Rect2i(
		Vector2i(roundi(design_rect.position.x * scale),
			roundi(design_rect.position.y * scale)),
		Vector2i(roundi(design_rect.size.x * scale),
			roundi(design_rect.size.y * scale)))
	var crop := image.get_region(region)
	if zoom > 1:
		crop.resize(crop.get_width() * zoom, crop.get_height() * zoom,
			Image.INTERPOLATE_NEAREST)
	_save_image(file_name, crop)
