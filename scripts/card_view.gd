extends Control
class_name CardView

## 一张**卡面**：外框 + 五行大字（仅无极）+ 名称 + 描述（见 05_ui_hud.md 的「卡面约定」）。
##
## 它只负责画一张卡，**不管牌堆、出牌与手牌区摆放**：
## 牌在哪见 [`CardPiles`]，回合阶段见 [`01_core_loop.md`]。
##
## **卡面按角色 + 卡面状态取图**：调用方用 `RoleDefinition.card_frame_texture_for(state)`
## 查出贴图再传进 `show_card()`；没传或为空时用 `CardSettings.default_frame_texture`。
## 布局与外观全部来自 `CardSettings`（`data/card_settings.tres`），脚本里不写死坐标。

@export var card_settings: CardSettings

var _frame: TextureRect
var _glyph: Label
var _title: Label
var _description: Label


func _ready() -> void:
	if card_settings == null:
		push_error("CardView requires a CardSettings resource.")
		return
	if _frame == null:
		_build()
	apply_layout()


## 画一张卡：名称、描述与五行大字取该卡自己的（见 [`CardDefinition`]）。
## `frame_texture` 传该卡对应卡面状态的贴图；为空时用兜底卡面。
## `card` 为 null 表示空卡：名称、描述与大字都为空。
func show_card(card: CardDefinition, frame_texture: Texture2D = null) -> void:
	if card_settings == null:
		return
	if _frame == null:
		_build()
	_frame.texture = frame_texture if frame_texture != null else card_settings.default_frame_texture
	_title.text = card.display_name if card != null else ""
	_description.text = card.description if card != null else ""
	var glyph_text := card.element_label() if card != null else ""
	_glyph.text = glyph_text
	_glyph.visible = not glyph_text.is_empty()


## 按配置摆放四个部分。卡面尺寸与各区的坐标、尺寸都来自 `CardSettings`。
func apply_layout() -> void:
	if card_settings == null or _frame == null:
		return
	size = card_settings.card_size
	custom_minimum_size = card_settings.card_size
	_frame.position = Vector2.ZERO
	_frame.size = card_settings.card_size
	# 先设字号与颜色，再设尺寸：字号会改变 Label 的最小尺寸，反过来的话尺寸会被改写。
	_glyph.add_theme_font_size_override("font_size", card_settings.element_glyph_font_size)
	_glyph.add_theme_color_override("font_color", card_settings.element_glyph_color)
	_title.add_theme_font_size_override("font_size", card_settings.title_font_size)
	_title.add_theme_color_override("font_color", card_settings.title_color)
	_description.add_theme_font_size_override("font_size", card_settings.description_font_size)
	_description.add_theme_color_override("font_color", card_settings.description_color)
	_glyph.position = card_settings.element_glyph_rect.position
	_glyph.size = card_settings.element_glyph_rect.size
	_title.position = card_settings.title_rect.position
	_title.size = card_settings.title_rect.size
	_description.position = card_settings.description_rect.position
	_description.size = card_settings.description_rect.size
	_description.horizontal_alignment = card_settings.description_alignment


## 四层自下而上：外框 → 五行大字 → 名称 → 描述。后加的在上面，所以顺序不能改。
func _build() -> void:
	_frame = _create_texture_layer("Frame")
	_frame.texture = card_settings.default_frame_texture
	_glyph = _create_label("ElementGlyph")
	_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_glyph.visible = false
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