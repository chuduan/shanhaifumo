extends SceneTree

## 预览工具：把**网瘾少年的真实卡牌**按 1:1 渲染并截图，用来核对新卡面的
## 「左上角耗电圆圈 / 内部底色 / 文字可读性」（见 05_ui_hud/card.md）。
##
## 运行（需要 GPU；`SubViewport` 按卡面原始像素出图，不受窗口缩放影响）：
##   godot --path <工程目录> --script res://tools/wangyin_card_preview.gd
##
## 输出：`<用户数据目录>/wangyin_card_preview.png`（运行时会打印绝对路径）。

const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const FRAME := "res://assets/textures/cards/wangyin_cardframe_default.png"
const OUTPUT_PATH := "user://wangyin_card_preview.png"
const MARGIN := 20
const GAP := 20
## 三张示例：两位数耗电 / 零耗电（一键三连档位由战斗侧刷新）/ 长卡名。
const SAMPLE_CARDS := [
	"res://data/cards/wangyin_lao_liu.tres",
	"res://data/cards/wangyin_sanjian.tres",
	"res://data/cards/wangyin_passive_baojang.tres",
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var settings: CardSettings = load(CARD_SETTINGS)
	var card_scene: PackedScene = load(CARD_SCENE)
	var frame: Texture2D = load(FRAME)
	if settings == null or card_scene == null or frame == null:
		push_error("预览失败：缺 Card.tscn / card_settings / 网瘾卡面")
		quit(1)
		return

	var card_size := settings.card_size
	var viewport_size := Vector2i(
		int(MARGIN * 2 + card_size.x * SAMPLE_CARDS.size() + GAP * (SAMPLE_CARDS.size() - 1)),
		int(MARGIN * 2 + card_size.y))
	var viewport := SubViewport.new()
	viewport.size = viewport_size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var backdrop := ColorRect.new()
	backdrop.color = Color("#20202A")
	backdrop.position = Vector2.ZERO
	backdrop.size = Vector2(viewport_size)
	viewport.add_child(backdrop)

	var index := 0
	for path in SAMPLE_CARDS:
		var definition: CardDefinition = load(path)
		var card: CardView = card_scene.instantiate()
		card.name = "Card%d" % index
		card.position = Vector2(MARGIN + index * (card_size.x + GAP), MARGIN)
		viewport.add_child(card)
		card.show_card(definition, frame)
		index += 1

	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	var error := image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("截图保存失败（错误码 %d）" % error)
	else:
		print("网瘾卡预览已保存：%s（%d×%d）" % [
			ProjectSettings.globalize_path(OUTPUT_PATH), image.get_width(), image.get_height()])
	quit()