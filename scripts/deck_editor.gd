extends Control
class_name DeckEditor

@export var deck_editor_settings: DeckEditorSettings

var _session: GameSession
var _role: RoleDefinition
var _cards_by_id: Dictionary = {}
var _passive_cards: Array[CardDefinition] = []
var _active_cards: Array[CardDefinition] = []
var _selected_passive: CardDefinition
var _selected_active_ids: Array[String] = []
var _card_buttons: Dictionary = {}

var _panel: TextureRect
## 悬停卡牌后出现的「特殊名词」介绍框：一个名词一个圆角矩形（决策 #139）。
var _term_timer: Timer
var _term_panels: Array[PanelContainer] = []
var _pending_term_button: TextureButton
var _pending_term_card: CardDefinition
var _selection_label: Label
var _confirm_button: Button
var _viewport: Control
var _content: Control
var _scroll_track: Control
var _scroll_thumb: TextureButton
var _content_height: float = 0.0
var _scroll_offset: float = 0.0
var _dragging_scroll_thumb: bool = false
var _scroll_drag_offset: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if deck_editor_settings == null:
		push_error("DeckEditor requires a DeckEditorSettings resource.")
		return
	if not _validate_settings():
		return
	_session = get_node_or_null("/root/RunSession") as GameSession
	if _session == null or _session.selected_role == null:
		push_error("打开卡组编辑需要先从角色选择界面选择角色。")
		return
	_role = _session.selected_role
	if not _load_card_catalog():
		return
	_build_panel()
	_build_scroll_view()
	_build_scrollbar()
	_build_action_buttons()
	_build_term_layer()
	_load_current_selection()
	_build_role_selectors()
	_build_card_content()
	_refresh_selection()


func selected_active_count() -> int:
	return _selected_active_ids.size()


## 这个角色的卡组**必须选几种非被动卡**：角色自己配了（无极 = 8）就用它，
## 否则用全局默认 `DeckEditorSettings.target_active_card_count`（云岚 = 10）。
func required_active_card_count() -> int:
	if _role != null and _role.required_active_card_count > 0:
		return _role.required_active_card_count
	return deck_editor_settings.target_active_card_count


## 卡组里必须**被动卡**的张数（所有角色相同，来自全局配置）。
func required_passive_card_count() -> int:
	return deck_editor_settings.required_passive_count


func selected_passive_card() -> CardDefinition:
	return _selected_passive


## 这张卡当前是否被选中（被动卡与非被动卡都算）。
func is_card_selected(card: CardDefinition) -> bool:
	if card == null:
		return false
	if card.is_passive:
		return _selected_passive == card
	return _selected_active_ids.has(card.card_id)


## 当前的被动卡数量（0 或 1）。
func selected_passive_count() -> int:
	return 1 if _selected_passive != null else 0


## 选择是否已满足卡组要求：被动卡正好 `required_passive_count` 张、
## 非被动卡正好 `target_active_card_count` 种。
func is_selection_complete() -> bool:
	if _preset_deck_role():
		return _selected_preset_deck() != null
	if selected_passive_count() != deck_editor_settings.required_passive_count:
		return false
	# 主动卡固定的角色（无极）：卡池里的非被动卡恒为选中，不需要玩家凑数（决策 #140）
	if _role != null and _role.fixed_active_cards:
		return true
	return _selected_active_ids.size() == required_active_card_count()


func get_scroll_offset() -> float:
	return _scroll_offset


func scroll_to_offset(offset: float) -> void:
	_scroll_offset = clampf(offset, 0.0, _max_scroll_offset())
	if _content != null:
		_content.position.y = -_scroll_offset
	_update_scrollbar()


