extends Control
class_name TutorialOverlay

## 新手教程提示层：整屏压暗、在目标控件周围挖洞并描边，旁边放浅宣纸气泡。
## 主代理可在 add_child 前注入 settings；独立创建时回退到默认配置。
signal advance_requested

const DEFAULT_SETTINGS_PATH := "res://data/tutorial_settings.tres"

var settings: TutorialSettings

var _holes: Array[Rect2] = []
var _bubble: PanelContainer
var _title_label: Label
var _counter_label: Label
var _text_label: Label
var _hint_label: Label
var _next_button: Button
## `true` = 玩家手动点「下一步」；`false` = 等玩家做出动作。
var _manual := true


func _ready() -> void:
	name = "TutorialOverlay"
	if settings == null:
		settings = load(DEFAULT_SETTINGS_PATH) as TutorialSettings
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 盖在局内 HUD 之上（局内最高 z_index 是 50），但仍在 ESC 菜单的 CanvasLayer 之下。
	z_index = 120
	_build()
	visible = false


## 显示一条提示。holes 为空时不挖洞，气泡居中；多个矩形时按并集挖洞、逐个描边。
func show_step(title: String, text: String, holes: Array[Rect2], manual: bool,
		index: int = 0, total: int = 0) -> void:
	_holes.clear()
	for rect in holes:
		if rect.has_area():
			_holes.append(rect)
	_manual = manual
	_title_label.text = title
	_text_label.text = text
	_counter_label.text = "%d / %d" % [index, total] if total > 0 else ""
	_next_button.visible = manual
	_hint_label.visible = not manual
	_hint_label.text = settings.condition_hint_text
	visible = true
	_place_bubble()
	queue_redraw()
	# 容器布局是异步的：下一帧再量一次，避免文字撑破气泡或顶出屏幕。
	call_deferred("_refit_bubble")


## 等动作的步骤完成后开放「下一步」。
func set_can_advance(can: bool) -> void:
	if _next_button == null:
		return
	_next_button.visible = can
	if _hint_label != null:
		_hint_label.text = settings.condition_done_hint_text if can else settings.condition_hint_text


func hide_overlay() -> void:
	visible = false
	_holes.clear()


## 气泡当前矩形（测试用来断言不超出屏幕）。
func bubble_rect() -> Rect2:
	if _bubble == null:
		return Rect2()
	return Rect2(_bubble.position, _bubble.size)


func highlight_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	rects.append_array(_holes)
	return rects


## 所有高亮框的并集；没有框时返回空矩形。
func highlight_union() -> Rect2:
	var union := Rect2()
	for rect in _holes:
		if not rect.has_area():
			continue
		union = rect if not union.has_area() else union.merge(rect)
	return union


func bubble_title() -> String:
	return _title_label.text if _title_label != null else ""


func _refit_bubble() -> void:
	if visible:
		_place_bubble()


func _build() -> void:
	_bubble = PanelContainer.new()
	_bubble.name = "Bubble"
	_bubble.mouse_filter = Control.MOUSE_FILTER_PASS
	_bubble.clip_contents = true
	_bubble.add_theme_stylebox_override("panel", _paper_style(
		settings.paper_color, settings.border_color, settings.panel_border_width))
	add_child(_bubble)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, settings.content_margin)
	_bubble.add_child(margin)

	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", settings.content_separation)
	margin.add_child(column)

	var header := HBoxContainer.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	_title_label = Label.new()
	_title_label.name = "Title"
	_title_label.text = ""
	_title_label.add_theme_font_size_override("font_size", settings.title_font_size)
	_title_label.add_theme_color_override("font_color", settings.accent_color)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)
	_counter_label = Label.new()
	_counter_label.name = "Counter"
	_counter_label.text = ""
	_counter_label.add_theme_font_size_override("font_size", settings.counter_font_size)
	_counter_label.add_theme_color_override("font_color", settings.muted_ink_color)
	_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_counter_label)

	var divider := HSeparator.new()
	divider.name = "Divider"
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.custom_minimum_size.y = 1.0
	var divider_style := StyleBoxFlat.new()
	divider_style.bg_color = settings.border_color
	divider.add_theme_stylebox_override("separator", divider_style)
	column.add_child(divider)

	_text_label = Label.new()
	_text_label.name = "Text"
	_text_label.text = ""
	_text_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_text_label.add_theme_font_size_override("font_size", settings.body_font_size)
	_text_label.add_theme_color_override("font_color", settings.ink_color)
	_text_label.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	_text_label.add_theme_constant_override("outline_size", 0)
	column.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.name = "Hint"
	_hint_label.text = settings.condition_hint_text
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_hint_label.add_theme_font_size_override("font_size", settings.hint_font_size)
	_hint_label.add_theme_color_override("font_color", settings.muted_ink_color)
	column.add_child(_hint_label)

	var button_row := HBoxContainer.new()
	button_row.name = "Buttons"
	button_row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(button_row)

	_next_button = Button.new()
	_next_button.name = "NextButton"
	_next_button.text = settings.next_button_text
	_next_button.custom_minimum_size = settings.button_size
	_next_button.add_theme_font_size_override("font_size", settings.button_font_size)
	_apply_button_style(_next_button)
	_next_button.pressed.connect(func() -> void: advance_requested.emit())
	button_row.add_child(_next_button)


