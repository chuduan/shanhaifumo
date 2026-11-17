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
## 经父节点旋转的控件其全局坐标带浮点累积误差，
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
	var left_scroll := map.get_node("LeftScroll") as Control
	var right_scroll := map.get_node("RightScroll") as Control
	var buttons := map.get_node("LevelButtons")

	# ---- 起点：闭卷 ----
	assert(not map.is_open())
	assert(map.get_current_map_index() == -1)
	assert(is_equal_approx(fish_group.rotation, 0.0))

	# ---- 点阳鱼进入山经：首次进入默认地图不旋转，直接开卷 ----
	light_fish.pressed.emit()
	await _wait_until_idle(map)
	assert(not map.is_animating())
	assert(map.is_open())
	assert(map.get_current_map_index() == 0)
	assert(is_equal_approx(fish_group.rotation, 0.0))
	assert(buttons.get_child_count() == mountain.level_buttons.size())

	# 开卷：卷轴滑到边缘只留轴体在屏内，桌面移出屏幕外。
	var scroll_width := settings.get_scroll_size().x
	var slide := settings.get_scroll_slide_distance()
	assert(is_equal_approx(left_scroll.position.x, -slide))
	assert(is_equal_approx(right_scroll.position.x, scroll_width + slide))
	# 轴体正好停在屏幕边缘：左卷轴的右沿（轴体外沿）落在 200，右卷体的轴体外沿落在 1920。
	var rod_width := scroll_width - slide
	assert(is_equal_approx(left_scroll.position.x + scroll_width, rod_width))
	assert(is_equal_approx(right_scroll.position.x + rod_width, scroll_width * 2.0))

	# 开卷：阳鱼所在的左半部向左、阴鱼所在的右半部向右，不能交叉穿过彼此。
	assert(light_fish.global_position.x < settings.symbol_center.x)
	assert(dark_fish.global_position.x > settings.symbol_center.x)
	# 两条鱼的外沿正好贴住屏幕左右边缘（阳鱼左沿=0、阴鱼右沿=1920）。
	assert(_near(_visual_rect(light_fish, false).position.x, settings.fish_open_edge_margin))
	assert(_near(_visual_rect(dark_fish, false).end.x, settings.symbol_center.x * 2.0))
	# 槽位按各自宽度算：不能用「距中心固定距离」，两条鱼宽度不同。
	assert(_near(light_fish.position.x, -settings.symbol_center.x + settings.fish_open_edge_margin))
	assert(_near(dark_fish.position.x,
		settings.symbol_center.x - settings.dark_fish_texture_normal.get_size().x - settings.fish_open_edge_margin))
	# 关卡按钮按地图上的地貌散落摆放（决策 #106），不再统一贴在画卷上方那条带里；
	# 只要每个按钮都完整落在设计画布内、且互不重叠即可（不重叠由 map_screen_smoke 断言）。
	for child in buttons.get_children():
		var button_rect := Rect2(child.position, child.size)
		assert(button_rect.position.x >= 0.0 and button_rect.position.y >= 0.0,
			"%s 不该越出画布左上角" % child.name)
		assert(button_rect.end.x <= settings.symbol_center.x * 2.0
			and button_rect.end.y <= settings.symbol_center.y * 2.0,
			"%s 不该越出画布右下角" % child.name)

	# ---- 点阴鱼切到海经：卷轴并拢 → 整体旋转 180° 并换图 → 再开卷 ----
	dark_fish.pressed.emit()
	await _wait_until_idle(map)
	assert(not map.is_animating())
	assert(map.is_open())
	assert(map.get_current_map_index() == 1)
	assert(is_equal_approx(fish_group.rotation, PI))
	assert(buttons.get_child_count() == sea.level_buttons.size())
	assert(sea.level_buttons.size() == 1, "海经第一关是钟山极境")
	var sea_button := buttons.get_node_or_null("Level5Button") as TextureButton
	assert(sea_button != null)
	assert((sea_button.position + sea_button.size * 0.5).is_equal_approx(sea.level_buttons[0].button_position))

	# 旋转 180° 后两条鱼的左右位置互换：阴鱼到左侧、阳鱼到右侧。
	# 鱼在组内的本地坐标不变，互换体现在「组的旋转」上，所以要看屏幕坐标。
	assert(dark_fish.global_position.x < settings.symbol_center.x)
	assert(light_fish.global_position.x > settings.symbol_center.x)
	# 换边之后仍然贴边：阴鱼左沿=0、阳鱼右沿=1920。
	assert(_near(_visual_rect(dark_fish, true).position.x, settings.fish_open_edge_margin))
	assert(_near(_visual_rect(light_fish, true).end.x, settings.symbol_center.x * 2.0))

	# ---- 再点阳鱼切回山经：又转 180° ----
	light_fish.pressed.emit()
	await _wait_until_idle(map)
	assert(not map.is_animating())
	assert(map.get_current_map_index() == 0)
	assert(is_equal_approx(fish_group.rotation, TAU))
	assert(buttons.get_child_count() == mountain.level_buttons.size())

	# ---- 再点当前山经对应的阳鱼：不做任何切换 ----
	var rotation_before := fish_group.rotation
	var index_before: int = map.get_current_map_index()
	light_fish.pressed.emit()
	await _wait_until_idle(map)
	assert(map.get_current_map_index() == index_before)
	assert(is_equal_approx(fish_group.rotation, rotation_before))
	assert(is_equal_approx(fish_group.rotation, TAU))

	print("Map switch smoke test passed.")
	quit()