func toggle_card(card: CardDefinition) -> bool:
	if _preset_deck_role():
		if card != null and card.is_passive:
			_on_preset_passive_pressed(card)
		return false
	if card == null or not _cards_by_id.has(card.card_id):
		push_error("无法切换卡牌：资源不在当前角色卡池中。")
		return false
	if card.is_passive:
		if _selected_passive == card:
			_selected_passive = null
		else:
			_selected_passive = card
		_refresh_selection()
		return true
	if _role != null and _role.fixed_active_cards:
		# 主动卡固定：点击不改变选择（决策 #140）
		return false
	if _selected_active_ids.has(card.card_id):
		_selected_active_ids.erase(card.card_id)
		_refresh_selection()
		return true
	if _selected_active_ids.size() >= required_active_card_count():
		return false
	_selected_active_ids.append(card.card_id)
	_refresh_selection()
	return true


## 按当前选择生成卡组：**被动卡正好 1 张、非被动卡正好 10 种，每张 1 份**，不再自动补牌。
## 数量不对时返回 null（界面上「确定」按钮此时是灰的，点不动）。
func build_selected_deck() -> DeckDefinition:
	if _role == null:
		push_error("无法生成卡组：没有有效的角色。")
		return null
	if not is_selection_complete():
		push_error("卡组要求被动卡 %d 张、非被动卡 %d 种，当前为 %d 张 / %d 种。" % [
			deck_editor_settings.required_passive_count,
			required_active_card_count(),
			selected_passive_count(), _selected_active_ids.size()])
		return null

	var deck := DeckDefinition.new()
	deck.deck_id = _role.role_id
	deck.passive_card = _selected_passive
	deck.entries = []
	for card_id in _selected_active_ids:
		var card := _cards_by_id.get(card_id) as CardDefinition
		if card == null or card.is_passive:
			push_error("所选非被动卡资源无效：%s。" % card_id)
			return null
		var entry := DeckEntryDefinition.new()
		entry.card = card
		entry.count = 1
		deck.entries.append(entry)
	return deck


func confirm_selection() -> bool:
	if _preset_deck_role():
		var preset := _selected_preset_deck()
		if preset == null or not _session.save_deck_for_role(_role, preset):
			return false
		if preset.passive_card != null:
			_session.select_passive_card(_role, preset.passive_card)
		return _return_to_role_select()
	if not is_selection_complete():
		push_warning("卡组数量不符合要求，无法确认。")
		return false
	var deck := build_selected_deck()
	if deck == null or not _session.save_deck_for_role(_role, deck):
		return false
	if deck.passive_card != null:
		_session.select_passive_card(_role, deck.passive_card)
	return _return_to_role_select()


func cancel_selection() -> bool:
	return _return_to_role_select()


func _load_card_catalog() -> bool:
	for card in deck_editor_settings.cards:
		if card == null or card.role_id != _role.role_id:
			continue
		if card.card_id.is_empty():
			push_error("卡组编辑中的卡牌资源缺少 card_id。")
			return false
		if _cards_by_id.has(card.card_id):
			push_error("卡组编辑中的 card_id 重复：%s。" % card.card_id)
			return false
		_cards_by_id[card.card_id] = card
		if card.is_passive:
			_passive_cards.append(card)
		else:
			_active_cards.append(card)
	if _active_cards.is_empty():
		push_error("角色「%s」没有可编辑的非被动卡牌。" % _role.role_id)
		return false
	# 卡池本身凑不满要求时直接报错——否则玩家永远点不亮「确定」
	if _passive_cards.size() < deck_editor_settings.required_passive_count:
		push_error("角色「%s」的被动卡只有 %d 张，凑不满 %d 张的要求。" % [
			_role.role_id, _passive_cards.size(), deck_editor_settings.required_passive_count])
		return false
	if _active_cards.size() < required_active_card_count():
		push_error("角色「%s」的非被动卡只有 %d 种，凑不满 %d 种的要求。" % [
			_role.role_id, _active_cards.size(), required_active_card_count()])
		return false
	return true


