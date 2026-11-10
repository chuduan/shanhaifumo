extends Control

## 角色选择界面：整屏角色海报 + 描述面板 + 下方三个角色方框 + 返回/切换/卡组编辑/奥义/开始战斗按钮。
##
## 布局与贴图全部来自 data/role_select_settings.tres（见 05_ui_hud.md 的「角色选择界面约定」）。
## 角色内容（海报、剪影、奥义图案、文案）当前一律为空，界面结构先立起来；
## 增加角色只需往配置的 roles 数组里加条目，不必改脚本。
##
## 描述面板的顶部一行从左到右是「名字 → 污染值图标 → 污染值上限 → 奥义按钮」，
## 奥义是面板的子节点（坐标相对面板），因此面板移动时它跟着走。

@export var role_select_settings: RoleSelectSettings

## 下方三个方框的下标含义，顺序与 slot_positions 一致。
const SLOT_PREVIOUS := 0
const SLOT_CURRENT := 1
const SLOT_NEXT := 2
const SLOT_COUNT := 3

var _current_index: int = 0

var _background: TextureRect
var _slots: Array[Control] = []
var _slot_silhouettes: Array[TextureRect] = []
var _description_panel: TextureRect
var _name_label: Label
var _pollution_icon: TextureRect
var _pollution_max_label: Label
var _intro_label: Label
var _ability_label: Label
var _back_button: TextureButton
var _prev_button: TextureButton
var _next_button: TextureButton
var _deck_edit_button: TextureButton
var _ultimate_button: TextureButton
var _start_battle_button: TextureButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if role_select_settings == null:
		push_error("RoleSelect requires a RoleSelectSettings resource.")
		return
	_build_background()
	_build_slots()
	_build_description_panel()
	_build_buttons()
	_restore_selected_role()
	_refresh()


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
	_pollution_icon = TextureRect.new()
	_pollution_icon.name = "PollutionIcon"
	_pollution_icon.texture = role_select_settings.pollution_icon_texture
	_pollution_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pollution_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_pollution_icon.position = role_select_settings.pollution_icon_offset
	_pollution_icon.size = role_select_settings.pollution_icon_size
	_pollution_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_description_panel.add_child(_pollution_icon)

	_pollution_max_label = _create_panel_label("PollutionMaxLabel",
		role_select_settings.pollution_max_font_size, role_select_settings.pollution_max_offset)
	_intro_label = _create_panel_label("IntroLabel", role_select_settings.intro_font_size,
		role_select_settings.intro_offset, true)
	_ability_label = _create_panel_label("AbilityLabel", role_select_settings.ability_font_size,
		role_select_settings.ability_offset, true)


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
	_add_button_label(_start_battle_button, role_select_settings.start_battle_label_text)
	# 它会被禁用（卡组没编辑完成 / 角色或关卡未配置），届时悬浮显示一行小字说明缺什么。
	ButtonHint.attach(_start_battle_button, role_select_settings.button_hint_font_size,
		role_select_settings.button_hint_color,
		role_select_settings.button_hint_bottom_margin,
		role_select_settings.button_hint_height)

	# 奥义按钮不用三态贴图：贴图取自当前角色的奥义图案（没有就用圆形底衬），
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
	_add_button_label(_ultimate_button, role_select_settings.ultimate_label_text)
	_update_ultimate_modulate()


## 状态按钮的公共构造（目前只给奥义按钮用：三态参数传 null，表态靠 modulate）。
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
## 奥义按钮不走这里——它靠 `modulate` 明暗表态，仍由 `_create_state_button()` 创建。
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
	var role := get_current_role()
	_background.texture = role_select_settings.poster_fallback_texture
	if role != null and role.poster_texture != null:
		_background.texture = role.poster_texture

	_update_slots()
	_update_description(role)
	_update_ultimate_texture(role)
	var session := get_node_or_null("/root/RunSession") as GameSession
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


func _update_ultimate_texture(role: RoleDefinition) -> void:
	var texture := role_select_settings.ultimate_backdrop_texture
	if role != null and role.ultimate_texture != null:
		texture = role.ultimate_texture
	_ultimate_button.texture_normal = texture
	_ultimate_button.tooltip_text = _ultimate_tooltip(role)
	# 奥义是「圆画在正方形里」，不跟掩码的话四角空白处也会响应（见 ClickMask）。
	# 图案随角色变化，所以掩码也要跟着重建；角色的图案画布未必等于按钮尺寸，
	# 因此把掩码缩放到按钮尺寸，让命中区与按钮矩形严格对应。
	_ultimate_button.texture_click_mask = ClickMask.from_texture(
		texture, role_select_settings.ultimate_button_size)


func _ultimate_tooltip(role: RoleDefinition) -> String:
	if role == null:
		return ""
	if role.ultimate_name.is_empty():
		return role.ultimate_description
	if role.ultimate_description.is_empty():
		return role.ultimate_name
	return "%s\n%s" % [role.ultimate_name, role.ultimate_description]


func _update_ultimate_modulate() -> void:
	if _ultimate_button == null:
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
	_change_to_target(role_select_settings.ultimate_target_scene_path, "奥义")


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
