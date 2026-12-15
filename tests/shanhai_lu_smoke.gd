extends SceneTree

## 山海录冒烟测试（决策 #269；排版 / 去重调整见 #270）：
## 1. 配置 / 内容资源与书本底图可加载；卡牌 2×2 大卡、妖兽 2×2 大剪影、按卡名去重；
## 2. 四章节都从左页开始；人物志 2×2 剪影、人物页与「角色名-卡牌一览」；
## 3. 卡牌一览包含各角色去重后的全部卡牌（每页 4 张）并自动分多页；
## 4. 妖兽志六关目录、每关 2×2 妖兽页自动续页（含奇遇）与生物详情页，缺图奇遇使用占位；
## 5. 翻页 ±2、首末页 / 章节按钮禁用、Esc 合上书籍；
## 6. 页码通过 SaveManager 保存并在新实例中恢复，越界 / 奇数被规范化；
## 7. 从 ESC 菜单以覆盖层打开，当前场景不变，合上书籍恢复暂停。
##
## 运行：godot --headless --path . --script res://tests/shanhai_lu_smoke.gd

const SHANHAI_LU_SCENE := "res://scenes/ShanhaiLu.tscn"
const SHANHAI_LU_SETTINGS := "res://data/shanhai_lu_settings.tres"
const SHANHAI_LU_CONTENT := "res://data/shanhai_lu_content.tres"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const CARD_SETTINGS := "res://data/card_settings.tres"
const CARD_DIR := "res://data/cards"
const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"
const ENEMY_PLACEHOLDER := "res://assets/textures/enemies/enemy_placeholder.png"
const SECTION_IDS: Array[String] = ["preface", "characters", "beasts", "epilogue"]
const EXPECTED_LEVEL_TITLES: Array[String] = [
	"南山-青丘密林", "东山-龙隐竹林", "中山-枯山荒谷",
	"西山-风岩石林", "北山-泑泽水渊", "钟山极境",
]


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	paused = false
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "项目应注册 SaveManager 单例")
	saves.set_shanhai_lu_page_override(0)

	var settings := load(SHANHAI_LU_SETTINGS) as ShanhaiLuSettings
	var content := load(SHANHAI_LU_CONTENT) as ShanhaiLuContent
	assert(settings != null, "山海录设置应能加载")
	assert(content != null, "山海录内容应能加载")
	assert(settings.background_texture != null, "山海录底图应能加载")
	assert(settings.card_scene != null, "卡牌一览应配置卡面场景")
	# 卡牌一览放大为 2×2 大卡；妖兽志放大为 2×2 大剪影；同角色同名卡只显示一张。
	assert(settings.card_columns == 2 and settings.card_rows == 2,
		"卡牌一览应为 2×2（每页 4 张）")
	assert(settings.card_scale >= 0.8, "卡牌比例应放大（当前 %.2f）" % settings.card_scale)
	assert(settings.beast_grid_columns == 2 and settings.beast_grid_rows == 2,
		"妖兽志应为 2×2（每页 4 个剪影）")
	assert(settings.beast_thumbnail_size.x >= 200.0 and settings.beast_thumbnail_size.y >= 200.0,
		"妖兽剪影应放大到约 220")
	assert(settings.dedupe_cards_by_name, "山海录应按卡名去重")
	var card_settings := load(CARD_SETTINGS) as CardSettings
	assert(card_settings != null, "应能加载卡牌配置")
	var page_rect := settings.left_page_rect
	var card_display := card_settings.card_size * settings.card_scale
	assert(float(settings.card_columns) * card_display.x
		+ float(settings.card_columns - 1) * settings.card_gap <= page_rect.size.x,
		"2 列大卡宽度不应超出书页")
	var card_grid_h := float(settings.card_list_title_font_size) + 14.0 \
		+ settings.card_grid_top_gap + float(settings.card_rows) * card_display.y \
		+ float(settings.card_rows - 1) * settings.card_row_gap
	assert(card_grid_h <= page_rect.size.y, "2 行大卡高度不应超出书页")
	var beast_grid_w := float(settings.beast_grid_columns) * settings.beast_cell_size.x \
		+ float(settings.beast_grid_columns - 1) * settings.beast_grid_gap.x
	assert(beast_grid_w <= page_rect.size.x, "2 列妖兽格宽度不应超出书页")
	var beast_grid_h := float(settings.level_title_font_size) + 20.0 + settings.beast_grid_top_gap \
		+ float(settings.beast_grid_rows) * settings.beast_cell_size.y \
		+ float(settings.beast_grid_rows - 1) * settings.beast_grid_gap.y
	assert(beast_grid_h <= page_rect.size.y, "2 行妖兽格高度不应超出书页")
	assert(content.preface_title == "序", "序章标题应为「序」")
	assert(content.preface_text.is_empty() and content.epilogue_text.is_empty(),
		"序章 / 后记正文当前应为空")
	assert(content.preface_button_text == "序章" and content.epilogue_button_text == "后记")
	assert(content.previous_page_text == "上一页" and content.close_book_text == "合上书籍"
		and content.next_page_text == "下一页")

	# ---- 1. 首页与章节起始页 ------------------------------------------------
	var book := _open_book()
	await _wait_frames(2)
	assert(book.page_count() % 2 == 0, "总页数应为偶数，保证跨页成对")
	assert(book.current_page() == 0, "首次打开应停在序章首页")
	var left := book.get_node("Pages/LeftPage") as Control
	var right := book.get_node("Pages/RightPage") as Control
	assert(left != null and right != null, "应有左右书页容器")
	var title := left.get_node_or_null("Title") as Label
	assert(title != null and title.text == "序", "首页左页标题应为「序」")
	var body := left.get_node_or_null("Body") as Label
	assert(body != null and body.text.is_empty(), "序章正文当前应为空")
	var previous_button := book.get_node("PageButtons/PreviousPageButton") as SmartButton
	var next_button := book.get_node("PageButtons/NextPageButton") as SmartButton
	var close_button := book.get_node("PageButtons/CloseBookButton") as SmartButton
	assert(previous_button != null and next_button != null and close_button != null)
	assert(previous_button.disabled, "首页「上一页」应禁用")
	assert(not next_button.disabled, "首页「下一页」应可用")
	assert(not close_button.disabled, "「合上书籍」应始终可用")
	assert(book.section_start_page("preface") == 0, "序章应从首页开始")
	var section_starts: Array[int] = []
	for section_id in SECTION_IDS:
		var start := book.section_start_page(section_id)
		assert(start >= 0 and start % 2 == 0, "章节 %s 应落在左页（实际 %d）" % [section_id, start])
		section_starts.append(start)
	for index in range(1, section_starts.size()):
		assert(section_starts[index] > section_starts[index - 1],
			"章节顺序应为 序章 → 人物志 → 妖兽志 → 后记")
	var preface_button := book.get_node("SectionButtons/PrefaceButton") as SmartButton
	var characters_button := book.get_node("SectionButtons/CharactersButton") as SmartButton
	var beasts_button := book.get_node("SectionButtons/BeastsButton") as SmartButton
	var epilogue_button := book.get_node("SectionButtons/EpilogueButton") as SmartButton
	assert(preface_button != null and characters_button != null
		and beasts_button != null and epilogue_button != null)
	assert(preface_button.disabled, "当前在序章起始页时「序章」按钮应变灰")
	assert(not characters_button.disabled, "不在人物志时应可跳转人物志")

	# ---- 2. 人物志：2×2 剪影、人物页、卡牌一览 --------------------------------
	book.jump_to_section("characters")
	await _wait_frames(1)
	assert(book.current_page() == book.section_start_page("characters"))
	assert(characters_button.disabled and not preface_button.disabled,
		"进入人物志后人物志按钮应变灰、序章按钮恢复")
	assert((left.get_node("Title") as Label).text == "人物志")
	var role_cells := _children_with_prefix(left, "RoleCell")
	assert(role_cells.size() == 4, "人物志应田字排列四个角色剪影（实际 %d）" % role_cells.size())
	var role_names: Array[String] = []
	for cell in role_cells:
		assert(cell is Button, "人物剪影格应是可点击按钮")
		var name_label := cell.get_node_or_null("Name") as Label
		assert(name_label != null, "人物剪影下方应有名字")
		role_names.append(name_label.text)
	assert(role_names == ["云岚", "无极", "网瘾少年", "一念"],
		"人物志顺序应取角色列表顺序（实际 %s）" % str(role_names))

	(role_cells[0] as Button).pressed.emit()
	await _wait_frames(1)
	assert(book.current_page() == book.character_page("yunlan"), "点云岚剪影应跳到云岚页")
	assert((left.get_node("Title") as Label).text == "云岚")
	var portrait := left.get_node_or_null("Portrait") as TextureRect
	assert(portrait != null and portrait.texture != null, "人物页应显示局内贴图")
	var right_body := right.get_node_or_null("Body") as Label
	assert(right_body != null and right_body.text.is_empty(), "人物页右侧介绍当前应为空")

	book.next_page()
	await _wait_frames(1)
	assert(book.pages()[book.current_page()].get("kind", "") == "card_list",
		"人物页下一页应为卡牌一览")
	var card_view := left.get_node_or_null("Card0") as CardView
	assert(card_view != null, "卡牌一览应使用 CardView 网格")
	assert((left.get_node("Title") as Label).text == "云岚-卡牌一览",
		"卡牌一览标题应为「角色名-卡牌一览」")
	assert(_children_with_prefix(left, "Card").size() == 4,
		"第一页卡牌一览应排满 2×2 共 4 张")
	assert(_children_with_prefix(right, "Card").size() == 4,
		"紧接的右页应排满下一张卡牌一览的 4 张")
	assert(is_equal_approx(card_view.scale.x, settings.card_scale),
		"卡牌应使用放大的卡牌比例")
	book.next_page()
	await _wait_frames(1)
	assert(book.pages()[book.current_page()].get("kind", "") == "card_list")
	assert(_children_with_prefix(left, "Card").size() == 4,
		"云岚第 3 页卡牌一览应有剩余的 4 张")
	assert(_children_with_prefix(right, "Card").is_empty(),
		"云岚 12 张卡牌的最后一页右页应留空")
	book.previous_page()
	await _wait_frames(1)

	# 各角色卡牌总数应与 data/cards 中去重后的 role_id 统计一致，并按每页 4 张自动分页。
	var all_pages := book.pages()
	var expected_cards := _expected_card_counts()
	var page_counts: Dictionary = {}
	var cards_on_pages: Dictionary = {}
	for page_data in all_pages:
		if page_data.get("kind", "") != "card_list":
			continue
		var page_role := page_data["role"] as RoleDefinition
		var cards: Array = page_data["cards"]
		assert(String(page_data.get("title", "")) == "%s-卡牌一览" % page_role.display_name,
			"卡牌一览标题应为「角色名-卡牌一览」：%s" % page_role.display_name)
		assert(cards.size() <= settings.cards_per_page(), "每页卡牌不应超过配置上限")
		var page_names: Dictionary = {}
		for card in cards:
			var card_name := (card as CardDefinition).display_name
			assert(not page_names.has(card_name), "同一页不应出现同名重复卡牌：%s" % card_name)
			page_names[card_name] = true
		page_counts[page_role.role_id] = int(page_counts.get(page_role.role_id, 0)) + 1
		cards_on_pages[page_role.role_id] = int(cards_on_pages.get(page_role.role_id, 0)) + cards.size()
	for role_id in expected_cards.keys():
		assert(int(cards_on_pages.get(role_id, 0)) == int(expected_cards[role_id]),
			"角色 %s 的卡牌一览应包含全部卡牌" % role_id)
		var expected_pages := ceili(float(expected_cards[role_id]) / float(settings.cards_per_page()))
		assert(int(page_counts.get(role_id, 0)) == expected_pages,
			"角色 %s 的卡牌一览分页数不对" % role_id)
	# 同名去重时优先保留被卡组 / 卡池 / 其它卡引用的那张，而不是未加前缀的遗留副本。
	var kept_paths: Dictionary = {}
	var kept_names: Dictionary = {}
	for page_data in all_pages:
		if page_data.get("kind", "") != "card_list":
			continue
		var kept_role := page_data["role"] as RoleDefinition
		for card in page_data["cards"] as Array:
			var definition := card as CardDefinition
			kept_paths[definition.resource_path] = true
			var name_key := "%s|%s" % [kept_role.role_id, definition.display_name]
			assert(not kept_names.has(name_key), "同名卡不应跨页重复：%s" % definition.display_name)
			kept_names[name_key] = true
	assert(kept_paths.has("res://data/cards/wangyin_bi_fang.tres"),
		"显眼包·毕方引火应保留卡组在用的 wangyin_bi_fang")
	assert(not kept_paths.has("res://data/cards/bifang_fire.tres"),
		"未加前缀的遗留副本不应出现在山海录：bifang_fire")
	assert(kept_paths.has("res://data/cards/yinian_passive_fati.tres"),
		"法天象地应保留牌组在用的 yinian_passive_fati")
	assert(not kept_paths.has("res://data/cards/fatianxiangdi_passive.tres"),
		"未加前缀的遗留副本不应出现在山海录：fatianxiangdi_passive")
	assert(int(expected_cards.get("yunlan", 0)) == 12)
	assert(int(expected_cards.get("wuji", 0)) == 10)
	assert(int(expected_cards.get("yinian", 0)) == 32)
	assert(int(expected_cards.get("wangyinshaonian", 0)) == 34)

	# ---- 3. 妖兽志：目录、关卡页、生物详情 --------------------------------
	book.jump_to_section("beasts")
	await _wait_frames(1)
	assert(book.current_page() == book.section_start_page("beasts"))
	assert(beasts_button.disabled)
	assert((left.get_node("Title") as Label).text == "妖兽志")
	var level_buttons: Array[String] = []
	for index in 6:
		var level_button := left.get_node_or_null("LevelButton%d" % index) as Button
		assert(level_button != null, "妖兽志目录应有第 %d 个关卡入口" % (index + 1))
		level_buttons.append(level_button.text)
	assert(level_buttons == EXPECTED_LEVEL_TITLES,
		"六关标题应为 南山-青丘密林 … 钟山极境（实际 %s）" % str(level_buttons))
	(left.get_node("LevelButton0") as Button).pressed.emit()
	await _wait_frames(1)
	assert(book.current_page() == book.level_page(0), "点首关应跳到首关页")
	assert((left.get_node("Title") as Label).text == "南山-青丘密林")
	var first_level_page := book.pages()[book.current_page()]
	assert(int(first_level_page.get("page_index", -1)) == 0
		and int(first_level_page.get("total_pages", 0)) == 2,
		"首关五个生物应按每页 2×2 分成两页")
	var entity_cells := _children_with_prefix(left, "EntityCell")
	assert(entity_cells.size() == 4, "首关第一页应排满 2×2 共 4 个剪影（实际 %d）" % entity_cells.size())
	var entity_names: Array[String] = []
	for cell in entity_cells:
		entity_names.append((cell.get_node("Name") as Label).text)
	assert(entity_names == ["长右", "猾褢", "蛊雕", "九尾狐"],
		"首关第一页应为遭遇顺序前四个生物（实际 %s）" % str(entity_names))
	for cell in entity_cells:
		var thumb := cell.get_node_or_null("Thumbnail") as TextureRect
		assert(thumb != null and thumb.size.x <= settings.beast_thumbnail_size.x
			and thumb.size.y <= settings.beast_thumbnail_size.y,
			"剪影缩略图不应超过配置上限")
		assert(thumb.size.x >= 200.0 or thumb.size.y >= 200.0,
			"剪影缩略图应按 2×2 放大到约 220（实际 %s）" % str(thumb.size))
	book.next_page()
	await _wait_frames(1)
	var second_level_page := book.pages()[book.current_page()]
	assert(second_level_page.get("kind", "") == "beast_level"
		and int(second_level_page.get("page_index", -1)) == 1,
		"首关第二页应是同一关的续页")
	assert((left.get_node("Title") as Label).text == "南山-青丘密林",
		"妖兽续页应保留关卡标题")
	var second_cells := _children_with_prefix(left, "EntityCell")
	assert(second_cells.size() == 1
		and (second_cells[0].get_node("Name") as Label).text == "鹿蜀",
		"首关第二页应只剩奇遇生物鹿蜀")
	var lushu_cell := second_cells[0] as Button
	lushu_cell.pressed.emit()
	await _wait_frames(1)
	assert(book.current_page() == book.entity_page("event:lushu"),
		"点击生物剪影应跳到该生物的详情页")
	assert(book.pages()[book.current_page()].get("kind", "") == "beast_detail")
	var lushu_title := left.get_node_or_null("Title") as Label
	assert(lushu_title != null and lushu_title.text == "鹿蜀",
		"生物详情页应显示实体名字标题")
	assert(right.get_node_or_null("Title") == null,
		"生物详情页的右页应留空")

	var lushu_page_index := book.entity_page("event:lushu")
	assert(lushu_page_index >= 0, "应存在鹿蜀详情页")
	var lushu_page := book.pages()[lushu_page_index]
	assert(lushu_page["title"] == "鹿蜀", "鹿蜀详情页标题应为「鹿蜀」")
	assert(String(lushu_page["body"]).is_empty(), "鹿蜀详情正文当前应为空")
	assert((lushu_page["entity"]["texture_path"] as String).ends_with("events/lushu/background.png"),
		"有背景图的奇遇生物应沿用背景图缩略")
	for missing_event_key in ["event:longchi", "event:qitu"]:
		var missing_page_index := book.entity_page(missing_event_key)
		assert(missing_page_index >= 0, "缺图奇遇生物仍应有详情页：%s" % missing_event_key)
		var missing_page := book.pages()[missing_page_index]
		assert(String(missing_page["entity"]["texture_path"]) == ENEMY_PLACEHOLDER,
			"缺图奇遇生物应使用通用占位剪影：%s" % missing_event_key)

	# ---- 4. 翻页边界与「已处于当前页」按钮 -------------------------------
	var last_left := book.page_count() - 2
	book.jump_to_page(999999)
	await _wait_frames(1)
	assert(book.current_page() == last_left, "越界页码应收敛到最后一个跨页")
	assert(next_button.disabled, "最后一页「下一页」应禁用")
	assert(not previous_button.disabled, "最后一页「上一页」应可用")
	book.previous_page()
	await _wait_frames(1)
	assert(book.current_page() == last_left - 2, "上一页应使页码 -2")
	book.jump_to_section("epilogue")
	await _wait_frames(1)
	assert(book.current_page() == book.section_start_page("epilogue"))
	assert(epilogue_button.disabled, "进入后记后后记按钮应变灰")
	assert((left.get_node("Title") as Label).text == "后记")
	assert((left.get_node_or_null("Body") as Label).text.is_empty(), "后记正文当前应为空")

	# ---- 5. 页码保存与恢复 -------------------------------------------------
	book.jump_to_section("beasts")
	await _wait_frames(1)
	var saved_page := book.current_page()
	book.close_book()
	await _wait_frames(3)
	assert(int(saves.get_shanhai_lu_page(-1)) == saved_page, "合上书籍应保存当前页码")
	var book2 := _open_book()
	await _wait_frames(2)
	assert(book2.current_page() == saved_page, "再次进入应回到上次保存的页码")
	book2.close_book()
	await _wait_frames(2)

	saves.set_shanhai_lu_page_override(3)
	var book3 := _open_book()
	await _wait_frames(1)
	assert(book3.current_page() % 2 == 0, "奇数存档页码应规范化为左页偶数索引")
	book3.close_book()
	await _wait_frames(2)
	saves.set_shanhai_lu_page_override(999999)
	var book4 := _open_book()
	await _wait_frames(1)
	assert(book4.current_page() == book4.page_count() - 2, "越界存档页码应收敛到最后一个跨页")
	book4.close_book()
	await _wait_frames(2)

	# ---- 6. EscMenu 覆盖层：打开 / 合上书籍 ------------------------------
	saves.set_shanhai_lu_page_override(0)
	var main_scene := load(MAIN_MENU_SCENE) as PackedScene
	assert(main_scene != null)
	var main_menu := main_scene.instantiate() as Control
	root.add_child(main_menu)
	current_scene = main_menu
	await _wait_frames(1)
	var esc_menu := root.get_node_or_null("EscMenu")
	assert(esc_menu != null, "应有 EscMenu 单例")
	esc_menu.open()
	await _wait_frames(1)
	assert(paused, "打开菜单应暂停")
	var menu_button := esc_menu.get_node_or_null(
		"Panel/Center/ButtonList/ShanhaiLuButton") as TextureButton
	assert(menu_button != null, "ESC 菜单应有山海录按钮")
	menu_button.pressed.emit()
	await _wait_frames(2)
	assert(current_scene == main_menu, "打开山海录不应切换当前场景、不丢失战斗")
	assert(esc_menu.is_open() and paused, "书本覆盖期间应保持菜单打开与暂停")
	var overlay := esc_menu.get_node_or_null("ShanhaiLu") as ShanhaiLu
	assert(overlay != null, "书本应作为 EscMenu 的覆盖层子节点")
	var overlay_close := overlay.get_node("PageButtons/CloseBookButton") as TextureButton
	assert(overlay_close != null)
	overlay_close.pressed.emit()
	await _wait_frames(3)
	assert(not esc_menu.is_open(), "合上书籍后菜单应关闭")
	assert(not paused, "合上书籍后应恢复暂停")
	assert(esc_menu.get_node_or_null("ShanhaiLu") == null, "书本节点应释放")
	assert(current_scene == main_menu, "合上书籍后仍应回到原场景")

	# ---- 清理：不污染真实存档 ---------------------------------------------
	saves.set_shanhai_lu_page_override(null)
	print("Shanhai Lu smoke test passed.")
	quit()


