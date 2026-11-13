extends Control
class_name SettingsOverlay

## 通用「设置」浮层：暗底 + 深色圆角面板 + 标题「设置」+ 底部「确定 / 返回」。
## 主界面与 ESC 菜单共用（决策 #191）。

signal confirmed
signal returned

const PANEL_SIZE := Vector2(720, 520)
const BUTTON_SIZE := Vector2(240, 84)
const BUTTON_TEXTURE := preload("res://assets/textures/mainmenu/menu_button_normal.png")
const TITLE_COLOR := Color(0.94, 0.9, 0.82, 1)
const TEXT_COLOR := Color(0.929412, 0.901961, 0.839216, 1)


func _ready() -> void:
	name = "SettingsOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	visible = false


func open() -> void:
	visible = true
	move_to_front()


func close() -> void:
	visible = false


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "SettingsPanel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.15, 0.13, 0.98)
	style.set_corner_radius_all(16)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.72, 0.64, 0.5, 1)
	panel.add_theme_stylebox_override("panel", style)
	var screen := Vector2(get_viewport().get_visible_rect().size)
	panel.position = ((screen - PANEL_SIZE) / 2.0).floor()
	panel.custom_minimum_size = PANEL_SIZE
	add_child(panel)

	var title := Label.new()
	title.name = "SettingsTitle"
	title.text = "设置"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.position = Vector2(0, 28)
	title.size = Vector2(PANEL_SIZE.x, 48)
	panel.add_child(title)

	var buttons := HBoxContainer.new()
	buttons.name = "SettingsButtons"
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 40)
	buttons.position = Vector2(0, PANEL_SIZE.y - BUTTON_SIZE.y - 44)
	buttons.size = Vector2(PANEL_SIZE.x, BUTTON_SIZE.y)
	panel.add_child(buttons)

	buttons.add_child(_create_button("确定", "SettingsConfirmButton", _on_confirm))
	buttons.add_child(_create_button("返回", "SettingsBackButton", _on_back))


func _create_button(text: String, node_name: String, callback: Callable) -> SmartButton:
	var button := SmartButton.new()
	button.name = node_name
	button.texture_normal = BUTTON_TEXTURE
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = BUTTON_SIZE
	button.pressed.connect(callback)
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_child(label)
	return button


## 「确定」与「返回」是两个独立接口；当前都只关闭界面（决策 #191）。
func _on_confirm() -> void:
	confirmed.emit()
	close()


func _on_back() -> void:
	returned.emit()
	close()