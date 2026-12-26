extends Control

## 地图界面：卷轴开合 + 阴阳鱼选图。
## 闭卷：两张卷轴拼满全屏盖住地图，阴阳鱼拼成完整图案停在屏幕正中心的最上层。
## 开卷：卷轴向外滑到屏幕边缘只留轴杆，两条鱼分开停在左右两侧，点任一条切换地图。

enum MapState {
	CLOSED,
	OPEN,
}

## 设计画布尺寸。地图背景按**原始像素**居中摆放，居中要算的就是这块画布（见 `05_ui_hud.md` 的设计空间规则）。
const CANVAS_SIZE := Vector2(1920, 1080)

@export var map_settings: MapSettings

var _state: MapState = MapState.CLOSED
var _current_map_index: int = -1
var _is_animating: bool = false
var _level_button_click_mask: BitMap
## 关卡按钮的命中掩码缓存，键 = 「贴图实例 + 显示尺寸」（见 `_get_button_click_mask()`）。
var _button_click_masks: Dictionary = {}

var _background: TextureRect
var _level_button_layer: Control
var _left_scroll: Control
var _right_scroll: Control
var _fish_group: Control
var _dark_fish: TextureButton
var _light_fish: TextureButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if map_settings == null:
		push_error("MapScreen requires a MapSettings resource.")
		return
	_build_background()
	_build_level_button_layer()
	_build_scrolls()
	_build_fish()
	_set_map_content(0)
	_apply_closed_layout()
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and saves.has_signal("save_slots_changed") \
			and not saves.is_connected("save_slots_changed",
				Callable(self, "_on_save_slots_changed")):
		saves.connect("save_slots_changed", _on_save_slots_changed)


## 当前是否处于「开卷」状态。
func is_open() -> bool:
	return _state == MapState.OPEN


## 当前已进入的地图下标；尚未进入任何地图时为 -1。
func get_current_map_index() -> int:
	return _current_map_index


## 是否正在播放开合/旋转动画。
func is_animating() -> bool:
	return _is_animating


func _build_background() -> void:
	_background = TextureRect.new()
	_background.name = "Background"
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 地图按**原始像素**画：不缩放、不裁剪，只把贴图居中（见 `_apply_background_layout()`）。
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)


## 地图贴图**原样摆在画布中心**：尺寸取贴图自身的像素尺寸，位置按设计画布居中。
## 贴图比画布窄时两侧会留空——这是**有意的**（用户要求先不管空白），不要改成拉伸填满。
func _apply_background_layout() -> void:
	var texture_size := Vector2.ZERO
	if _background.texture != null:
		texture_size = _background.texture.get_size()
	_background.size = texture_size
	_background.position = ((CANVAS_SIZE - texture_size) * 0.5).round()


func _build_level_button_layer() -> void:
	_level_button_layer = Control.new()
	_level_button_layer.name = "LevelButtons"
	_level_button_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_button_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_level_button_layer)


func _build_scrolls() -> void:
	# 卷轴排在关卡按钮之后，才能盖住地图、并拦掉被遮住区域的点击。
	_left_scroll = _create_scroll("LeftScroll", true)
	_right_scroll = _create_scroll("RightScroll", false)


## 一条卷轴 = 轴体（Axle）+ 桌面（Desk）两块，装进同一个 Control 里整体移动。
## 左侧卷轴整体水平镜像：两块贴图都 flip_h，同时左右位置对调（轴体靠屏幕中心）。
func _create_scroll(node_name: String, mirrored: bool) -> Control:
	var scroll := Control.new()
	scroll.name = node_name
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.size = map_settings.get_scroll_size()
	var axle_size := map_settings.get_axle_size()
	var desk_size := map_settings.get_desk_size()
	var axle := _create_scroll_piece("Axle", map_settings.scroll_axle_texture, axle_size)
	axle.flip_h = mirrored
	axle.position = Vector2(desk_size.x, 0.0) if mirrored else Vector2.ZERO
	var desk := _create_scroll_piece("Desk", map_settings.scroll_desk_texture, desk_size)
	desk.flip_h = mirrored
	desk.position = Vector2.ZERO if mirrored else Vector2(axle_size.x, 0.0)
	scroll.add_child(axle)
	scroll.add_child(desk)
	add_child(scroll)
	return scroll


