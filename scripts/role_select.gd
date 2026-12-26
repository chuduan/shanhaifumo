extends Control

## 角色选择界面：整屏角色海报 + 描述面板 + 下方三个角色方框 + 返回/切换/卡组编辑/秘技/开始战斗按钮。
##
## 布局与贴图全部来自 data/role_select_settings.tres（见 05_ui_hud.md 的「角色选择界面约定」）。
## 角色内容（海报、剪影、秘技图案、文案）当前一律为空，界面结构先立起来；
## 增加角色只需往配置的 roles 数组里加条目，不必改脚本。
##
## 描述面板的顶部一行从左到右是「名字 → 污染值图标 → 污染值上限 → 秘技按钮」，
## 秘技是面板的子节点（坐标相对面板），因此面板移动时它跟着走。

@export var role_select_settings: RoleSelectSettings

## 下方三个方框的下标含义，顺序与 slot_positions 一致。
const SLOT_CURRENT := 1
const SLOT_COUNT := 3

var _current_index: int = 0

## 角色选择界面新手教程（决策 #306）：仅教程模式 + 未看过时创建。
const TUTORIAL_SETTINGS_PATH := "res://data/tutorial_settings.tres"
var _role_select_overlay: TutorialOverlay
var _role_select_steps: Array[TutorialStep] = []
var _role_select_step_index: int = 0

var _background: TextureRect
var _slots: Array[Control] = []
var _slot_silhouettes: Array[TextureRect] = []
var _description_panel: TextureRect
var _name_label: Label
var _pollution_icon: SinanCompass
var _pollution_max_label: Label
var _intro_label: Label
var _ability_label: Label
var _tagline_label: Label
var _description_label: Label
var _back_button: TextureButton
var _prev_button: TextureButton
var _next_button: TextureButton
var _deck_edit_button: TextureButton
var _ultimate_button: TextureButton
var _start_battle_button: TextureButton
var _ultimate_chooser_panel: Panel
var _ultimate_icon_grid: GridContainer
var _ultimate_description_panel: Panel
var _ultimate_description_name: Label
var _ultimate_description_effect: Label
var _ultimate_description_unlock: Label


func _ready() -> void:
	_play_role_music()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if role_select_settings == null:
		push_error("RoleSelect requires a RoleSelectSettings resource.")
		return
	_build_background()
	_build_slots()
	_build_description_panel()
	_build_buttons()
	_build_ultimate_chooser()
	_restore_selected_role()
	_refresh()
	_setup_role_select_tutorial()


## 教程模式下首次进入角色选择：用提示层逐步高亮各按钮并说明作用（决策 #306）。
func _setup_role_select_tutorial() -> void:
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session == null or not session.tutorial_mode:
		return
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and saves.has_method("is_role_select_tutorial_seen") \
			and saves.is_role_select_tutorial_seen():
		return
	var settings := load(TUTORIAL_SETTINGS_PATH) as TutorialSettings
	if settings == null or settings.role_select_steps.is_empty():
		return
	_role_select_steps.clear()
	for step in settings.role_select_steps:
		if step != null:
			_role_select_steps.append(step)
	_role_select_step_index = 0
	_role_select_overlay = TutorialOverlay.new()
	_role_select_overlay.name = "RoleSelectTutorial"
	_role_select_overlay.settings = settings
	add_child(_role_select_overlay)
	_role_select_overlay.advance_requested.connect(_on_role_select_tutorial_advance)
	_show_role_select_tutorial_step()


func _show_role_select_tutorial_step() -> void:
	if _role_select_overlay == null:
		return
	if _role_select_step_index < 0 or _role_select_step_index >= _role_select_steps.size():
		_finish_role_select_tutorial()
		return
	var step := _role_select_steps[_role_select_step_index]
	_role_select_overlay.show_step(step.title, step.text,
		_role_select_anchor_rects(step.anchor), true,
		_role_select_step_index + 1, _role_select_steps.size())


func _on_role_select_tutorial_advance() -> void:
	if _role_select_overlay == null:
		return
	_role_select_step_index += 1
	if _role_select_step_index >= _role_select_steps.size():
		_finish_role_select_tutorial()
	else:
		_show_role_select_tutorial_step()


