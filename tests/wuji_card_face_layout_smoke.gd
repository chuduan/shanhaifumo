extends SceneTree

## 无极卡面放大后的文字安全区回归（决策 #288）。
## 逐张加载无极卡牌与阴 / 阳 / 阴阳三种描述，用真实 CardView 排版，断言：
## 标题 / 描述控制框落在 242×372 卡框的内侧安全区、描述内容高度不超过框高、
## 字号保持 24 / 17；同时复核三态卡框外角透明、内部不透明。
## 运行：godot --headless --script res://tests/wuji_card_face_layout_smoke.gd

const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const CARD_DIR := "res://data/cards"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
## 卡框内侧安全区（242×372 口径）：避开外框、顶部日月 / 太极与底部菱形纹饰。
const TEXT_SAFE_RECT := Rect2(22, 18, 198, 304)


func _initialize() -> void:
	call_deferred("_run_test")


func _wuji_role() -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应有角色选择配置")
	for role in settings.roles:
		if role != null and role.role_id == "wuji":
			return role
	assert(false, "角色列表里应有无极")
	return null


func _wuji_cards() -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	var dir := DirAccess.open(CARD_DIR)
	assert(dir != null, "应能打开卡牌目录")
	for file_name in dir.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var card := load("%s/%s" % [CARD_DIR, file_name]) as CardDefinition
		if card != null and card.role_id == "wuji":
			cards.append(card)
	cards.sort_custom(func(a: CardDefinition, b: CardDefinition) -> bool:
		return a.card_id < b.card_id)
	return cards


func _inside(inner: Rect2, outer: Rect2) -> bool:
	return inner.position.x >= outer.position.x - 0.01 \
		and inner.position.y >= outer.position.y - 0.01 \
		and inner.end.x <= outer.end.x + 0.01 \
		and inner.end.y <= outer.end.y + 0.01


func _rect_of(control: Control) -> Rect2:
	return Rect2(control.position, control.size)