func _validate_settings() -> bool:
	if deck_editor_settings.card_scene == null \
			or deck_editor_settings.panel_texture == null \
			or deck_editor_settings.selection_mark_texture == null \
			or deck_editor_settings.scroll_track_texture == null \
			or deck_editor_settings.scroll_thumb_normal_texture == null \
			or deck_editor_settings.scroll_thumb_hover_texture == null \
			or deck_editor_settings.scroll_thumb_pressed_texture == null:
		push_error("DeckEditorSettings 缺少卡面场景或界面贴图。")
		return false
	if deck_editor_settings.required_passive_count < 0 \
			or deck_editor_settings.target_active_card_count <= 0:
		push_error("DeckEditorSettings 的被动卡要求张数不能为负，非被动卡目标张数必须大于 0。")
		return false
	return true


func _build_panel() -> void:
	_panel = TextureRect.new()
	_panel.name = "Panel"
	_panel.texture = deck_editor_settings.panel_texture
	_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panel.stretch_mode = TextureRect.STRETCH_SCALE
	_panel.position = deck_editor_settings.panel_rect.position
	_panel.size = deck_editor_settings.panel_rect.size
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	_selection_label = Label.new()
	_selection_label.name = "SelectionCount"
	_selection_label.position = _panel.position + deck_editor_settings.selection_label_rect.position
	_selection_label.size = deck_editor_settings.selection_label_rect.size
	_selection_label.add_theme_font_size_override(
		"font_size", deck_editor_settings.selection_font_size)
	_selection_label.add_theme_color_override(
		"font_color", deck_editor_settings.selection_text_color)
	_selection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_selection_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_selection_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_selection_label)


## 悬停卡牌时的「特殊名词」介绍：**每个名词一个圆角矩形**，居中大名词 + 左对齐简介；
## 悬停约 0.3s 后才出现，并紧贴卡牌右侧竖向排列（决策 #139）。
func _build_term_layer() -> void:
	_term_timer = Timer.new()
	_term_timer.name = "TermPanelTimer"
	_term_timer.one_shot = true
	_term_timer.wait_time = maxf(deck_editor_settings.term_panel_show_delay, 0.01)
	_term_timer.timeout.connect(_populate_term_panels)
	add_child(_term_timer)


func _on_card_hover_start(button: TextureButton, card: CardDefinition) -> void:
	_pending_term_button = button
	_pending_term_card = card
	_clear_term_panels()
	_term_timer.start(maxf(deck_editor_settings.term_panel_show_delay, 0.01))


func _on_card_hover_end() -> void:
	if _term_timer != null:
		_term_timer.stop()
	_pending_term_button = null
	_pending_term_card = null
	_clear_term_panels()


func _clear_term_panels() -> void:
	for panel in _term_panels:
		if is_instance_valid(panel):
			panel.queue_free()
	_term_panels.clear()


## 计时到了才真正铺开介绍框。
func _populate_term_panels() -> void:
	_clear_term_panels()
	if _pending_term_card == null or _pending_term_button == null:
		return
	var text := _pending_term_card.description_short
	if text.is_empty():
		text = _pending_term_card.description
	var terms: Array[String] = []
	for term in deck_editor_settings.term_glossary.keys():
		if term.length() >= 2 and text.contains(term):
			terms.append(term)
	if terms.is_empty():
		return
	var card_rect := _pending_term_button.get_global_rect()
	var x := card_rect.end.x + deck_editor_settings.term_panel_offset
	var y := card_rect.position.y
	for term in terms:
		var panel := _create_term_panel(term, deck_editor_settings.term_glossary[term])
		panel.position = Vector2(x, y) - global_position
		add_child(panel)
		panel.size = panel.get_combined_minimum_size()
		panel.move_to_front()
		_term_panels.append(panel)
		y += panel.size.y + deck_editor_settings.term_panel_gap