func _finish_role_select_tutorial() -> void:
	if _role_select_overlay != null:
		_role_select_overlay.hide_overlay()
		_role_select_overlay.queue_free()
		_role_select_overlay = null
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and saves.has_method("mark_role_select_tutorial_seen"):
		saves.mark_role_select_tutorial_seen()
	_role_select_steps.clear()
	_role_select_step_index = 0


## 锚点字段 → 一组屏幕矩形：支持用 `|` 写多个锚点（如 `prev|next`）。
func _role_select_anchor_rects(anchor_field: String) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if anchor_field.is_empty():
		return rects
	for anchor_id in anchor_field.split("|", false):
		var rect := _role_select_anchor_rect(anchor_id.strip_edges())
		if rect.has_area():
			rects.append(rect)
	return rects


## 单个锚点名 → 屏幕矩形（`slots` 是三个角色方框的并集）。
func _role_select_anchor_rect(anchor_id: String) -> Rect2:
	if anchor_id == "slots":
		var union := Rect2()
		for slot in _slots:
			if slot == null or not slot.is_visible_in_tree():
				continue
			var slot_rect := slot.get_global_rect()
			if not slot_rect.has_area():
				continue
			union = slot_rect if not union.has_area() else union.merge(slot_rect)
		return union
	var node := _role_select_anchor_node(anchor_id)
	return node.get_global_rect() if node != null else Rect2()


## 单个锚点名 → 角色选择界面上的控件。
func _role_select_anchor_node(anchor_id: String) -> Control:
	match anchor_id:
		"back":
			return _back_button
		"prev":
			return _prev_button
		"next":
			return _next_button
		"deck_edit":
			return _deck_edit_button
		"ultimate":
			return _ultimate_button
		"start":
			return _start_battle_button
		"description":
			return _description_panel
		"slots":
			return get_node_or_null("RoleSlots") as Control
	return null


## 当前是否正在显示角色选择新手教程（测试/调试用）。
func is_role_select_tutorial_showing() -> bool:
	return _role_select_overlay != null


## 当前显示的教程步骤（没有则为 null）。
func current_role_select_tutorial_step() -> TutorialStep:
	if _role_select_steps.is_empty() or _role_select_step_index < 0 \
			or _role_select_step_index >= _role_select_steps.size():
		return null
	return _role_select_steps[_role_select_step_index]


func _restore_selected_role() -> void:
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session == null or session.selected_role == null:
		return
	for index in role_select_settings.roles.size():
		if role_select_settings.roles[index].role_id == session.selected_role.role_id:
			_current_index = index
			return


## 当前选中的角色下标。
func get_current_index() -> int:
	return _current_index


## 当前选中的角色；角色列表为空时返回 null。
func get_current_role() -> RoleDefinition:
	if role_select_settings == null or role_select_settings.roles.is_empty():
		return null
	return role_select_settings.roles[_current_index]


## 指定方框当前的不透明度，供测试核对「未选中的方框淡化」。
func get_slot_opacity(slot: int) -> float:
	if slot < 0 or slot >= _slots.size():
		return 0.0
	return _slots[slot].modulate.a


## 切换角色。index 会按角色数量循环，负数也能正确回绕。
func select_role(index: int) -> void:
	var count := role_select_settings.roles.size()
	if count == 0:
		return
	_current_index = wrapi(index, 0, count)
	_refresh()
	_close_ultimate_chooser()


func _input(event: InputEvent) -> void:
	if _ultimate_chooser_panel == null or not _ultimate_chooser_panel.visible:
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT \
			or not event.pressed:
		return
	var pointer: Vector2 = event.position
	var inside_popup := _ultimate_chooser_panel.get_global_rect().has_point(pointer)
	if _ultimate_description_panel.visible:
		inside_popup = inside_popup \
			or _ultimate_description_panel.get_global_rect().has_point(pointer)
	inside_popup = inside_popup or _ultimate_button.get_global_rect().has_point(pointer)
	if not inside_popup:
		_close_ultimate_chooser()
		get_viewport().set_input_as_handled()


func _build_background() -> void:
	_background = TextureRect.new()
	_background.name = "Background"
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	# 背景是装饰，必须忽略鼠标，否则会吃掉上层按钮的点击。
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)


