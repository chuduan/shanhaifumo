extends SceneTree

## 临时验收工具：真窗口渲染无极三态手牌与无阅读底的 1:1 卡面，截图到 .plan-mode/screenshots。
## 运行：godot --path <工程> --script res://.plan-mode/wuji_card_state_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const CARD_SCENE := "res://scenes/Card.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const CARD_SETTINGS := "res://data/card_settings.tres"
const ACTIVE_IDS := ["qian", "kun", "xun", "zhen", "kan", "li", "gen", "dui"]
const PASSIVE_ID := "yinyangwuji"
const PREVIEW_BG := Color("#2F2B26")


func _initialize() -> void:
	call_deferred("_run")


func _card(card_id: String) -> CardDefinition:
	return load("res://data/cards/%s.tres" % card_id) as CardDefinition


func _wuji_role() -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	for role in settings.roles:
		if role != null and role.role_id == "wuji":
			return role
	assert(false, "缺少无极角色")
	return null


func _wuji_deck() -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = "wuji"
	var entries: Array[DeckEntryDefinition] = []
	for card_id in ACTIVE_IDS:
		var entry := DeckEntryDefinition.new()
		entry.card = _card(card_id)
		entry.count = 1
		entries.append(entry)
	deck.entries = entries
	deck.passive_card = _card(PASSIVE_ID)
	return deck


func _run() -> void:
	var wuji := _wuji_role()
	await _capture_hand_states(wuji)
	await _capture_clean_cards(wuji)
	quit(0)


func _capture_hand_states(wuji: RoleDefinition) -> void:
	var session := root.get_node("RunSession") as GameSession
	session.clear_level()
	session.select_role(wuji)
	session.select_passive_card(wuji, _card(PASSIVE_ID))
	assert(session.save_deck_for_role(wuji, _wuji_deck()))
	var scene := load(IN_GAME_SCENE) as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	screen.call("start_battle", wuji, PackedStringArray(["changyou"]))
	await process_frame
	await process_frame
	# 等开局的抽牌飞行全部结束；否则旧飞行卡影会盖在新状态的手牌上。
	await create_timer(1.2).timeout
	var battle := screen.call("battle") as Battle
	assert(battle != null)

	battle.yin_yang_state = 1
	screen.call("_refresh_battle_hud")
	await process_frame
	await create_timer(0.35).timeout
	await _save_hand_crop("visual_wuji_hand_yin.png", screen)

	battle.yin_yang_state = 0
	screen.call("_refresh_battle_hud")
	await process_frame
	await create_timer(0.35).timeout
	await _save_hand_crop("visual_wuji_hand_yang.png", screen)

	battle.energy = 2
	battle.secondary_energy = 2
	assert(battle.extract_point(0) and battle.extract_point(1))
	screen.call("_refresh_energy_gesture_hud")
	await process_frame
	await create_timer(0.2).timeout
	await _save_hand_crop("visual_wuji_hand_both.png", screen)

	# 局内牌堆查看弹层：此刻是阴阳同调，应整套显示太极框（决策 #287）。
	var viewer_cards: Array[CardDefinition] = []
	for card_id in ACTIVE_IDS:
		viewer_cards.append(_card(card_id))
	screen.call("_open_card_collection_viewer", "当前阴阳：阴阳同调", viewer_cards)
	await process_frame
	await process_frame
	var viewer := screen.get_node_or_null("CardCollectionViewer") as CardCollectionViewer
	assert(viewer != null, "应打开局内牌堆弹层")
	var viewer_panel := viewer.get_node_or_null("Panel") as Control
	assert(viewer_panel != null, "弹层应有 Panel")
	await _save_control_crop("visual_wuji_viewer_current.png", viewer_panel)
	viewer.call("close")
	await process_frame
	await process_frame

	root.remove_child(screen)
	screen.free()
	current_scene = null
	await process_frame


func _hand_union(screen: Control) -> Rect2:
	var result := Rect2()
	var first := true
	var entries := screen.get("_hand_cards") as Array
	for entry in entries:
		var view := entry.get("node") as CardView
		if view == null:
			continue
		var xform := view.get_global_transform()
		var points: Array[Vector2] = [
			xform * Vector2.ZERO,
			xform * Vector2(view.size.x, 0.0),
			xform * Vector2(0.0, view.size.y),
			xform * view.size,
		]
		var min_v := points[0]
		var max_v := points[0]
		for point in points:
			min_v = Vector2(minf(min_v.x, point.x), minf(min_v.y, point.y))
			max_v = Vector2(maxf(max_v.x, point.x), maxf(max_v.y, point.y))
		var rect := Rect2(min_v, max_v - min_v)
		result = rect if first else result.merge(rect)
		first = false
	assert(not first, "手牌区应至少有一张卡")
	return result.grow(10.0)


func _save_hand_crop(file_name: String, screen: Control) -> void:
	await RenderingServer.frame_post_draw
	await process_frame
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var rect := _hand_union(screen)
	var region := Rect2i(
		Vector2i(floori(rect.position.x * scale), floori(rect.position.y * scale)),
		Vector2i(ceili(rect.size.x * scale), ceili(rect.size.y * scale)))
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop := image.get_region(region)
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := crop.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, crop.get_width(), crop.get_height(), error])


func _save_control_crop(file_name: String, control: Control) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var rect := control.get_global_rect()
	var region := Rect2i(
		Vector2i(floori(rect.position.x * scale), floori(rect.position.y * scale)),
		Vector2i(ceili(rect.size.x * scale), ceili(rect.size.y * scale)))
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop := image.get_region(region)
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := crop.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, crop.get_width(), crop.get_height(), error])


func _capture_clean_cards(wuji: RoleDefinition) -> void:
	var backdrop := ColorRect.new()
	backdrop.name = "WujiCleanPreviewBackdrop"
	backdrop.color = PREVIEW_BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	var settings := load(CARD_SETTINGS) as CardSettings
	var card_scene := load(CARD_SCENE) as PackedScene
	var states := ["yin", "yang", "neutral"]
	var modes := ["yin", "yang", "both"]
	var qian := _card("qian")
	for index in states.size():
		var card := card_scene.instantiate() as CardView
		card.position = Vector2(80 + index * (settings.card_size.x + 40), 80)
		root.add_child(card)
		card.show_card(qian, wuji.card_frame_texture_for(states[index]),
			qian.description_for_mode(modes[index]))
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var region := Rect2i(50, 50, 800, 380)
	var crop := image.get_region(region)
	var path := ProjectSettings.globalize_path(
		"%s/visual_wuji_cards_clean_raw.png" % OUT_DIR)
	var error := crop.save_png(path)
	print("SHOT visual_wuji_cards_clean_raw.png %dx%d err=%d" % [
		crop.get_width(), crop.get_height(), error])
	backdrop.queue_free()
	for child in root.get_children():
		if child is CardView:
			child.queue_free()
	await process_frame
