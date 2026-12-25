extends Control
class_name TutorialPopup

## 新手教程死亡提示：浅宣纸面板 + 一句文案 +「继续」。
## 主代理可在 add_child 前注入 settings；独立创建时回退到默认配置。
signal closed

const DEFAULT_SETTINGS_PATH := "res://data/tutorial_settings.tres"

var settings: TutorialSettings
var _panel: Panel


func _ready() -> void:
	name = "TutorialPopup"
	if settings == null:
		settings = load(DEFAULT_SETTINGS_PATH) as TutorialSettings
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# 盖住教程提示层（120）。
	z_index = 140
	_build()
	visible = false


func open(text: String) -> void:
	var label := get_node_or_null("Panel/Column/Text") as Label
	if label != null:
		label.text = text
	_center_panel()
	visible = true


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = settings.death_dim_color
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel.size = settings.death_panel_size
	_panel.add_theme_stylebox_override("panel", _paper_style(
		settings.death_paper_color, settings.death_border_color,
		settings.death_panel_border_width))
	add_child(_panel)
	_center_panel()

	var column := VBoxContainer.new()
	column.name = "Column"
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = settings.death_content_margin
	column.offset_top = settings.death_content_margin
	column.offset_right = -settings.death_content_margin
	column.offset_bottom = -settings.death_content_margin
	column.add_theme_constant_override("separation", settings.death_content_separation)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(column)

	var label := Label.new()
	label.name = "Text"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", settings.death_text_font_size)
	label.add_theme_color_override("font_color", settings.death_ink_color)
	label.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	label.add_theme_constant_override("outline_size", 0)
	column.add_child(label)

	var divider := HSeparator.new()
	divider.name = "Divider"
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.custom_minimum_size.y = 1.0
	var divider_style := StyleBoxFlat.new()
	divider_style.bg_color = settings.death_border_color
	divider.add_theme_stylebox_override("separator", divider_style)
	column.add_child(divider)

	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	var button := Button.new()
	button.name = "ContinueButton"
	button.text = settings.continue_button_text
	button.custom_minimum_size = settings.death_button_size
	button.add_theme_font_size_override("font_size", settings.button_font_size)
	_apply_button_style(button)
	button.pressed.connect(_on_continue_pressed)
	row.add_child(button)


func _center_panel() -> void:
	if _panel != null:
		_panel.position = ((get_viewport_rect().size - settings.death_panel_size) / 2.0).floor()


func _paper_style(background: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(settings.death_panel_corner_radius)
	return style


func _apply_button_style(button: Button) -> void:
	var normal := settings.death_paper_color.darkened(0.035)
	var hover := settings.death_paper_color.lerp(settings.highlight_color, 0.16)
	var pressed := settings.death_paper_color.lerp(settings.death_accent_color, 0.24)
	button.add_theme_stylebox_override("normal", _paper_style(
		normal, settings.death_border_color, settings.death_panel_border_width))
	button.add_theme_stylebox_override("hover", _paper_style(
		hover, settings.highlight_color, settings.death_panel_border_width))
	button.add_theme_stylebox_override("pressed", _paper_style(
		pressed, settings.death_accent_color, settings.death_panel_border_width))
	button.add_theme_stylebox_override("focus", _paper_style(
		Color.TRANSPARENT, settings.highlight_color, settings.death_panel_border_width))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, settings.death_ink_color)


func _on_continue_pressed() -> void:
	visible = false
	closed.emit()
