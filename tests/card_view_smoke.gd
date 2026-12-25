extends SceneTree

## 卡面冒烟测试：把 05_ui_hud.md 的「卡面约定」钉成断言。
## 运行：godot --headless --script res://tests/card_view_smoke.gd


const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const CARD_RESOURCE := "res://data/cards/hand_thunder.tres"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const ROLE_FRAME := "res://assets/textures/cards/yunlan_cardframe_default.png"


func _initialize() -> void:
	call_deferred("_run_test")


func _make_card(card_id: String) -> CardDefinition:
	var card := CardDefinition.new()
	card.card_id = card_id
	card.display_name = "测试卡"
	card.description = "测试描述"
	return card


func _rect_of(control: Control) -> Rect2:
	return Rect2(control.position, control.size)


## 除内部底色 Background 外，卡面不应再有任何 Panel 叠层（阅读底已移除，决策 #287）。
func _extra_panel_children(control: Control) -> int:
	var count := 0
	for child in control.get_children():
		if child is Panel and child.name != "Background":
			count += 1
	return count


func _run_test() -> void:
	var settings: CardSettings = load(CARD_SETTINGS)
	assert(settings != null, "应有 data/card_settings.tres")
	assert(settings.card_size == Vector2(242, 372),
		"卡面尺寸应为 242×372（5 列可放下，并给最长短描述留高度，决策 #288）")
	# 卡面没有插画区：名称以下整块都留给描述；默认框收进外框内沿
	assert(settings.description_rect == Rect2(18, 52, 206, 282),
		"描述区应占满名称以下的整块卡面并避开边框")
	# 无极使用独立的框内安全区，标题 24 / 描述 17 不缩小
	assert(settings.role_title_rects["wuji"] == Rect2(44, 20, 154, 34),
		"无极标题应使用按角色覆盖的框内安全区")
	assert(settings.role_description_rects["wuji"] == Rect2(24, 54, 194, 266),
		"无极描述应使用按角色覆盖的框内安全区")
	assert(settings.title_font_size == 24 and settings.description_font_size == 17,
		"放大卡面不得缩小标题 / 描述字号")
	# 描述字号 17、行距 -2（决策 #141）
	assert(settings.description_font_size == 17, "卡面描述字号应为 17")
	assert(settings.description_line_spacing == -2, "卡面描述行距配置应为 -2")
	var deck_editor_settings := load("res://data/deck_editor_settings.tres") as DeckEditorSettings
	assert(deck_editor_settings != null, "应有卡组编辑器卡池配置")
	for definition in deck_editor_settings.cards:
		assert(not definition.display_name.is_empty(),
			"卡池中的每张卡都应有名称：%s" % definition.card_id)
		assert(not definition.description.is_empty(),
			"卡池中的每张卡都应有描述：%s" % definition.card_id)

	var scene: PackedScene = load(CARD_SCENE)
	assert(scene != null, "应有 scenes/Card.tscn")
	var card: CardView = scene.instantiate()
	assert(card != null and card.card_settings == settings, "Card.tscn 应带上 card_settings")
	root.add_child(card)

	var background := card.get_node_or_null("Background") as Panel
	var frame := card.get_node_or_null("Frame") as TextureRect
	var glyph := card.get_node_or_null("ElementGlyph") as Label
	var title := card.get_node_or_null("Title") as Label
	var description := card.get_node_or_null("Description") as RichTextLabel
	assert(background != null and frame != null and glyph != null and title != null
		and description != null,
		"卡面应有 Background / Frame / ElementGlyph / Title / Description")
	assert(_extra_panel_children(card) == 0,
		"卡面不应再有覆盖卡框美术的阅读底节点（决策 #287）")
	# 字号与行距要真正应用到 Description（RichTextLabel），而不只是改配置（决策 #141）
	assert(description.get_theme_font_size("normal_font_size")
		== settings.description_font_size,
		"描述字号应应用 CardSettings.description_font_size（实际 %d，期望 %d）" % [
			description.get_theme_font_size("normal_font_size"),
			settings.description_font_size])
	assert(description.get_theme_constant("line_separation")
		== settings.description_line_spacing,
		"描述行距应应用 CardSettings.description_line_spacing（实际 %d，期望 %d）" % [
			description.get_theme_constant("line_separation"),
			settings.description_line_spacing])

	# 分层顺序：外框在最下面，五行大字压在名称与描述下面（后加的在上面）
	var order: Array[String] = []
	for child in card.get_children():
		order.append(child.name)
	assert(order == ["Background", "Frame", "ElementGlyph", "Title", "Description"],
		"层级顺序应为 内部底色 → 外框 → 五行大字 → 名称 → 描述（实际 %s）" % [order])

	# 空卡：名称、描述与五行大字都为空，卡面用兜底
	card.show_card(null)
	assert(card.size == settings.card_size, "卡面尺寸应来自 CardSettings")
	assert(title.text.is_empty() and description.get_parsed_text().is_empty(),
		"空卡不该有文案")
	assert(not glyph.visible and glyph.text.is_empty(), "空卡不该有五行大字")
	assert(frame.texture == settings.default_frame_texture, "空卡应用共用兜底卡面")

	# 有内容的卡：名称与描述来自 CardDefinition
	var sample := _make_card("sample")
	card.show_card(sample)
	assert(title.text == "测试卡" and description.get_parsed_text() == "测试描述",
		"卡面文字应来自卡的定义")
	# 没有角色卡面时退回兜底卡面
	assert(frame.texture == settings.default_frame_texture, "角色没有卡面时应退回兜底卡面")

	# 每个区的位置与尺寸都来自配置
	assert(frame.position == Vector2.ZERO and frame.size == settings.card_size, "外框应铺满整张卡面")
	assert(_rect_of(title) == settings.title_rect, "名称区应按配置摆放")
	assert(_rect_of(description) == settings.description_rect, "描述区应按配置摆放")
	assert(_rect_of(glyph) == settings.element_glyph_rect, "五行大字应按配置摆放")

	# ---- 网瘾卡：按角色的内部底色、文字色与左上角耗电数字（决策 #256）----
	var wangyin_frame: Texture2D = load(
		"res://assets/textures/cards/wangyin_cardframe_default.png")
	assert(wangyin_frame != null and wangyin_frame.get_size() == settings.card_size,
		"网瘾卡面贴图必须等于 card_size（实际 %s）" % str(wangyin_frame.get_size()))
	var teen_card: CardDefinition = load("res://data/cards/wangyin_lao_liu.tres")
	assert(teen_card != null and teen_card.role_id == "wangyinshaonian")
	card.show_card(teen_card, wangyin_frame)
	assert(background.visible, "配了底色的角色应显示内部底色层")
	var background_style := background.get_theme_stylebox("panel") as StyleBoxFlat
	assert(background_style != null, "内部底色层应套用 StyleBoxFlat")
	assert(background_style.bg_color.is_equal_approx(
		settings.role_card_background_colors["wangyinshaonian"]),
		"底色应取 CardSettings.role_card_background_colors 里该角色的颜色")
	assert(_rect_of(background) == settings.card_background_rect, "底色层应按配置摆放")
	assert(_rect_of(title) == settings.role_title_rects["wangyinshaonian"],
		"网瘾卡的名称区要用按角色的覆盖框")
	assert(_rect_of(description) == settings.role_description_rects["wangyinshaonian"],
		"网瘾卡的描述区要用按角色的覆盖框")
	var battery := card.get_node_or_null("BatteryCost") as Label
	assert(battery != null and battery.visible, "网瘾卡应显示耗电数字")
	assert(battery.text == str(int(teen_card.get("battery_cost"))),
		"耗电数字应等于这张卡的 battery_cost（实际 %s）" % battery.text)
	assert(battery.get_theme_color("font_color").is_equal_approx(
		settings.role_battery_cost_colors["wangyinshaonian"]),
		"耗电数字颜色应取按角色的覆盖色")
	# 耗电为 0 的牌也要显示「0」（圆圈表达的就是耗电量，决策 #256）
	card.set_battery_cost(0)
	assert(battery.text == "0" and battery.visible, "耗电 0 也要显示「0」")
	# 其它角色没有底色配置 → 不显示底色层，回到全局文字色
	card.show_card(sample)
	assert(not background.visible, "没配底色的角色不该有内部底色层")

	# 五行大字：卡上没有五行标记时不显示，有标记才显示对应的字（决策 #112）
	assert(not glyph.visible, "没有五行标记的卡不显示大字")
	sample.element = CardDefinition.Element.FIRE
	card.show_card(sample)
	assert(glyph.visible and glyph.text == "火", "带五行标记的卡应显示对应大字")
	assert(sample.element_label() == "火", "五行标记应能转成卡面文字")
	sample.element = CardDefinition.Element.NONE
	assert(sample.element_label().is_empty(), "没有五行标记时不给文字")

	# 卡面状态：由卡自己的阴阳决定（云岚与被动牌都是 neutral）
	assert(sample.frame_state() == "neutral", "没有阴阳标记的卡用 neutral 卡面")
	sample.polarity = CardDefinition.Polarity.YIN
	assert(sample.frame_state() == "yin", "阴卡用 yin 卡面")
	sample.polarity = CardDefinition.Polarity.YANG
	assert(sample.frame_state() == "yang", "阳卡用 yang 卡面")
	sample.polarity = CardDefinition.Polarity.NONE

	# 按角色 + 卡面状态取图：传进来就用它
	var role_frame: Texture2D = load(ROLE_FRAME)
	assert(role_frame != null, "应有云岚的卡面贴图")
	assert(role_frame != settings.default_frame_texture, "测试用的两张贴图要不同，否则断言没意义")
	card.show_card(sample, role_frame)
	assert(frame.texture == role_frame, "传入角色卡面时应优先用它")
	card.show_card(sample)
	assert(frame.texture == settings.default_frame_texture, "不传时应退回兜底卡面")

	# 角色侧的卡面字段：状态 → 贴图，查不到就回落 default
	var role_settings = load(ROLE_SETTINGS)
	assert(role_settings != null and role_settings.roles.size() > 0, "应有 data/role_select_settings.tres 与角色")
	var probe_role := RoleDefinition.new()
	assert(probe_role.card_frame_textures.is_empty(), "新建角色的卡面字段默认为空")
	assert(probe_role.card_frame_texture_for("yin") == null, "没配卡面时查任何状态都返回 null")
	assert(probe_role.is_placeholder(), "全空的角色是占位角色")
	probe_role.card_frame_textures["yin"] = role_frame
	assert(probe_role.card_frame_texture_for("yin") == role_frame, "配好的状态应能查到")
	assert(probe_role.card_frame_texture_for("yang") == null, "没配的状态返回 null")
	probe_role.card_frame_textures["default"] = settings.default_frame_texture
	assert(probe_role.card_frame_texture_for("yang") == settings.default_frame_texture,
		"没配的状态应回落到 default")
	assert(not probe_role.is_placeholder(), "给角色配好卡面后它就不再是占位角色")

	# ---- 首张卡牌（data/cards/）与它所属角色（云岚）的数据 ----
	var card_resource: CardDefinition = load(CARD_RESOURCE)
	assert(card_resource != null, "应有 data/cards/hand_thunder.tres")
	assert(card_resource.card_id == "hand_thunder" and card_resource.display_name == "掌心雷",
		"卡牌资源应写清 card_id 与卡名")
	assert(not card_resource.description.is_empty(), "卡面描述不该为空")
	assert(not card_resource.is_placeholder(), "配好文案与效果的卡不再是占位卡")

	var yunlan: RoleDefinition = null
	for role in role_settings.roles:
		if role.role_id == "yunlan":
			yunlan = role
	assert(yunlan != null, "角色列表里应有云岚")
	assert(yunlan.energy_name == "炁" and yunlan.progress_name == "进度", "云岚的能量与进度有自己的叫法")
	assert(yunlan.starting_energy == 3 and yunlan.energy_per_turn == 1, "云岚开局 3 点炁、每回合回复 1 点")
	assert(yunlan.progress_per_damage == 1 and yunlan.progress_per_energy == 10,
		"云岚每 1 点伤害得 1 点进度、每 10 点进度换 1 点炁")
	assert(not yunlan.card_frame_textures.is_empty(), "云岚应配好自己的卡面")
	var yunlan_frame: Texture2D = yunlan.card_frame_texture_for(card_resource.frame_state())
	assert(yunlan_frame != null, "云岚应能查到这张卡的卡面")
	assert(yunlan_frame.get_size() == settings.card_size,
		"卡面贴图尺寸应正好等于卡面尺寸（画布尺寸 = 显示尺寸）")

	# 无极三态卡面：阴 / 阳 / 阴阳三张正式美术均为 242×372，外侧白底透明。
	var wuji: RoleDefinition = null
	for role in role_settings.roles:
		if role.role_id == "wuji":
			wuji = role
	assert(wuji != null, "角色列表里应有无极")
	assert(wuji.card_frame_textures.size() == 3, "无极应有阴 / 阳 / 阴阳三张卡面")
	for state in ["yin", "yang", "neutral"]:
		var wuji_frame: Texture2D = wuji.card_frame_texture_for(state)
		assert(wuji_frame != null, "无极应配置 %s 卡面" % state)
		assert(wuji_frame.get_size() == settings.card_size,
			"无极 %s 卡面应为卡面尺寸（实际 %s）" % [state, str(wuji_frame.get_size())])
		var wuji_image := wuji_frame.get_image()
		assert(wuji_image != null, "应能读取无极 %s 卡面的像素" % state)
		for corner in [Vector2i(0, 0), Vector2i(wuji_image.get_width() - 1, 0),
				Vector2i(0, wuji_image.get_height() - 1),
				Vector2i(wuji_image.get_width() - 1, wuji_image.get_height() - 1)]:
			assert(wuji_image.get_pixel(corner.x, corner.y).a < 0.05,
				"无极 %s 卡框外侧白底应透明（角 %s）" % [state, str(corner)])
		var center := wuji_image.get_size() / 2
		assert(wuji_image.get_pixel(center.x, center.y).a > 0.95,
			"无极 %s 卡框内部不应被误删" % state)
	# 无极三态卡面（决策 #287 / #288）：不再用整幅阅读底遮住新卡框，改用不遮画面的浅色细描边；
	# 字号保持 24 / 17，几何收进按角色的框内安全区。
	var qian := load("res://data/cards/qian.tres") as CardDefinition
	var wuji_card := scene.instantiate() as CardView
	root.add_child(wuji_card)
	wuji_card.show_card(qian, wuji.card_frame_texture_for("yang"),
		qian.description_for_mode("both"))
	assert(_extra_panel_children(wuji_card) == 0,
		"无极卡面不应再有阅读底节点")
	var wuji_frame_node := wuji_card.get_node("Frame") as TextureRect
	var wuji_title := wuji_card.get_node("Title") as Label
	var wuji_description := wuji_card.get_node("Description") as RichTextLabel
	assert(wuji_card.get_node("Description") is RichTextLabel)
	assert(wuji_title.get_theme_font_size("font_size") == settings.title_font_size,
		"无极卡面不能缩小标题字号")
	assert(wuji_description.get_theme_font_size("normal_font_size")
		== settings.description_font_size,
		"无极卡面不能缩小描述字号")
	assert(_rect_of(wuji_title) == settings.role_title_rects["wuji"],
		"无极标题区应使用按角色的框内安全区")
	assert(_rect_of(wuji_description) == settings.role_description_rects["wuji"],
		"无极描述区应使用按角色的框内安全区")
	assert(wuji_title.get_theme_constant("outline_size")
		== settings.role_text_outline_sizes["wuji"],
		"无极标题应使用不遮卡面的按角色描边宽度")
	assert(wuji_description.get_theme_constant("outline_size")
		== settings.role_text_outline_sizes["wuji"],
		"无极描述应使用不遮卡面的按角色描边宽度")
	assert(wuji_title.get_theme_color("font_outline_color").is_equal_approx(
		settings.role_text_outline_colors["wuji"])
		and wuji_description.get_theme_color("font_outline_color").is_equal_approx(
			settings.role_text_outline_colors["wuji"]),
		"无极标题与描述应使用同一浅色描边")
	# 提取 / 退还需要单独换框，不应重建整张卡面（决策 #287）
	wuji_card.set_frame_texture(wuji.card_frame_texture_for("yin"))
	assert(wuji_frame_node.texture == wuji.card_frame_texture_for("yin"),
		"set_frame_texture() 应能单独替换当前外框")
	wuji_card.set_frame_texture(null)
	assert(wuji_frame_node.texture == settings.default_frame_texture,
		"set_frame_texture(null) 应回落共用兜底卡面")

	# 真实卡 + 角色卡面过一遍卡面
	card.show_card(card_resource, yunlan_frame)
	assert(title.text == "掌心雷", "卡面名称应取自卡牌资源")
	assert(frame.texture == yunlan_frame, "卡面应用云岚的卡面")

	# 卡面在进入场景树前配置时，_ready() 不应将它重置为空卡。
	var preconfigured_card := scene.instantiate() as CardView
	preconfigured_card.show_card(card_resource, yunlan_frame)
	root.add_child(preconfigured_card)
	assert(preconfigured_card.get_node("Title").text == "掌心雷",
		"卡面进入场景树时应保留预设的卡牌名称")
	assert(preconfigured_card.get_node("Frame").texture == yunlan_frame,
		"卡面进入场景树时应保留预设的卡面")

	# 同样的顺序换成网瘾卡（卡组编辑就是这么调的：先 show_card 再入树，见 BUG-18）：
	# `_ready()` 里的 `apply_layout()` 不许把按角色的坐标 / 字色 / 字号冲回默认值。
	var late_card := scene.instantiate() as CardView
	late_card.show_card(teen_card, wangyin_frame)
	late_card.set_battery_cost(0)
	root.add_child(late_card)
	var late_title := late_card.get_node("Title") as Label
	var late_description := late_card.get_node("Description") as RichTextLabel
	assert(_rect_of(late_title) == settings.role_title_rects["wangyinshaonian"],
		"入树后名称区仍应是按角色的覆盖框（实际 %s）" % str(_rect_of(late_title)))
	assert(_rect_of(late_description) == settings.role_description_rects["wangyinshaonian"],
		"入树后描述区仍应是按角色的覆盖框（实际 %s）" % str(_rect_of(late_description)))
	assert(late_title.get_theme_color("font_color").is_equal_approx(
		settings.role_title_colors["wangyinshaonian"]),
		"入树后名称字色仍应是按角色的覆盖色")
	assert(late_description.get_theme_color("default_color").is_equal_approx(
		settings.role_description_colors["wangyinshaonian"]),
		"入树后描述字色仍应是按角色的覆盖色")
	assert(late_description.get_theme_font_size("normal_font_size") \
		== settings.role_description_font_sizes["wangyinshaonian"],
		"入树后描述字号仍应是按角色的覆盖字号")
	assert((late_card.get_node("BatteryCost") as Label).text == "0",
		"入树前刷过的动态耗电不应被重放打回卡面基础值")

	print("Card view smoke test passed.")
	quit()