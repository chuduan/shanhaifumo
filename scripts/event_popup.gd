extends Control
class_name EventPopup

signal event_completed(event_id: String, stage_number: int, branch_id: String, option_id: String)
## 玩家在奇遇界面点击「卡组」：由宿主（InGame）打开卡牌查看弹层（决策 #306）。
signal deck_view_requested

enum Step {
	BRANCH,
	OPTION,
	RESULT,
}

## 选项数达到该值时卡片改用紧凑高度，保证 4 个选项也能落在屏幕底部。
const COMPACT_CARD_THRESHOLD := 4

@export var popup_settings: EventPopupSettings

var _event: EventDefinition
var _branch: EventBranchDefinition
var _option: EventOptionDefinition
var _stage_number: int = 0
var _pollution: int = 0
var _pollution_max: int = 0
var _step: Step = Step.BRANCH

var _fallback_settings: EventPopupSettings
var _background_fill: ColorRect
var _background: TextureRect
var _shade: TextureRect
var _stack: VBoxContainer
var _option_list: VBoxContainer
var _back_button: Button
## 顶部信息条：污染值显示与「卡组」按钮（决策 #306）。
var _pollution_label: Label
var _deck_button: Button


## 无底图时切到「宣纸模式」：浅纸底 + 深墨字。
##
## 为什么需要：`longchi`（第 2 关）与 `qitu`（第 3 关）这两个事件没有底图，
## 以前兜底用的是 `overlay_fallback_color`（近乎纯黑 #141110），配上浅色文字与
## 半透明深色卡片，玩家看到的就是"一整屏黑、看不清文字也看不见卡片"。
## 宣纸模式改用配置里早就有的墨色文字 + 浅纸卡面，保证缺图时依然可读。
var _paper_mode: bool = false


## 正文主色：有底图时浅色字，宣纸模式深墨字。
func _ink_color() -> Color:
	var settings := _settings()
	return settings.text_color if _paper_mode else settings.overlay_text_color


## 次要文字色（说明 / 提示）。
func _ink_secondary_color() -> Color:
	var settings := _settings()
	return settings.secondary_text_color if _paper_mode \
		else settings.overlay_secondary_text_color


## 不可选文字色。
func _ink_disabled_color() -> Color:
	var settings := _settings()
	return settings.disabled_text_color if _paper_mode \
		else settings.overlay_disabled_text_color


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
	# 奇遇与普通 / 精英战斗共用环境音乐队列（决策 #240）：已在播则不重头开始。
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_ambient_queue()
	_render_step()
	show()


func current_step() -> Step:
	return _step


func is_option_disabled(option: EventOptionDefinition) -> bool:
	return option != null and option.pollution_cost > 0 \
		and (_pollution_max <= 0 or _pollution + option.pollution_cost >= _pollution_max)