func _build_slots() -> void:
	var root_layer := Control.new()
	root_layer.name = "RoleSlots"
	root_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_layer)

	var positions := role_select_settings.slot_positions
	for index in SLOT_COUNT:
		var slot := Control.new()
		slot.name = "Slot%d" % index
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.size = role_select_settings.slot_size
		if index < positions.size():
			slot.position = positions[index]
		root_layer.add_child(slot)

		var frame := TextureRect.new()
		frame.name = "Frame"
		frame.texture = role_select_settings.role_slot_frame_texture
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot.add_child(frame)

		var silhouette := TextureRect.new()
		silhouette.name = "Silhouette"
		silhouette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# 剪影保持比例居中，尺寸变了也不会被拉变形。
		silhouette.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var margin := role_select_settings.slot_silhouette_margin
		silhouette.position = Vector2(margin, margin)
		silhouette.size = role_select_settings.slot_size - Vector2(margin, margin) * 2.0
		slot.add_child(silhouette)

		_slots.append(slot)
		_slot_silhouettes.append(silhouette)


func _build_description_panel() -> void:
	_description_panel = TextureRect.new()
	_description_panel.name = "DescriptionPanel"
	_description_panel.texture = role_select_settings.description_panel_texture
	_description_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_description_panel.stretch_mode = TextureRect.STRETCH_SCALE
	_description_panel.position = role_select_settings.description_panel_position
	_description_panel.size = role_select_settings.description_panel_size
	_description_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_description_panel)

	_name_label = _create_panel_label("NameLabel", role_select_settings.name_font_size,
		role_select_settings.name_offset)
	_pollution_icon = SinanCompass.new()
	_pollution_icon.name = "PollutionIcon"
	_pollution_icon.sinan_settings = role_select_settings.pollution_sinan_settings
	_pollution_icon.position = role_select_settings.pollution_icon_offset
	_pollution_icon.size = role_select_settings.pollution_icon_size
	_pollution_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_description_panel.add_child(_pollution_icon)
	# 局外：不画黑色扫过区，司南柄缓慢自转（决策 #308）。
	_pollution_icon.set_sweep_enabled(false)
	_pollution_icon.set_auto_spin(true)

	_pollution_max_label = _create_panel_label("PollutionMaxLabel",
		role_select_settings.pollution_max_font_size, role_select_settings.pollution_max_offset)
	_intro_label = _create_panel_label("IntroLabel", role_select_settings.intro_font_size,
		role_select_settings.intro_offset, true)
	_ability_label = _create_panel_label("AbilityLabel", role_select_settings.ability_font_size,
		role_select_settings.ability_offset, true)
	_tagline_label = _create_panel_label("TaglineLabel", role_select_settings.tagline_font_size,
		role_select_settings.tagline_offset, true)
	_description_label = _create_panel_label("DescriptionLabel",
		role_select_settings.description_font_size,
		role_select_settings.description_offset, true)


## 描述面板里的文字：位置取「相对面板左上角的偏移」，字号与颜色来自配置。
## wrap 为真时按配置的换行宽度折行（简介/能力是长文本，需要限制在面板内）。
func _create_panel_label(node_name: String, font_size: int, offset: Vector2,
		wrap: bool = false) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = offset
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", role_select_settings.text_color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = role_select_settings.description_text_wrap_width
	_description_panel.add_child(label)
	return label