## 单个名词的圆角矩形：上方居中大名词，下方左对齐简介。
func _create_term_panel(term: String, description: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = deck_editor_settings.term_panel_color
	style.set_corner_radius_all(deck_editor_settings.term_panel_corner_radius)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = deck_editor_settings.term_panel_border_color
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var name_label := Label.new()
	name_label.text = term
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size",
		deck_editor_settings.term_name_font_size)
	name_label.add_theme_color_override("font_color",
		deck_editor_settings.term_panel_text_color)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var desc_label := Label.new()
	desc_label.text = description
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc_label.custom_minimum_size = Vector2(deck_editor_settings.term_panel_width, 0)
	desc_label.add_theme_font_size_override("font_size",
		deck_editor_settings.term_desc_font_size)
	desc_label.add_theme_color_override("font_color",
		deck_editor_settings.term_panel_text_color)
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(desc_label)
	return panel


func _build_scroll_view() -> void:
	_viewport = Control.new()
	_viewport.name = "CardViewport"
	_viewport.position = _panel.position + deck_editor_settings.viewport_rect.position
	_viewport.size = deck_editor_settings.viewport_rect.size
	_viewport.clip_contents = true
	_viewport.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_viewport)

	_content = Control.new()
	_content.name = "CardContent"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(_content)


func _build_scrollbar() -> void:
	_scroll_track = Control.new()
	_scroll_track.name = "ScrollTrack"
	_scroll_track.position = _panel.position + deck_editor_settings.scroll_track_rect.position
	_scroll_track.size = deck_editor_settings.scroll_track_rect.size
	_scroll_track.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll_track.gui_input.connect(_on_scroll_track_gui_input)
	add_child(_scroll_track)

	var track_texture := TextureRect.new()
	track_texture.name = "TrackTexture"
	track_texture.texture = deck_editor_settings.scroll_track_texture
	track_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track_texture.stretch_mode = TextureRect.STRETCH_SCALE
	track_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_track.add_child(track_texture)

	_scroll_thumb = TextureButton.new()
	_scroll_thumb.name = "ScrollThumb"
	_scroll_thumb.texture_normal = deck_editor_settings.scroll_thumb_normal_texture
	_scroll_thumb.texture_hover = deck_editor_settings.scroll_thumb_hover_texture
	_scroll_thumb.texture_pressed = deck_editor_settings.scroll_thumb_pressed_texture
	_scroll_thumb.ignore_texture_size = true
	_scroll_thumb.stretch_mode = TextureButton.STRETCH_SCALE
	_scroll_thumb.size.x = _scroll_track.size.x
	_scroll_thumb.button_down.connect(_on_scroll_thumb_button_down)
	_scroll_thumb.button_up.connect(_on_scroll_thumb_button_up)
	_scroll_track.add_child(_scroll_thumb)


func _build_action_buttons() -> void:
	_confirm_button = _create_action_button(
		"ConfirmButton", deck_editor_settings.confirm_button_text,
		deck_editor_settings.confirm_button_rect)
	_confirm_button.pressed.connect(confirm_selection)
	add_child(_confirm_button)

	var cancel_button := _create_action_button(
		"CancelButton", deck_editor_settings.cancel_button_text,
		deck_editor_settings.cancel_button_rect)
	cancel_button.pressed.connect(cancel_selection)
	add_child(cancel_button)


