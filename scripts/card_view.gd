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
var _background: Panel
var _glyph: Label
var _title: Label
var _battery_cost_label: Label
var _description: RichTextLabel
## 当前这张卡属于哪个角色；按角色取底色与文字色时用（空卡 / 未设置时为空）。
var _role_id: String = ""
## 最近一次 `show_card()` 的入参。**调用方可能在节点入树之前就画卡**
## （卡组编辑就是这么调的），那时 `_ready()` 还没跑；这些状态记下来给 `_ready()` 重放，
## 否则 `apply_layout()` 会把按角色的坐标与字色按全局默认值盖回去（BUG-18）。
var _card: CardDefinition
var _frame_texture_override: Texture2D
var _description_override: String = ""
## 战斗侧刷过的动态耗电（养龙虾 / 省电模式）；-1 = 用卡面自带值。
var _battery_cost_override: int = -1
var _has_card_state: bool = false


func _ready() -> void:
	if card_settings == null:
		push_error("CardView requires a CardSettings resource.")
		return
	if _frame == null:
		_build()
	apply_layout()
	# 入树前就 `show_card()` 过的话，把那张卡重画一遍：
	# `apply_layout()` 只摆全局默认坐标与默认字色，会把按角色的覆盖冲掉。
	if _has_card_state:
		_apply_card_state()


## 画一张卡：名称、描述与五行大字取该卡自己的（见 [`CardDefinition`]）。
## `frame_texture` 传该卡对应卡面状态的贴图；为空时用兜底卡面。
## `description` 非空时覆盖卡自己的描述（无极按当前阴阳路切换文案，见决策 #137）。
## `card` 为 null 表示空卡：名称、描述与大字都为空。
func show_card(card: CardDefinition, frame_texture: Texture2D = null,
		description: String = "") -> void:
	if card_settings == null:
		return
	_card = card
	_frame_texture_override = frame_texture
	_description_override = description
	_has_card_state = true
	_apply_card_state()


## 按记下来的那张卡重画一遍；`show_card()` 与 `_ready()` 共用，可重复调用。
func _apply_card_state() -> void:
	if card_settings == null:
		return
	if _frame == null:
		_build()
	_role_id = _card.role_id if _card != null else ""
	_frame.texture = _frame_texture_override if _frame_texture_override != null \
		else card_settings.default_frame_texture
	_title.text = _card.display_name if _card != null else ""
	_apply_title_layout(_card)
	var text := _description_override
	if text.is_empty() and _card != null:
		text = _card.description
	_set_description_text(text)
	var glyph_text := _card.element_label() if _card != null else ""
	_glyph.text = glyph_text
	_glyph.visible = not glyph_text.is_empty()
	_refresh_battery_cost(_card)
	_apply_role_look()


## 只换描述文字（手牌里的卡在提取能量后按新的阴阳路刷新，见决策 #137）。
func set_description(text: String) -> void:
	if _description == null:
		_build()
	_description_override = text
	_set_description_text(text)


## 只换外框贴图（手牌在提取 / 退还后按当前阴阳路刷新，见决策 #287）。
## 传入 null 表示回落到 CardSettings.default_frame_texture；与 show_card() 一样保留已记状态。
func set_frame_texture(texture: Texture2D) -> void:
	if card_settings == null:
		return
	if _frame == null:
		_build()
	_frame_texture_override = texture
	_frame.texture = texture if texture != null else card_settings.default_frame_texture