func _open_book() -> ShanhaiLu:
	var scene := load(SHANHAI_LU_SCENE) as PackedScene
	assert(scene != null, "山海录场景应能加载")
	var book := scene.instantiate() as ShanhaiLu
	assert(book != null, "山海录场景根节点应为 ShanhaiLu")
	root.add_child(book)
	return book


func _children_with_prefix(node: Node, prefix: String) -> Array[Control]:
	var result: Array[Control] = []
	for child in node.get_children():
		if String(child.name).begins_with(prefix):
			var control := child as Control
			if control != null:
				result.append(control)
	return result


func _expected_card_counts() -> Dictionary:
	# 山海录按「角色 + 卡名」去重，所以期望数量同样是去重后的卡名数。
	var counts: Dictionary = {}
	var seen: Dictionary = {}
	var dir := DirAccess.open(CARD_DIR)
	assert(dir != null, "应能打开卡牌目录")
	for file_name in dir.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var card := load("%s/%s" % [CARD_DIR, file_name]) as CardDefinition
		if card == null or card.role_id.is_empty():
			continue
		var key := "%s|%s" % [card.role_id, card.display_name]
		if seen.has(key):
			continue
		seen[key] = true
		counts[card.role_id] = int(counts.get(card.role_id, 0)) + 1
	return counts


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame