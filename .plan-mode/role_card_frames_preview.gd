extends SceneTree

## 验收预览：把一念三态卡框与云岚默认卡框用真实 CardView 渲染成 1.5x 拼图。
## 运行：godot --path <工程> --script res://.plan-mode/role_card_frames_preview.gd

const CARD_SCENE := "res://scenes/Card.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const OUT_DIR := "res://.plan-mode/screenshots"
const PREVIEW_BG := Color("#2F2B26")
const CARD_SCALE := 1.5


func _initialize() -> void:
	call_deferred("_run")


func _role_by_id(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	assert(false, "缺少角色：%s" % role_id)
	return null


func _run() -> void:
	var yinian := _role_by_id("yinian")
	var yunlan := _role_by_id("yunlan")
	var yinian_card := load("res://data/cards/yinian_chanxin.tres") as CardDefinition
	var yunlan_card := load("res://data/cards/hand_thunder.tres") as CardDefinition
	assert(yinian != null and yunlan != null, "应有一念与云岚角色")
	assert(yinian_card != null and yunlan_card != null, "应有预览卡牌")

	var backdrop := ColorRect.new()
	backdrop.name = "RoleCardFramesPreviewBackdrop"
	backdrop.color = PREVIEW_BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var samples: Array[Dictionary] = [
		{"label": "一念 default", "role": yinian, "state": "default",
			"card": yinian_card},
		{"label": "一念 god", "role": yinian, "state": "god",
			"card": yinian_card},
		{"label": "一念 demon", "role": yinian, "state": "demon",
			"card": yinian_card},
		{"label": "云岚 default", "role": yunlan, "state": "default",
			"card": yunlan_card},
	]
	var card_scene := load(CARD_SCENE) as PackedScene
	var card_size := Vector2(242, 372) * CARD_SCALE
	var gap := 30.0
	var total_width := samples.size() * card_size.x \
		+ (samples.size() - 1) * gap
	var start_x := (1920.0 - total_width) / 2.0

	for index in samples.size():
		var sample := samples[index]
		var x := start_x + index * (card_size.x + gap)
		var label := Label.new()
		label.name = "PreviewLabel%d" % index
		label.text = String(sample["label"])
		label.position = Vector2(x, 28)
		label.size = Vector2(card_size.x, 40)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 22)
		label.add_theme_color_override("font_color", Color("#F3EBDD"))
		root.add_child(label)

		var card := card_scene.instantiate() as CardView
		card.name = "PreviewCard%d" % index
		card.position = Vector2(x, 80)
		card.scale = Vector2(CARD_SCALE, CARD_SCALE)
		root.add_child(card)
		var card_definition := sample["card"] as CardDefinition
		var role := sample["role"] as RoleDefinition
		var state := String(sample["state"])
		var text := card_definition.description_short
		if text.is_empty():
			text = card_definition.description
		card.show_card(card_definition, role.card_frame_texture_for(state), text)

	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var region := Rect2i(150, 20, 1620, 660)
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop := image.get_region(region)
	var path := ProjectSettings.globalize_path(
		"%s/visual_role_cardframes.png" % OUT_DIR)
	var error := crop.save_png(path)
	print("SHOT visual_role_cardframes.png %dx%d err=%d" % [
		crop.get_width(), crop.get_height(), error])
	quit(0)
