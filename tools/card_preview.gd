extends SceneTree

## 预览工具：把几张卡面画在窗口里并**截图**，用于核对 05_ui_hud.md 的「卡面约定」。
##
## 运行（必须开窗口，headless 下截不到画面）：
##   godot --path <工程目录> --script res://tools/card_preview.gd
##
## 输出：`<用户数据目录>/card_preview.png`（运行时会打印绝对路径）。
## 三张卡分别演示：空卡 / 有名字与描述 / 长描述自动换行。
##
## 只做显示，不参与游戏运行；不需要时删掉整个 tools/ 目录即可。

const WINDOW_SIZE := Vector2i(800, 400)
const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const CARD_SAMPLE := "res://data/cards/hand_thunder.tres"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const BACKDROP := Color("#2F2B26")
const OUTPUT_PATH := "user://card_preview.png"

var _card_margin := 30.0
var _card_gap := 40.0
var _card_top := 40.0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# 不改窗口尺寸：画布固定 1920×1080（见 05_ui_hud.md 的「设计空间与拉伸策略」），
	# 缩放窗口会把画布按比例缩一遍，截出来的卡就不是 1:1 了。下面按内容区域裁图。
	root.title = "card preview"

	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = BACKDROP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var card_scene: PackedScene = load(CARD_SCENE)
	if card_scene == null:
		push_error("预览失败：找不到 %s" % CARD_SCENE)
		quit(1)
		return

	var samples := _make_samples()
	# 卡面尺寸来自 CardSettings，工具里不写死
	var settings: CardSettings = load(CARD_SETTINGS)
	var card_size: Vector2 = settings.card_size if settings != null else Vector2.ZERO
	var index := 0
	for sample in samples:
		var card: CardView = card_scene.instantiate()
		card.name = "Card%d" % index
		card.position = Vector2(_card_margin + index * (card_size.x + _card_gap), _card_top)
		root.add_child(card)
		card.show_card(sample["card"], sample["frame"])
		index += 1

	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(OUTPUT_PATH)
	# 截的是整个视口（1920×1080）：按内容区域裁一刀，得到 1:1 的卡面图。
	var content := Rect2i(Vector2i.ZERO, WINDOW_SIZE)
	var image := root.get_texture().get_image().get_region(content)
	var error := image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("截图保存失败（错误码 %d）：%s" % [error, path])
	else:
		print("卡面预览已保存：%s（%d×%d）" % [path, image.get_width(), image.get_height()])
	quit()


## 三张示例卡：①空卡 ②**真实卡牌资源**（`data/cards/` 里的那张，配它所属角色的外框）
## ③长描述，用来看文字换行。卡的数据来自 [`CardDefinition`]，外框来自角色（见 14_roles.md）。
func _make_samples() -> Array[Dictionary]:
	var empty_card := CardDefinition.new()
	var long_card := CardDefinition.new()
	long_card.card_id = "sample_long"
	long_card.display_name = "云海苍茫"
	long_card.description = "抽 2 张牌；本回合内每打出一张牌，污染值降低 1 点，最低为 0。"
	return [
		{"card": empty_card, "frame": null},
		{"card": load(CARD_SAMPLE), "frame": _role_frame()},
		{"card": long_card, "frame": null},
	]


## 拿第一个配了卡面的角色的 `default` 卡面；没有就用兜底卡面（由 `CardView` 自己回落）。
func _role_frame() -> Texture2D:
	var role_settings = load(ROLE_SETTINGS)
	if role_settings == null:
		return null
	for role in role_settings.roles:
		var texture := role.card_frame_texture_for("default")
		if texture != null:
			return texture
	return null