func _create_scroll_piece(node_name: String, texture: Texture2D, piece_size: Vector2) -> TextureRect:
	var piece := TextureRect.new()
	piece.name = node_name
	piece.texture = texture
	piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	piece.stretch_mode = TextureRect.STRETCH_SCALE
	# 点击与遮挡统一由卷轴容器处理，两块贴图本身不吃鼠标。
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piece.size = piece_size
	return piece


func _build_fish() -> void:
	# 鱼的父节点以「拼合中心」为原点，组的旋转就是整体绕中心转 180°。
	_fish_group = Control.new()
	_fish_group.name = "FishGroup"
	_fish_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fish_group.position = map_settings.symbol_center
	add_child(_fish_group)

	_dark_fish = _create_fish("DarkFish", map_settings.dark_fish_texture_normal,
		map_settings.dark_fish_texture_hover, map_settings.dark_fish_texture_pressed)
	_dark_fish.pressed.connect(_on_fish_pressed.bind(MapDefinition.EntryFish.DARK))
	_light_fish = _create_fish("LightFish", map_settings.light_fish_texture_normal,
		map_settings.light_fish_texture_hover, map_settings.light_fish_texture_pressed)
	_light_fish.pressed.connect(_on_fish_pressed.bind(MapDefinition.EntryFish.LIGHT))


func _create_fish(node_name: String, normal: Texture2D, hover: Texture2D,
		pressed: Texture2D) -> TextureButton:
	var fish := TextureButton.new()
	fish.name = node_name
	fish.texture_normal = normal
	fish.texture_hover = hover
	fish.texture_pressed = pressed
	fish.ignore_texture_size = true
	fish.stretch_mode = TextureButton.STRETCH_SCALE
	# 三态贴图共用同一画布，尺寸与命中掩码都取普通态即可。
	if normal != null:
		fish.size = normal.get_size()
		fish.texture_click_mask = ClickMask.from_texture(normal)
	_fish_group.add_child(fish)
	return fish


## 关卡按钮的圆形占位贴图共用同一个掩码实例；专属贴图按自己的 alpha 与显示尺寸单独建。
## 缓存键是「贴图实例 + 显示尺寸」——同一张贴图缩放成不同尺寸时采样点不同，不能复用。
func _get_button_click_mask(texture: Texture2D, display_size: Vector2) -> BitMap:
	if texture == null:
		return null
	var key := "%d|%s" % [texture.get_instance_id(), display_size]
	if not _button_click_masks.has(key):
		_button_click_masks[key] = ClickMask.from_texture(texture, display_size)
	return _button_click_masks[key]


func _fish_symbol_position(offset_in_symbol: Vector2) -> Vector2:
	return -map_settings.symbol_size * 0.5 + offset_in_symbol


func _fish_open_position(texture: Texture2D, to_left: bool) -> Vector2:
	# 让鱼的外沿贴住屏幕边缘（留 fish_open_edge_margin 的余量），竖直居中。
	# 两条鱼宽度不同，所以按各自宽度分别算，不能用「距中心固定距离」。
	# 左右槽位固定不变：组旋转 180° 后本地坐标会被自动镜像到另一侧，换边的同时仍然贴边。
	var size := Vector2.ZERO
	if texture != null:
		size = texture.get_size()
	var half_screen := map_settings.symbol_center.x
	var margin := map_settings.fish_open_edge_margin
	var x := -half_screen + margin if to_left else half_screen - size.x - margin
	return Vector2(x, -size.y * 0.5)