## 按配置摆放四个部分。卡面尺寸与各区的坐标、尺寸都来自 `CardSettings`。
func apply_layout() -> void:
	if card_settings == null or _frame == null:
		return
	size = card_settings.card_size
	custom_minimum_size = card_settings.card_size
	_frame.position = Vector2.ZERO
	_frame.size = card_settings.card_size
	_background.position = card_settings.card_background_rect.position
	_background.size = card_settings.card_background_rect.size
	# 先设字号与颜色，再设尺寸：字号会改变 Label 的最小尺寸，反过来的话尺寸会被改写。
	_glyph.add_theme_font_size_override("font_size", card_settings.element_glyph_font_size)
	_glyph.add_theme_color_override("font_color", card_settings.element_glyph_color)
	_title.add_theme_font_size_override("font_size", card_settings.title_font_size)
	_title.add_theme_color_override("font_color", card_settings.title_color)
	_description.add_theme_font_size_override("normal_font_size",
		card_settings.description_font_size)
	_description.add_theme_constant_override("line_separation",
		card_settings.description_line_spacing)
	_description.add_theme_color_override("default_color", card_settings.description_color)
	_glyph.position = card_settings.element_glyph_rect.position
	_glyph.size = card_settings.element_glyph_rect.size
	_title.position = card_settings.title_rect.position
	_title.size = card_settings.title_rect.size
	_description.position = card_settings.description_rect.position
	_description.size = card_settings.description_rect.size
	_description.horizontal_alignment = card_settings.description_alignment


## 五层自下而上：内部底色 → 外框 → 五行大字 → 名称 → 描述
## （耗电数字最后加，压在最上）。后加的在上面，所以顺序不能改；底色必须在 `Frame` **之前**建。
func _build() -> void:
	_background = Panel.new()
	_background.name = "Background"
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.visible = false
	add_child(_background)
	_frame = _create_texture_layer("Frame")
	_frame.texture = card_settings.default_frame_texture
	_glyph = _create_label("ElementGlyph")
	_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_glyph.visible = false
	_title = _create_label("Title")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_description = RichTextLabel.new()
	_description.name = "Description"
	_description.bbcode_enabled = true
	_description.scroll_active = false
	_description.fit_content = false
	_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_description)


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


## 卡面描述：把配置里的特殊名词**加粗**（BBCode），其余文字原样（决策 #139）。
func _set_description_text(text: String) -> void:
	if _description == null:
		return
	var bbcode := text
	for term in card_settings.description_bold_terms:
		if term.is_empty() or term.length() < 2:
			continue
		bbcode = bbcode.replace(term, "[b]%s[/b]" % term)
	_description.text = bbcode

## 网瘾卡：把耗电数字显示在卡面左上角的圆圈里。耗电为 0 也显示「0」，
## 因为圆圈本身表达的就是「这张牌要耗多少电」；只有**没有 `battery_cost` 字段的卡**才隐藏。
func _refresh_battery_cost(card: CardDefinition) -> void:
	var raw_cost = card.get("battery_cost") if card != null else null
	var has_cost := raw_cost != null
	var cost := int(raw_cost) if has_cost else 0
	# 战斗侧刷过的动态耗电优先，重放（`_ready()` 晚于 `show_card()`）时不会被卡面基础值打回。
	if _battery_cost_override >= 0:
		cost = _battery_cost_override
		has_cost = true
	if _battery_cost_label == null:
		_battery_cost_label = Label.new()
		_battery_cost_label.name = "BatteryCost"
		_battery_cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_battery_cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_battery_cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_battery_cost_label)
	_battery_cost_label.position = card_settings.battery_cost_rect.position
	_battery_cost_label.size = card_settings.battery_cost_rect.size
	_battery_cost_label.add_theme_font_size_override("font_size",
		card_settings.battery_cost_font_size)
	_battery_cost_label.add_theme_color_override("font_color",
		_role_color(card_settings.role_battery_cost_colors, card_settings.battery_cost_color))
	_battery_cost_label.text = str(cost)
	_battery_cost_label.visible = has_cost

## 由战斗侧刷新当前实际耗电（养龙虾=0、省电模式=减半）。
func set_battery_cost(cost: int) -> void:
	if _battery_cost_label == null:
		_refresh_battery_cost(null)
	_battery_cost_override = cost
	_battery_cost_label.text = str(cost)
	_battery_cost_label.visible = true