func _run_test() -> void:
	var settings := load(CARD_SETTINGS) as CardSettings
	assert(settings != null, "应有 data/card_settings.tres")
	var role := _wuji_role()
	var card_scene := load(CARD_SCENE) as PackedScene
	assert(card_scene != null, "应有 scenes/Card.tscn")

	assert(settings.card_size == Vector2(242, 372), "卡面基准应为 242×372")
	assert(settings.title_font_size == 24 and settings.description_font_size == 17,
		"放大卡面不得缩小标题 / 描述字号")
	assert(settings.role_title_rects.has("wuji"), "应有无极按角色的标题覆盖框")
	assert(settings.role_description_rects.has("wuji"), "应有无极按角色的描述覆盖框")
	var title_rect: Rect2 = settings.role_title_rects["wuji"]
	var description_rect: Rect2 = settings.role_description_rects["wuji"]
	assert(title_rect == Rect2(44, 20, 154, 34), "无极标题框坐标应为框内安全值")
	assert(description_rect == Rect2(24, 54, 194, 266), "无极描述框坐标应为框内安全值")
	assert(_inside(title_rect, TEXT_SAFE_RECT),
		"无极标题框应落在卡框安全区内（实际 %s）" % str(title_rect))
	assert(_inside(description_rect, TEXT_SAFE_RECT),
		"无极描述框应落在卡框安全区内（实际 %s）" % str(description_rect))

	var view := card_scene.instantiate() as CardView
	assert(view != null, "应能实例化 CardView")
	root.add_child(view)
	await process_frame

	# 三态卡框：四角透明、中心不透明。
	for state in ["yin", "yang", "neutral"]:
		var texture := role.card_frame_texture_for(state)
		assert(texture != null, "无极应配置 %s 卡框" % state)
		assert(texture.get_size() == settings.card_size,
			"无极 %s 卡框应和卡面同尺寸（实际 %s）" % [state, str(texture.get_size())])
		var image := texture.get_image()
		assert(image != null, "应能读取无极 %s 卡框像素" % state)
		for corner in [Vector2i(0, 0), Vector2i(image.get_width() - 1, 0),
				Vector2i(0, image.get_height() - 1),
				Vector2i(image.get_width() - 1, image.get_height() - 1)]:
			assert(image.get_pixel(corner.x, corner.y).a < 0.05,
				"无极 %s 卡框外侧白底应透明（角 %s）" % [state, str(corner)])
		var center := image.get_size() / 2
		assert(image.get_pixel(center.x, center.y).a > 0.95,
			"无极 %s 卡框内部不应被误删" % state)

	var cards := _wuji_cards()
	assert(cards.size() >= 10, "应扫描到无极的全部卡牌（实际 %d）" % cards.size())
	var checked_cases := 0
	var short_checked := 0
	var max_content_height := 0.0
	var max_case := ""
	for card in cards:
		# 真实卡面入口使用三类文案：当前路线的阴 / 阳 / 阴阳，以及卡组 / 弹层的 description_short。
		var cases: Array[Dictionary] = []
		for mode in ["yin", "yang", "both"]:
			var mode_text := card.description_for_mode(mode)
			if mode_text.is_empty():
				continue
			cases.append({
				"label": mode,
				"text": mode_text,
				"state": card.frame_state_for_mode(mode),
				"short": false,
			})
		if not card.description_short.is_empty():
			cases.append({
				"label": "short",
				"text": card.description_short,
				"state": card.frame_state(),
				"short": true,
			})
		for text_case in cases:
			var case_label := String(text_case["label"])
			var text := String(text_case["text"])
			view.show_card(card, role.card_frame_texture_for(String(text_case["state"])), text)
			await process_frame
			await process_frame

			var title := view.get_node("Title") as Label
			var description := view.get_node("Description") as RichTextLabel
			assert(title != null and description != null, "卡面应有 Title / Description")
			assert(_rect_of(title) == title_rect,
				"%s/%s 标题应按按角色安全框落位（实际 %s）"
				% [card.card_id, case_label, str(_rect_of(title))])
			assert(_rect_of(description) == description_rect,
				"%s/%s 描述应按按角色安全框落位（实际 %s）"
				% [card.card_id, case_label, str(_rect_of(description))])
			assert(_inside(_rect_of(title), TEXT_SAFE_RECT) \
				and _inside(_rect_of(description), TEXT_SAFE_RECT),
				"%s/%s 文字控件应全部落在卡框安全区内" % [card.card_id, case_label])
			assert(title.get_theme_font_size("font_size") == 24,
				"%s/%s 标题字号应保持 24（实际 %d）"
				% [card.card_id, case_label, title.get_theme_font_size("font_size")])
			assert(description.get_theme_font_size("normal_font_size") == 17,
				"%s/%s 描述字号应保持 17（实际 %d）"
				% [card.card_id, case_label,
					description.get_theme_font_size("normal_font_size")])
			var content_height := description.get_content_height()
			assert(content_height > 0.0,
				"%s/%s 非空描述应产生可测量的内容高度" % [card.card_id, case_label])
			assert(content_height <= description.size.y + 0.5,
				"%s/%s 描述内容高度 %.1f 超出 %.1f 安全框"
				% [card.card_id, case_label, content_height, description.size.y])
			if content_height > max_content_height:
				max_content_height = content_height
				max_case = "%s/%s" % [card.card_id, case_label]
			checked_cases += 1
			if bool(text_case["short"]):
				short_checked += 1
	assert(checked_cases >= 30, "应覆盖无极的三路线描述（实际 %d 条）" % checked_cases)
	assert(short_checked >= 10, "应覆盖无极的 description_short（实际 %d 条）" % short_checked)
	print("wuji_card_face_layout_smoke: test passed "
		+ "(cases=%d, short=%d, max_content=%.1f %s)" % [
			checked_cases, short_checked, max_content_height, max_case])
	quit()