func _apply_closed_layout() -> void:
	_left_scroll.position = Vector2.ZERO
	_right_scroll.position = Vector2(map_settings.get_scroll_size().x, 0.0)
	_dark_fish.position = _fish_symbol_position(map_settings.dark_fish_offset_in_symbol)
	_light_fish.position = _fish_symbol_position(map_settings.light_fish_offset_in_symbol)
	_state = MapState.CLOSED


func _apply_open_layout() -> void:
	_left_scroll.position = Vector2(-map_settings.get_scroll_slide_distance(), 0.0)
	_right_scroll.position = Vector2(
		map_settings.get_scroll_size().x + map_settings.get_scroll_slide_distance(), 0.0)
	_dark_fish.position = _fish_open_position(map_settings.dark_fish_texture_normal, false)
	_light_fish.position = _fish_open_position(map_settings.light_fish_texture_normal, true)
	_state = MapState.OPEN


func _animate_scrolls_and_fish(to_open: bool) -> void:
	var duration := map_settings.scroll_slide_duration
	var slide := map_settings.get_scroll_slide_distance()
	var scroll_width := map_settings.get_scroll_size().x
	var tween := create_tween().set_parallel(true)
	if to_open:
		tween.tween_property(_left_scroll, "position:x", -slide, duration)
		tween.tween_property(_right_scroll, "position:x", scroll_width + slide, duration)
		tween.tween_property(_dark_fish, "position",
			_fish_open_position(map_settings.dark_fish_texture_normal, false), duration)
		tween.tween_property(_light_fish, "position",
			_fish_open_position(map_settings.light_fish_texture_normal, true), duration)
	else:
		tween.tween_property(_left_scroll, "position:x", 0.0, duration)
		tween.tween_property(_right_scroll, "position:x", scroll_width, duration)
		tween.tween_property(_dark_fish, "position",
			_fish_symbol_position(map_settings.dark_fish_offset_in_symbol), duration)
		tween.tween_property(_light_fish, "position",
			_fish_symbol_position(map_settings.light_fish_offset_in_symbol), duration)
	await tween.finished
	_state = MapState.OPEN if to_open else MapState.CLOSED


func _animate_half_turn() -> void:
	var tween := create_tween()
	tween.tween_property(_fish_group, "rotation", _fish_group.rotation + PI, map_settings.fish_rotation_duration)
	await tween.finished


func _set_map_content(index: int) -> void:
	if index < 0 or index >= map_settings.maps.size():
		return
	var map_definition: MapDefinition = map_settings.maps[index]
	_play_map_music(map_definition.map_id)
	_background.texture = map_definition.background_texture
	_apply_background_layout()
	for child in _level_button_layer.get_children():
		_level_button_layer.remove_child(child)
		child.queue_free()
	for definition in map_definition.level_buttons:
		_level_button_layer.add_child(_create_level_button(definition))


func _create_level_button(definition: LevelButtonDefinition) -> TextureButton:
	# 单贴图按钮：悬停 / 按下由 SmartButton 程序化表态，不再需要三态贴图。
	var button := SmartButton.new()
	button.name = definition.button_id
	# 专属贴图（例如青丘密林的画卷）优先；没有就用通用占位圆圈 + 数字。
	var has_custom_texture := definition.texture_normal != null
	var display_size := definition.button_size if definition.button_size.x > 0.0 \
		else map_settings.button_size
	button.texture_normal = definition.texture_normal if has_custom_texture \
		else map_settings.button_texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.texture_click_mask = _get_button_click_mask(button.texture_normal, display_size)
	button.custom_minimum_size = display_size
	button.size = display_size
	# 配置里给的是圆心坐标，而节点 position 指左上角，所以左上角要往回转半个尺寸。
	button.position = definition.button_position - display_size * 0.5
	if not definition.display_name.is_empty():
		button.tooltip_text = "%s【%s】" % [definition.display_name,
			definition.scripture_name] if not definition.scripture_name.is_empty() \
			else definition.display_name
	if not _is_level_unlocked(definition.level_number):
		# SmartButton 的 disabled 会自动把按钮压暗；这里补一句解锁条件。
		button.disabled = true
		button.tooltip_text = "%s\n通关上一关后解锁" % (
			button.tooltip_text if not button.tooltip_text.is_empty() \
			else "关卡%d" % definition.level_number)
	button.pressed.connect(_on_level_button_pressed.bind(definition))
	if not definition.hide_number:
		button.add_child(_create_button_label(definition))
	return button


