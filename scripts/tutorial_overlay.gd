extends Control
class_name TutorialOverlay

## 新手教程的**提示层**：把整屏压暗、在目标控件周围**挖一个洞**并描边，
## 旁边浮一个气泡说明「这是什么、下一步做什么」。
##
## 设计要点（见 05_ui_hud/index.md 的「新手教程提示」）：
## - 提示**不新建教学场景**，锚定在现有 HUD 控件上：调用方给出控件矩形（设计分辨率坐标），
##   本层只负责压暗、挖洞、画框、放气泡；
## - 气泡有**标题行**（`角色 · 机制` / `小关 · 主题`）与**步骤计数**（`3 / 12`）；
## - 推进方式由 `manual` 决定：`true` 时带「下一步」，`false` 时等玩家做出动作后再放出来；
## - 本层**不暂停游戏**：教程要让玩家真的去点界面；
## - 气泡尺寸按内容实测、位置**双轴夹紧**在屏幕内——文字不许跑到屏幕外去。

## 玩家点了「下一步」（或在等动作的步骤里点「继续」）。
signal advance_requested

## 压暗层：略重一点，保证气泡与高亮看得清。
const DIM_COLOR := Color(0.0, 0.0, 0.0, 0.62)
## 高亮框。
const HIGHLIGHT_COLOR := Color(1.0, 0.84, 0.36, 1.0)
const HIGHLIGHT_WIDTH := 5.0
const HOLE_MARGIN := 8.0
## 气泡宽度范围与屏幕安全边距（像素，设计分辨率口径）。
const BUBBLE_MIN_WIDTH := 640.0
const BUBBLE_MAX_WIDTH := 1180.0
const BUBBLE_GAP := 26.0
const SCREEN_MARGIN := 24.0
const CONTENT_MARGIN := 28.0

const CONDITION_HINT := "完成这个动作后自动继续"
const CONDITION_DONE_HINT := "已经做到了，点「下一步」继续。"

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
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 盖在局内 HUD 之上（局内最高 z_index 是 50），但仍在 ESC 菜单的 CanvasLayer 之下。
	z_index = 120
	_build()
	visible = false


## 显示一条提示。`holes` 为空时不挖洞，气泡居中；
## 多个矩形时：压暗按**并集**挖一个洞（避免多框叠加发黑），再逐个框描金边。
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
	# 等动作的步骤：先写「完成动作后继续」，条件达成后再改成「可以继续了」——
	# 否则「自动继续」和「下一步」按钮会同时出现，看着自相矛盾。
	_hint_label.text = CONDITION_HINT
	visible = true
	_place_bubble()
	queue_redraw()
	# 容器布局是异步的：下一帧再量一次，避免「文字撑破气泡 / 顶出屏幕」。
	call_deferred("_refit_bubble")


## 让「继续」按钮可用（等动作的步骤在动作完成后调用）。
func set_can_advance(can: bool) -> void:
	if _next_button == null:
		return
	_next_button.visible = can
	if _hint_label != null:
		_hint_label.text = CONDITION_DONE_HINT if can else CONDITION_HINT


## 收起提示层。
func hide_overlay() -> void:
	visible = false
	_holes.clear()


## 气泡当前矩形（测试用来断言「不超出屏幕」）。
func bubble_rect() -> Rect2:
	if _bubble == null:
		return Rect2()
	return Rect2(_bubble.position, _bubble.size)