func _create_action_button(node_name: String, text: String, rect: Rect2) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", deck_editor_settings.button_font_size)
	button.add_theme_color_override("font_color", deck_editor_settings.button_text_color)
	button.add_theme_color_override("font_hover_color", deck_editor_settings.button_text_color)
	button.add_theme_color_override("font_pressed_color", deck_editor_settings.button_text_color)
	button.add_theme_stylebox_override(
		"normal", _button_style(deck_editor_settings.button_normal_color))
	button.add_theme_stylebox_override(
		"hover", _button_style(deck_editor_settings.button_hover_color))
	button.add_theme_stylebox_override(
		"pressed", _button_style(deck_editor_settings.button_pressed_color))
	button.add_theme_stylebox_override(
		"focus", _button_style(deck_editor_settings.button_normal_color))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func _button_style(fill_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_color = deck_editor_settings.button_border_color
	style.set_border_width_all(deck_editor_settings.button_border_width)
	style.set_corner_radius_all(deck_editor_settings.button_corner_radius)
	return style


func _load_current_selection() -> void:
	# 网瘾：卡组由选中的被动卡决定，只载入该卡组内的卡。
	if _preset_deck_role():
		var preset := _selected_preset_deck()
		if preset != null:
			_selected_passive = preset.passive_card
			_selected_active_ids.clear()
			for entry in preset.entries:
				if entry != null and entry.card != null and not entry.card.is_passive \
						and _cards_by_id.has(entry.card.card_id) \
						and not _selected_active_ids.has(entry.card.card_id):
					_selected_active_ids.append(entry.card.card_id)
		return
	# 固定主动卡：卡池里所有非被动卡一律选中，玩家不可改（决策 #140）。
	# 这一步**不依赖角色有没有默认卡组**——无极的 `role.deck` 是 null，但主动卡照样是固定的，
	# 所以必须放在下面的 null 检查之前，否则会显示「非被动卡 0/8」且「确定」是灰的。
	if _role != null and _role.fixed_active_cards:
		for card in _cards_by_id.values():
			if card != null and not card.is_passive \
					and not _selected_active_ids.has(card.card_id):
				_selected_active_ids.append(card.card_id)
	var deck := _session.deck_for_role(_role)
	if deck == null:
		return
	if deck.passive_card != null and deck.passive_card.is_passive \
			and _cards_by_id.has(deck.passive_card.card_id):
		_selected_passive = deck.passive_card
	if _role != null and _role.fixed_active_cards:
		return
	for entry in deck.entries:
		if entry == null or entry.card == null or entry.card.is_passive \
				or not _cards_by_id.has(entry.card.card_id):
			continue
		if not _selected_active_ids.has(entry.card.card_id) \
				and _selected_active_ids.size() < required_active_card_count():
			_selected_active_ids.append(entry.card.card_id)


func _build_card_content() -> void:
	var cursor_y := deck_editor_settings.content_top_padding
	if not _passive_cards.is_empty():
		var passive_title := deck_editor_settings.preset_passive_section_text \
			if _preset_deck_role() else deck_editor_settings.passive_section_text
		cursor_y = _add_card_section(passive_title, _passive_cards, cursor_y)
		cursor_y += deck_editor_settings.section_gap
	var display_active: Array[CardDefinition] = []
	if _preset_deck_role():
		var preset_deck := _selected_preset_deck()
		if preset_deck != null:
			var shown := {}
			for entry in preset_deck.entries:
				if entry != null and entry.card != null and not entry.card.is_passive \
						and not shown.has(entry.card.card_id):
					shown[entry.card.card_id] = true
					display_active.append(entry.card)
	else:
		display_active = _active_cards
	if not display_active.is_empty():
		var active_title := deck_editor_settings.preset_active_section_text \
			if _preset_deck_role() \
			else deck_editor_settings.active_section_text_template % required_active_card_count()
		cursor_y = _add_card_section(active_title, display_active, cursor_y)
	_content_height = cursor_y + deck_editor_settings.content_bottom_padding
	_content.size = Vector2(
		deck_editor_settings.viewport_rect.size.x,
		maxf(_content_height, deck_editor_settings.viewport_rect.size.y))
	_update_scrollbar()

func _add_card_section(title: String, cards: Array[CardDefinition],
		start_y: float) -> float:
	var heading := Label.new()
	heading.text = title
	heading.position = Vector2(0, start_y)
	heading.size = Vector2(
		deck_editor_settings.viewport_rect.size.x,
		deck_editor_settings.section_header_height)
	heading.add_theme_font_size_override("font_size", deck_editor_settings.section_font_size)
	heading.add_theme_color_override("font_color", deck_editor_settings.section_text_color)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(heading)

	var card_y := start_y + deck_editor_settings.section_header_height
	var columns := maxi(deck_editor_settings.card_columns, 1)
	var rows := ceili(float(cards.size()) / float(columns))
	var total_width := float(mini(cards.size(), columns)) \
		* deck_editor_settings.card_display_size.x \
		+ float(maxi(mini(cards.size(), columns) - 1, 0)) * deck_editor_settings.card_gap
	var left := (deck_editor_settings.viewport_rect.size.x - total_width) / 2.0
	for index in cards.size():
		var row := index / columns
		var column := index % columns
		var card := cards[index]
		var button := _create_card_button(card)
		button.position = Vector2(
			left + float(column) * (deck_editor_settings.card_display_size.x
				+ deck_editor_settings.card_gap),
			card_y + float(row) * (deck_editor_settings.card_display_size.y
				+ deck_editor_settings.card_row_gap))
		_content.add_child(button)
	return card_y + float(rows) * deck_editor_settings.card_display_size.y \
		+ float(maxi(rows - 1, 0)) * deck_editor_settings.card_row_gap


func _create_card_button(card: CardDefinition) -> TextureButton:
	var button := TextureButton.new()
	button.name = "Card%d" % _card_buttons.size()
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.size = deck_editor_settings.card_display_size
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if _preset_deck_role() and not card.is_passive \
		else Control.CURSOR_POINTING_HAND
	if _preset_deck_role():
		if card.is_passive:
			button.pressed.connect(_on_preset_passive_pressed.bind(card))
	else:
		button.pressed.connect(_on_card_pressed.bind(card))
	button.mouse_entered.connect(_on_card_hover_start.bind(button, card))
	button.mouse_exited.connect(_on_card_hover_end)
	_card_buttons[card.card_id] = button

	var card_view := deck_editor_settings.card_scene.instantiate() as CardView
	if card_view == null:
		push_error("卡组编辑的卡面场景根节点必须是 CardView。")
		return button
	card_view.position = Vector2.ZERO
	card_view.scale = Vector2.ONE * deck_editor_settings.card_scale
	card_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(card_view)
	var short_description := card.description_short
	if short_description.is_empty():
		short_description = card.description
	card_view.show_card(card, _role.card_frame_texture_for(card.frame_state()),
		short_description)

	if _preset_deck_role() and not _is_selected_preset_passive(card):
		return button
	var mark := TextureRect.new()
	mark.name = "SelectionMark"
	mark.texture = deck_editor_settings.selection_mark_texture
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_SCALE
	mark.size = deck_editor_settings.selection_mark_size
	mark.position = Vector2(
		button.size.x - mark.size.x - deck_editor_settings.selection_mark_inset.x,
		deck_editor_settings.selection_mark_inset.y)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(mark)
	return button


func _refresh_selection() -> void:
	if _selection_label != null:
		_selection_label.text = _selection_text()
	for card_id in _card_buttons:
		var button := _card_buttons[card_id] as TextureButton
		if button == null:
			continue
		var selected: bool = _selected_active_ids.has(card_id) \
			or (_selected_passive != null and _selected_passive.card_id == card_id)
		var mark := button.get_node_or_null("SelectionMark") as TextureRect
		if mark != null:
			mark.visible = selected
	_refresh_confirm_state()


## 顶部计数文案：被动卡 / 非被动卡各一条。
func _selection_text() -> String:
	return deck_editor_settings.passive_count_template % [
			selected_passive_count(), deck_editor_settings.required_passive_count] \
		+ deck_editor_settings.selection_label_separator \
		+ deck_editor_settings.selection_count_template % [
			_selected_active_ids.size(), required_active_card_count()]


## 数量不满足要求时把「确定」变灰并禁用（点不动）。
func _refresh_confirm_state() -> void:
	if _confirm_button == null:
		return
	var complete := is_selection_complete()
	_confirm_button.disabled = not complete
	_confirm_button.modulate = Color.WHITE if complete \
		else deck_editor_settings.confirm_disabled_modulate
func _on_card_pressed(card: CardDefinition) -> void:
	if toggle_card(card) or card.is_passive:
		return
	# 已达上限：把提示贴在计数后面（下一次刷新就会恢复成正计数）
	if _selection_label != null:
		_selection_label.text = "%s（已达 %d 种上限，先取消一张）" % [
			_selection_text(), required_active_card_count()]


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
				+ direction * deck_editor_settings.scroll_wheel_step)
			get_viewport().set_input_as_handled()