## 按角色套用卡面外观：内部底色、标题 / 描述 / 耗电数字颜色、描述区与文字描边。
## **没有配 `role_card_background_colors` 的角色不加底色层**，文字色沿用全局字段；
## 描边色与宽度都按角色查表，没有配描边色的角色描边为 0（无极的浅色细描边见决策 #287）。
func _apply_role_look() -> void:
	if card_settings == null or _background == null:
		return
	var has_background := card_settings.role_card_background_colors.has(_role_id)
	_background.visible = has_background
	if has_background:
		var style := StyleBoxFlat.new()
		style.bg_color = card_settings.role_card_background_colors[_role_id]
		var radius := maxi(card_settings.card_background_corner_radius, 0)
		style.corner_radius_top_left = radius
		style.corner_radius_top_right = radius
		style.corner_radius_bottom_left = radius
		style.corner_radius_bottom_right = radius
		var border := maxi(card_settings.card_background_border_width, 0)
		style.border_width_left = border
		style.border_width_top = border
		style.border_width_right = border
		style.border_width_bottom = border
		style.border_color = card_settings.card_background_border_color
		_background.add_theme_stylebox_override("panel", style)
	_title.add_theme_color_override("font_color",
		_role_color(card_settings.role_title_colors, card_settings.title_color))
	_description.add_theme_color_override("default_color",
		_role_color(card_settings.role_description_colors, card_settings.description_color))
	if _battery_cost_label != null:
		_battery_cost_label.add_theme_color_override("font_color",
			_role_color(card_settings.role_battery_cost_colors,
				card_settings.battery_cost_color))
	var description_rect := card_settings.description_rect
	if card_settings.role_description_rects.has(_role_id):
		description_rect = card_settings.role_description_rects[_role_id]
	_description.position = description_rect.position
	_description.size = description_rect.size
	# 描述字号 / 垂直对齐按角色覆盖（深色底的小字需要放大并居中排）。
	var description_font_size := card_settings.description_font_size
	if card_settings.role_description_font_sizes.has(_role_id):
		description_font_size = card_settings.role_description_font_sizes[_role_id]
	_description.add_theme_font_size_override("normal_font_size", description_font_size)
	var vertical := VERTICAL_ALIGNMENT_TOP
	if card_settings.role_description_vertical_alignments.has(_role_id):
		vertical = card_settings.role_description_vertical_alignments[_role_id] \
			as VerticalAlignment
	_description.vertical_alignment = vertical
	# 文字描边：深色底上的浅色字靠它拉开对比；没有配描边色的角色清成 0。
	var outline_size := 0
	var outline_color := Color.TRANSPARENT
	if card_settings.role_text_outline_colors.has(_role_id):
		outline_size = maxi(card_settings.text_outline_size, 0)
		if card_settings.role_text_outline_sizes.has(_role_id):
			outline_size = maxi(int(card_settings.role_text_outline_sizes[_role_id]), 0)
		outline_color = card_settings.role_text_outline_colors[_role_id]
	for label in [_title, _description]:
		(label as Control).add_theme_constant_override("outline_size", outline_size)
		(label as Control).add_theme_color_override("font_outline_color", outline_color)


## 取「按角色覆盖」的颜色；没有这个角色的条目就回退到全局字段。
func _role_color(overrides: Dictionary, fallback: Color) -> Color:
	if overrides.has(_role_id):
		return overrides[_role_id] as Color
	return fallback


## 当前卡面所属的角色（空卡或未设置时为空字符串）；测试与预览用。
func role_id() -> String:
	return _role_id

## 标题按角色让位，并在超宽时逐级缩小字号。
func _apply_title_layout(card: CardDefinition) -> void:
	if card_settings == null or _title == null:
		return
	var rect: Rect2 = card_settings.title_rect
	if card != null and card_settings.role_title_rects.has(card.role_id):
		rect = card_settings.role_title_rects[card.role_id]
	var font := card_settings.title_font_size
	var minimum := card_settings.title_min_font_size
	var available := rect.size.x - 8.0
	var measured := _measure_title(font)
	while measured > available and font > minimum:
		font -= 1
		measured = _measure_title(font)
	# 先改字号再设尺寸：字号会抬高 Label 的最小高度，反过来的话配置的高度会被撑大。
	_title.add_theme_font_size_override("font_size", font)
	_title.position = rect.position
	_title.size = rect.size


func _measure_title(font_size: int) -> float:
	var theme_font := _title.get_theme_font("font")
	if theme_font == null:
		theme_font = ThemeDB.fallback_font
	return theme_font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font_size).x
