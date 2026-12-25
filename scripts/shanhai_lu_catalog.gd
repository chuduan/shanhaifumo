class_name ShanhaiLuCatalog
extends RefCounted
## 山海录的**页面目录生成器**（决策 #269）：只拼页面数据，不创建任何界面节点。
##
## 页面顺序：
##   序章 → 人物志（目录 + 每个角色：人物页 / 卡牌一览多页）→
##   妖兽志（目录 + 每关若干妖兽页（每页按配置格数排列，如 2×2，超出自动续页）+ 每个生物一页）→ 后记。
## 每个章节、角色页、关卡页、生物页都从**左页**开始：当前页数为奇数时自动补一个空页。
## 页码是左页的 0 基索引（偶数），右页固定是当前页 + 1；一次翻页 ±2。

const ROLE_SELECT_SETTINGS_PATH := "res://data/role_select_settings.tres"
const MAP_SETTINGS_PATH := "res://data/map_settings.tres"
const CARD_DIR := "res://data/cards"
const DECK_EDITOR_SETTINGS_PATH := "res://data/deck_editor_settings.tres"
const DECK_DIR := "res://data/decks"
const ENEMY_DIR := "res://enemies/"
const ENEMY_TEXTURE_DIR := "res://assets/textures/enemies/"
const ENEMY_PLACEHOLDER_PATH := "res://assets/textures/enemies/enemy_placeholder.png"

var pages: Array[Dictionary] = []
## 章节 id（preface / characters / beasts / epilogue） -> 左页页码。
var section_pages: Dictionary = {}
## role_id -> 人物跨页左页页码。
var character_pages: Dictionary = {}
## role_id -> 该角色卡牌总数。
var character_cards: Dictionary = {}
## level_number -> 关卡跨页左页页码。
var level_pages: Dictionary = {}
## level_number -> 该关生物条目数组（enemy / event 字典）。
var level_entities: Dictionary = {}
## 实体 key（`enemy:<id>` / `event:<id>`） -> 生物详情页左页页码。
var entity_pages: Dictionary = {}