func _build_popup() -> void:
	var settings := _settings()

	_background_fill = ColorRect.new()
	_background_fill.name = "BackgroundFill"
	_background_fill.color = settings.overlay_fallback_color
	_background_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background_fill)

	_background = TextureRect.new()
	_background.name = "Background"
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)

	_shade = TextureRect.new()
	_shade.name = "BottomShade"
	_shade.texture = _build_shade_texture(settings)
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)

	var margin := MarginContainer.new()
	margin.name = "ContentMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", settings.overlay_side_margin)
	margin.add_theme_constant_override("margin_right", settings.overlay_side_margin)
	margin.add_theme_constant_override("margin_top", settings.overlay_top_margin)
	margin.add_theme_constant_override("margin_bottom", settings.overlay_bottom_margin)
	add_child(margin)

	_stack = VBoxContainer.new()
	_stack.name = "ContentStack"
	_stack.alignment = BoxContainer.ALIGNMENT_END
	_stack.add_theme_constant_override("separation", settings.overlay_stack_separation)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_stack)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "← 返回"
	_back_button.flat = true
	_back_button.focus_mode = Control.FOCUS_NONE
	_back_button.add_theme_font_size_override("font_size", settings.overlay_back_font_size)
	_back_button.add_theme_color_override("font_color", settings.overlay_secondary_text_color)
	_back_button.add_theme_color_override("font_hover_color", settings.overlay_text_color)
	_back_button.add_theme_color_override("font_pressed_color", settings.overlay_text_color)
	_back_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_back_button.add_theme_stylebox_override("hover", _flat_style(Color(1, 1, 1, 0.08)))
	_back_button.add_theme_stylebox_override("pressed", _flat_style(Color(1, 1, 1, 0.14)))
	_back_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_back_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_back_button.offset_left = float(settings.overlay_side_margin)
	_back_button.offset_right = float(settings.overlay_side_margin) + 240.0
	_back_button.offset_top = -float(settings.overlay_bottom_margin) - 44.0
	_back_button.offset_bottom = -float(settings.overlay_bottom_margin) + 4.0
	_back_button.pressed.connect(_on_back_to_branches)
	_back_button.visible = false
	add_child(_back_button)

	# 顶部信息条：左上「卡组」按钮（打开卡牌查看），右上当前污染值（决策 #306）。
	_deck_button = Button.new()
	_deck_button.name = "DeckButton"
	_deck_button.text = settings.deck_button_text
	_deck_button.flat = true
	_deck_button.focus_mode = Control.FOCUS_NONE
	_deck_button.add_theme_font_size_override("font_size", settings.overlay_top_bar_font_size)
	_deck_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_deck_button.add_theme_stylebox_override("hover", _flat_style(Color(1, 1, 1, 0.08)))
	_deck_button.add_theme_stylebox_override("pressed", _flat_style(Color(1, 1, 1, 0.14)))
	_deck_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_deck_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_deck_button.offset_left = float(settings.overlay_side_margin)
	_deck_button.offset_right = float(settings.overlay_side_margin) + 200.0
	_deck_button.offset_top = float(settings.overlay_top_bar_margin)
	_deck_button.offset_bottom = float(settings.overlay_top_bar_margin) + 48.0
	_deck_button.pressed.connect(_on_deck_button_pressed)
	add_child(_deck_button)

	_pollution_label = Label.new()
	_pollution_label.name = "PollutionLabel"
	_pollution_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pollution_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pollution_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pollution_label.add_theme_font_size_override("font_size", settings.overlay_top_bar_font_size)
	_pollution_label.add_theme_color_override("font_shadow_color",
		settings.overlay_text_shadow_color)
	_pollution_label.add_theme_constant_override("shadow_offset_x", 2)
	_pollution_label.add_theme_constant_override("shadow_offset_y", 2)
	_pollution_label.add_theme_constant_override("shadow_outline_size", 6)
	_pollution_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pollution_label.offset_right = -float(settings.overlay_side_margin)
	_pollution_label.offset_left = -float(settings.overlay_side_margin) - 360.0
	_pollution_label.offset_top = float(settings.overlay_top_bar_margin)
	_pollution_label.offset_bottom = float(settings.overlay_top_bar_margin) + 48.0
	add_child(_pollution_label)


func _settings() -> EventPopupSettings:
	if popup_settings != null:
		return popup_settings
	if _fallback_settings == null:
		_fallback_settings = EventPopupSettings.new()
	return _fallback_settings


func _build_shade_texture(settings: EventPopupSettings) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(settings.overlay_shade_color, 0.0))
	gradient.set_color(1, settings.overlay_shade_color)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4
	texture.height = 256
	texture.fill_from = Vector2(0.0, clampf(settings.overlay_shade_start_ratio, 0.0, 1.0))
	texture.fill_to = Vector2(0.0, 1.0)
	return texture


func _render_step() -> void:
	_clear_stack()
	_apply_background()
	_refresh_top_bar()
	match _step:
		Step.BRANCH:
			_render_branch_step()
		Step.OPTION:
			_render_option_step()
		Step.RESULT:
			_render_result_step()
	_back_button.visible = _step == Step.OPTION


