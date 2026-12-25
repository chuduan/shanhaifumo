extends Control
class_name CardCollectionViewer

## 局内只读的卡牌查看弹层（决策 #265）：点击 HUD 上的「卡组」或三个牌堆时弹出，
## 内容**只有对应卡牌的展示**——没有选择标记、计数文案与确定 / 取消，只有一个「关闭」按钮。
##
## 版式、贴图、卡面与滚动条全部复用卡组编辑页面（`DeckEditorSettings`），
## 本脚本只负责把一批卡牌按同样的卡组网格摆出来、支持滚轮 / 滚动条滚动，并处理关闭。
##
## 关闭方式：点「关闭」按钮、点面板外空白遮罩、按 Esc（`ui_cancel`）。
## 不暂停游戏（不碰 `get_tree().paused`）；遮罩挡住下层 HUD 的操作。

signal closed

@export var viewer_settings: CardCollectionViewerSettings

var _deck_editor_settings: DeckEditorSettings
var _backdrop: ColorRect
var _panel: TextureRect
var _title_label: Label
var _viewport: Control
var _content: Control
var _scroll_track: Control
var _scroll_thumb: TextureButton
var _empty_hint: Label
var _close_button: Button
var _cards: Array[Control] = []
var _content_height: float = 0.0
var _scroll_offset: float = 0.0
var _dragging_scroll_thumb: bool = false
var _scroll_drag_offset: float = 0.0
var _is_closed: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ensure_built()


## 只建一次界面；`open()` 可能在入树前被调用，所以这里做幂等保护。
func _ensure_built() -> void:
	if _panel != null:
		return
	if viewer_settings == null or viewer_settings.deck_editor_settings == null:
		push_error("CardCollectionViewer 需要引用 DeckEditorSettings 的 CardCollectionViewerSettings。")
		return
	_deck_editor_settings = viewer_settings.deck_editor_settings
	_build()


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var settings := _deck_editor_settings

	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = viewer_settings.backdrop_color
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(_backdrop)

	_panel = TextureRect.new()
	_panel.name = "Panel"
	_panel.texture = settings.panel_texture
	_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panel.stretch_mode = TextureRect.STRETCH_SCALE
	_panel.position = settings.panel_rect.position
	_panel.size = settings.panel_rect.size
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.position = _panel.position + settings.selection_label_rect.position
	_title_label.size = settings.selection_label_rect.size
	_title_label.add_theme_font_size_override("font_size", settings.selection_font_size)
	_title_label.add_theme_color_override("font_color", settings.selection_text_color)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_label)

	_viewport = Control.new()
	_viewport.name = "CardViewport"
	_viewport.position = _panel.position + settings.viewport_rect.position
	_viewport.size = settings.viewport_rect.size
	_viewport.clip_contents = true
	_viewport.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_viewport)

	_content = Control.new()
	_content.name = "CardContent"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(_content)

	_build_scrollbar()
	_build_empty_hint()
	_close_button = _create_action_button("CloseButton",
		viewer_settings.close_button_text, settings.cancel_button_rect)
	_close_button.pressed.connect(close)
	add_child(_close_button)


func _build_scrollbar() -> void:
	var settings := _deck_editor_settings
	_scroll_track = Control.new()
	_scroll_track.name = "ScrollTrack"
	_scroll_track.position = _panel.position + settings.scroll_track_rect.position
	_scroll_track.size = settings.scroll_track_rect.size
	_scroll_track.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll_track.gui_input.connect(_on_scroll_track_gui_input)
	add_child(_scroll_track)

	var track_texture := TextureRect.new()
	track_texture.name = "TrackTexture"
	track_texture.texture = settings.scroll_track_texture
	track_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track_texture.stretch_mode = TextureRect.STRETCH_SCALE
	track_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_track.add_child(track_texture)

	_scroll_thumb = TextureButton.new()
	_scroll_thumb.name = "ScrollThumb"
	_scroll_thumb.texture_normal = settings.scroll_thumb_normal_texture
	_scroll_thumb.texture_hover = settings.scroll_thumb_hover_texture
	_scroll_thumb.texture_pressed = settings.scroll_thumb_pressed_texture
	_scroll_thumb.ignore_texture_size = true
	_scroll_thumb.stretch_mode = TextureButton.STRETCH_SCALE
	_scroll_thumb.size.x = _scroll_track.size.x
	_scroll_thumb.button_down.connect(_on_scroll_thumb_button_down)
	_scroll_thumb.button_up.connect(_on_scroll_thumb_button_up)
	_scroll_track.add_child(_scroll_thumb)