func _build_buttons() -> void:
	_back_button = _create_smart_button("BackButton", self,
		role_select_settings.back_button_position,
		role_select_settings.back_button_size, role_select_settings.back_texture_normal)
	_back_button.pressed.connect(_on_back_pressed)

	_prev_button = _create_smart_button("PrevButton", self,
		role_select_settings.prev_button_position,
		role_select_settings.prev_button_size, role_select_settings.prev_texture_normal)
	_prev_button.pressed.connect(_on_prev_pressed)

	_next_button = _create_smart_button("NextButton", self,
		role_select_settings.next_button_position,
		role_select_settings.next_button_size, role_select_settings.next_texture_normal)
	_next_button.pressed.connect(_on_next_pressed)

	_deck_edit_button = _create_smart_button("DeckEditButton", self,
		role_select_settings.deck_edit_button_position,
		role_select_settings.deck_edit_button_size,
		role_select_settings.deck_edit_texture_normal)
	_deck_edit_button.pressed.connect(_on_deck_edit_pressed)
	_add_button_label(_deck_edit_button, role_select_settings.deck_edit_label_text)

	_start_battle_button = _create_smart_button("StartBattleButton", self,
		role_select_settings.start_battle_button_position,
		role_select_settings.start_battle_button_size,
		role_select_settings.start_battle_texture_normal)
	_start_battle_button.pressed.connect(_on_start_battle_pressed)
	_start_battle_button.set_meta("sfx_id", "start_battle")
	_add_button_label(_start_battle_button, role_select_settings.start_battle_label_text)
	# 它会被禁用（卡组没编辑完成 / 角色或关卡未配置），届时悬浮显示一行小字说明缺什么。
	ButtonHint.attach(_start_battle_button, role_select_settings.button_hint_font_size,
		role_select_settings.button_hint_color,
		role_select_settings.button_hint_bottom_margin,
		role_select_settings.button_hint_height)

	# 秘技按钮不用三态贴图：贴图取自当前角色的秘技图案（没有就用圆形底衬），
	# 交互一律靠 modulate 的明暗变化表示。它排在描述面板的右上角，所以挂在面板下。
	_ultimate_button = _create_state_button("UltimateButton", _description_panel,
		role_select_settings.ultimate_button_offset,
		role_select_settings.ultimate_button_size,
		role_select_settings.ultimate_backdrop_texture, null, null)
	_ultimate_button.mouse_entered.connect(_update_ultimate_modulate)
	_ultimate_button.mouse_exited.connect(_update_ultimate_modulate)
	_ultimate_button.button_down.connect(_update_ultimate_modulate)
	_ultimate_button.button_up.connect(_update_ultimate_modulate)
	_ultimate_button.pressed.connect(_on_ultimate_pressed)
	_ultimate_button.set_meta("sfx_id", "ultimate_click")
	_add_button_label(_ultimate_button, role_select_settings.ultimate_label_text)
	_update_ultimate_modulate()


func _build_ultimate_chooser() -> void:
	_ultimate_chooser_panel = Panel.new()
	_ultimate_chooser_panel.name = "UltimateChooserPanel"
	_ultimate_chooser_panel.visible = false
	_ultimate_chooser_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_ultimate_chooser_panel.add_theme_stylebox_override("panel", _ultimate_stylebox(
		role_select_settings.ultimate_chooser_background_color,
		role_select_settings.ultimate_chooser_border_color,
		role_select_settings.ultimate_chooser_border_width,
		role_select_settings.ultimate_chooser_corner_radius))
	add_child(_ultimate_chooser_panel)

	_ultimate_icon_grid = GridContainer.new()
	_ultimate_icon_grid.name = "IconGrid"
	_ultimate_icon_grid.mouse_filter = Control.MOUSE_FILTER_STOP
	_ultimate_chooser_panel.add_child(_ultimate_icon_grid)

	_ultimate_description_panel = Panel.new()
	_ultimate_description_panel.name = "UltimateDescriptionPanel"
	_ultimate_description_panel.visible = false
	_ultimate_description_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_ultimate_description_panel.add_theme_stylebox_override("panel", _ultimate_stylebox(
		role_select_settings.ultimate_description_background_color,
		role_select_settings.ultimate_description_border_color,
		role_select_settings.ultimate_description_border_width,
		role_select_settings.ultimate_description_corner_radius))
	add_child(_ultimate_description_panel)
	_build_ultimate_description_labels()