## 顶部信息条：污染值文本 + 按当前底图模式（深色底 / 宣纸）刷新颜色。
func _refresh_top_bar() -> void:
	if _pollution_label != null:
		_pollution_label.text = _settings().pollution_format % [_pollution, _pollution_max]
		_pollution_label.add_theme_color_override("font_color", _ink_color())
	if _deck_button != null:
		_deck_button.add_theme_color_override("font_color", _ink_secondary_color())
		_deck_button.add_theme_color_override("font_hover_color", _ink_color())
		_deck_button.add_theme_color_override("font_pressed_color", _ink_color())


## 当前显示在顶部的污染值文本（测试/调试用）。
func pollution_text() -> String:
	return _pollution_label.text if _pollution_label != null else ""


func _on_deck_button_pressed() -> void:
	deck_view_requested.emit()


func _clear_stack() -> void:
	for child in _stack.get_children():
		_stack.remove_child(child)
		child.queue_free()
	_option_list = null


func _apply_background() -> void:
	var texture := _step_background_texture()
	_paper_mode = texture == null
	_background.texture = texture
	_background.visible = texture != null
	_background_fill.visible = _paper_mode
	if _paper_mode:
		# 缺底图时铺宣纸色，而不是近乎纯黑：否则卡片与文字全糊在黑底上。
		_background_fill.color = _settings().panel_color
	else:
		_background_fill.color = _settings().overlay_fallback_color
	# 底部那块压暗渐变只服务于"深色底 + 浅色字"，宣纸模式下必须关掉。
	if _shade != null:
		_shade.visible = not _paper_mode


func _step_background_texture() -> Texture2D:
	if _event == null:
		return null
	if _event.background_texture != null:
		return _event.background_texture
	match _step:
		Step.BRANCH:
			return _event.branch_selection_texture
		Step.OPTION:
			return _event.effect_selection_texture
		_:
			return _branch.result_texture if _branch != null else null


func _render_branch_step() -> void:
	var settings := _settings()
	_add_title(_event.display_name)
	_add_description(_event.event_text)
	_option_list = _create_option_list(settings.overlay_card_width_branch)
	for branch in _event.branches:
		var card := _create_card(branch.display_name, "", false, settings.overlay_card_height)
		card.pressed.connect(_on_branch_selected.bind(branch))
		_option_list.add_child(card)
	_stack.add_child(_option_list)


func _render_option_step() -> void:
	var settings := _settings()
	_add_title("%s · 选择效果" % _branch.display_name)
	var card_height := settings.overlay_card_height
	if _branch.options.size() >= COMPACT_CARD_THRESHOLD:
		card_height = settings.overlay_card_height_compact
	_option_list = _create_option_list(settings.overlay_card_width_option)
	for option in _branch.options:
		var detail := option.description
		if option.pollution_cost > 0:
			detail += "（污染 +%d）" % option.pollution_cost
		var disabled := is_option_disabled(option)
		var card := _create_card(option.display_name, detail, disabled, card_height)
		if disabled:
			card.tooltip_text = "污染过高，无法承受反噬。"
		card.pressed.connect(_on_option_selected.bind(option))
		_option_list.add_child(card)
	_stack.add_child(_option_list)


func _render_result_step() -> void:
	var settings := _settings()
	_add_title(_option.display_name)
	_add_description(_branch.result_text)
	_add_small_description(_option.description)
	var notice := _create_label(settings.preview_notice_text,
		settings.notice_font_size, _ink_secondary_color())
	notice.name = "ResultNotice"
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	notice.custom_minimum_size.x = settings.overlay_description_width
	_stack.add_child(notice)
	_option_list = _create_option_list(settings.overlay_card_width_continue)
	var card := _create_card("继续", "", false, 76.0)
	card.name = "ContinueButton"
	card.pressed.connect(_on_continue_pressed)
	_option_list.add_child(card)
	_stack.add_child(_option_list)


func _create_option_list(width: float) -> VBoxContainer:
	var settings := _settings()
	var list := VBoxContainer.new()
	list.name = "OptionList"
	list.add_theme_constant_override("separation", settings.overlay_card_spacing)
	list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	list.custom_minimum_size.x = width
	return list