## 生成全部页面；settings 决定每页卡牌数量，content 提供标题 / 正文 / 详情文本。
func build(settings: ShanhaiLuSettings, content: ShanhaiLuContent) -> void:
	pages.clear()
	section_pages.clear()
	character_pages.clear()
	character_cards.clear()
	level_pages.clear()
	level_entities.clear()
	entity_pages.clear()
	var role_settings := load(ROLE_SELECT_SETTINGS_PATH) as RoleSelectSettings
	var map_settings := load(MAP_SETTINGS_PATH) as MapSettings
	var roles := _roles_from(role_settings)
	var levels := _levels_from(map_settings)
	var all_cards := _load_all_cards()
	var per_page := maxi(settings.cards_per_page() if settings != null else 1, 1)
	var beasts_per_page := maxi(settings.beasts_per_page() if settings != null else 1, 1)
	var dedupe_cards := settings.dedupe_cards_by_name if settings != null else false
	var referenced_cards := _referenced_card_paths(all_cards)

	# 序章：首页左页放「序」标题与第一段；正文超出一页时按页高自动续页。
	section_pages["preface"] = pages.size()
	var preface_title := content.preface_title if content != null else ""
	var preface_text := content.preface_text if content != null else ""
	var preface_chunks := _paginate_preface_body(preface_text, settings)
	if preface_chunks.is_empty():
		_append_title(preface_title, preface_text)
	else:
		for page_index in preface_chunks.size():
			if page_index == 0:
				pages.append({
					"kind": "title",
					"title": preface_title,
					"body": preface_chunks[page_index],
				})
			else:
				pages.append({"kind": "body", "body": preface_chunks[page_index]})

	# 人物志：左页标题 + 2×2 剪影田字格，右页留空。
	_ensure_left_page()
	section_pages["characters"] = pages.size()
	pages.append({
		"kind": "character_index",
		"title": content.characters_title if content != null else "",
		"roles": roles,
	})
	pages.append({"kind": "blank"})
	for role in roles:
		_ensure_left_page()
		character_pages[role.role_id] = pages.size()
		pages.append({"kind": "character_profile", "role": role})
		pages.append({
			"kind": "character_intro",
			"role": role,
			"text": content.character_intro(role.role_id) if content != null else "",
		})
		var cards := _cards_for_role(role.role_id, all_cards, referenced_cards, dedupe_cards)
		character_cards[role.role_id] = cards.size()
		var page_total := maxi(ceili(float(cards.size()) / float(per_page)), 1)
		for page_index in page_total:
			var start := page_index * per_page
			var end := mini(start + per_page, cards.size())
			var chunk: Array[CardDefinition] = []
			for index in range(start, end):
				chunk.append(cards[index])
			pages.append({
				"kind": "card_list",
				"role": role,
				"title": content.card_list_title_for(role.display_name) if content != null else "",
				"cards": chunk,
				"page_index": page_index,
				"total_pages": page_total,
			})

	# 妖兽志：左页标题 + 六个关卡入口，右页留空；之后每关一页 + 每个生物一页。
	_ensure_left_page()
	section_pages["beasts"] = pages.size()
	pages.append({
		"kind": "beast_index",
		"title": content.beasts_title if content != null else "",
		"levels": levels,
	})
	pages.append({"kind": "blank"})
	for level_entry in levels:
		var level: LevelButtonDefinition = level_entry["level"]
		var level_number := level.level_number
		var entities := _entities_for_level(level)
		level_entities[level_number] = entities
		var level_page_total := maxi(ceili(float(entities.size()) / float(beasts_per_page)), 1)
		for page_index in level_page_total:
			var start := page_index * beasts_per_page
			var end := mini(start + beasts_per_page, entities.size())
			var chunk: Array[Dictionary] = []
			for index in range(start, end):
				chunk.append(entities[index])
			_ensure_left_page()
			if page_index == 0:
				level_pages[level_number] = pages.size()
			pages.append({
				"kind": "beast_level",
				"title": String(level_entry["title"]),
				"level": level,
				"entities": chunk,
				"page_index": page_index,
				"total_pages": level_page_total,
			})
			pages.append({"kind": "blank"})
		for entity in entities:
			_ensure_left_page()
			var key := String(entity["key"])
			entity_pages[key] = pages.size()
			var beast_title := String(entity["display_name"])
			var body_chunks := _paginate_beast_body(
				content.beast_detail(key) if content != null else "", settings)
			if body_chunks.is_empty():
				pages.append({
					"kind": "beast_detail",
					"title": beast_title,
					"entity": entity,
					"body": "",
				})
				continue
			for page_index in body_chunks.size():
				pages.append({
					"kind": "beast_detail",
					"title": beast_title if page_index == 0 else "%s（续）" % beast_title,
					"entity": entity,
					"body": body_chunks[page_index],
					"page_index": page_index,
					"total_pages": body_chunks.size(),
				})

	# 后记：左页「后记」，右页留空。
	_ensure_left_page()
	section_pages["epilogue"] = pages.size()
	_append_title(content.epilogue_title if content != null else "", content.epilogue_text if content != null else "")
	pages.append({"kind": "blank"})
	_ensure_left_page()


func _append_title(title: String, body: String) -> void:
	pages.append({"kind": "title", "title": title, "body": body})


## 当前页数为奇数（右页位置）时补一个空页，让下一个内容从新的左页开始。
func _ensure_left_page() -> void:
	if pages.size() % 2 == 1:
		pages.append({"kind": "blank"})


func _roles_from(settings: RoleSelectSettings) -> Array[RoleDefinition]:
	var result: Array[RoleDefinition] = []
	if settings == null:
		return result
	for role in settings.roles:
		if role != null:
			result.append(role)
	return result


