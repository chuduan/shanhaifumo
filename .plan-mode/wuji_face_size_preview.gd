extends SceneTree

## 临时验收工具（决策 #288）：真窗口截图，检查卡面放大、去白边与 5 列卡组。
## 运行：godot --path <工程> --script res://.plan-mode/wuji_face_size_preview.gd
## 输出：.plan-mode/screenshots/visual_wuji_*_large_raw.png

const OUT_DIR := "res://.plan-mode/screenshots"
const ROLE_SELECT_SCENE := "res://scenes/RoleSelect.tscn"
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
	await _capture_deck_editor()
	await _capture_clean_cards()
	await _capture_hand_and_viewer()
	print("WUJI_FACE_PREVIEW_DONE")
	quit(0)


func _capture_deck_editor() -> void:
	var wuji := _wuji_role()
	var session := root.get_node("RunSession") as GameSession
	session.clear_level()
	session.select_role(wuji)
	session.select_passive_card(wuji, _card(PASSIVE_ID))
	var role_scene := load(ROLE_SELECT_SCENE) as PackedScene
	var role_screen := role_scene.instantiate() as Control
	root.add_child(role_screen)
	current_scene = role_screen
	await process_frame
	await process_frame
	role_screen.call("_on_deck_edit_pressed")
	await process_frame
	await process_frame
	await process_frame
	var editor := current_scene as DeckEditor
	assert(editor != null, "应进入卡组编辑")
	var settings := editor.deck_editor_settings
	var buttons: Dictionary = editor.get("_card_buttons")
	for card_id in ACTIVE_IDS:
		assert(buttons.has(card_id), "卡组编辑应显示无极卡：%s" % card_id)
	# 5 列：8 张主动卡应分成 5 + 3 两行。
	var row_counts: Dictionary = {}
	for card_id in ACTIVE_IDS:
		var button := buttons[card_id] as TextureButton
		var row_y := roundi(button.position.y)
		row_counts[row_y] = int(row_counts.get(row_y, 0)) + 1
	assert(row_counts.size() == 2, "8 张主动卡应排成两行（实际 %s）" % str(row_counts))
	var counts := row_counts.values()
	counts.sort()
	assert(counts == [3, 5], "8 张主动卡应排成 5 + 3（实际 %s）" % str(counts))
	for card_id in ACTIVE_IDS:
		var button := buttons[card_id] as TextureButton
		var view: CardView = null
		for child in button.get_children():
			if child is CardView:
				view = child as CardView
				break
		assert(view != null, "卡组编辑卡框内应有 CardView：%s" % card_id)
		assert(view.size == settings.card_display_size and is_equal_approx(view.scale.x, 1.0),
			"卡组编辑单卡应按 242×352、1.0 倍显示（实际 %s）" % str(view.size * view.scale))
		var frame := view.get_node("Frame") as TextureRect
		var definition := _card(card_id)
		assert(frame.texture == wuji.card_frame_texture_for(definition.frame_state()),
			"局外卡组编辑仍应按固有阴阳显示：%s" % card_id)
		assert(view.get_node_or_null("TextBackdrop") == null
			and view.get_node_or_null("TitleBackdrop") == null,
			"卡面不应有阅读底")
	# 滚到主动卡区上方，让 5 + 3 两行同时进入 1300×800 视口。
	var qian_button := buttons["qian"] as TextureButton
	editor.call("scroll_to_offset", maxf(0.0, qian_button.position.y))
	await process_frame
	await process_frame
	var viewport := editor.get_node("CardViewport") as Control
	var view_rect := viewport.get_global_rect()
	for card_id in ACTIVE_IDS:
		var button := buttons[card_id] as TextureButton
		assert(view_rect.encloses(button.get_global_rect()),
			"滚动后 8 张无极主动卡应同时可见：%s" % card_id)
	await _save_control_crop("visual_wuji_deck_editor_large_raw.png", viewport)
	editor.queue_free()
	current_scene = null
	await process_frame
	await process_frame


