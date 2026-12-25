extends SceneTree

## 临时验收工具：真窗口渲染无极的局外卡组编辑，确认仍按卡牌固有阴阳显示。
## 运行：godot --path <工程> --script res://.plan-mode/wuji_deck_editor_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const ROLE_SELECT_SCENE := "res://scenes/RoleSelect.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const PASSIVE_ID := "yinyangwuji"
const ACTIVE_IDS := ["qian", "kun", "xun", "zhen", "kan", "li", "gen", "dui"]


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


func _run() -> void:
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
	var current_role := role_screen.call("get_current_role") as RoleDefinition
	assert(current_role != null and current_role.role_id == "wuji",
		"角色选择应恢复到无极")
	role_screen.call("_on_deck_edit_pressed")
	await process_frame
	await process_frame
	await process_frame
	var editor := current_scene as DeckEditor
	assert(editor != null, "应进入卡组编辑")
	var buttons: Dictionary = editor.get("_card_buttons")
	for card_id in ACTIVE_IDS:
		assert(buttons.has(card_id), "卡组编辑应显示无极卡：%s" % card_id)

	# 滚动到 8 张主动卡所在区，验证它们仍按固有阴阳取框（乾阳 / 坤阴混排）。
	var qian_button := buttons["qian"] as TextureButton
	editor.call("scroll_to_offset", maxf(0.0, qian_button.position.y - 80.0))
	await process_frame
	await process_frame
	for card_id in ACTIVE_IDS:
		var button := buttons[card_id] as TextureButton
		var view: CardView = null
		for child in button.get_children():
			if child is CardView:
				view = child as CardView
				break
		assert(view != null, "卡组编辑卡框内应有 CardView：%s" % card_id)
		var card := _card(card_id)
		var frame := view.get_node("Frame") as TextureRect
		assert(frame.texture == wuji.card_frame_texture_for(card.frame_state()),
			"局外卡组编辑应按 %s 的固有阴阳显示" % card_id)
		assert(view.get_node_or_null("TextBackdrop") == null
			and view.get_node_or_null("TitleBackdrop") == null,
			"局外卡组编辑也不应有阅读底")

	var viewport := editor.get_node_or_null("CardViewport") as Control
	assert(viewport != null, "卡组编辑应有 CardViewport")
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var rect := viewport.get_global_rect()
	var region := Rect2i(
		Vector2i(floori(rect.position.x * scale), floori(rect.position.y * scale)),
		Vector2i(ceili(rect.size.x * scale), ceili(rect.size.y * scale)))
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop := image.get_region(region)
	var path := ProjectSettings.globalize_path(
		"%s/visual_wuji_deck_editor_static.png" % OUT_DIR)
	var error := crop.save_png(path)
	print("SHOT visual_wuji_deck_editor_static.png %dx%d err=%d" % [
		crop.get_width(), crop.get_height(), error])
	quit(0)
