extends SceneTree

## 一念 / 云岚卡面文字安全区回归（决策 #291）。
## 逐张加载两个角色的卡牌，用真实 CardView 对所有实际文案排版，断言：
## 标题 / 描述框落在装饰内框安全区、描述内容高度不超过框高、字号保持 24 / 17；
## 同时核对两个角色配置的卡框都存在且为 242×372，四周底色已去掉（四角透明、中心不透明，决策 #302）。
## 运行：godot --headless --script res://tests/yinian_yunlan_card_face_layout_smoke.gd

const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const CARD_DIR := "res://data/cards"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"

const ROLE_SPECS := {
	"yinian": {
		"frames": {
			"default": "res://assets/textures/cards/yinian_cardframe_default.png",
			"god": "res://assets/textures/cards/yinian_cardframe_god.png",
			"demon": "res://assets/textures/cards/yinian_cardframe_demon.png",
		},
		"title": Rect2(44, 32, 154, 34),
		"description": Rect2(31, 68, 180, 250),
		"safe": Rect2(28, 28, 186, 292),
	},
	"yunlan": {
		"frames": {
			"default": "res://assets/textures/cards/yunlan_cardframe_default.png",
		},
		"title": Rect2(44, 40, 154, 34),
		"description": Rect2(24, 74, 194, 246),
		"safe": Rect2(20, 18, 202, 304),
	},
}


func _initialize() -> void:
	call_deferred("_run_test")