func _ultimate_stylebox(background: Color, border: Color, border_width: int,
		corner_radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(corner_radius)
	return style


func _build_ultimate_description_labels() -> void:
	var padding := role_select_settings.ultimate_description_padding
	var text_width := role_select_settings.ultimate_description_panel_size.x - padding.x * 2.0
	_ultimate_description_name = _ultimate_description_label(
		"UltimateName", role_select_settings.ultimate_description_title_font_size)
	_ultimate_description_name.position = padding
	_ultimate_description_name.size = Vector2(
		text_width, role_select_settings.ultimate_description_title_height)
	_ultimate_description_effect = _ultimate_description_label(
		"UltimateEffect", role_select_settings.ultimate_description_body_font_size)
	_ultimate_description_effect.position = Vector2(
		padding.x,
		padding.y + role_select_settings.ultimate_description_title_height
			+ role_select_settings.ultimate_description_section_gap)
	_ultimate_description_effect.size = Vector2(
		text_width, role_select_settings.ultimate_description_effect_height)
	_ultimate_description_unlock = _ultimate_description_label(
		"UnlockCondition", role_select_settings.ultimate_description_body_font_size)
	_ultimate_description_unlock.position = Vector2(
		padding.x,
		_ultimate_description_effect.position.y + _ultimate_description_effect.size.y
			+ role_select_settings.ultimate_description_section_gap)
	_ultimate_description_unlock.size = Vector2(
		text_width,
		role_select_settings.ultimate_description_panel_size.y
			- _ultimate_description_unlock.position.y - padding.y)


func _ultimate_description_label(node_name: String, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override(
		"font_color", role_select_settings.ultimate_description_text_color)
	_ultimate_description_panel.add_child(label)
	return label


## 状态按钮的公共构造（目前只给秘技按钮用：三态参数传 null，表态靠 modulate）。
## position 相对 parent：传 self 就是画布坐标，传描述面板就是面板内偏移。
func _create_state_button(node_name: String, parent: Control, position: Vector2, size: Vector2,
		normal: Texture2D, hover: Texture2D, pressed: Texture2D) -> TextureButton:
	var button := TextureButton.new()
	button.name = node_name
	button.texture_normal = normal
	button.texture_hover = hover
	button.texture_pressed = pressed
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.position = position
	button.size = size
	parent.add_child(button)
	return button


## 单贴图按钮的公共构造：悬停 / 按下由 SmartButton 程序化表态，不再需要三态贴图。
## 秘技按钮不走这里——它靠 `modulate` 明暗表态，仍由 `_create_state_button()` 创建。
func _create_smart_button(node_name: String, parent: Control, position: Vector2,
		size: Vector2, normal: Texture2D) -> TextureButton:
	var button := SmartButton.new()
	button.name = node_name
	button.texture_normal = normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.position = position
	button.size = size
	parent.add_child(button)
	return button


func _add_button_label(button: TextureButton, text: String) -> void:
	if text.is_empty():
		return
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = text
	# 贴图不带字，文字由这个 Label 渲染；它必须忽略鼠标，否则会吃掉按钮的点击。
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# 按钮底是墨色，文字必须用浅色（不能用描述面板的深色 text_color，那样看不见）。
	label.add_theme_color_override("font_color", role_select_settings.button_label_color)
	label.add_theme_font_size_override("font_size", role_select_settings.button_label_font_size)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(label)


func _refresh() -> void:
	_close_ultimate_chooser()
	var role := get_current_role()
	var session := get_node_or_null("/root/RunSession") as GameSession
	_background.texture = role_select_settings.poster_fallback_texture
	if role != null and role.poster_texture != null:
		_background.texture = role.poster_texture

	_update_slots()
	_update_description(role)
	_refresh_deck_selector(role)
	if _ultimate_button != null:
		_ultimate_button.disabled = session != null and role != null \
			and not session.can_select_ultimate(role)
		_update_ultimate_modulate()
	_update_ultimate_texture(role)
	_rebuild_ultimate_choices(role)
	# 教程关：这一关用**教程专用卡组**，不要求也不允许再进卡组编辑（见 12_levels.md）。
	var tutorial := session != null and session.tutorial_mode
	if _deck_edit_button != null:
		_deck_edit_button.disabled = tutorial
		_deck_edit_button.modulate = role_select_settings.start_battle_disabled_modulate \
			if tutorial else Color.WHITE
		var tutorial_settings := session.tutorial_settings() if tutorial else null
		var deck_hint := tutorial_settings.deck_edit_disabled_hint_text \
			if tutorial_settings != null else ""
		ButtonHint.set_text(_deck_edit_button, deck_hint)
		_deck_edit_button.tooltip_text = deck_hint
	if _start_battle_button != null:
		var encounter_unconfigured := session != null and session.has_selected_level() \
			and not session.has_current_encounter()
		# 角色自身的配置是否完整。**默认卡组是空的**（决策 #95），所以这里不再看卡组张数——
		# 卡组是否可开打由 `deck_ready` 单独判定，避免把"还没组卡"误报成"角色未配置"。
		var role_ready := role != null and role.pollution_max > 0
		# 卡组必须**编辑完成**：被动卡正好 1 张、非被动卡正好 10 张
		var deck_ready := session != null and session.is_deck_ready(role)
		var role_unconfigured := session != null and session.has_current_encounter() \
			and not role_ready
		_start_battle_button.disabled = encounter_unconfigured or role_unconfigured \
			or not deck_ready
		var tooltip_text := ""
		var hint_text := ""
		if encounter_unconfigured:
			tooltip_text = "当前关卡阶段尚未配置遭遇。"
			hint_text = role_select_settings.encounter_unconfigured_hint_text
		elif role_unconfigured:
			tooltip_text = "当前角色的生命上限或卡组尚未配置。"
			hint_text = role_select_settings.role_unconfigured_hint_text
		elif not deck_ready:
			tooltip_text = role_select_settings.deck_incomplete_tooltip_text
			hint_text = role_select_settings.deck_incomplete_hint_text
		elif tutorial:
			# 教程关的横幅：说明这一关用默认卡组、直接开打。
			var tutorial_settings := session.tutorial_settings()
			tooltip_text = tutorial_settings.role_select_hint_text \
				if tutorial_settings != null else ""
			hint_text = tooltip_text
		elif session != null and session.has_current_encounter():
			tooltip_text = "进入第 %d 阶段。" % session.current_stage_number()
		_start_battle_button.tooltip_text = tooltip_text
		# 三态贴图没有禁用态：不自己压暗的话，禁用的按钮看起来仍和可点的一样亮。
		_start_battle_button.modulate = role_select_settings.start_battle_disabled_modulate \
			if _start_battle_button.disabled else Color.WHITE
		ButtonHint.set_text(_start_battle_button, hint_text)


## 三个方框固定表示「上一个 / 目前 / 下一个」，切换是循环的。
func _update_slots() -> void:
	var count := role_select_settings.roles.size()
	for index in SLOT_COUNT:
		var offset := index - SLOT_CURRENT
		var role: RoleDefinition = null
		if count > 0:
			role = role_select_settings.roles[wrapi(_current_index + offset, 0, count)]
		_slot_silhouettes[index].texture = role.silhouette_texture if role != null else null
		# 未选中的方框（左右两个）整体淡化，中间保持原样。
		_slots[index].modulate.a = 1.0 if index == SLOT_CURRENT \
			else role_select_settings.slot_unselected_opacity


func _update_description(role: RoleDefinition) -> void:
	_name_label.text = role.display_name if role != null else ""
	_pollution_max_label.text = role.pollution_max_text if role != null else ""
	_intro_label.text = role.intro_text if role != null else ""
	_ability_label.text = role.ability_text if role != null else ""
	if _tagline_label != null:
		_tagline_label.text = role.tagline_text if role != null else ""
	if _description_label != null:
		_description_label.text = role.description_text if role != null else ""
	_layout_description_text()


## 描述面板的自适应布局：四段长文案按固定字号从 intro_offset.y 起依次向下排，
## 高度按实际折行结果计算；最后把面板本身向下（必要时向上）扩大到刚好容纳全部文字。
## 不缩小字号：文字多少只影响面板高度，不影响可读性。
func _layout_description_text() -> void:
	if _description_panel == null or role_select_settings == null:
		return
	var settings := role_select_settings
	var width := settings.description_text_wrap_width
	var entries: Array = [
		[_intro_label, settings.intro_offset],
		[_tagline_label, settings.tagline_offset],
		[_description_label, settings.description_offset],
		[_ability_label, settings.ability_offset],
	]
	var cursor_y := settings.intro_offset.y
	var content_bottom := cursor_y
	for entry in entries:
		var label := entry[0] as Label
		var offset := entry[1] as Vector2
		if label == null:
			continue
		if label.text.strip_edges().is_empty():
			label.visible = false
			continue
		label.visible = true
		label.position.x = offset.x
		label.size = Vector2(width, 0.0)
		var height := label.get_minimum_size().y
		if height <= 0.0:
			height = label.get_combined_minimum_size().y
		label.size = Vector2(width, height)
		label.position.y = cursor_y
		content_bottom = label.position.y + height
		cursor_y = content_bottom + settings.description_text_gap
	var required_height := content_bottom + settings.description_panel_bottom_padding
	var base_size := settings.description_panel_size
	var panel_height := maxf(base_size.y, required_height)
	var panel_position := settings.description_panel_position
	var slot_top := INF
	for slot_position in settings.slot_positions:
		slot_top = minf(slot_top, slot_position.y)
	if is_inf(slot_top):
		slot_top = 1080.0
	var max_bottom := slot_top - settings.description_panel_slot_gap
	if panel_position.y + panel_height > max_bottom:
		panel_position.y = maxf(settings.description_panel_min_top, max_bottom - panel_height)
	_description_panel.position = panel_position
	_description_panel.size = Vector2(base_size.x, panel_height)


func _update_ultimate_texture(role: RoleDefinition) -> void:
	var texture := role_select_settings.ultimate_backdrop_texture
	var ultimate := _selected_ultimate(role)
	if ultimate != null and ultimate.ultimate_texture != null:
		texture = ultimate.ultimate_texture
	_ultimate_button.texture_normal = texture
	var session := get_node_or_null("/root/RunSession") as GameSession
	var locked := session != null and role != null and not session.can_select_ultimate(role)
	_ultimate_button.tooltip_text = role_select_settings.ultimate_passive_required_tooltip_text \
		if locked else _ultimate_tooltip(role)
	# 秘技是「圆画在正方形里」，不跟掩码的话四角空白处也会响应（见 ClickMask）。
	# 图案随角色变化，所以掩码也要跟着重建；角色的图案画布未必等于按钮尺寸，
	# 因此把掩码缩放到按钮尺寸，让命中区与按钮矩形严格对应。
	_ultimate_button.texture_click_mask = ClickMask.from_texture(
		texture, role_select_settings.ultimate_button_size)


func _ultimate_tooltip(role: RoleDefinition) -> String:
	var ultimate := _selected_ultimate(role)
	if ultimate == null:
		return ""
	return "%s\n%s\n解封条件：%s" % [
		ultimate.ultimate_name, ultimate.ultimate_description, ultimate.unlock_description]


func _selected_ultimate(role: RoleDefinition) -> UltimateDefinition:
	if role == null:
		return null
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session != null:
		return session.selected_ultimate_for(role)
	return role.ultimates[0] if not role.ultimates.is_empty() else null


func _rebuild_ultimate_choices(role: RoleDefinition) -> void:
	_close_ultimate_chooser()
	for child in _ultimate_icon_grid.get_children():
		_ultimate_icon_grid.remove_child(child)
		child.queue_free()
	var session := get_node_or_null("/root/RunSession") as GameSession
	var choices: Array[UltimateDefinition] = []
	if role != null:
		choices = role.ultimates
	if session != null and role != null:
		choices = session.ultimate_choices_for(role)
	if role == null or choices.is_empty():
		return
	var selected := _selected_ultimate(role)
	var count := choices.size()
	var columns := maxi(1, mini(role_select_settings.ultimate_chooser_columns, count))
	var rows := ceili(float(count) / columns)
	var padding := role_select_settings.ultimate_chooser_padding
	var gap := role_select_settings.ultimate_chooser_icon_gap
	var icon_size := role_select_settings.ultimate_chooser_icon_size
	_ultimate_icon_grid.columns = columns
	_ultimate_icon_grid.add_theme_constant_override("h_separation", int(gap))
	_ultimate_icon_grid.add_theme_constant_override("v_separation", int(gap))
	_ultimate_chooser_panel.custom_minimum_size = role_select_settings.ultimate_chooser_minimum_size
	_ultimate_icon_grid.position = padding
	for ultimate in choices:
		var icon := TextureButton.new()
		icon.name = "UltimateIcon_%s" % ultimate.ultimate_id
		icon.set_meta("ultimate_id", ultimate.ultimate_id)
		icon.texture_normal = ultimate.ultimate_texture \
			if ultimate.ultimate_texture != null else role_select_settings.ultimate_backdrop_texture
		icon.ignore_texture_size = true
		icon.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = icon_size
		icon.size = icon_size
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.modulate = role_select_settings.ultimate_chooser_selected_modulate \
			if ultimate == selected else Color.WHITE
		icon.mouse_entered.connect(_show_ultimate_description.bind(ultimate))
		icon.mouse_exited.connect(_hide_ultimate_description)
		icon.pressed.connect(_select_ultimate.bind(role, ultimate.ultimate_id))
		_ultimate_icon_grid.add_child(icon)
	_ultimate_chooser_panel.reset_size()
	var grid_width := padding.x * 2.0 + columns * icon_size.x + (columns - 1) * gap
	var grid_height := padding.y * 2.0 + rows * icon_size.y + (rows - 1) * gap
	var dimensions := Vector2(
		maxf(role_select_settings.ultimate_chooser_minimum_size.x, grid_width),
		maxf(role_select_settings.ultimate_chooser_minimum_size.y, grid_height))
	_ultimate_chooser_panel.size = dimensions
	_ultimate_icon_grid.position = padding
	_ultimate_icon_grid.size = dimensions - padding * 2.0
	var button_rect := _ultimate_button.get_global_rect()
	_ultimate_chooser_panel.global_position = Vector2(
		button_rect.position.x - role_select_settings.ultimate_chooser_button_gap
			- dimensions.x,
		button_rect.position.y + (button_rect.size.y - dimensions.y) / 2.0)
	var description_size := role_select_settings.ultimate_description_panel_size
	_ultimate_description_panel.size = description_size
	_ultimate_description_panel.global_position = Vector2(
		_ultimate_chooser_panel.global_position.x - role_select_settings.ultimate_description_gap
			- description_size.x,
		_ultimate_chooser_panel.global_position.y
			+ (dimensions.y - description_size.y) / 2.0)
	_ultimate_description_panel.move_to_front()
	_ultimate_chooser_panel.move_to_front()


func _show_ultimate_description(ultimate: UltimateDefinition) -> void:
	_ultimate_description_name.text = ultimate.ultimate_name
	_ultimate_description_effect.text = ultimate.ultimate_description
	_ultimate_description_unlock.text = "解封条件：%s" % ultimate.unlock_description
	_ultimate_description_panel.show()


func _hide_ultimate_description() -> void:
	_ultimate_description_panel.hide()


func _select_ultimate(role: RoleDefinition, ultimate_id: String) -> void:
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session == null or not session.select_ultimate(role, ultimate_id):
		return
	_close_ultimate_chooser()
	_update_ultimate_texture(role)
	for icon in _ultimate_icon_grid.get_children():
		var icon_button := icon as TextureButton
		if icon_button != null:
			icon_button.modulate = role_select_settings.ultimate_chooser_selected_modulate \
				if str(icon_button.get_meta("ultimate_id")) == ultimate_id else Color.WHITE


func _close_ultimate_chooser() -> void:
	if _ultimate_chooser_panel != null:
		_ultimate_chooser_panel.hide()
	if _ultimate_description_panel != null:
		_ultimate_description_panel.hide()


func _update_ultimate_modulate() -> void:
	if _ultimate_button == null:
		return
	if _ultimate_button.disabled:
		_ultimate_button.modulate = role_select_settings.ultimate_disabled_modulate
		return
	_ultimate_button.modulate = role_select_settings.ultimate_color(
		_ultimate_button.is_pressed(), _ultimate_button.is_hovered())


func _on_prev_pressed() -> void:
	select_role(_current_index - 1)


func _on_next_pressed() -> void:
	select_role(_current_index + 1)


func _on_back_pressed() -> void:
	_change_to_target(role_select_settings.back_target_scene_path, "返回")


func _on_deck_edit_pressed() -> void:
	var role := get_current_role()
	var session := get_node_or_null("/root/RunSession") as GameSession
	if role == null or session == null:
		push_error("打开卡组编辑需要已选角色与 RunSession。")
		return
	session.select_role(role)
	_change_to_target(role_select_settings.deck_edit_target_scene_path, "卡组编辑")


func _on_ultimate_pressed() -> void:
	var role := get_current_role()
	if role == null or role.ultimates.is_empty():
		return
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session != null and not session.can_select_ultimate(role):
		return
	_rebuild_ultimate_choices(role)
	_ultimate_chooser_panel.show()


func _on_start_battle_pressed() -> void:
	var session := get_node_or_null("/root/RunSession") as GameSession
	var role := get_current_role()
	if session != null and role != null:
		session.select_role(role)
	_change_to_target(role_select_settings.start_battle_target_scene_path, "开始战斗")


func _change_to_target(path: String, label: String) -> void:
	if path.is_empty():
		push_warning("%s 的目标场景尚未配置，暂时不跳转。" % label)
		return
	get_tree().change_scene_to_file(path)

## 卡组选择改到「卡组编辑」里通过被动卡完成，角色选择界面不再放按钮。
func _refresh_deck_selector(role: RoleDefinition) -> void:
	var old := get_node_or_null("DeckSelector")
	if old != null:
		old.queue_free()


## 选人界面音乐跟随所选关卡所属地图（山经 / 海经），决策 #239。
func _play_role_music() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	var session := get_node_or_null("/root/RunSession")
	var map_id := ""
	if session != null:
		map_id = session.selected_map_id
	audio.play_music(audio.track_for_map(map_id))