func _build_empty_hint() -> void:
	var settings := _deck_editor_settings
	_empty_hint = Label.new()
	_empty_hint.name = "EmptyHint"
	_empty_hint.text = viewer_settings.empty_text
	_empty_hint.position = _viewport.position
	_empty_hint.size = _viewport.size
	_empty_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_hint.add_theme_font_size_override("font_size", settings.section_font_size)
	_empty_hint.add_theme_color_override("font_color", settings.section_text_color)
	_empty_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty_hint.visible = false
	add_child(_empty_hint)


func _create_action_button(node_name: String, text: String, rect: Rect2) -> Button:
	var settings := _deck_editor_settings
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", settings.button_font_size)
	button.add_theme_color_override("font_color", settings.button_text_color)
	button.add_theme_color_override("font_hover_color", settings.button_text_color)
	button.add_theme_color_override("font_pressed_color", settings.button_text_color)
	button.add_theme_stylebox_override("normal", _button_style(settings.button_normal_color))
	button.add_theme_stylebox_override("hover", _button_style(settings.button_hover_color))
	button.add_theme_stylebox_override("pressed", _button_style(settings.button_pressed_color))
	button.add_theme_stylebox_override("focus", _button_style(settings.button_normal_color))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func _button_style(fill_color: Color) -> StyleBoxFlat:
	var settings := _deck_editor_settings
	var style := StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_color = settings.button_border_color
	style.set_border_width_all(settings.button_border_width)
	style.set_corner_radius_all(settings.button_corner_radius)
	return style


## 打开弹层：`title` 是来源名（卡组 / 抽牌堆…），`cards` 是要展示的牌（副本），
## `role` 用来取角色卡面外框。`frame_state_for_card` 可选：返回这张卡**此刻**的卡框状态；
## 空 Callable 时按卡牌固有阴阳显示（局外卡组编辑口径）。战斗内弹层传入当前阴阳解析（决策 #287）。
func open(title: String, cards: Array[CardDefinition], role: RoleDefinition,
		frame_state_for_card: Callable = Callable()) -> void:
	_ensure_built()
	if _content == null:
		return
	_clear_cards()
	var shown: Array[CardDefinition] = []
	for card in cards:
		if card != null:
			shown.append(card)
	_title_label.text = viewer_settings.title_template % [title, shown.size()]
	_empty_hint.visible = shown.is_empty()
	_build_card_grid(shown, role, frame_state_for_card)
	_content.size = Vector2(_viewport.size.x, maxf(_content_height, _viewport.size.y))
	scroll_to_offset(0.0)


func _clear_cards() -> void:
	for node in _cards:
		if is_instance_valid(node):
			node.queue_free()
	_cards.clear()