func _update_scrollbar() -> void:
	if _scroll_thumb == null:
		return
	var track_height := _scroll_track.size.y
	var max_scroll := _max_scroll_offset()
	var thumb_height := track_height
	if max_scroll > 0.0:
		thumb_height = clampf(
			track_height * _viewport.size.y / _content_height,
			deck_editor_settings.scroll_thumb_minimum_height,
			track_height)
	_scroll_thumb.size = Vector2(_scroll_track.size.x, thumb_height)
	var available_track := track_height - thumb_height
	var ratio := _scroll_offset / max_scroll if max_scroll > 0.0 else 0.0
	_scroll_thumb.position.y = available_track * ratio


func _max_scroll_offset() -> float:
	if _viewport == null:
		return 0.0
	return maxf(_content_height - _viewport.size.y, 0.0)


func _return_to_role_select() -> bool:
	var target := deck_editor_settings.role_select_scene_path
	if target.is_empty():
		push_error("卡组编辑的角色选择返回场景尚未配置。")
		return false
	var error := get_tree().change_scene_to_file(target)
	if error != OK:
		push_error("无法返回角色选择界面：%s（错误 %d）" % [target, error])
		return false
	return true

## 新角色选择区：网瘾三套卡组 / 一念两条路线。
func _build_role_selectors() -> void:
	var bar := get_node_or_null("RoleSelectors") as HBoxContainer
	if bar != null:
		for child in bar.get_children():
			child.queue_free()


