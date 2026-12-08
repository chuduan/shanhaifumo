extends SceneTree

## 预览工具：按**卡组编辑器的真实调用顺序**渲染网瘾卡，用来盯「卡面被打回默认布局」
## 这类只在特定入树顺序下才出现的问题（BUG-18）。
##
## 卡组编辑 `_create_card_button()` 的做法是：先 `show_card()`，等按钮挂进 `_content`
## 之后卡面才 `_ready()`。本工具逐字复刻这个顺序（`show_card()` 在 `add_child()` 之前），
## 所以只要卡面布局被 `apply_layout()` 冲掉，这里就会原样复现。
##
## 运行（需要 GPU）：
##   godot --path <工程目录> --script res://tools/wangyin_deck_card_preview.gd
##
## 输出：`<用户数据目录>/wangyin_deck_card_preview.png`（运行时会打印绝对路径）。

const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const DECK_EDITOR_SETTINGS := "res://data/deck_editor_settings.tres"
const FRAME := "res://assets/textures/cards/wangyin_cardframe_default.png"
const OUTPUT_PATH := "user://wangyin_deck_card_preview.png"
const MARGIN := 20
const GAP := 16
## 三张被动卡（你截图里那一排）+ 三张主动卡（卡池那一排）。
const SAMPLE_CARDS := [
	"res://data/cards/wangyin_passive_baojang.tres",
	"res://data/cards/wangyin_passive_danmu.tres",
	"res://data/cards/wangyin_passive_duanwang.tres",
	"res://data/cards/wangyin_lao_liu.tres",
	"res://data/cards/wangyin_sanjian.tres",
	"res://data/cards/wangyin_xiang_liu.tres",
]
const COLUMNS := 3


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var settings: CardSettings = load(CARD_SETTINGS)
	var deck_settings: DeckEditorSettings = load(DECK_EDITOR_SETTINGS)
	var card_scene: PackedScene = load(CARD_SCENE)
	var frame: Texture2D = load(FRAME)
	if settings == null or deck_settings == null or card_scene == null or frame == null:
		push_error("预览失败：缺 Card.tscn / card_settings / deck_editor_settings / 网瘾卡面")
		quit(1)
		return

	var slot := deck_settings.card_display_size
	var rows := int(ceil(float(SAMPLE_CARDS.size()) / float(COLUMNS)))
	var viewport_size := Vector2i(
		int(MARGIN * 2 + slot.x * COLUMNS + GAP * (COLUMNS - 1)),
		int(MARGIN * 2 + slot.y * rows + GAP * (rows - 1)))
	var viewport := SubViewport.new()
	viewport.size = viewport_size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var backdrop := ColorRect.new()
	backdrop.color = Color("#E8DFC8")
	backdrop.position = Vector2.ZERO
	backdrop.size = Vector2(viewport_size)
	viewport.add_child(backdrop)

	var index := 0
	for path in SAMPLE_CARDS:
		var definition: CardDefinition = load(path)
		# ---- 卡组编辑的原始顺序：按钮先建好，卡面先画，最后才整体入树 ----
		var button := Control.new()
		button.size = slot
		button.position = Vector2(
			MARGIN + float(index % COLUMNS) * (slot.x + GAP),
			MARGIN + float(index / COLUMNS) * (slot.y + GAP))
		var card := card_scene.instantiate() as CardView
		card.name = "Card%d" % index
		card.position = Vector2.ZERO
		card.scale = Vector2.ONE * deck_settings.card_scale
		button.add_child(card)          # button 还没入树，卡面的 _ready() 因此还没跑
		card.show_card(definition, frame)
		viewport.add_child(button)      # 入树这一刻 _ready() 才跑
		index += 1

	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	var error := image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("截图保存失败（错误码 %d）" % error)
	else:
		print("卡组编辑顺序预览已保存：%s（%d×%d）" % [
			ProjectSettings.globalize_path(OUTPUT_PATH), image.get_width(), image.get_height()])
	quit()