func _role_by_id(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应有角色选择配置")
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	assert(false, "角色列表里应有 %s" % role_id)
	return null


func _cards_for_role(role_id: String) -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	var dir := DirAccess.open(CARD_DIR)
	assert(dir != null, "应能打开卡牌目录")
	for file_name in dir.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var card := load("%s/%s" % [CARD_DIR, file_name]) as CardDefinition
		if card != null and card.role_id == role_id:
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


func _text_cases(card: CardDefinition) -> Array[Dictionary]:
	var cases: Array[Dictionary] = []
	var seen: Dictionary = {}
	var short_text := card.description_short
	if short_text.is_empty():
		short_text = card.description
	var entries: Array[Dictionary] = [
		{"label": "short", "text": short_text},
		{"label": "base", "text": card.description},
		{"label": "yang", "text": card.description_for_mode("yang")},
		{"label": "yin", "text": card.description_for_mode("yin")},
		{"label": "both", "text": card.description_for_mode("both")},
	]
	for entry in entries:
		var text := String(entry["text"])
		if text.is_empty() or seen.has(text):
			continue
		seen[text] = true
		cases.append(entry)
	return cases


func _run_test() -> void:
	var settings := load(CARD_SETTINGS) as CardSettings
	assert(settings != null, "应有 data/card_settings.tres")
	var card_scene := load(CARD_SCENE) as PackedScene
	assert(card_scene != null, "应有 scenes/Card.tscn")
	assert(settings.card_size == Vector2(242, 372), "卡面基准应为 242×372")
	assert(settings.title_font_size == 24 and settings.description_font_size == 17,
		"卡面文字字号应保持 24 / 17")
	assert(settings.role_text_outline_colors.has("yinian"),
		"一念应配置浅色描边，以保证魔化卡框上的文字可读")
	assert(settings.role_text_outline_sizes.get("yinian") == 3,
		"一念文字描边宽度应为 3px")

	var view := card_scene.instantiate() as CardView
	assert(view != null, "应能实例化 CardView")
	root.add_child(view)
	await process_frame

	for role_key in ROLE_SPECS.keys():
		var role_id := String(role_key)
		var spec: Dictionary = ROLE_SPECS[role_key]
		var role := _role_by_id(role_id)
		var title_rect: Rect2 = spec["title"]
		var description_rect: Rect2 = spec["description"]
		var safe_rect: Rect2 = spec["safe"]
		assert(settings.role_title_rects.get(role_id) == title_rect,
			"%s 标题安全区应与预期一致" % role_id)
		assert(settings.role_description_rects.get(role_id) == description_rect,
			"%s 描述安全区应与预期一致" % role_id)
		assert(_inside(title_rect, safe_rect),
			"%s 标题安全区应落在装饰内框内" % role_id)
		assert(_inside(description_rect, safe_rect),
			"%s 描述安全区应落在装饰内框内" % role_id)

		var frame_specs: Dictionary = spec["frames"]
		for state_key in frame_specs.keys():
			var frame_state := String(state_key)
			var frame_path := String(frame_specs[state_key])
			var texture := load(frame_path) as Texture2D
			assert(texture != null, "%s 卡框应存在：%s" % [role_id, frame_path])
			assert(texture.get_size() == settings.card_size,
				"%s %s 卡框应为 242×372（实际 %s）"
				% [role_id, frame_state, str(texture.get_size())])
			assert(role.card_frame_texture_for(frame_state) == texture,
				"%s 的 %s 卡框应正确挂到角色数据" % [role_id, frame_state])
			# 卡框四周的底色已去掉（决策 #302）：四角透明、画面中心不透明、四角区域至少两成透明。
			var image := texture.get_image()
			for corner in [Vector2i(1, 1), Vector2i(240, 1), Vector2i(1, 370), Vector2i(240, 370)]:
				assert(image.get_pixelv(corner).a < 0.2,
					"%s %s 卡框四角应透明（%s alpha=%.2f）"
					% [role_id, frame_state, corner, image.get_pixelv(corner).a])
			assert(image.get_pixelv(Vector2i(121, 186)).a > 0.95,
				"%s %s 卡框中心应不透明" % [role_id, frame_state])
			for box in [Rect2i(0, 0, 12, 12), Rect2i(230, 0, 12, 12),
					Rect2i(0, 360, 12, 12), Rect2i(230, 360, 12, 12)]:
				var transparent := 0
				for py in range(box.position.y, box.end.y):
					for px in range(box.position.x, box.end.x):
						if image.get_pixel(px, py).a < 0.05:
							transparent += 1
				assert(transparent >= 28,
					"%s %s 卡框四角区域应至少约两成透明（%s 只有 %d/144）"
					% [role_id, frame_state, box, transparent])

		var cards := _cards_for_role(role_id)
		assert(cards.size() > 0, "%s 应至少有一张卡牌" % role_id)
		var checked_cases := 0
		var max_content_height := 0.0
		var max_case := ""
		for card in cards:
			for text_case in _text_cases(card):
				var case_label := String(text_case["label"])
				for state_key in frame_specs.keys():
					var frame_state := String(state_key)
					view.show_card(card, role.card_frame_texture_for(frame_state),
						String(text_case["text"]))
					await process_frame
					await process_frame
					var title := view.get_node("Title") as Label
					var description := view.get_node("Description") as RichTextLabel
					assert(title != null and description != null,
						"卡面应有 Title / Description")
					assert(_rect_of(title) == title_rect,
						"%s/%s/%s 标题应按角色安全框落位（实际 %s）"
						% [card.card_id, case_label, frame_state,
							str(_rect_of(title))])
					assert(_rect_of(description) == description_rect,
						"%s/%s/%s 描述应按角色安全框落位（实际 %s）"
						% [card.card_id, case_label, frame_state,
							str(_rect_of(description))])
					assert(title.get_theme_font_size("font_size") == 24,
						"%s/%s/%s 标题字号应保持 24"
						% [card.card_id, case_label, frame_state])
					assert(description.get_theme_font_size("normal_font_size") == 17,
						"%s/%s/%s 描述字号应保持 17"
						% [card.card_id, case_label, frame_state])
					if role_id == "yinian":
						assert(title.get_theme_constant("outline_size") == 3,
							"%s/%s/%s 标题应使用 3px 浅色描边"
							% [card.card_id, case_label, frame_state])
						assert(description.get_theme_constant("outline_size") == 3,
							"%s/%s/%s 描述应使用 3px 浅色描边"
							% [card.card_id, case_label, frame_state])
						assert(description.get_theme_color("font_outline_color")
							.is_equal_approx(settings.role_text_outline_colors["yinian"]),
							"%s/%s/%s 描述应使用一念浅色描边"
							% [card.card_id, case_label, frame_state])
					var content_height := description.get_content_height()
					assert(content_height > 0.0,
						"%s/%s/%s 非空描述应产生可测量的内容高度"
						% [card.card_id, case_label, frame_state])
					assert(content_height <= description.size.y + 0.5,
						"%s/%s/%s 描述内容高度 %.1f 超出 %.1f 安全框"
						% [card.card_id, case_label, frame_state, content_height,
							description.size.y])
					if content_height > max_content_height:
						max_content_height = content_height
						max_case = "%s/%s/%s" % [card.card_id, case_label,
							frame_state]
					checked_cases += 1
		print("ROLE %s cards=%d cases=%d max_height=%.1f case=%s"
			% [role_id, cards.size(), checked_cases, max_content_height, max_case])
		assert(checked_cases > 0, "%s 应至少检查一个文案用例" % role_id)

	root.remove_child(view)
	view.free()
	print("yinian_yunlan_card_face_layout_smoke: test passed")
	quit()