func _paper_style(background: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(settings.panel_corner_radius)
	return style


func _apply_button_style(button: Button) -> void:
	var normal := settings.paper_color.darkened(0.035)
	var hover := settings.paper_color.lerp(settings.highlight_color, 0.16)
	var pressed := settings.paper_color.lerp(settings.accent_color, 0.24)
	button.add_theme_stylebox_override("normal", _paper_style(
		normal, settings.border_color, settings.panel_border_width))
	button.add_theme_stylebox_override("hover", _paper_style(
		hover, settings.highlight_color, settings.panel_border_width))
	button.add_theme_stylebox_override("pressed", _paper_style(
		pressed, settings.accent_color, settings.panel_border_width))
	button.add_theme_stylebox_override("focus", _paper_style(
		Color.TRANSPARENT, settings.highlight_color, settings.panel_border_width))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, settings.ink_color)


## 宽度按可用空间收窄，高度由内容决定并受屏幕限制；位置始终双轴夹紧。
func _place_bubble() -> void:
	if _bubble == null or _text_label == null:
		return
	var viewport_size := get_viewport_rect().size
	var margin := settings.screen_margin
	var available := maxf(viewport_size.x - margin * 2.0, 1.0)
	var min_width := minf(settings.bubble_min_width, available)
	var max_width := minf(settings.bubble_max_width, available)
	var width := clampf(available * 0.56, minf(min_width, max_width), max_width)
	_text_label.custom_minimum_size = Vector2(
		maxf(width - settings.content_margin * 2.0 - settings.panel_border_width * 2.0, 1.0), 0.0)
	_bubble.reset_size()
	var measured := _bubble.get_combined_minimum_size()
	var max_height := maxf(viewport_size.y - margin * 2.0, 1.0)
	var size := Vector2(width, minf(measured.y, max_height))
	_bubble.size = size

	var pos := Vector2((viewport_size.x - size.x) / 2.0, (viewport_size.y - size.y) / 2.0)
	var union := highlight_union()
	if union.has_area():
		pos.x = union.get_center().x - size.x / 2.0
		var below := union.end.y + settings.bubble_gap
		var above := union.position.y - settings.bubble_gap - size.y
		if below + size.y <= viewport_size.y - margin:
			pos.y = below
		elif above >= margin:
			pos.y = above
	var max_x := maxf(viewport_size.x - size.x - margin, margin)
	var max_y := maxf(viewport_size.y - size.y - margin, margin)
	_bubble.position = Vector2(
		clampf(pos.x, margin, max_x),
		clampf(pos.y, margin, max_y)).floor()


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var union := highlight_union()
	if not union.has_area():
		draw_rect(Rect2(Vector2.ZERO, viewport_size), settings.dim_color)
		return
	# 压暗只按并集挖一个洞，避免多个框在重叠处叠加发黑。
	var hole := union.grow(settings.hole_margin)
	var top := Rect2(0.0, 0.0, viewport_size.x, maxf(hole.position.y, 0.0))
	var bottom_top := hole.end.y
	var bottom := Rect2(0.0, bottom_top, viewport_size.x,
		maxf(viewport_size.y - bottom_top, 0.0))
	var left := Rect2(0.0, hole.position.y, maxf(hole.position.x, 0.0), hole.size.y)
	var right := Rect2(hole.end.x, hole.position.y,
		maxf(viewport_size.x - hole.end.x, 0.0), hole.size.y)
	for rect in [top, bottom, left, right]:
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			draw_rect(rect, settings.dim_color)
	for rect in _holes:
		draw_rect(rect.grow(settings.hole_margin), settings.highlight_color,
			false, settings.highlight_width)