func _preset_deck_role() -> bool:
	return _role != null and not _role.deck_options.is_empty()


func _selected_preset_deck() -> DeckDefinition:
	if not _preset_deck_role() or _role.deck_options.is_empty():
		return null
	var index := clampi(_session.selected_deck_index(_role), 0, _role.deck_options.size() - 1)
	return _role.deck_options[index]
func _reset_and_reload() -> void:
	_selected_active_ids.clear()
	_selected_passive = null
	if _content != null:
		for child in _content.get_children():
			_content.remove_child(child)
			child.queue_free()
	_card_buttons.clear()
	_load_current_selection()
	_build_card_content()


func _on_deck_option_selected(index: int) -> void:
	_session.select_deck_option(_role, index)
	_reset_and_reload()
	_build_role_selectors()


## 网瘾：点击被动卡 → 选择其对应卡组，并刷新下方主动卡展示。
func _on_preset_passive_pressed(card: CardDefinition) -> void:
	if card == null or not _preset_deck_role():
		return
	for index in _role.deck_options.size():
		var option := _role.deck_options[index]
		if option != null and option.passive_card != null \
				and option.passive_card.card_id == card.card_id:
			_session.select_deck_option(_role, index)
			_reset_and_reload()
			return


## 网瘾少年：该被动卡是否为当前选中流派的被动卡。
func _is_selected_preset_passive(card: CardDefinition) -> bool:
	if card == null or not card.is_passive or not _preset_deck_role():
		return false
	var preset := _selected_preset_deck()
	return preset != null and preset.passive_card != null \
		and preset.passive_card.card_id == card.card_id
