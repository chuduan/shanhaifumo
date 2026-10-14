extends SceneTree

## 地图切换冒烟测试：闭卷 → 点击阴阳鱼 → 开卷，以及开卷状态下切换地图的完整时序。
## 运行：godot --headless --script res://tests/map_switch_smoke.gd


func _initialize() -> void:
	call_deferred("_run_test")


## 等到动画结束再往下断言。
## 不用「固定等 N 秒」：有窗口模式下引擎冷启动（建窗口、首次加载贴图）会让进程时钟落后于
## 真实时间，固定等待可能在动画真正结束前就到期——同一份代码实测 3 轮里有 2 轮误报失败。
## 这里轮询到动画结束为止，仍保留上限，动画真卡死一样会失败。
func _wait_until_idle(map: Control) -> void:
	var deadline := Time.get_ticks_msec() + 10000
	while map.is_animating() and Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
	assert(not map.is_animating(), "动画超过 10 秒仍未结束")


## 控件在「祖先整体旋转 180°」后的实际视觉框。
## Control.get_global_rect() 返回的是逻辑框（原点经变换、尺寸不变），旋转后与视觉框差一个尺寸。
func _visual_rect(node: Control, rotated: bool) -> Rect2:
	var rect := Rect2(node.global_position, node.size)
	if rotated:
		rect.position -= node.size
	return rect


## 像素级比较，容差 0.5px。
## 经父节点旋转的控件其全局坐标带浮点累积误差（实测阳鱼左沿 0.000183、尺寸 241.9998），
## 不能用 is_equal_approx —— 它在 0 附近的绝对容差只有 1e-5，会误判。
func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= 0.5


func _run_test() -> void:
	var settings := load("res://data/map_settings.tres") as MapSettings
	assert(settings != null)
	var mountain: MapDefinition = settings.maps[0]
	var sea: MapDefinition = settings.maps[1]

	var map_scene := load("res://scenes/MapScreen.tscn") as PackedScene
	var map := map_scene.instantiate()
	root.add_child(map)
	current_scene = map
	await process_frame
	await process_frame

	var fish_group := map.get_node("FishGroup") as Control
	var dark_fish := map.get_node("FishGroup/DarkFish") as TextureButton
	var light_fish := map.get_node("FishGroup/LightFish") as TextureButton
	var left_scroll := map.get_node("LeftScroll") as TextureRect
	var right_scroll := map.get_node("RightScroll") as TextureRect
	var buttons := map.get_node("LevelButtons")

	# ---- 起点：闭卷 ----
	assert(not map.is_open())
	assert(map.get_current_map_index() == -1)
	assert(is_equal_approx(fish_group.rotation, 0.0))

	# ---- 点阴鱼进入山经：不旋转，直接开卷 ----
	dark_fish.pressed.emit()
	await _wait_until_idle(map)
	assert(not map.is_animating())
	assert(map.is_open())
	assert(map.get_current_map_index() == 0)
	assert(is_equal_approx(fish_group.rotation, 0.0))
	assert(buttons.get_child_count() == mountain.level_buttons.size())

	# 开卷：卷轴滑到边缘只留轴杆在屏内，纸面移出屏幕外。
	assert(is_equal_approx(left_scroll.position.x, -settings.scroll_slide_distance))
	assert(is_equal_approx(right_scroll.position.x, settings.scroll_size.x + settings.scroll_slide_distance))
	# 轴杆正好停在屏幕边缘：左卷轴的右沿（轴杆外沿）落在 200，右卷轴的轴杆外沿落在 1920。
	var rod_width := settings.scroll_size.x - settings.scroll_slide_distance
	assert(is_equal_approx(left_scroll.position.x + settings.scroll_size.x, rod_width))
	assert(is_equal_approx(right_scroll.position.x + rod_width, settings.scroll_size.x * 2.0))

	# 开卷：两条鱼分开停在左右两侧，且不压住关卡按钮行。
	assert(dark_fish.global_position.x < settings.symbol_center.x)
	assert(light_fish.global_position.x > settings.symbol_center.x)
	# 两条鱼的外沿正好贴住屏幕左右边缘（阴鱼左沿=0、阳鱼右沿=1920）。
	assert(_near(_visual_rect(dark_fish, false).position.x, settings.fish_open_edge_margin))
	assert(_near(_visual_rect(light_fish, false).end.x, settings.symbol_center.x * 2.0))
	# 槽位按各自宽度算：不能用「距中心固定距离」，两条鱼宽度不同。
	assert(_near(dark_fish.position.x, -settings.symbol_center.x + settings.fish_open_edge_margin))
	assert(_near(light_fish.position.x,
		settings.symbol_center.x - settings.light_fish_texture_normal.get_size().x - settings.fish_open_edge_margin))
	var lowest_button_edge := 0.0
	for child in buttons.get_children():
		lowest_button_edge = maxf(lowest_button_edge, child.position.y + child.size.y)
	assert(lowest_button_edge < settings.symbol_center.y - settings.dark_fish_texture_normal.get_size().y * 0.5)

	# ---- 点阳鱼切到海经：卷轴并拢 → 整体旋转 180° 并换图 → 再开卷 ----
	light_fish.pressed.emit()
	await _wait_until_idle(map)
	assert(not map.is_animating())
	assert(map.is_open())
	assert(map.get_current_map_index() == 1)
	assert(is_equal_approx(fish_group.rotation, PI))
	assert(buttons.get_child_count() == sea.level_buttons.size())
	var sea_button := buttons.get_node_or_null("SeaLevel0Button") as TextureButton
	assert(sea_button != null)
	assert((sea_button.position + sea_button.size * 0.5).is_equal_approx(sea.level_buttons[0].button_position))

	# 旋转 180° 后两条鱼的左右位置互换：阴鱼到右侧、阳鱼到左侧。
	# 鱼在组内的本地坐标不变，互换体现在「组的旋转」上，所以要看屏幕坐标。
	assert(dark_fish.global_position.x > settings.symbol_center.x)
	assert(light_fish.global_position.x < settings.symbol_center.x)
	# 换边之后仍然贴边：阴鱼右沿=1920、阳鱼左沿=0。
	assert(_near(_visual_rect(dark_fish, true).end.x, settings.symbol_center.x * 2.0))
	assert(_near(_visual_rect(light_fish, true).position.x, settings.fish_open_edge_margin))

	# ---- 再点阴鱼切回山经：又转 180° ----
	dark_fish.pressed.emit()
	await _wait_until_idle(map)
	assert(not map.is_animating())
	assert(map.get_current_map_index() == 0)
	assert(is_equal_approx(fish_group.rotation, TAU))
	assert(buttons.get_child_count() == mountain.level_buttons.size())

	# ---- 点当前地图对应的鱼：不做任何切换 ----
	var rotation_before := fish_group.rotation
	var index_before: int = map.get_current_map_index()
	dark_fish.pressed.emit()
	await _wait_until_idle(map)
	assert(map.get_current_map_index() == index_before)
	assert(is_equal_approx(fish_group.rotation, rotation_before))
	assert(is_equal_approx(fish_group.rotation, TAU))

	print("Map switch smoke test passed.")
	quit()