func _add_title(text: String) -> void:
	var settings := _settings()
	var label := _create_label(text, settings.overlay_title_font_size,
		_ink_color())
	label.name = "TitleLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(label)


func _add_description(text: String) -> void:
	if text.is_empty():
		return
	var settings := _settings()
	var label := _create_label(text, settings.overlay_body_font_size,
		_ink_color())
	label.name = "DescriptionLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	label.custom_minimum_size.x = settings.overlay_description_width
	label.add_theme_constant_override("line_spacing", 6)
	_stack.add_child(label)


func _add_small_description(text: String) -> void:
	if text.is_empty():
		return
	var settings := _settings()
	var label := _create_label(text, settings.overlay_small_font_size,
		_ink_secondary_color())
	label.name = "ResultDetailLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	label.custom_minimum_size.x = settings.overlay_description_width
	_stack.add_child(label)


func _create_label(text: String, font_size: int, color: Color) -> Label:
	var settings := _settings()
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color",
		Color(1.0, 0.98, 0.94, 0.55) if _paper_mode
		else settings.overlay_text_shadow_color)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("shadow_outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _create_card(title_text: String, detail_text: String,
		disabled: bool, height: float) -> Button:
	var settings := _settings()
	var button := Button.new()
	button.text = ""
	button.custom_minimum_size.y = height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = disabled
	button.add_theme_stylebox_override("normal", _card_style(settings, 0, disabled))
	button.add_theme_stylebox_override("hover", _card_style(settings, 1, disabled))
	button.add_theme_stylebox_override("pressed", _card_style(settings, 2, disabled))
	button.add_theme_stylebox_override("disabled", _card_style(settings, 3, true))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var content := VBoxContainer.new()
	content.name = "CardContent"
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 2)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 32.0
	content.offset_right = -32.0
	content.offset_top = 8.0
	content.offset_bottom = -8.0

	var title_color := _ink_disabled_color() if disabled else _ink_color()
	var title_label := _create_label(title_text, settings.option_font_size, title_color)
	title_label.name = "CardTitle"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title_label)
	if not detail_text.is_empty():
		var detail_color := _ink_disabled_color() if disabled else _ink_secondary_color()
		var detail_label := _create_label(detail_text,
			settings.overlay_option_desc_font_size, detail_color)
		detail_label.name = "CardDetail"
		detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(detail_label)
	return button


func _card_style(settings: EventPopupSettings, state: int, disabled: bool) -> StyleBox:
	var flat := StyleBoxFlat.new()
	if _paper_mode:
		# 宣纸模式：浅纸卡面 + 墨色描边。深色半透明卡片铺在黑底上看不出边界，
		# 所以缺底图时必须换成这一套，否则玩家以为"没有选项"。
		if disabled:
			flat.bg_color = settings.button_disabled_color
			flat.border_color = settings.panel_border_color
		else:
			match state:
				0:
					flat.bg_color = settings.button_normal_color
					flat.border_color = settings.button_border_color
				1:
					flat.bg_color = settings.button_hover_color
					flat.border_color = settings.panel_border_color
				_:
					flat.bg_color = settings.button_pressed_color
					flat.border_color = settings.panel_border_color
	elif disabled:
		flat.bg_color = settings.overlay_card_disabled_color
		flat.border_color = settings.overlay_card_border_color
	else:
		match state:
			0:
				flat.bg_color = settings.overlay_card_color
				flat.border_color = settings.overlay_card_border_color
			1:
				flat.bg_color = settings.overlay_card_hover_color
				flat.border_color = settings.overlay_card_border_hover_color
			2:
				flat.bg_color = settings.overlay_card_pressed_color
				flat.border_color = settings.overlay_card_border_hover_color
			_:
				flat.bg_color = settings.overlay_card_pressed_color
				flat.border_color = settings.overlay_card_border_hover_color
	flat.set_border_width_all(1)
	flat.set_corner_radius_all(settings.overlay_card_corner_radius)
	return flat


func _flat_style(color: Color) -> StyleBox:
	var flat := StyleBoxFlat.new()
	flat.bg_color = color
	flat.set_corner_radius_all(4)
	return flat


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