extends SceneTree

## 临时验收工具：真窗口渲染一念三态与无极三态卡面，截图到 .plan-mode/screenshots。
## 运行：godot --path <工程> --script res://.plan-mode/yinian_form_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const CARD_SCENE := "res://scenes/Card.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const PASSIVE_GOD := "res://data/cards/yinian_passive_fati.tres"
const PASSIVE_DEMON := "res://data/cards/yinian_passive_luocha.tres"
const CARD_KUN := "res://data/cards/kun.tres"
const CARD_QIAN := "res://data/cards/qian.tres"
const CARD_NEUTRAL := "res://data/cards/yinyangwuji.tres"


func _initialize() -> void:
	call_deferred("_run")


func _role_by_id(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _run() -> void:
	var yinian := _role_by_id("yinian")
	var wuji := _role_by_id("wuji")
	assert(yinian != null and wuji != null)
	var session := root.get_node("RunSession") as GameSession
	assert(session != null)
	await _capture_yinian(session, yinian, "normal",
		load(PASSIVE_GOD) as CardDefinition, false)
	await _capture_yinian(session, yinian, "god",
		load(PASSIVE_GOD) as CardDefinition, true)
	await _capture_yinian(session, yinian, "demon",
		load(PASSIVE_DEMON) as CardDefinition, true)
	await _capture_wuji_cards(wuji)
	quit(0)


func _capture_yinian(session: GameSession, role: RoleDefinition, label: String,
		passive: CardDefinition, advance_to_half: bool) -> void:
	session.clear_level()
	session.select_role(role)
	session.select_passive_card(role, passive)
	var scene := load(IN_GAME_SCENE) as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	screen.call("start_battle", role, PackedStringArray(["changyou"]))
	await process_frame
	await process_frame
	var battle := screen.call("battle") as Battle
	if advance_to_half:
		battle.call("_yinian_add", 100)
		# 等神魔进化闪光结束，避免遮住立绘与 HUD。
		await create_timer(1.2).timeout
		await process_frame
	await _dismiss_viewer(screen)
	await _save_full("visual_yinian_%s.png" % label)
	if advance_to_half:
		await _save_crop("visual_yinian_%s_energy_a.png" % label,
			Rect2i(300, 830, 230, 230))
		await create_timer(0.6).timeout
		await _dismiss_viewer(screen)
		await _save_crop("visual_yinian_%s_energy_b.png" % label,
			Rect2i(300, 830, 230, 230))
	screen.queue_free()
	await process_frame


func _capture_wuji_cards(wuji: RoleDefinition) -> void:
	for child in root.get_children():
		if child.name == "PreviewBackdrop":
			child.queue_free()
	var backdrop := ColorRect.new()
	backdrop.name = "PreviewBackdrop"
	backdrop.color = Color("#2F2B26")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	var samples := [
		{"card": load(CARD_KUN), "state": "yin", "mode": "both"},
		{"card": load(CARD_QIAN), "state": "yang", "mode": "both"},
		{"card": load(CARD_NEUTRAL), "state": "neutral", "mode": "default"},
	]
	var card_scene := load(CARD_SCENE) as PackedScene
	var index := 0
	for sample in samples:
		var card := card_scene.instantiate() as CardView
		card.position = Vector2(100 + index * 250, 100)
		root.add_child(card)
		card.show_card(sample["card"],
			wuji.card_frame_texture_for(sample["state"]),
			sample["card"].description_for_mode(sample["mode"]))
		index += 1
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var crop := image.get_region(Rect2i(80, 80, 800, 380))
	var path := ProjectSettings.globalize_path(
		"%s/visual_wuji_cardframes.png" % OUT_DIR)
	var error := crop.save_png(path)
	print("SHOT visual_wuji_cardframes.png %dx%d err=%d" % [
		crop.get_width(), crop.get_height(), error])


func _dismiss_viewer(screen: Control) -> void:
	var viewer = screen.get("_card_viewer")
	if viewer != null and is_instance_valid(viewer) and viewer.has_method("close"):
		viewer.call("close")
		await process_frame
		await process_frame


func _save_full(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	await process_frame
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := image.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(),
		image.get_height(), error])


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
	var crop := image.get_region(region)
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := crop.save_png(path)
	print("CROP %s %dx%d err=%d" % [file_name, crop.get_width(),
		crop.get_height(), error])
