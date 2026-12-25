extends Control
class_name CardChoiceOverlay

## 统一选卡覆盖层：抽到的卡牌在屏幕中央高亮展示，其余区域压暗。
## 点击卡牌只做选中；必须再点「确认」才发出 `confirmed` 让 InGame 推进结算。
## 本控件只负责显示与收集选择，不调用 Battle、不改数值。

signal confirmed(index: int)

const SETTINGS_PATH := "res://data/card_choice_settings.tres"
const CARD_SCENE_PATH := "res://scenes/Card.tscn"
const CARD_SETTINGS: CardSettings = preload("res://data/card_settings.tres")

@export var settings: CardChoiceSettings

var _cards: Array = []
var _holders: Dictionary = {}
var _selection_frames: Dictionary = {}
var _scale_tweens: Dictionary = {}
var _selected_index: int = -1
var _hovered_index: int = -1
var _submitted: bool = false
var _confirm_button: SmartButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 70
	if settings == null:
		settings = load(SETTINGS_PATH) as CardChoiceSettings
	if settings == null:
		push_error("选卡覆盖层缺少配置：%s" % SETTINGS_PATH)


## 用卡牌列表与对应卡框贴图重建界面；传入的 index 与确认时发出的 index 一致。
## `description_texts` 可传入与卡牌等长的当前路线描述（战斗内由 InGame 传入）；
## 缺省时显示 `description_short`，再回落到 `description`，避免整段三路文案挤进卡面。
## 重复调用会先清空旧节点，不会留下两层可选界面。
func open(cards: Array, title_text: String, frame_textures: Array = [],
		description_texts: Array = []) -> void:
	_clear()
	if settings == null:
		settings = load(SETTINGS_PATH) as CardChoiceSettings
	if settings == null:
		push_error("选卡覆盖层缺少配置：%s" % SETTINGS_PATH)
		return
	_cards = cards.duplicate()
	_build_dim()
	_build_title(title_text)
	_build_cards(frame_textures, description_texts)
	_build_confirm_button()


func selected_index() -> int:
	return _selected_index


func card_count() -> int:
	return _holders.size()


## 当前显示的第 index 张卡；卡牌飞行以其定义为准（只读）。
func card_definition(index: int) -> CardDefinition:
	if index < 0 or index >= _cards.size():
		return null
	return _cards[index] as CardDefinition


## 当前显示的第 index 张卡的全局矩形；供确认弃牌时从屏幕中的实际卡面起飞。
func card_global_rect(index: int) -> Rect2:
	var holder := _holders.get(index) as Control
	if holder == null or not is_instance_valid(holder):
		return Rect2()
	var view := holder.get_node_or_null("CardView") as CardView
	if view == null or not is_instance_valid(view):
		return Rect2()
	return view.get_global_rect()


## 选中某张牌（只改高亮与确认按钮可用态，不发出确认信号）。
func select_index(index: int) -> void:
	if _submitted or not _holders.has(index) or index == _selected_index:
		return
	_selected_index = index
	if _confirm_button != null:
		_confirm_button.disabled = false
	_refresh_card_visuals()


func _build_dim() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = settings.dim_color
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)


func _build_title(title_text: String) -> void:
	var title := Label.new()
	title.name = "Title"
	title.text = title_text
	title.position = settings.title_rect.position
	title.size = settings.title_rect.size
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", settings.title_font_size)
	title.add_theme_color_override("font_color", settings.title_color)
	title.add_theme_color_override("font_outline_color", settings.title_outline_color)
	title.add_theme_constant_override("outline_size", settings.title_outline_size)
	add_child(title)