## 当前存档是否已解锁该关卡；没有 SaveManager 时按全部解锁处理（兼容旧测试）。
func _is_level_unlocked(level_number: int) -> bool:
	var saves := get_node_or_null("/root/SaveManager")
	if saves == null or not saves.has_method("is_level_unlocked"):
		return true
	return bool(saves.is_level_unlocked(level_number))


## 当前存档切换 / 通关进度变化时重建当前地图按钮（未解锁状态跟着变）。
func _on_save_slots_changed() -> void:
	if map_settings == null:
		return
	_set_map_content(maxi(_current_map_index, 0))


func _create_button_label(definition: LevelButtonDefinition) -> Label:
	# 贴图是纯色圆块、本身不带字，按钮上的数字由这个 Label 渲染；它必须忽略鼠标，否则会吃掉按钮的点击。
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = str(definition.level_number)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", map_settings.number_font_size)
	label.add_theme_color_override("font_color", map_settings.number_text_color)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label


func _on_level_button_pressed(definition: LevelButtonDefinition) -> void:
	if not _is_level_unlocked(definition.level_number):
		return
	if definition.target_scene_path.is_empty():
		push_warning("Level button \"%s\" has no target scene yet." % definition.button_id)
		return
	if _current_map_index < 0 or _current_map_index >= map_settings.maps.size():
		push_error("无法确定当前地图，未能启动关卡。")
		return
	var map_definition := map_settings.maps[_current_map_index]
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session == null:
		push_error("缺少 RunSession 单例，未能保存当前关卡。")
		return
	session.select_level(map_definition.map_id, definition)
	get_tree().change_scene_to_file(definition.target_scene_path)


func _on_fish_pressed(entry_fish: MapDefinition.EntryFish) -> void:
	if _is_animating:
		return
	var target := _find_map_index(entry_fish)
	if target < 0:
		push_warning("地图列表里没有由该阴阳鱼进入的地图。")
		return
	if _state == MapState.OPEN and target == _current_map_index:
		return
	await _enter_map(target, _should_rotate(target))


func _find_map_index(entry_fish: MapDefinition.EntryFish) -> int:
	for index in map_settings.maps.size():
		if map_settings.maps[index].entry_fish == entry_fish:
			return index
	return -1


func _should_rotate(target: int) -> bool:
	# 首次进入默认地图不旋转；其余地图切换都让阴阳鱼整体转 180°。
	if _current_map_index < 0 and target == 0:
		return false
	return true


func _enter_map(target: int, rotate: bool) -> void:
	_is_animating = true
	if _state == MapState.OPEN:
		await _animate_scrolls_and_fish(false)
	_set_map_content(target)
	if rotate:
		await _animate_half_turn()
	await _animate_scrolls_and_fish(true)
	_current_map_index = target
	_is_animating = false
	_sync_mouse_over()


## 重播一次「鼠标当前位置」的移动事件。
## 悬停是靠鼠标事件判定的，而开合动画是鱼自己移动、鼠标没动——引擎不会重新求值，
## 悬停态就会粘在已经离开鼠标的那条鱼上（贴图接上悬停态后这个陈旧状态会看得见）。
func _sync_mouse_over() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var motion := InputEventMouseMotion.new()
	motion.position = viewport.get_mouse_position()
	viewport.push_input(motion, true)


## 山经 / 海经各自的界面音乐（决策 #239）。
func _play_map_music(map_id: String) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_music(audio.track_for_map(map_id))