## 居中网格，与 `DeckEditor._add_card_section` 同一套排布口径（没有区块标题）；
## 列数、卡面显示尺寸与间距全部读取 `DeckEditorSettings`（当前 5 列、242×372，决策 #288）。
func _build_card_grid(cards: Array[CardDefinition], role: RoleDefinition,
		frame_state_for_card: Callable = Callable()) -> void:
	var settings := _deck_editor_settings
	if cards.is_empty():
		_content_height = settings.viewport_rect.size.y
		return
	var columns := maxi(settings.card_columns, 1)
	var rows := ceili(float(cards.size()) / float(columns))
	var visible_columns := mini(cards.size(), columns)
	var total_width := float(visible_columns) * settings.card_display_size.x \
		+ float(maxi(visible_columns - 1, 0)) * settings.card_gap
	var left := (settings.viewport_rect.size.x - total_width) / 2.0
	var top := settings.content_top_padding
	var card_scene := settings.card_scene
	for index in cards.size():
		var card := cards[index]
		var row := index / columns
		var column := index % columns
		var view: CardView = null
		if card_scene != null:
			view = card_scene.instantiate() as CardView
		if view == null:
			continue
		view.name = "Card%d" % index
		view.position = Vector2(
			left + float(column) * (settings.card_display_size.x + settings.card_gap),
			top + float(row) * (settings.card_display_size.y + settings.card_row_gap))
		view.scale = Vector2.ONE * settings.card_scale
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content.add_child(view)
		var short_description := card.description_short
		if short_description.is_empty():
			short_description = card.description
		var frame_state := card.frame_state()
		if frame_state_for_card.is_valid():
			var resolved = frame_state_for_card.call(card)
			if resolved is String and not String(resolved).is_empty():
				frame_state = String(resolved)
		var frame_texture: Texture2D = role.card_frame_texture_for(frame_state) \
			if role != null else null
		view.show_card(card, frame_texture, short_description)
		_cards.append(view)
	_content_height = top + float(rows) * settings.card_display_size.y \
		+ float(maxi(rows - 1, 0)) * settings.card_row_gap \
		+ settings.content_bottom_padding


func close() -> void:
	if _is_closed:
		return
	_is_closed = true
	closed.emit()
	queue_free()


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if _is_closed:
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_backdrop.accept_event()
		close()


func _on_scroll_track_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		var available_track := _scroll_track.size.y - _scroll_thumb.size.y
		if available_track <= 0.0:
			return
		var target_thumb_y := clampf(
			event.position.y - _scroll_thumb.size.y / 2.0, 0.0, available_track)
		scroll_to_offset(target_thumb_y / available_track * _max_scroll_offset())
		_scroll_track.accept_event()


func _on_scroll_thumb_button_down() -> void:
	_dragging_scroll_thumb = true
	_scroll_drag_offset = get_global_mouse_position().y \
		- _scroll_track.global_position.y - _scroll_thumb.position.y


func _on_scroll_thumb_button_up() -> void:
	_dragging_scroll_thumb = false


func _input(event: InputEvent) -> void:
	if _is_closed:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	if _viewport == null or _scroll_thumb == null:
		return
	if event is InputEventMouseMotion and _dragging_scroll_thumb:
		var available_track := _scroll_track.size.y - _scroll_thumb.size.y
		if available_track > 0.0:
			var thumb_y := get_global_mouse_position().y \
				- _scroll_track.global_position.y - _scroll_drag_offset
			thumb_y = clampf(thumb_y, 0.0, available_track)
			scroll_to_offset(thumb_y / available_track * _max_scroll_offset())
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index in [
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if _viewport.get_global_rect().has_point(get_global_mouse_position()):
			var direction := -1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			scroll_to_offset(_scroll_offset
				+ direction * _deck_editor_settings.scroll_wheel_step)
			get_viewport().set_input_as_handled()


func scroll_to_offset(offset: float) -> void:
	_scroll_offset = clampf(offset, 0.0, _max_scroll_offset())
	if _content != null:
		_content.position.y = -_scroll_offset
	_update_scrollbar()


func get_scroll_offset() -> float:
	return _scroll_offset


func _update_scrollbar() -> void:
	if _scroll_thumb == null:
		return
	var track_height := _scroll_track.size.y
	var max_scroll := _max_scroll_offset()
	var thumb_height := track_height
	if max_scroll > 0.0:
		thumb_height = clampf(
			track_height * _viewport.size.y / maxf(_content_height, 1.0),
			_deck_editor_settings.scroll_thumb_minimum_height,
			track_height)
	_scroll_thumb.size = Vector2(_scroll_track.size.x, thumb_height)
	var available_track := track_height - thumb_height
	var ratio := _scroll_offset / max_scroll if max_scroll > 0.0 else 0.0
	_scroll_thumb.position.y = available_track * ratio


func _max_scroll_offset() -> float:
	if _viewport == null:
		return 0.0
	return maxf(_content_height - _viewport.size.y, 0.0)