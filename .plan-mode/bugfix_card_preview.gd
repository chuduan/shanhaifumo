extends SceneTree

## 验收探针（非 headless）：渲染真实巽卡面（完整描述 + 阴路描述），核对新申命文案排版。
## 运行：godot --path <工程> --script res://.plan-mode/bugfix_card_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_XUN := "res://data/cards/xun.tres"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const CARD_SETTINGS := "res://data/card_settings.tres"
const BACKDROP := Color("#2F2B26")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.title = "xun card preview"
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var card_settings := load(CARD_SETTINGS) as CardSettings
	var card_size: Vector2 = card_settings.card_size if card_settings != null else Vector2(242, 372)
	var xun := load(CARD_XUN) as CardDefinition
	assert(xun != null)
	var frame := _role_frame(xun.role_id)
	var card_scene := load(CARD_SCENE) as PackedScene

	# 真实展示路径：卡组编辑 / 收藏用 description_short，战斗阴路用 description_yin，
	# 阴阳同注用 description_both（完整 description 仅在没有短文案时回落，不直接展示）。
	var cards := [
		{"desc": xun.description_short, "tag": "short"},
		{"desc": xun.description_yin, "tag": "yin"},
		{"desc": xun.description_both, "tag": "both"},
	]
	for index in cards.size():
		var view := card_scene.instantiate() as CardView
		view.position = Vector2(40 + index * (card_size.x + 40), 30)
		root.add_child(view)
		view.show_card(xun, frame, String(cards[index]["desc"]))
		print("CARD %s text=%s" % [cards[index]["tag"], cards[index]["desc"]])

	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var region := Rect2i(Vector2i(20, 10),
		Vector2i((int(card_size.x) + 40) * cards.size() + 60, int(card_size.y) + 60))
	var image := root.get_texture().get_image().get_region(region)
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, "fix_xun_card_text.png"])
	var error := image.save_png(path)
	print("SHOT fix_xun_card_text.png %dx%d err=%d" % [
		image.get_width(), image.get_height(), error])
	print("DESC_YIN=%s" % xun.description_yin)
	quit(0)


func _role_frame(role_id: String) -> Texture2D:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	if settings == null:
		return null
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role.card_frame_texture_for("neutral")
	return null
