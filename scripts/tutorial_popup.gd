extends Control
class_name TutorialPopup

## 新手教程里**死亡嘲讽**用的小弹窗：一块面板 + 一句文案 + 「继续」。
##
## 为什么不用 `EventPopup`：那是奇遇的正式弹窗（带背景、选项、裁决），复用它会把
## 教程的一次性提示和正式事件绑在一起，改一处动两处。这里的弹窗只有一句话。
##
## 用法：`open(text)` 显示，等 `closed` 信号（或按钮按下）后继续流程。

signal closed

const PANEL_SIZE := Vector2(760, 320)


func _ready() -> void:
	name = "TutorialPopup"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# 盖住教程提示层（120）。
	z_index = 140
	_build()
	visible = false


## 显示一句文案。
func open(text: String) -> void:
	var label := get_node_or_null("Panel/Column/Text") as Label
	if label != null:
		label.text = text
	visible = true


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := Panel.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.size = PANEL_SIZE
	panel.position = ((get_viewport_rect().size - PANEL_SIZE) / 2.0).floor()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.09, 0.08, 0.98)
	style.border_color = Color(0.62, 0.5, 0.3, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var column := VBoxContainer.new()
	column.name = "Column"
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 32
	column.offset_top = 32
	column.offset_right = -32
	column.offset_bottom = -32
	column.add_theme_constant_override("separation", 24)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)

	var label := Label.new()
	label.name = "Text"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 与提示气泡同一套可读性口径：大字号 + 近白 + 深色描边。
	label.add_theme_font_size_override("font_size", 38)
	label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("outline_size", 6)
	column.add_child(label)

	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	var button := Button.new()
	button.name = "ContinueButton"
	button.text = "继续"
	button.custom_minimum_size = Vector2(200, 64)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(_on_continue_pressed)
	row.add_child(button)


func _on_continue_pressed() -> void:
	visible = false
	closed.emit()