func _levels_from(settings: MapSettings) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if settings == null:
		return result
	for map_definition in settings.maps:
		if map_definition == null:
			continue
		for level in map_definition.level_buttons:
			if level == null:
				continue
			result.append({"level": level, "title": _level_title(level)})
	return result


## 关卡展示名：`scripture_name` 去掉末尾「经」后加 `-` + `display_name`（如 南山-青丘密林）。
func _level_title(level: LevelButtonDefinition) -> String:
	var scripture := level.scripture_name.strip_edges()
	if scripture.ends_with("经"):
		scripture = scripture.left(scripture.length() - 1)
	var title := level.display_name.strip_edges()
	if title.is_empty():
		title = "关卡 %d" % level.level_number
	if scripture.is_empty():
		return title
	return "%s-%s" % [scripture, title]


func _load_all_cards() -> Array[CardDefinition]:
	var result: Array[CardDefinition] = []
	var dir := DirAccess.open(CARD_DIR)
	if dir == null:
		push_warning("山海录：无法打开卡牌目录 %s" % CARD_DIR)
		return result
	var file_names: Array[String] = []
	for file_name in dir.get_files():
		if file_name.ends_with(".tres"):
			file_names.append(file_name)
	file_names.sort()
	for file_name in file_names:
		var card := load("%s/%s" % [CARD_DIR, file_name]) as CardDefinition
		if card != null:
			result.append(card)
	return result


## 取某角色的卡牌（主动在前、被动在后，按 card_id 排序）。
## `dedupe` 为真时同角色同名卡只留一张：优先保留被卡组 / 卡组编辑器 / 其它卡引用的那张，
## 否则保留排序靠前的；**只影响山海录的显示，不删除任何数据文件**。
func _cards_for_role(role_id: String, all_cards: Array[CardDefinition],
		referenced: Dictionary, dedupe: bool) -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	for card in all_cards:
		if card != null and card.role_id == role_id:
			cards.append(card)
	cards.sort_custom(_compare_cards)
	if not dedupe:
		return cards
	var result: Array[CardDefinition] = []
	var by_name: Dictionary = {}
	for card in cards:
		var key := card.display_name.strip_edges()
		if key.is_empty():
			key = card.card_id
		if not by_name.has(key):
			by_name[key] = result.size()
			result.append(card)
			continue
		var index := int(by_name[key])
		var kept := result[index]
		if not referenced.has(kept.resource_path) and referenced.has(card.resource_path):
			result[index] = card
	return result


## 被引用过的卡资源路径集合（`res://data/cards/xxx.tres`）：
## 扫描卡组编辑器卡池、`data/decks/` 下的卡组与其它卡牌资源（神魔进化等引用）。
func _referenced_card_paths(all_cards: Array[CardDefinition]) -> Dictionary:
	var texts: Array[String] = []
	var editor_text := FileAccess.get_file_as_string(DECK_EDITOR_SETTINGS_PATH)
	if not editor_text.is_empty():
		texts.append(editor_text)
	var deck_paths: Array[String] = []
	_collect_tres_paths(DECK_DIR, deck_paths)
	for path in deck_paths:
		var deck_text := FileAccess.get_file_as_string(path)
		if not deck_text.is_empty():
			texts.append(deck_text)
	for card in all_cards:
		if card != null and not card.resource_path.is_empty():
			var card_text := FileAccess.get_file_as_string(card.resource_path)
			if not card_text.is_empty():
				texts.append(card_text)
	var referenced: Dictionary = {}
	for card in all_cards:
		if card == null or card.resource_path.is_empty():
			continue
		for text in texts:
			if text.contains(card.resource_path):
				referenced[card.resource_path] = true
				break
	return referenced


