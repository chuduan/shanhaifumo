extends SceneTree

## 地图界面冒烟测试：配置结构、场景节点、闭卷布局与默认地图的关卡按钮。
## 运行：godot --headless --script res://tests/map_screen_smoke.gd


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	assert(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/MainMenu.tscn")

	# 设计空间锁死为 1920x1080：本项目所有界面的坐标都是按这个画布写死的绝对值
	# （卷轴 0/960、阴阳鱼贴边、关卡按钮圆心等）。
	# 若把 stretch/aspect 改回 expand，非 16:9 窗口下画布会横向或纵向撑大，
	# 绝对坐标布局就会在边缘露出背景。
	assert(ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items")
	assert(ProjectSettings.get_setting("display/window/stretch/aspect") == "keep")
	assert(ProjectSettings.get_setting("display/window/size/viewport_width") == 1920)
	assert(ProjectSettings.get_setting("display/window/size/viewport_height") == 1080)

	var settings := load("res://data/map_settings.tres") as MapSettings
	assert(settings != null)
	assert(settings.maps.size() == 2)

	var mountain := settings.maps[0]
	assert(mountain.map_id == "mountain")
	assert(mountain.entry_fish == MapDefinition.EntryFish.LIGHT)
	assert(mountain.background_texture != null)
	# 山经背景是用户提供的美术成品（2026-11-09 换成 1520×1080 版本，决策 #130）：
	# 只校尺寸，确保它没有被缩放或改写。
	assert(mountain.background_texture.get_size() == Vector2(1520, 1080),
		"山经背景应按原始像素 1520×1080 使用，不做任何缩放")
	# 山经 1–6 共 6 关，每关一个按钮（龙隐竹林占用关卡号 2，风岩石林移到 4）
	assert(mountain.level_buttons.size() == 6)
	var expected_levels := [
		["青丘密林", "南山经"],
		["龙隐竹林", "东山经"],
		["枯山荒谷", "中山经"],
		["风岩石林", "西山经"],
		["泑泽水渊", "北山经"],
		["钟山极境", "中山经"],
	]
	var seen_positions := {}
	for index in mountain.level_buttons.size():
		var definition := mountain.level_buttons[index]
		assert(definition.button_id == "Level%dButton" % (index + 1))
		assert(definition.level_number == index + 1)
		assert(definition.target_scene_path == "res://scenes/RoleSelect.tscn")
		assert(definition.display_name == expected_levels[index][0],
			"第 %d 关的名字不对（实际 %s）" % [index, definition.display_name])
		assert(definition.scripture_name == expected_levels[index][1],
			"第 %d 关的山海经分卷不对（实际 %s）" % [index, definition.scripture_name])
		# 按钮散落在画卷各处，不能重叠
		assert(not seen_positions.has(definition.button_position))
		seen_positions[definition.button_position] = true
		assert(definition.button_position.x > 0.0 and definition.button_position.x < 1920.0)
		assert(definition.button_position.y > 0.0 and definition.button_position.y < 1080.0)
	# 只有青丘密林（第一关）有专属按钮贴图，其余是占位圆圈 + 数字
	var qingqiu := mountain.level_buttons[0]
	assert(qingqiu.texture_normal != null, "青丘密林应有自己的按钮贴图")
	assert(qingqiu.hide_number, "贴图上已经有关卡名，不该再叠一个数字")
	assert(qingqiu.button_size.x > 0.0 and qingqiu.button_size.y > 0.0)
	for index in mountain.level_buttons.size():
		if index == 0:
			continue
		var placeholder := mountain.level_buttons[index]
		assert(placeholder.texture_normal == null, "其余关卡先做占位，用通用圆圈贴图")
		assert(not placeholder.hide_number, "占位按钮要显示关卡编号")
		assert(placeholder.button_size == Vector2.ZERO, "占位按钮用通用尺寸")

	var sea := settings.maps[1]
	assert(sea.map_id == "sea")
	assert(sea.entry_fish == MapDefinition.EntryFish.DARK)
	assert(sea.background_texture != null)
	assert(sea.background_texture != mountain.background_texture)
	assert(sea.level_buttons.size() == 1)
	assert(sea.level_buttons[0].button_id == "SeaLevel0Button")
	assert(sea.level_buttons[0].button_position == Vector2(960, 540))
	# 关卡按钮都接角色选择界面（局外流程第二步 → 第三步）。
	assert(sea.level_buttons[0].target_scene_path == "res://scenes/RoleSelect.tscn")

	# 卷轴拆成「轴体 + 桌面」两块：横向拼成一条，两条正好拼满全屏；滑动距离 = 桌面宽度。
	assert(settings.scroll_axle_texture != null)
	assert(settings.scroll_desk_texture != null)
	assert(settings.scroll_axle_texture != settings.scroll_desk_texture)
	assert(settings.get_axle_size() == Vector2(200, 1080))
	assert(settings.get_desk_size() == Vector2(760, 1080))
	assert(settings.get_scroll_size() == Vector2(960, 1080))
	assert(settings.get_scroll_slide_distance() == 760.0)

	# 阴阳鱼：拼合尺寸与两条鱼在拼合中的相对位置。
	# 按切割示意中的上圆右半弧与下圆左半弧拆分，偏移用于复原完整图案。
	assert(settings.symbol_size == Vector2(400, 395))
	assert(settings.dark_fish_offset_in_symbol == Vector2(112, 0))
	assert(settings.light_fish_offset_in_symbol == Vector2(0, 0))
	assert(settings.symbol_center == Vector2(960, 540))
	assert(settings.dark_fish_texture_normal != settings.light_fish_texture_normal)

	var map_scene := load("res://scenes/MapScreen.tscn") as PackedScene
	assert(map_scene != null)
	var map := map_scene.instantiate()
	assert(map.name == "MapScreen")
	root.add_child(map)
	current_scene = map
	await process_frame
	await process_frame

	# 运行时画布必须等于设计尺寸，否则上面那些绝对坐标全部会整体偏移。
	assert(map.size == Vector2(1920, 1080))

	# 闭卷状态：尚未进入任何地图，两张卷轴拼满全屏，阴阳鱼在正中心拼成完整图案。
	assert(not map.is_open())
	assert(map.get_current_map_index() == -1)
	assert(not map.is_animating())

	var left_scroll := map.get_node_or_null("LeftScroll") as Control
	var right_scroll := map.get_node_or_null("RightScroll") as Control
	assert(left_scroll != null)
	assert(right_scroll != null)
	assert(left_scroll.position.x == 0.0)
	assert(right_scroll.position.x == settings.get_scroll_size().x)
	# 闭卷时卷轴必须拦住被遮住区域的点击，否则会误触底下的关卡按钮。
	assert(left_scroll.mouse_filter == Control.MOUSE_FILTER_STOP)
	assert(right_scroll.mouse_filter == Control.MOUSE_FILTER_STOP)

	# 每条卷轴 = 轴体（Axle）+ 桌面（Desk）两块，闭卷时左右拼接成整条卷轴。
	var left_axle := left_scroll.get_node_or_null("Axle") as TextureRect
	var left_desk := left_scroll.get_node_or_null("Desk") as TextureRect
	var right_axle := right_scroll.get_node_or_null("Axle") as TextureRect
	var right_desk := right_scroll.get_node_or_null("Desk") as TextureRect
	assert(left_axle != null and left_desk != null)
	assert(right_axle != null and right_desk != null)
	assert(right_axle.texture == settings.scroll_axle_texture)
	assert(right_desk.texture == settings.scroll_desk_texture)
	assert(right_axle.position == Vector2.ZERO)
	assert(right_desk.position == Vector2(settings.get_axle_size().x, 0.0))
	assert(right_axle.size == settings.get_axle_size())
	assert(right_desk.size == settings.get_desk_size())
	# 左侧整体镜像：桌面在左、轴体靠屏幕中心，两块贴图都水平翻转。
	assert(left_desk.position == Vector2.ZERO)
	assert(left_axle.position == Vector2(settings.get_desk_size().x, 0.0))
	assert(left_desk.flip_h)
	assert(left_axle.flip_h)
	assert(not right_desk.flip_h)
	assert(not right_axle.flip_h)
	# 两块贴图自己不吃鼠标，点击由卷轴容器统一拦下。
	assert(left_axle.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(left_desk.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	var fish_group := map.get_node_or_null("FishGroup") as Control
	assert(fish_group != null)
	assert(fish_group.position == settings.symbol_center)
	var dark_fish := map.get_node_or_null("FishGroup/DarkFish") as TextureButton
	var light_fish := map.get_node_or_null("FishGroup/LightFish") as TextureButton
	assert(dark_fish != null)
	assert(light_fish != null)
	assert(dark_fish.texture_normal == settings.dark_fish_texture_normal)
	assert(light_fish.texture_normal == settings.light_fish_texture_normal)
	assert(dark_fish.size == settings.dark_fish_texture_normal.get_size())
	assert(light_fish.size == settings.light_fish_texture_normal.get_size())

	# 阴阳鱼是三态贴图：悬停与按下必须真的接上，否则鼠标操作没有反馈。
	assert(dark_fish.texture_hover == settings.dark_fish_texture_hover)
	assert(dark_fish.texture_pressed == settings.dark_fish_texture_pressed)
	assert(light_fish.texture_hover == settings.light_fish_texture_hover)
	assert(light_fish.texture_pressed == settings.light_fish_texture_pressed)

	var fish_states := [
		[settings.dark_fish_texture_normal, settings.dark_fish_texture_hover,
			settings.dark_fish_texture_pressed],
		[settings.light_fish_texture_normal, settings.light_fish_texture_hover,
			settings.light_fish_texture_pressed],
	]
	var fish_opaque_areas: Array[int] = []
	for group in fish_states:
		# 三态必须共用同一画布尺寸，否则切换状态时鱼会跳大小；
		# 几何尺寸（拼合偏移、贴边槽位）统一按普通态算，尺寸不一致就会整体错位。
		for texture in group:
			assert(texture != null)
			assert(texture.get_size() == group[0].get_size())
		# 三态「只改颜色」：alpha（形状）逐像素一致，RGB（颜色）必须真的变了。
		var alpha_reference: PackedByteArray = group[0].get_image().get_data()
		var opaque_count := 0
		var mismatch := 0
		for index in range(3, alpha_reference.size(), 4):
			if alpha_reference[index] > 127:
				opaque_count += 1
		fish_opaque_areas.append(opaque_count)
		for texture in group:
			var data: PackedByteArray = texture.get_image().get_data()
			mismatch = 0
			for index in range(3, data.size(), 4):
				if data[index] != alpha_reference[index]:
					mismatch += 1
			assert(mismatch == 0, "阴阳鱼三态贴图的形状（alpha）不一致")
		assert(_rgb_differs(group[0], group[1]), "阴阳鱼悬停态与普通态颜色相同")
		assert(_rgb_differs(group[1], group[2]), "阴阳鱼按下态与悬停态颜色相同")

		# 命中区必须跟随鱼身形状，不能是整个矩形：
		# 鱼贴图带透明边角，
		# 不给掩码时鼠标落在透明处也会变色，闭卷时两条鱼的矩形还会互相抢悬停。
		var fish: TextureButton = dark_fish if group == fish_states[0] else light_fish
		var mask: BitMap = fish.texture_click_mask
		assert(mask != null, "阴阳鱼缺少命中掩码：悬停与点击会落在整块矩形上")
		var mask_size := mask.get_size()
		var texture_size: Vector2 = group[0].get_size()
		assert(mask_size.x == int(texture_size.x) and mask_size.y == int(texture_size.y))
		# 掩码置位数应约等于贴图的不透明像素数（容差 1%）；若退化成整块矩形，比例会明显偏高。
		assert(absf(mask.get_true_bit_count() - opaque_count) / float(opaque_count) < 0.01,
			"阴阳鱼命中掩码与鱼身形状不符")

	assert(float(maxi(fish_opaque_areas[0], fish_opaque_areas[1])) /
		float(mini(fish_opaque_areas[0], fish_opaque_areas[1])) < 1.05,
		"阴阳鱼可见面积应接近")

	# 闭卷时两条鱼拼合成完整图案并居中：拼合整体中心应落在屏幕正中心。
	var symbol_left := minf(dark_fish.position.x, light_fish.position.x)
	var symbol_right := maxf(dark_fish.position.x + dark_fish.size.x, light_fish.position.x + light_fish.size.x)
	var symbol_top := minf(dark_fish.position.y, light_fish.position.y)
	var symbol_bottom := maxf(dark_fish.position.y + dark_fish.size.y, light_fish.position.y + light_fish.size.y)
	var symbol_center := Vector2((symbol_left + symbol_right) * 0.5, (symbol_top + symbol_bottom) * 0.5) + settings.symbol_center
	assert(symbol_center.is_equal_approx(settings.symbol_center))
	# 拼合整体尺寸必须与配置一致：这保证按示意圆弧切开的两半回到原图位置。
	assert(is_equal_approx(symbol_right - symbol_left, settings.symbol_size.x))
	assert(is_equal_approx(symbol_bottom - symbol_top, settings.symbol_size.y))

	# 两张贴图应当正好拼满这个圆：不透明面积之和应约等于圆面积（容差 2%）。
	var opaque_total := 0
	for texture in [settings.dark_fish_texture_normal, settings.light_fish_texture_normal]:
		var data: PackedByteArray = texture.get_image().get_data()
		for index in range(3, data.size(), 4):
			if data[index] > 127:
				opaque_total += 1
	var circle_area := PI * settings.symbol_size.x * settings.symbol_size.y * 0.25
	assert(absf(opaque_total - circle_area) / circle_area < 0.02)

	# 闭卷时下层已经铺好默认地图（山经）的关卡按钮，开卷时露出的就是它。
	var buttons := map.get_node_or_null("LevelButtons")
	assert(buttons != null)
	assert(buttons.get_child_count() == mountain.level_buttons.size())

	# 关卡按钮的圆心坐标必须落回配置值（Level1Button 是青丘密林的专属贴图，这里验占位圆）。
	var first_button := buttons.get_node_or_null("Level2Button") as TextureButton
	assert(first_button != null)
	assert((first_button.position + first_button.size * 0.5).is_equal_approx(mountain.level_buttons[1].button_position))

	# 关卡按钮贴图是「正方形画布 + 内切圆」，命中区必须跟着圆走，否则四角空白处也会触发。
	# 内切圆面积占正方形 π/4 ≈ 78.5%，所以掩码置位数应落在 76%..81% 之间；
	# 若掩码缺失或退化成整块矩形，这个比例会跳到 100%。
	var button_mask: BitMap = first_button.texture_click_mask
	assert(button_mask != null, "关卡按钮缺少命中掩码：四角空白处也会触发悬停")
	var expected_side := int(settings.button_size.x)
	var mask_size := button_mask.get_size()
	assert(mask_size.x == expected_side and mask_size.y == expected_side)
	var ratio := float(button_mask.get_true_bit_count()) / float(expected_side * expected_side)
	assert(ratio > 0.76 and ratio < 0.81, "关卡按钮命中掩码不是内切圆（占比 %.3f）" % ratio)
	# 占位按钮共用同一张圆圈贴图，应当共用同一个掩码实例；
	# 青丘密林用自己的画卷贴图，掩码按它自己的 alpha 与尺寸单独建。
	var placeholder_mask: BitMap = null
	for child in buttons.get_children():
		var button := child as TextureButton
		if button == null:
			continue
		if button.name == "Level1Button":
			assert(button.texture_normal == qingqiu.texture_normal,
				"第 1 关应显示青丘密林的画卷按钮")
			assert(button.size.is_equal_approx(qingqiu.button_size),
				"第 1 关按钮尺寸应与配置一致")
			assert(button.get_node_or_null("ButtonLabel") == null,
				"贴图自带关卡名，不该再渲染数字")
			var qingqiu_mask: BitMap = button.texture_click_mask
			assert(qingqiu_mask != null, "青丘密林按钮也要有命中掩码")
			assert(qingqiu_mask.get_size() == Vector2i(qingqiu.button_size),
				"掩码尺寸应等于按钮显示尺寸")
			assert(qingqiu_mask != button_mask, "专属贴图不该复用占位圆圈的掩码")
			continue
		assert(button.texture_click_mask == button_mask,
			"%s 应共用占位圆圈的掩码" % button.name)
		if placeholder_mask == null:
			placeholder_mask = button.texture_click_mask
		assert(button.get_node_or_null("ButtonLabel") != null,
			"%s 应显示关卡编号" % button.name)
	assert(placeholder_mask != null, "应至少有一个占位关卡按钮")

	# 点击「开始」的接线仍然成立。
	var menu_settings := load("res://data/menu_settings.tres") as MenuSettings
	assert(menu_settings != null)
	assert(menu_settings.buttons[0].target_scene_path == "res://scenes/MapScreen.tscn")

	print("Map screen smoke test passed.")
	quit()


## 两张贴图是否存在 RGB 差异。只需找到第一个不同像素即可判定，不必比完全图。
func _rgb_differs(first: Texture2D, second: Texture2D) -> bool:
	var first_data: PackedByteArray = first.get_image().get_data()
	var second_data: PackedByteArray = second.get_image().get_data()
	for index in range(0, first_data.size(), 4):
		if first_data[index] != second_data[index]:
			return true
	return false
