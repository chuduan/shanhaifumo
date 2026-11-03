extends Control
class_name EventPopup

signal event_completed(event_id: String, stage_number: int, branch_id: String, option_id: String)

enum Step {
	BRANCH,
	OPTION,
	RESULT,
}

@export var popup_settings: EventPopupSettings

var _event: EventDefinition
var _branch: EventBranchDefinition
var _option: EventOptionDefinition
var _stage_number: int = 0
var _pollution: int = 0
var _pollution_max: int = 0
var _step: Step = Step.BRANCH
var _content: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_popup()
	hide()


func present_event(event: EventDefinition, stage_number: int,
		pollution: int, pollution_max: int) -> void:
	if event == null or popup_settings == null:
		push_error("奇遇弹窗需要有效的事件定义与界面配置。")
		return
	if event.branches.is_empty():
		push_error("奇遇事件至少需要一个选择分支：%s" % event.event_id)
		return
	_event = event
	_stage_number = stage_number
	_pollution = pollution
	_pollution_max = pollution_max
	_branch = null
	_option = null
	_step = Step.BRANCH
	_render_step()
	show()


func current_step() -> Step:
	return _step


func is_option_disabled(option: EventOptionDefinition) -> bool:
	return option != null and option.pollution_cost > 0 \
		and (_pollution_max <= 0 or _pollution + option.pollution_cost >= _pollution_max)


func _build_popup() -> void:
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = popup_settings.backdrop_color if popup_settings != null \
		else Color(0.08, 0.07, 0.06, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.name = "DialogCenter"
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "EventPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = popup_settings.panel_size if popup_settings != null \
		else Vector2(1320, 900)
	_apply_panel_style(panel)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.name = "ContentMargin"
	var margin_size := popup_settings.panel_margin if popup_settings != null else 48
	for side_name in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side_name, margin_size)
	panel.add_child(margin)

	_content = VBoxContainer.new()
	_content.name = "EventContent"
	_content.add_theme_constant_override("separation", 20)
	margin.add_child(_content)


func _apply_panel_style(panel: PanelContainer) -> void:
	if popup_settings != null and popup_settings.panel_texture != null:
		var texture_style := StyleBoxTexture.new()
		texture_style.texture = popup_settings.panel_texture
		panel.add_theme_stylebox_override("panel", texture_style)
		return
	var style := StyleBoxFlat.new()
	style.bg_color = popup_settings.panel_color if popup_settings != null \
		else Color("#E9E1D2")
	style.border_color = popup_settings.panel_border_color if popup_settings != null \
		else Color("#6E6851")
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)


func _render_step() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match _step:
		Step.BRANCH:
			_render_branch_step()
		Step.OPTION:
			_render_option_step()
		Step.RESULT:
			_render_result_step()