## 当前高亮框（测试用来断言「框真的框住了部件」）。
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
	var style := StyleBoxFlat.new()
	# 底色压到接近纯黑、几乎不透明：正文对比度才够。
	style.bg_color = Color(0.06, 0.05, 0.05, 0.98)
	style.border_color = HIGHLIGHT_COLOR
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	_bubble.add_theme_stylebox_override("panel", style)
	add_child(_bubble)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(CONTENT_MARGIN))
	_bubble.add_child(margin)

	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var header := HBoxContainer.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	_title_label = Label.new()
	_title_label.name = "Title"
	_title_label.text = ""
	_title_label.add_theme_font_size_override("font_size", 26)
	_title_label.add_theme_color_override("font_color", HIGHLIGHT_COLOR)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)
	_counter_label = Label.new()
	_counter_label.name = "Counter"
	_counter_label.text = ""
	_counter_label.add_theme_font_size_override("font_size", 22)
	_counter_label.add_theme_color_override("font_color", Color(0.72, 0.68, 0.6, 1.0))
	_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_counter_label)

	_text_label = Label.new()
	_text_label.name = "Text"
	_text_label.text = ""
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# 正文：30px、近白、6px 深色描边——浅灰小字在压暗的背景上看不清。
	_text_label.add_theme_font_size_override("font_size", 30)
	_text_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94, 1.0))
	_text_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_text_label.add_theme_constant_override("outline_size", 6)
	column.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.name = "Hint"
	_hint_label.text = "完成这个动作后自动继续"
	_hint_label.add_theme_font_size_override("font_size", 22)
	_hint_label.add_theme_color_override("font_color", Color(0.85, 0.82, 0.74, 1.0))
	column.add_child(_hint_label)

	var button_row := HBoxContainer.new()
	button_row.name = "Buttons"
	button_row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(button_row)

	_next_button = Button.new()
	_next_button.name = "NextButton"
	_next_button.text = "下一步"
	_next_button.custom_minimum_size = Vector2(180, 60)
	_next_button.add_theme_font_size_override("font_size", 26)
	_next_button.pressed.connect(func() -> void: advance_requested.emit())
	button_row.add_child(_next_button)


## 量出气泡尺寸（宽度按可用空间定，高度由内容决定）并夹进屏幕。
func _place_bubble() -> void:
	if _bubble == null or _text_label == null:
		return
	var viewport_size := get_viewport_rect().size
	var available := maxf(viewport_size.x - SCREEN_MARGIN * 2.0, BUBBLE_MIN_WIDTH)
	var width := minf(clampf(available * 0.62, BUBBLE_MIN_WIDTH, BUBBLE_MAX_WIDTH), available)
	# 先定死正文的换行宽度，Label 才会报出正确的高度。
	_text_label.custom_minimum_size = Vector2(width - CONTENT_MARGIN * 2.0, 0.0)
	_bubble.reset_size()
	var measured := _bubble.get_combined_minimum_size()
	var size := Vector2(width, measured.y)
	_bubble.size = size

	var pos := Vector2((viewport_size.x - size.x) / 2.0, (viewport_size.y - size.y) / 2.0)
	var union := highlight_union()
	if union.has_area():
		pos.x = union.get_center().x - size.x / 2.0
		var below := union.end.y + BUBBLE_GAP
		var above := union.position.y - BUBBLE_GAP - size.y
		if below + size.y <= viewport_size.y - SCREEN_MARGIN:
			pos.y = below
		elif above >= SCREEN_MARGIN:
			pos.y = above
	# **双轴夹紧**：无论锚点在哪、文字多长，气泡都不许跑出屏幕。
	var max_x := maxf(viewport_size.x - size.x - SCREEN_MARGIN, SCREEN_MARGIN)
	var max_y := maxf(viewport_size.y - size.y - SCREEN_MARGIN, SCREEN_MARGIN)
	_bubble.position = Vector2(
		clampf(pos.x, SCREEN_MARGIN, max_x),
		clampf(pos.y, SCREEN_MARGIN, max_y)).floor()


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var union := highlight_union()
	if not union.has_area():
		draw_rect(Rect2(Vector2.ZERO, viewport_size), DIM_COLOR)
		return
	# 压暗只按**并集**挖一个洞：多个框分别挖会在重叠处叠两层黑。
	var hole := union.grow(HOLE_MARGIN)
	var top := Rect2(0.0, 0.0, viewport_size.x, maxf(hole.position.y, 0.0))
	var bottom_top := hole.end.y
	var bottom := Rect2(0.0, bottom_top, viewport_size.x,
		maxf(viewport_size.y - bottom_top, 0.0))
	var left := Rect2(0.0, hole.position.y, maxf(hole.position.x, 0.0), hole.size.y)
	var right := Rect2(hole.end.x, hole.position.y,
		maxf(viewport_size.x - hole.end.x, 0.0), hole.size.y)
	for rect in [top, bottom, left, right]:
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			draw_rect(rect, DIM_COLOR)
	# 每个部件各描一圈金边，玩家能看出「讲的是这几块」。
	for rect in _holes:
		draw_rect(rect.grow(HOLE_MARGIN), HIGHLIGHT_COLOR, false, HIGHLIGHT_WIDTH)