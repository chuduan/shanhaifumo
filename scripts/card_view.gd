extends Control
class_name CardView

## 一张**卡面**：外框 + 插画 + 名称 + 描述（见 05_ui_hud.md 的「卡面约定」）。
##
## 它只负责画一张卡，**不管牌堆、出牌与手牌区摆放**：
## 牌在哪见 [`CardPiles`]，回合阶段见 [`01_core_loop.md`]。
##
## **外框按角色统一**——角色自己的外框由调用方传进 `show_card()`
## （`RoleDefinition.card_frame_texture`）；没传或为空时用 `CardSettings.default_frame_texture`。
## 布局与外观全部来自 `CardSettings`（`data/card_settings.tres`），脚本里不写死坐标。

@export var card_settings: CardSettings

var _frame: TextureRect
var _title: Label
var _illustration: TextureRect
var _description: Label


func _ready() -> void:
	if card_settings == null:
		push_error("CardView requires a CardSettings resource.")
		return
	if _frame == null:
		_build()
	apply_layout()


## 画一张卡：名称、描述、插画都取该卡自己的（见 [`CardDefinition`]）。
## `frame_texture` 传角色的外框（按角色统一）；为空时用共用外框。
## `card` 为 null 表示空卡：名称与描述为空、插画用占位块。
func show_card(card: CardDefinition, frame_texture: Texture2D = null) -> void:
	if card_settings == null:
		return
	if _frame == null:
		_build()
	_frame.texture = frame_texture if frame_texture != null else card_settings.default_frame_texture
	_title.text = card.display_name if card != null else ""
	_description.text = card.description if card != null else ""
	var illustration: Texture2D = card.illustration_texture if card != null else null
	_illustration.texture = illustration if illustration != null \
		else card_settings.illustration_placeholder_texture


## 按配置摆放四个部分。卡面尺寸与各区的坐标、尺寸都来自 `CardSettings`。
func apply_layout() -> void:
	if card_settings == null or _frame == null:
		return
	size = card_settings.card_size
	custom_minimum_size = card_settings.card_size
	_frame.position = Vector2.ZERO
	_frame.size = card_settings.card_size
	var illustration_rect := card_settings.get_illustration_rect()
	_illustration.position = illustration_rect.position
	_illustration.size = illustration_rect.size
	_title.position = card_settings.title_rect.position
	_title.size = card_settings.title_rect.size
	_title.add_theme_font_size_override("font_size", card_settings.title_font_size)
	_title.add_theme_color_override("font_color", card_settings.title_color)
	_description.position = card_settings.description_rect.position
	_description.size = card_settings.description_rect.size
	_description.add_theme_font_size_override("font_size", card_settings.description_font_size)
	_description.add_theme_color_override("font_color", card_settings.description_color)
	_description.horizontal_alignment = card_settings.description_alignment


## 四层自下而上：外框 → 插画 → 名称 → 描述。后加的在上面，所以顺序不能改。
func _build() -> void:
	_frame = _create_texture_layer("Frame")
	_illustration = _create_texture_layer("Illustration")
	_frame.texture = card_settings.default_frame_texture
	_illustration.texture = card_settings.illustration_placeholder_texture
	_title = _create_label("Title")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_description = _create_label("Description")
	_description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _create_texture_layer(node_name: String) -> TextureRect:
	var layer := TextureRect.new()
	layer.name = node_name
	# 贴图尺寸 = 显示尺寸，不缩放（见 05_ui_hud.md）。
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _create_label(node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