func _capture_clean_cards() -> void:
	var wuji := _wuji_role()
	var settings := load(CARD_SETTINGS) as CardSettings
	var card_scene := load(CARD_SCENE) as PackedScene
	var backdrop := ColorRect.new()
	backdrop.name = "WujiLargePreviewBackdrop"
	backdrop.color = PREVIEW_BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	var states := ["yin", "yang", "neutral"]
	var modes := ["yin", "yang", "both"]
	var kun := _card("kun")
	var gap := 40.0
	var margin := 50
	var top := 80
	for index in states.size():
		var card := card_scene.instantiate() as CardView
		card.position = Vector2(margin + 30 + index * (settings.card_size.x + gap), top)
		root.add_child(card)
		card.show_card(kun, wuji.card_frame_texture_for(states[index]),
			kun.description_for_mode(modes[index]))
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var region := Rect2i(
		margin, top - 30,
		int(ceilf(states.size() * settings.card_size.x + (states.size() - 1) * gap + 60.0)),
		int(ceilf(settings.card_size.y + 60.0)))
	var crop := image.get_region(region)
	var path := ProjectSettings.globalize_path(
		"%s/visual_wuji_cards_large_raw.png" % OUT_DIR)
	var error := crop.save_png(path)
	print("SHOT visual_wuji_cards_large_raw.png %dx%d err=%d" % [
		crop.get_width(), crop.get_height(), error])
	backdrop.queue_free()
	for child in root.get_children():
		if child is CardView:
			child.queue_free()
	await process_frame


func _capture_hand_and_viewer() -> void:
	var wuji := _wuji_role()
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
	await create_timer(1.2).timeout
	var battle := screen.call("battle") as Battle
	assert(battle != null)
	battle.yin_yang_state = 1
	screen.call("_refresh_battle_hud")
	await process_frame
	await create_timer(0.35).timeout
	var hand_count := int(screen.call("hand_card_count"))
	assert(hand_count == 8, "真窗口手牌应有 8 张（实际 %d）" % hand_count)
	var hand_area_node := screen.get_node("HUD/HandArea") as Control
	assert(hand_area_node != null, "应能找到 HUD/HandArea")
	var hand_area_rect: Rect2 = hand_area_node.get_global_rect()
	var hand_rects := _hand_visual_rects(screen)
	for rect in hand_rects:
		assert(hand_area_rect.encloses(rect), "手牌不应越出手牌区：%s" % str(rect))
	await _save_hand_crop("visual_wuji_hand_large.png", screen)

	var viewer_cards: Array[CardDefinition] = []
	for card_id in ACTIVE_IDS:
		viewer_cards.append(_card(card_id))
	screen.call("_open_card_collection_viewer", "当前阴阳：阳", viewer_cards)
	await process_frame
	await process_frame
	var viewer := screen.get_node_or_null("CardCollectionViewer") as CardCollectionViewer
	assert(viewer != null, "应打开局内牌堆弹层")
	var viewer_panel := viewer.get_node_or_null("Panel") as Control
	assert(viewer_panel != null, "弹层应有 Panel")
	var grid := viewer.get_node_or_null("CardViewport/CardContent") as Control
	assert(grid != null, "弹层应有 CardContent")
	var row_counts: Dictionary = {}
	for child in grid.get_children():
		if child is CardView:
			var view := child as CardView
			var row_y := roundi(view.position.y)
			row_counts[row_y] = int(row_counts.get(row_y, 0)) + 1
			assert(view.size == Vector2(242, 372) and is_equal_approx(view.scale.x, 1.0),
				"弹层卡面应为 242×372、1.0 倍")
	var grid_columns := 0
	for count in row_counts.values():
		grid_columns = maxi(grid_columns, int(count))
	assert(grid_columns == 5, "弹层应按 5 列排布（实际 %d）" % grid_columns)
	await _save_control_crop("visual_wuji_viewer_large.png", viewer_panel)
	viewer.call("close")
	await process_frame
	await process_frame
	root.remove_child(screen)
	screen.free()
	current_scene = null
	await process_frame


func _hand_visual_rects(screen: Control) -> Array[Rect2]:
	var rects: Array[Rect2] = []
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
		rects.append(Rect2(min_v, max_v - min_v))
	return rects


func _hand_union(screen: Control) -> Rect2:
	var rects := _hand_visual_rects(screen)
	assert(not rects.is_empty(), "手牌区应至少有一张卡")
	var result := rects[0]
	for index in range(1, rects.size()):
		result = result.merge(rects[index])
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
