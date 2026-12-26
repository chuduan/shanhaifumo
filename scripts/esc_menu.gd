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
## 山海录覆盖层场景（决策 #269）。
const SHANHAI_LU_SCENE := "res://scenes/ShanhaiLu.tscn"

@export var esc_menu_settings: EscMenuSettings

var _dim: ColorRect
var _panel: NinePatchRect
var _button_list: VBoxContainer

## 记录「暂停是不是本菜单造成的」：只取消暂停自己按下的那一次，
## 免得以后局内自己的暂停状态被菜单顺手清掉。
var _paused_by_me: bool = false
## 按钮节点 → 配置项：打开时按当前场景判断每个配置按钮该不该显示。
var _button_definitions: Dictionary = {}
## 设置弹窗（标题 + 右上角关闭）。
var _settings_overlay: SettingsOverlay
## 打开中的山海录书本覆盖层（决策 #269）；关闭后清空。
var _shanhai_lu: ShanhaiLu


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


## 打开菜单：按当前场景刷新按钮显隐，再显示覆盖层并暂停游戏。
func open() -> void:
	# 切场景不会重建本 Autoload，所以每次都重算「哪些按钮该显示」
	# （例如已在主界面时不显示「返回主菜单」）。
	_sync_button_visibility()
	# 窗口尺寸可能变过，开之前按当前视口重新算一次面板高度与位置。
	_relayout_panel()
	visible = true
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true


## 配置按钮是否该显示：**已经在目标场景里时隐藏**（主界面按 Esc 不显示「返回主菜单」）。
func _should_show(definition: MenuButtonDefinition) -> bool:
	if definition == null or definition.target_scene_path.is_empty():
		return true
	var scene := get_tree().current_scene
	if scene == null:
		return true
	return scene.scene_file_path != definition.target_scene_path


## 按当前场景刷新按钮列的显隐；「山海录」「设置」这类脚本内插入项没有配置项，永远显示。
func _sync_button_visibility() -> void:
	if _button_list == null:
		return
	for child in _button_list.get_children():
		var definition := _button_definitions.get(child) as MenuButtonDefinition
		if definition != null:
			child.visible = _should_show(definition)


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
	if is_open() and _settings_overlay != null and _settings_overlay.visible:
		_settings_overlay.close()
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

	_panel = NinePatchRect.new()
	_panel.name = "Panel"
	_panel.texture = esc_menu_settings.panel_texture
	# 九宫格：面板按按钮数量长高时只拉伸中间区，边框与边角保持原样（不重绘贴图）。
	var margin := esc_menu_settings.panel_patch_margin
	_panel.patch_margin_left = margin
	_panel.patch_margin_top = margin
	_panel.patch_margin_right = margin
	_panel.patch_margin_bottom = margin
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

	var inserted_settings := false
	for definition in esc_menu_settings.buttons:
		var button := _create_button(definition)
		_button_definitions[button] = definition
		_button_list.add_child(button)
		# 「设置」紧跟第一个按钮（返回）之后
		if not inserted_settings:
			# 山海录排在设置上方。
			_button_list.add_child(_create_text_button("山海录", "ShanhaiLuButton", _open_shanhai_lu))
			_button_list.add_child(_create_text_button("设置", "SettingsButton", _open_settings))
			inserted_settings = true
	# 按钮列建好后才知道需要多高：面板按内容长高，避免按钮落到面板外。
	_relayout_panel()


## 按钮列实际需要的高度（**只算可见的按钮** + 之间的间距）。
## 隐藏的按钮（如主界面上的「返回主菜单」）不占面板高度。
func button_column_height() -> float:
	if _button_list == null:
		return 0.0
	var visible_count := 0
	for child in _button_list.get_children():
		if child.visible:
			visible_count += 1
	if visible_count <= 0:
		return 0.0
	return visible_count * esc_menu_settings.button_size.y \
		+ (visible_count - 1) * esc_menu_settings.button_separation


## 面板高度按按钮列**自适应**：不低于 `panel_size.y`，不高于屏幕高度的
## `panel_max_height_ratio`。原先固定 560 高，5 个按钮需要 662，按钮因此落到面板外。
func _relayout_panel() -> void:
	if _panel == null:
		return
	var screen := Vector2(get_viewport().get_visible_rect().size)
	var required := button_column_height() + esc_menu_settings.panel_content_padding * 2.0
	var max_height := screen.y * esc_menu_settings.panel_max_height_ratio
	var height := clampf(required, esc_menu_settings.panel_size.y,
		maxf(max_height, esc_menu_settings.panel_size.y))
	_panel.size = Vector2(esc_menu_settings.panel_size.x, height)
	_panel.position = panel_position()


## 面板左上角坐标：屏幕正中减去半边长，再加上配置的偏移。
func panel_position() -> Vector2:
	var screen := Vector2(get_viewport().get_visible_rect().size)
	var panel_size := _panel.size if _panel != null else esc_menu_settings.panel_size
	return ((screen - panel_size) / 2.0).floor() \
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

## 「设置」按钮：与菜单其它按钮同款。
func _create_text_button(text: String, node_name: String, callback: Callable) -> TextureButton:
	var button := SmartButton.new()
	button.name = node_name
	button.texture_normal = esc_menu_settings.button_texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = esc_menu_settings.button_size
	button.pressed.connect(callback)
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", esc_menu_settings.button_font_size)
	label.add_theme_color_override("font_color", esc_menu_settings.button_text_color)
	button.add_child(label)
	return button


func _open_settings() -> void:
	if _settings_overlay == null:
		_settings_overlay = SettingsOverlay.new()
		add_child(_settings_overlay)
	# 局内只读：难度与存档管理不能从战斗中修改。
	_settings_overlay.set_in_game(get_tree().current_scene is InGame)
	_settings_overlay.open()

## 山海录入口（决策 #269）：在当前场景上方以全屏覆盖层打开书本，保留当前场景与暂停状态；
## 合上书籍时书本释放自己，这里负责关闭菜单并恢复暂停。
func _open_shanhai_lu() -> void:
	if _shanhai_lu != null and is_instance_valid(_shanhai_lu):
		return
	if not ResourceLoader.exists(SHANHAI_LU_SCENE):
		push_warning("山海录场景缺失：%s 不存在。" % SHANHAI_LU_SCENE)
		_show_shanhai_lu_hint()
		return
	var scene := load(SHANHAI_LU_SCENE) as PackedScene
	if scene == null:
		push_warning("山海录场景无法加载：%s" % SHANHAI_LU_SCENE)
		_show_shanhai_lu_hint()
		return
	var book := scene.instantiate() as ShanhaiLu
	if book == null:
		push_warning("山海录场景根节点不是 ShanhaiLu：%s" % SHANHAI_LU_SCENE)
		return
	_shanhai_lu = book
	book.closed.connect(_on_shanhai_lu_closed)
	add_child(book)


func _on_shanhai_lu_closed() -> void:
	_shanhai_lu = null
	close()


func _show_shanhai_lu_hint() -> void:
	var layer := get_node_or_null("ShanhaiLuHint")
	if layer == null:
		layer = Label.new()
		layer.name = "ShanhaiLuHint"
		layer.text = "山海录尚未开放"
		layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		layer.add_theme_font_size_override("font_size", 32)
		layer.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82, 1))
		layer.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		layer.offset_left = -200
		layer.offset_right = 200
		layer.offset_top = -160
		layer.offset_bottom = -110
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	layer.visible = true
	var timer := get_tree().create_timer(1.2)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(layer):
			layer.visible = false)