func _collect_tres_paths(dir_path: String, result: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while not file_name.is_empty():
		if file_name != "." and file_name != "..":
			if dir.current_is_dir():
				_collect_tres_paths("%s/%s" % [dir_path, file_name], result)
			elif file_name.ends_with(".tres"):
				result.append("%s/%s" % [dir_path, file_name])
		file_name = dir.get_next()
	dir.list_dir_end()


func _compare_cards(a: CardDefinition, b: CardDefinition) -> bool:
	if a.is_passive != b.is_passive:
		return not a.is_passive
	return a.card_id < b.card_id


func _entities_for_level(level: LevelButtonDefinition) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen: Dictionary = {}
	for encounter in level.encounters:
		if encounter == null:
			continue
		for enemy_id in encounter.enemy_ids:
			if enemy_id.is_empty():
				continue
			var key := "enemy:%s" % enemy_id
			if seen.has(key):
				continue
			seen[key] = true
			result.append(_enemy_entity(enemy_id, key))
	for level_event in level.events:
		if level_event == null or level_event.event == null:
			continue
		var event := level_event.event
		var event_id := event.event_id
		var key := "event:%s" % event_id
		if seen.has(key):
			continue
		seen[key] = true
		result.append(_event_entity(event, key))
	return result


func _enemy_entity(enemy_id: String, key: String) -> Dictionary:
	var display_name := enemy_id
	var texture_path := ""
	var behavior := EnemyBehavior.load_enemy(enemy_id)
	if behavior != null:
		display_name = behavior.get_display_name()
		for path in behavior.art_texture_candidates():
			if ResourceLoader.exists(path):
				texture_path = path
				break
	if texture_path.is_empty():
		texture_path = _first_enemy_texture_in_dir(enemy_id)
	if texture_path.is_empty():
		texture_path = ENEMY_PLACEHOLDER_PATH
	return {
		"key": key,
		"kind": "enemy",
		"id": enemy_id,
		"display_name": display_name,
		"texture_path": texture_path,
		"texture": load(texture_path) as Texture2D,
	}


func _event_entity(event: EventDefinition, key: String) -> Dictionary:
	var texture := event.background_texture
	var texture_path := ENEMY_PLACEHOLDER_PATH
	if texture != null and not texture.resource_path.is_empty():
		texture_path = texture.resource_path
	elif texture != null:
		texture_path = ""
	return {
		"key": key,
		"kind": "event",
		"id": event.event_id,
		"display_name": event.display_name if not event.display_name.is_empty() else event.event_id,
		"texture_path": texture_path,
		"texture": texture if texture != null else load(ENEMY_PLACEHOLDER_PATH) as Texture2D,
	}


func _first_enemy_texture_in_dir(enemy_id: String) -> String:
	var dir_path := "%s%s" % [ENEMY_TEXTURE_DIR, enemy_id]
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return ""
	var names: Array[String] = []
	for file_name in dir.get_files():
		if file_name.ends_with(".png"):
			names.append(file_name)
	if names.is_empty():
		return ""
	names.sort()
	return "%s/%s" % [dir_path, names[0]]


# ------------------------------------------------------------------ 生物详情分页

## 与 `ShanhaiLu._render_beast_detail()` 的标题高度计算一致：标题字高 + 18。
const BEAST_DETAIL_TITLE_EXTRA := 18.0
## 量高后的安全余量，避免折行取整误差把最后一行裁掉。
const BEAST_DETAIL_HEIGHT_SAFETY := 10.0


## 把一段正文按「块」（空行分隔的【原文】【注释】【译文】）装进若干页；
## 正文为空时返回空数组（页面只显示标题）。
func _paginate_beast_body(body: String, settings: ShanhaiLuSettings,
		available_override: float = -1.0) -> Array[String]:
	var result: Array[String] = []
	var trimmed := body.strip_edges()
	if trimmed.is_empty():
		return result
	if settings == null:
		result.append(trimmed)
		return result
	var available := _beast_detail_body_height(settings)
	if available_override > 0.0:
		available = available_override
	var current := ""
	for raw_block in trimmed.split("\n\n", true):
		var block := String(raw_block).strip_edges()
		if block.is_empty():
			continue
		var candidate := block if current.is_empty() else "%s\n\n%s" % [current, block]
		if _beast_text_height(candidate, settings) <= available:
			current = candidate
			continue
		if not current.is_empty():
			result.append(current)
			current = ""
		if _beast_text_height(block, settings) <= available:
			current = block
			continue
		var pieces := _split_oversized_beast_block(block, settings, available)
		for index in pieces.size():
			if index == pieces.size() - 1:
				current = pieces[index]
			else:
				result.append(pieces[index])
	if not current.is_empty():
		result.append(current)
	if result.is_empty():
		result.append(trimmed)
	return result


## 序章按**标题页**的可用正文高度分页：首页有「序」标题，续页用更宽的正文区，
## 因此统一按较小的标题页高度切分，保证第一页与后续页都不会溢出。
func _paginate_preface_body(body: String, settings: ShanhaiLuSettings) -> Array[String]:
	var trimmed := body.strip_edges()
	if trimmed.is_empty():
		return []
	if settings == null:
		return [trimmed]
	return _paginate_beast_body(trimmed, settings, _preface_body_height(settings))


func _preface_body_height(settings: ShanhaiLuSettings) -> float:
	var page_rect := settings.left_page_rect
	if settings.right_page_rect.size.x < page_rect.size.x:
		page_rect = settings.right_page_rect
	var title_h := float(settings.page_title_font_size) + 22.0
	var body_y := title_h + settings.title_body_gap
	return maxf(page_rect.size.y - body_y - BEAST_DETAIL_HEIGHT_SAFETY, 1.0)


## 可用正文高度：页面高度 −（标题高度 + 标题正文间距）− 安全余量。
func _beast_detail_body_height(settings: ShanhaiLuSettings) -> float:
	var page_rect := settings.left_page_rect
	if settings.right_page_rect.size.x < page_rect.size.x:
		page_rect = settings.right_page_rect
	var title_h := float(settings.character_name_font_size) + BEAST_DETAIL_TITLE_EXTRA
	var body_y := title_h + settings.title_body_gap
	return maxf(page_rect.size.y - body_y - BEAST_DETAIL_HEIGHT_SAFETY, 1.0)


## 量折行后的高度：用与详情正文相同的字体 / 字号 / 页宽，按折行数 × 行高返回
## （与详情页正文 Label 的 line_spacing = 0 一致；离树 Label 不会换行，不能用来量）。
func _beast_text_height(text: String, settings: ShanhaiLuSettings) -> float:
	var font := ThemeDB.fallback_font
	var font_size := settings.body_font_size
	var line_height := font.get_height(font_size) if font != null else 0.0
	if line_height <= 0.0:
		return 0.0
	var measured := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT,
		_beast_body_width(settings), font_size)
	var lines := maxi(ceili(measured.y / line_height), 1)
	return float(lines) * line_height


func _beast_body_width(settings: ShanhaiLuSettings) -> float:
	return minf(settings.left_page_rect.size.x, settings.right_page_rect.size.x)


## 单个块超过一页时，按能放下的最长前缀切分，尽量切在句末标点上。
func _split_oversized_beast_block(block: String, settings: ShanhaiLuSettings,
		available: float) -> Array[String]:
	var pieces: Array[String] = []
	var rest := block
	while not rest.is_empty():
		if _beast_text_height(rest, settings) <= available:
			pieces.append(rest)
			break
		var low := 1
		var high := rest.length()
		var best := 1
		while low <= high:
			var mid := int((low + high) / 2.0)
			if _beast_text_height(rest.left(mid), settings) <= available:
				best = mid
				low = mid + 1
			else:
				high = mid - 1
		var cut := best
		for index in range(best, maxi(int(best / 2.0), 1) - 1, -1):
			if index > 0 and "。！？；".contains(rest[index - 1]):
				cut = index
				break
		pieces.append(rest.left(cut).strip_edges())
		rest = rest.substr(cut).strip_edges()
	return pieces