func _build_cards(frame_textures: Array, description_texts: Array = []) -> void:
	var row := HBoxContainer.new()
	row.name = "Cards"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(settings.card_gap))
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BOTH
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	for index in _cards.size():
		var card := _cards[index] as CardDefinition
		if card == null:
			continue
		var holder := Control.new()
		holder.name = "ChoiceCard%d" % index
		holder.custom_minimum_size = CARD_SETTINGS.card_size
		holder.size = CARD_SETTINGS.card_size
		holder.pivot_offset = CARD_SETTINGS.card_size / 2.0
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.scale = Vector2.ONE * settings.card_scale
		row.add_child(holder)

		var frame := Panel.new()
		frame.name = "SelectionFrame"
		frame.position = Vector2.ONE * -settings.selected_padding
		frame.size = CARD_SETTINGS.card_size + Vector2.ONE * settings.selected_padding * 2.0
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", _make_selection_style())
		frame.visible = false
		holder.add_child(frame)

		var view := (load(CARD_SCENE_PATH) as PackedScene).instantiate() as CardView
		if view != null:
			view.name = "CardView"
			view.position = Vector2.ZERO
			view.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(view)
			var frame_texture: Texture2D = null
			if index < frame_textures.size() and frame_textures[index] is Texture2D:
				frame_texture = frame_textures[index]
			var description := ""
			if index < description_texts.size() and description_texts[index] is String:
				description = description_texts[index]
			if description.is_empty():
				description = card.description_short
				if description.is_empty():
					description = card.description
			view.show_card(card, frame_texture, description)

		var hit := Button.new()
		hit.name = "HitArea"
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.pressed.connect(select_index.bind(index))
		hit.mouse_entered.connect(_on_card_hover.bind(index, true))
		hit.mouse_exited.connect(_on_card_hover.bind(index, false))
		holder.add_child(hit)

		_holders[index] = holder
		_selection_frames[index] = frame


func _make_selection_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = settings.selected_border_color
	style.set_border_width_all(settings.selected_border_width)
	style.set_corner_radius_all(settings.selected_border_radius)
	return style


func _build_confirm_button() -> void:
	_confirm_button = SmartButton.new()
	_confirm_button.name = "ConfirmButton"
	_confirm_button.texture_normal = settings.confirm_button_texture
	_confirm_button.ignore_texture_size = true
	_confirm_button.stretch_mode = TextureButton.STRETCH_SCALE
	_confirm_button.position = settings.confirm_rect.position
	_confirm_button.size = settings.confirm_rect.size
	_confirm_button.custom_minimum_size = settings.confirm_rect.size
	_confirm_button.tooltip_text = settings.confirm_tooltip_text
	_confirm_button.disabled = true
	_confirm_button.pressed.connect(_on_confirm_pressed)

	var label := Label.new()
	label.name = "ConfirmLabel"
	label.text = settings.confirm_text
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", settings.confirm_font_size)
	label.add_theme_color_override("font_color", settings.confirm_font_color)
	label.add_theme_color_override("font_outline_color", settings.confirm_outline_color)
	label.add_theme_constant_override("outline_size", settings.confirm_outline_size)
	_confirm_button.add_child(label)
	add_child(_confirm_button)


func _on_card_hover(index: int, hovered: bool) -> void:
	if hovered:
		_hovered_index = index
	elif _hovered_index == index:
		_hovered_index = -1
	_refresh_card_visuals()


func _refresh_card_visuals() -> void:
	for raw_index in _holders:
		var index := int(raw_index)
		var holder := _holders[index] as Control
		var frame := _selection_frames.get(index) as Panel
		var selected: bool = index == _selected_index
		if frame != null:
			frame.visible = selected
		var target_scale := settings.card_scale
		if selected:
			target_scale *= settings.selected_scale
		elif index == _hovered_index:
			target_scale *= settings.hover_scale
		_tween_holder_scale(index, holder, target_scale)


func _tween_holder_scale(index: int, holder: Control, target_scale: float) -> void:
	if holder == null or not is_instance_valid(holder):
		return
	if _scale_tweens.has(index):
		var previous := _scale_tweens[index] as Tween
		if previous != null and previous.is_valid():
			previous.kill()
	var tween := holder.create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "scale", Vector2.ONE * target_scale,
		settings.scale_tween_duration)
	_scale_tweens[index] = tween


func _on_confirm_pressed() -> void:
	if _submitted or _selected_index < 0 or not _holders.has(_selected_index):
		return
	_submitted = true
	if _confirm_button != null:
		_confirm_button.disabled = true
	confirmed.emit(_selected_index)


func _clear() -> void:
	for index in _scale_tweens:
		var tween := _scale_tweens[index] as Tween
		if tween != null and tween.is_valid():
			tween.kill()
	_scale_tweens.clear()
	_holders.clear()
	_selection_frames.clear()
	_cards.clear()
	_selected_index = -1
	_hovered_index = -1
	_submitted = false
	_confirm_button = null
	for child in get_children():
		remove_child(child)
		child.queue_free()