func _render_branch_step() -> void:
	_add_illustration(_event.branch_selection_texture)
	_add_heading(_event.display_name)
	_add_body(_event.event_text)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 24)
	_content.add_child(choices)
	for branch in _event.branches:
		var button := _create_button("%s\n选择此分支" % branch.display_name, true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 112
		button.pressed.connect(_on_branch_selected.bind(branch))
		choices.add_child(button)


func _render_option_step() -> void:
	_add_illustration(_event.effect_selection_texture)
	_add_heading("%s · 选择效果" % _branch.display_name)
	for option in _branch.options:
		var label := "%s\n%s" % [option.display_name, option.description]
		if option.pollution_cost > 0:
			label += "\n代价：污染 +%d" % option.pollution_cost
		var button := _create_button(label, false)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 90
		button.disabled = is_option_disabled(option)
		button.pressed.connect(_on_option_selected.bind(option))
		_content.add_child(button)
		if button.disabled:
			button.tooltip_text = "污染过高，无法承受反噬。"
	var back_button := _create_button("返回选择放走或吃掉", true)
	back_button.custom_minimum_size.y = 56
	back_button.pressed.connect(_on_back_to_branches)
	_content.add_child(back_button)


func _render_result_step() -> void:
	_add_illustration(_branch.result_texture)
	_add_heading(_option.display_name)
	_add_body(_branch.result_text)
	_add_body(_option.description)
	var notice := _create_label(popup_settings.preview_notice_text,
		popup_settings.notice_font_size, popup_settings.secondary_text_color)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(notice)
	var continue_button := _create_button("继续", true)
	continue_button.custom_minimum_size.y = 72
	continue_button.pressed.connect(_on_continue_pressed)
	_content.add_child(continue_button)


func _add_illustration(texture: Texture2D) -> void:
	var frame := PanelContainer.new()
	frame.name = "EventIllustrationFrame"
	frame.custom_minimum_size = popup_settings.image_size
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = popup_settings.image_placeholder_color
	style.border_color = popup_settings.panel_border_color
	style.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", style)
	_content.add_child(frame)
	if texture == null:
		var placeholder := _create_label(popup_settings.placeholder_text,
			popup_settings.body_font_size, popup_settings.secondary_text_color)
		placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(placeholder)
		return
	var image := TextureRect.new()
	image.name = "EventIllustration"
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.custom_minimum_size = popup_settings.image_size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(image)


func _add_heading(text: String) -> void:
	var heading := _create_label(text, popup_settings.heading_font_size,
		popup_settings.text_color)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(heading)


func _add_body(text: String) -> void:
	var body := _create_label(text, popup_settings.body_font_size,
		popup_settings.text_color)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.y = 70
	_content.add_child(body)


func _create_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _create_button(text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size",
		popup_settings.option_font_size if popup_settings != null else 24)
	button.add_theme_color_override("font_color",
		popup_settings.text_color if popup_settings != null else Color("#2F2B26"))
	button.add_theme_color_override("font_disabled_color",
		popup_settings.disabled_text_color if popup_settings != null else Color("#8A8174"))
	button.add_theme_stylebox_override("normal", _button_style(primary, 0))
	button.add_theme_stylebox_override("hover", _button_style(primary, 1))
	button.add_theme_stylebox_override("pressed", _button_style(primary, 2))
	button.add_theme_stylebox_override("disabled", _button_style(primary, 3))
	return button


func _button_style(primary: bool, state: int) -> StyleBox:
	var texture: Texture2D
	if popup_settings != null:
		if primary:
			match state:
				0:
					texture = popup_settings.continue_texture_normal
				1:
					texture = popup_settings.continue_texture_hover
				2:
					texture = popup_settings.continue_texture_pressed
		else:
			match state:
				0:
					texture = popup_settings.option_texture_normal
				1:
					texture = popup_settings.option_texture_hover
				2:
					texture = popup_settings.option_texture_pressed
				3:
					texture = popup_settings.option_texture_disabled
	if texture != null:
		var texture_style := StyleBoxTexture.new()
		texture_style.texture = texture
		return texture_style

	var style := StyleBoxFlat.new()
	if popup_settings != null:
		match state:
			0:
				style.bg_color = popup_settings.button_normal_color
			1:
				style.bg_color = popup_settings.button_hover_color
			2:
				style.bg_color = popup_settings.button_pressed_color
			_:
				style.bg_color = popup_settings.button_disabled_color
		style.border_color = popup_settings.button_border_color
	else:
		style.bg_color = Color("#D8CBAF")
		style.border_color = Color("#6E6851")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style


func _on_branch_selected(branch: EventBranchDefinition) -> void:
	if branch == null:
		return
	_branch = branch
	_step = Step.OPTION
	_render_step()


func _on_option_selected(option: EventOptionDefinition) -> void:
	if option == null or is_option_disabled(option):
		return
	_option = option
	_step = Step.RESULT
	_render_step()


func _on_back_to_branches() -> void:
	_branch = null
	_step = Step.BRANCH
	_render_step()


func _on_continue_pressed() -> void:
	event_completed.emit(_event.event_id, _stage_number,
		_branch.branch_id, _option.option_id)
