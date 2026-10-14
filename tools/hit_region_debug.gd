extends SceneTree

## 调试工具：把「命中区」直接描边画在屏幕上，用于核对「可点击区域」与「可见图形」是否一致。
##
## 运行（必须开窗口，headless 下 GUI 命中不生效）：
##   godot --path <工程目录> --script res://tools/hit_region_debug.gd
##
## 画面含义：
##   绿色描边 = **真正的命中区**（有 texture_click_mask 就画掩码轮廓，没有就画节点矩形）
##   品红方框 = 节点的矩形（未加掩码时命中区就等于它）
##   黄色十字 = 引擎当前认定的鼠标位置
## 按键：1 = 地图界面（闭卷）· 3 = 地图界面（开卷）· 2 = 主界面 · Esc = 退出
##
## 两个坑（改这个文件时注意）：
##  - 本脚本以 `--script` 作为 MainLoop 运行，**MainLoop 收不到 `_input`**，按键只能轮询 `Input` 并自己做边沿检测。
##  - 叠加层必须在**入树之后**才能设全屏锚点，否则尺寸为 0、什么都画不出来。
##
## 只做显示，不参与游戏运行；不需要时删掉整个 tools/ 目录即可。


class Overlay extends Control:
	var _scene_tree: SceneTree
	var _readout: Label

	func _init(tree: SceneTree) -> void:
		_scene_tree = tree
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_readout = Label.new()
		_readout.name = "Readout"
		_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_readout.position = Vector2(16, 16)
		_readout.add_theme_font_size_override("font_size", 22)
		_readout.add_theme_color_override("font_color", Color(1, 0.9, 0.2))
		_readout.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_readout.add_theme_constant_override("outline_size", 6)
		add_child(_readout)

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var mouse: Vector2 = _scene_tree.root.get_mouse_position()
		var hovered := _scene_tree.root.gui_get_hovered_control()
		var lines: Array[String] = []
		lines.append("画布鼠标 = (%.1f, %.1f)" % [mouse.x, mouse.y])
		lines.append("命中控件 = " + (hovered.name if hovered != null else "<无>"))

		for target in _collect():
			var control := target as Control
			# 品红：节点矩形
			draw_rect(control.get_global_rect(), Color(1, 0.2, 0.8, 0.9), false, 2.0)
			# 绿色：真正的命中区
			var poly_count := _draw_hit_region(control)
			if target == hovered:
				lines.append("  → 命中区 = " + ("掩码轮廓（%d 段）" % poly_count if poly_count > 0
					else "整个矩形（该控件没有掩码）"))

		if hovered != null:
			var hr := (hovered as Control).get_global_rect()
			var center := hr.position + hr.size * 0.5
			lines.append("命中控件矩形 = (%.1f, %.1f)  尺寸 %.1f×%.1f" % [
				hr.position.x, hr.position.y, hr.size.x, hr.size.y])
			lines.append("其中心 = (%.1f, %.1f)，鼠标相对中心 = (%+.1f, %+.1f)" % [
				center.x, center.y, mouse.x - center.x, mouse.y - center.y])
		lines.append("")
		lines.append("绿=命中区  品红=节点矩形  黄十字=引擎鼠标")
		lines.append("按 1 闭卷 / 3 开卷 / 2 主界面 / Esc 退出")

		_readout.text = "\n".join(lines)

		# 黄色十字：引擎认定的鼠标位置
		var color := Color(1, 0.95, 0.2, 1.0)
		draw_line(mouse + Vector2(-14, 0), mouse + Vector2(14, 0), color, 1.5)
		draw_line(mouse + Vector2(0, -14), mouse + Vector2(0, 14), color, 1.5)

	## 画真正的命中区：有掩码就逐多边形描边，没有就把矩形当命中区。
	## 返回画出的多边形段数（0 表示该控件没有掩码）。
	func _draw_hit_region(control: Control) -> int:
		var button := control as TextureButton
		if button == null or button.texture_click_mask == null:
			draw_rect(control.get_global_rect(), Color(0.2, 1, 0.3, 0.9), false, 2.0)
			return 0
		var texture := button.texture_normal
		if texture == null:
			return 0
		var texture_size := texture.get_size()
		var factor := Vector2.ONE
		if texture_size.x > 0.0 and texture_size.y > 0.0:
			factor = control.size / texture_size
		var transform := control.get_global_transform()
		var mask: BitMap = button.texture_click_mask
		var polygons := mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, mask.get_size()), 1.0)
		for polygon in polygons:
			var points := PackedVector2Array()
			for point in polygon:
				points.append(transform * (point * factor))
			if points.size() > 1:
				points.append(points[0])
				draw_polyline(points, Color(0.2, 1, 0.3, 0.9), 2.0)
		return polygons.size()

	## 收集当前场景里所有可交互控件。
	func _collect() -> Array:
		var found: Array = []
		var scene := _scene_tree.current_scene
		if scene == null:
			return found
		var stack: Array = [scene]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			for child in node.get_children():
				stack.append(child)
			if node is TextureButton:
				found.append(node)
		return found


const KEYS := [KEY_1, KEY_2, KEY_3, KEY_ESCAPE]

var _overlay: Overlay
var _held := {}
var _busy := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_overlay = Overlay.new(self)
	root.add_child(_overlay)
	# 默认开卷：关卡按钮直接可见。按 1 可切到闭卷看阴阳鱼。
	await _open_map(true)
	print("hit region debug 已启动：1 闭卷 / 3 开卷 / 2 主界面 / Esc 退出")


## MainLoop 收不到 _input，只能轮询 + 自己做边沿检测。
## 同时每帧确保叠加层是 root 的最后一个子节点：change_scene_to_file 会把新场景追加在后面，
## 不重新置顶的话叠加层会被场景盖住、完全看不见。
func _process(_delta: float) -> bool:
	if _overlay != null and is_instance_valid(_overlay):
		var last := root.get_child(root.get_child_count() - 1)
		if last != _overlay:
			root.move_child(_overlay, root.get_child_count() - 1)
	for key in KEYS:
		var down: bool = Input.is_key_pressed(key)
		var was: bool = _held.get(key, false)
		_held[key] = down
		if down and not was:
			_on_key(key)
	return false


func _on_key(key: int) -> void:
	if _busy:
		return
	match key:
		KEY_1:
			_switch(_open_map.bind(false))
		KEY_3:
			_switch(_open_map.bind(true))
		KEY_2:
			_switch(_go_menu)
		KEY_ESCAPE:
			quit()


func _go_menu() -> void:
	await process_frame
	change_scene_to_file("res://scenes/MainMenu.tscn")


func _switch(action: Callable) -> void:
	_busy = true
	await action.call()
	_busy = false


func _open_map(open: bool) -> void:
	change_scene_to_file("res://scenes/MapScreen.tscn")
	await process_frame
	await process_frame
	if not open:
		return
	var map := current_scene
	if map == null:
		return
	var dark := map.get_node_or_null("FishGroup/DarkFish") as TextureButton
	if dark == null:
		return
	# 点一次阴鱼：首次经阴鱼进入默认地图，卷轴打开、关卡按钮露出来
	var center := dark.get_global_transform() * (dark.size * 0.5)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = center
		click.global_position = center
		root.push_input(click, true)
	var deadline := Time.get_ticks_msec() + 10000
	while map.get("_is_animating") != false and Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
