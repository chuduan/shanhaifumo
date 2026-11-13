extends CanvasLayer

## ESC 菜单：**任何场景下按 Esc 都能打开**的全局覆盖层，注册为 Autoload（见 project.godot）。
##
## 打开时：整屏压暗 + 面板居中 + **暂停游戏**（`get_tree().paused = true`）；
## 关闭时（「返回」= 继续游戏）恢复。正因为要暂停，本节点的 `process_mode` 固定为
## `PROCESS_MODE_ALWAYS`——否则一暂停，它自己也收不到输入、按钮也点不动。
##
## 外观、按钮列表全部来自 data/esc_menu_settings.tres（见 05_ui_hud.md 的「ESC 菜单约定」）。

## 默认配置路径。Autoload 没有 Inspector 可挂资源，所以用 `.tscn` 挂载（场景里可覆盖），
## 万一没挂上就按这个路径兜底加载。
const SETTINGS_PATH := "res://data/esc_menu_settings.tres"

@export var esc_menu_settings: EscMenuSettings

var _dim: ColorRect
var _panel: TextureRect
var _button_list: VBoxContainer

## 记录「暂停是不是本菜单造成的」：只取消暂停自己按下的那一次，
## 免得以后局内自己的暂停状态被菜单顺手清掉。
var _paused_by_me: bool = false
## 设置弹窗（标题 + 右上角关闭）。
var _settings_layer: Control


func _ready() -> void:
	# 暂停后仍要收输入、按钮仍要能点
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 盖在所有界面之上
	layer = 100
	if esc_menu_settings == null:
		esc_menu_settings = load(SETTINGS_PATH) as EscMenuSettings
	if esc_menu_settings == null:
		push_error("EscMenu requires an EscMenuSettings resource.")
		return
	_build()
	close()


## 菜单当前是否打开。
func is_open() -> bool:
	return visible


## 打开菜单：显示覆盖层并暂停游戏。
func open() -> void:
	visible = true
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true


## 关闭菜单（= 继续游戏）：恢复暂停。
func close() -> void:
	visible = false
	if _paused_by_me:
		get_tree().paused = false
		_paused_by_me = false


## Esc 开关菜单。用引擎内置的 `ui_cancel`（默认就是 Esc），
## 以后要改键只需在输入映射里改 `ui_cancel`，脚本不用动。
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if is_open() and _settings_layer != null and _settings_layer.visible:
		_settings_layer.visible = false
		get_viewport().set_input_as_handled()
		return
	if is_open():
		close()
	else:
		open()
	get_viewport().set_input_as_handled()


func _build() -> void:
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = esc_menu_settings.dim_color
	# 压暗层要挡住下面的界面：既别让点击穿透过去，也顺便把画面压暗。
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	_panel = TextureRect.new()
	_panel.name = "Panel"
	_panel.texture = esc_menu_settings.panel_texture
	_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panel.stretch_mode = TextureRect.STRETCH_SCALE
	_panel.size = esc_menu_settings.panel_size
	_panel.position = panel_position()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)

	_button_list = VBoxContainer.new()
	_button_list.name = "ButtonList"
	_button_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_button_list.add_theme_constant_override("separation", esc_menu_settings.button_separation)
	center.add_child(_button_list)

	for definition in esc_menu_settings.buttons:
		_button_list.add_child(_create_button(definition))
	var settings_button := Button.new()
	settings_button.name = "SettingsButton"
	settings_button.text = "设置"
	settings_button.custom_minimum_size = esc_menu_settings.button_size
	settings_button.pressed.connect(_open_settings)
	_button_list.add_child(settings_button)


## 面板左上角坐标：屏幕正中减去半边长，再加上配置的偏移。
func panel_position() -> Vector2:
	var screen := Vector2(get_viewport().get_visible_rect().size)
	return ((screen - esc_menu_settings.panel_size) / 2.0).floor() \
		+ esc_menu_settings.panel_center_offset


func _create_button(definition: MenuButtonDefinition) -> TextureButton:
	# 单贴图按钮：悬停 / 按下由 SmartButton 程序化表态，不再需要三态贴图。
	var button := SmartButton.new()
	button.name = definition.button_id
	button.texture_normal = esc_menu_settings.button_texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = esc_menu_settings.button_size
	button.pressed.connect(_on_button_pressed.bind(definition))
	button.add_child(_create_button_label(definition))
	return button


func _create_button_label(definition: MenuButtonDefinition) -> Label:
	# 贴图是纯色块、不带字，文字由这个 Label 渲染；它必须忽略鼠标，否则会吃掉按钮的点击。
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = definition.text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", esc_menu_settings.button_font_size)
	label.add_theme_color_override("font_color", esc_menu_settings.button_text_color)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label


func _on_button_pressed(definition: MenuButtonDefinition) -> void:
	match definition.action:
		MenuButtonDefinition.MenuAction.CLOSE_MENU:
			close()
		MenuButtonDefinition.MenuAction.CHANGE_SCENE:
			_change_to_target_scene(definition)
		MenuButtonDefinition.MenuAction.QUIT:
			get_tree().quit()
		_:
			push_warning("ESC menu button \"%s\" has no action." % definition.button_id)


func _change_to_target_scene(definition: MenuButtonDefinition) -> void:
	if definition.target_scene_path.is_empty():
		push_warning("ESC menu button \"%s\" has no target scene yet." % definition.button_id)
		return
	# 先收起菜单再切场景：本节点是 Autoload，切场景不会把它带走，
	# 不先关掉的话它会连同暂停状态一起留在新场景上。
	close()
	get_tree().change_scene_to_file(definition.target_scene_path)

## 设置弹窗：目前只有标题「设置」与右上角关闭按钮。
func _open_settings() -> void:
	if _settings_layer == null:
		_build_settings_layer()
	_settings_layer.visible = true


func _build_settings_layer() -> void:
	_settings_layer = Control.new()
	_settings_layer.name = "SettingsLayer"
	_settings_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_settings_layer)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_layer.add_child(dim)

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
	var panel_size := Vector2(640, 420)
	panel.position = ((screen - panel_size) / 2.0).floor()
	panel.custom_minimum_size = panel_size
	_settings_layer.add_child(panel)

	var title := Label.new()
	title.name = "SettingsTitle"
	title.text = "设置"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82, 1))
	title.position = Vector2(0, 22)
	title.size = Vector2(panel_size.x, 44)
	panel.add_child(title)

	var close_button := Button.new()
	close_button.name = "SettingsClose"
	close_button.text = "×"
	close_button.add_theme_font_size_override("font_size", 30)
	close_button.position = Vector2(panel_size.x - 62, 12)
	close_button.size = Vector2(48, 48)
	close_button.pressed.connect(func() -> void: _settings_layer.visible = false)
	panel.add_child(close_button)
