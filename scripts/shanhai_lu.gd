extends Control
class_name ShanhaiLu
## 「山海录」书本界面（决策 #269）：全屏覆盖层，按跨页显示页面；当前页是左页的
## 0 基偶数索引，翻页 ±2；页码经 `SaveManager` 存入 `settings.cfg`。
##
## 节点结构：Background / Pages/LeftPage、RightPage /
## SectionButtons/{Preface,Characters,Beasts,Epilogue}Button /
## PageButtons/{PreviousPageButton,CloseBookButton,NextPageButton}。
## 页面目录由 `ShanhaiLuCatalog` 从现有角色、卡牌、关卡、遭遇与奇遇数据生成；
## 文字由 `ShanhaiLuContent` 提供，布局与样式由 `ShanhaiLuSettings` 提供。

signal closed

const SETTINGS_PATH := "res://data/shanhai_lu_settings.tres"
const CONTENT_PATH := "res://data/shanhai_lu_content.tres"
const CARD_SETTINGS_PATH := "res://data/card_settings.tres"
const SECTION_IDS: Array[String] = ["preface", "characters", "beasts", "epilogue"]

@export var settings: ShanhaiLuSettings
@export var content: ShanhaiLuContent

var _catalog := ShanhaiLuCatalog.new()
var _pages: Array[Dictionary] = []
var _current_page: int = 0
var _closed: bool = false
var _card_base_size: Vector2 = Vector2(242, 372)
var _left_page: Control
var _right_page: Control
var _section_buttons: Dictionary = {}
var _previous_button: SmartButton
var _next_button: SmartButton
var _close_button: SmartButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if settings == null:
		settings = load(SETTINGS_PATH) as ShanhaiLuSettings
	if content == null:
		content = load(CONTENT_PATH) as ShanhaiLuContent
	if settings == null or content == null:
		push_error("山海录缺少配置资源：%s / %s" % [SETTINGS_PATH, CONTENT_PATH])
		return
	var card_settings := load(CARD_SETTINGS_PATH) as CardSettings
	if card_settings != null:
		_card_base_size = card_settings.card_size
	_build_ui()
	_catalog.build(settings, content)
	_pages = _catalog.pages
	_current_page = _normalize_page(_read_saved_page())
	_refresh_pages()
	_save_page()


# ------------------------------------------------------------------ 公共接口

func current_page() -> int:
	return _current_page


func page_count() -> int:
	return _pages.size()


func pages() -> Array[Dictionary]:
	return _pages


func section_start_page(section_id: String) -> int:
	return int(_catalog.section_pages.get(section_id, -1))


func character_page(role_id: String) -> int:
	return int(_catalog.character_pages.get(role_id, -1))


func level_page(level_number: int) -> int:
	return int(_catalog.level_pages.get(level_number, -1))


func entity_page(key: String) -> int:
	return int(_catalog.entity_pages.get(key, -1))


func next_page() -> void:
	if _current_page + 2 <= _last_left_page():
		jump_to_page(_current_page + 2)


func previous_page() -> void:
	if _current_page > 0:
		jump_to_page(_current_page - 2)


func jump_to_page(page: int) -> void:
	if _closed or _pages.is_empty():
		return
	var target := _normalize_page(page)
	if target == _current_page:
		_refresh_button_states()
		return
	_current_page = target
	_refresh_pages()
	_save_page()


func jump_to_section(section_id: String) -> void:
	var start := section_start_page(section_id)
	if start >= 0:
		jump_to_page(start)


## 合上书籍：保存页码、发出 closed 并释放自己（ESC 菜单会同时关闭并恢复暂停）。
func close_book() -> void:
	if _closed:
		return
	_closed = true
	_save_page()
	closed.emit()
	queue_free()


# ------------------------------------------------------------------ 输入

func _input(event: InputEvent) -> void:
	if _closed or not event.is_action_pressed("ui_cancel"):
		return
	close_book()
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ 构建界面

func _build_ui() -> void:
	var background := TextureRect.new()
	background.name = "Background"
	background.texture = settings.background_texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var pages_root := Control.new()
	pages_root.name = "Pages"
	pages_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pages_root)
	_left_page = _make_page_container("LeftPage", settings.left_page_rect)
	pages_root.add_child(_left_page)
	_right_page = _make_page_container("RightPage", settings.right_page_rect)
	pages_root.add_child(_right_page)

	var section_box := VBoxContainer.new()
	section_box.name = "SectionButtons"
	section_box.position = settings.section_button_area.position
	section_box.size = settings.section_button_area.size
	section_box.alignment = BoxContainer.ALIGNMENT_CENTER
	section_box.add_theme_constant_override("separation", int(settings.section_button_gap))
	section_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(section_box)
	var section_defs := [
		["preface", content.preface_button_text, "PrefaceButton"],
		["characters", content.characters_button_text, "CharactersButton"],
		["beasts", content.beasts_button_text, "BeastsButton"],
		["epilogue", content.epilogue_button_text, "EpilogueButton"],
	]
	for definition in section_defs:
		var section_id := String(definition[0])
		var button := _make_text_button(String(definition[1]), String(definition[2]),
			settings.section_button_size)
		button.pressed.connect(jump_to_section.bind(section_id))
		_section_buttons[section_id] = button
		section_box.add_child(button)

	var paging_box := HBoxContainer.new()
	paging_box.name = "PageButtons"
	paging_box.position = settings.paging_button_area.position
	paging_box.size = settings.paging_button_area.size
	paging_box.alignment = BoxContainer.ALIGNMENT_CENTER
	paging_box.add_theme_constant_override("separation", int(settings.paging_button_gap))
	paging_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paging_box)
	_previous_button = _make_text_button(content.previous_page_text,
		"PreviousPageButton", settings.paging_button_size)
	_previous_button.pressed.connect(previous_page)
	paging_box.add_child(_previous_button)
	_close_button = _make_text_button(content.close_book_text,
		"CloseBookButton", settings.paging_button_size)
	_close_button.pressed.connect(close_book)
	paging_box.add_child(_close_button)
	_next_button = _make_text_button(content.next_page_text,
		"NextPageButton", settings.paging_button_size)
	_next_button.pressed.connect(next_page)
	paging_box.add_child(_next_button)


func _make_page_container(node_name: String, rect: Rect2) -> Control:
	var page := Control.new()
	page.name = node_name
	page.position = rect.position
	page.size = rect.size
	page.clip_contents = true
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return page


func _make_text_button(text: String, node_name: String,
		button_size: Vector2) -> SmartButton:
	var button := SmartButton.new()
	button.name = node_name
	button.texture_normal = settings.button_texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = button_size
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", settings.button_font_size)
	label.add_theme_color_override("font_color", settings.button_text_color)
	button.add_child(label)
	return button


# ------------------------------------------------------------------ 页面渲染

func _refresh_pages() -> void:
	_clear_page(_left_page)
	_clear_page(_right_page)
	if _current_page >= 0 and _current_page < _pages.size():
		_render_page(_pages[_current_page], _left_page)
	if _current_page + 1 >= 0 and _current_page + 1 < _pages.size():
		_render_page(_pages[_current_page + 1], _right_page)
	_refresh_button_states()


func _clear_page(page: Control) -> void:
	if page == null:
		return
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()


func _render_page(page_data: Dictionary, container: Control) -> void:
	var kind := String(page_data.get("kind", ""))
	match kind:
		"title":
			_render_title_page(page_data, container)
		"character_index":
			_render_character_index(page_data, container)
		"character_profile":
			_render_character_profile(page_data, container)
		"character_intro":
			_render_body_page(String(page_data.get("text", "")), container)
		"body":
			_render_body_page(String(page_data.get("body", "")), container)
		"card_list":
			_render_card_list(page_data, container)
		"beast_index":
			_render_beast_index(page_data, container)
		"beast_level":
			_render_beast_level(page_data, container)
		"beast_detail":
			_render_beast_detail(page_data, container)
		_:
			pass


func _render_title_page(page_data: Dictionary, container: Control) -> void:
	var title_h := float(settings.page_title_font_size) + 22.0
	_add_label(container, "Title", String(page_data.get("title", "")),
		Vector2.ZERO, Vector2(container.size.x, title_h),
		settings.page_title_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	var body_y := title_h + settings.title_body_gap
	_add_label(container, "Body", String(page_data.get("body", "")),
		Vector2(0.0, body_y), Vector2(container.size.x, maxf(container.size.y - body_y, 0.0)),
		settings.body_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, true)


func _render_body_page(body_text: String, container: Control) -> void:
	_add_label(container, "Body", body_text,
		Vector2.ZERO, container.size,
		settings.body_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, true)


func _render_character_index(page_data: Dictionary, container: Control) -> void:
	var title_h := float(settings.page_title_font_size) + 22.0
	_add_label(container, "Title", String(page_data.get("title", "")),
		Vector2.ZERO, Vector2(container.size.x, title_h),
		settings.page_title_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	var roles: Array = page_data.get("roles", [])
	var columns := maxi(settings.character_grid_columns, 1)
	var cell := settings.character_cell_size
	var gap := settings.character_grid_gap
	var total_width := float(columns) * cell.x + float(maxi(columns - 1, 0)) * gap.x
	var left := (container.size.x - total_width) / 2.0
	var top := title_h + settings.character_grid_top_gap
	var caption_h := float(settings.caption_font_size) + 8.0
	for index in roles.size():
		var role := roles[index] as RoleDefinition
		if role == null:
			continue
		var row := index / columns
		var column := index % columns
		var cell_button := Button.new()
		cell_button.name = "RoleCell%d" % index
		cell_button.flat = true
		cell_button.focus_mode = Control.FOCUS_NONE
		cell_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell_button.position = Vector2(
			left + float(column) * (cell.x + gap.x),
			top + float(row) * (cell.y + gap.y))
		cell_button.size = cell
		cell_button.pressed.connect(_jump_to_character.bind(role.role_id))
		container.add_child(cell_button)
		var texture := role.silhouette_texture
		if texture == null:
			texture = role.ingame_texture
		var silhouette := TextureRect.new()
		silhouette.name = "Silhouette"
		silhouette.texture = texture
		silhouette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		silhouette.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		silhouette.position = Vector2(
			(cell.x - settings.character_silhouette_size.x) / 2.0, 0.0)
		silhouette.size = settings.character_silhouette_size
		cell_button.add_child(silhouette)
		var name_label := Label.new()
		name_label.name = "Name"
		name_label.text = role.display_name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.position = Vector2(0.0, cell.y - caption_h)
		name_label.size = Vector2(cell.x, caption_h)
		name_label.add_theme_font_size_override("font_size", settings.caption_font_size)
		name_label.add_theme_color_override("font_color", settings.ink_color)
		cell_button.add_child(name_label)


func _render_character_profile(page_data: Dictionary, container: Control) -> void:
	var role := page_data.get("role") as RoleDefinition
	if role == null:
		return
	var title_h := float(settings.character_name_font_size) + 18.0
	_add_label(container, "Title", role.display_name,
		Vector2.ZERO, Vector2(container.size.x, title_h),
		settings.character_name_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	var texture := role.ingame_texture
	if texture == null:
		texture = role.poster_texture
	var image_size := _fit_size(texture, settings.character_profile_image_max_size)
	var image_top := title_h + settings.character_profile_image_top_gap
	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.texture = texture
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.position = Vector2((container.size.x - image_size.x) / 2.0, image_top)
	portrait.size = image_size
	container.add_child(portrait)


func _render_card_list(page_data: Dictionary, container: Control) -> void:
	var title := String(page_data.get("title", ""))
	var title_h := 0.0
	if not title.is_empty():
		title_h = float(settings.card_list_title_font_size) + 14.0
		_add_label(container, "Title", title,
			Vector2.ZERO, Vector2(container.size.x, title_h),
			settings.card_list_title_font_size, settings.ink_color,
			HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	var role := page_data.get("role") as RoleDefinition
	var cards: Array = page_data.get("cards", [])
	var columns := maxi(settings.card_columns, 1)
	var display_size := _card_base_size * settings.card_scale
	var total_width := float(columns) * display_size.x \
		+ float(maxi(columns - 1, 0)) * settings.card_gap
	var left := maxf((container.size.x - total_width) / 2.0, 0.0)
	var top := title_h + settings.card_grid_top_gap
	var card_scene := settings.card_scene
	for index in cards.size():
		var card := cards[index] as CardDefinition
		if card == null or card_scene == null:
			continue
		var view := card_scene.instantiate() as CardView
		if view == null:
			continue
		var row := index / columns
		var column := index % columns
		view.name = "Card%d" % index
		view.position = Vector2(
			left + float(column) * (display_size.x + settings.card_gap),
			top + float(row) * (display_size.y + settings.card_row_gap))
		view.scale = Vector2.ONE * settings.card_scale
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		container.add_child(view)
		var short_description := card.description_short
		if short_description.is_empty():
			short_description = card.description
		var frame_texture: Texture2D = role.card_frame_texture_for(card.frame_state()) \
			if role != null else null
		view.show_card(card, frame_texture, short_description)


func _render_beast_index(page_data: Dictionary, container: Control) -> void:
	var title_h := float(settings.page_title_font_size) + 22.0
	_add_label(container, "Title", String(page_data.get("title", "")),
		Vector2.ZERO, Vector2(container.size.x, title_h),
		settings.page_title_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	var levels: Array = page_data.get("levels", [])
	var top := title_h + settings.beast_grid_top_gap
	var row_h := settings.beast_index_row_height
	for index in levels.size():
		var entry: Dictionary = levels[index]
		var level := entry.get("level") as LevelButtonDefinition
		if level == null:
			continue
		var button := Button.new()
		button.name = "LevelButton%d" % index
		button.text = String(entry.get("title", ""))
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.position = Vector2(0.0, top + float(index) * (row_h + settings.beast_index_gap))
		button.size = Vector2(container.size.x, row_h)
		button.add_theme_font_size_override("font_size", settings.level_button_font_size)
		button.add_theme_color_override("font_color", settings.ink_color)
		button.add_theme_color_override("font_hover_color", settings.ink_color)
		button.add_theme_color_override("font_pressed_color", settings.ink_color)
		button.add_theme_color_override("font_focus_color", settings.ink_color)
		button.pressed.connect(_jump_to_level.bind(level.level_number))
		container.add_child(button)


func _render_beast_level(page_data: Dictionary, container: Control) -> void:
	var title_h := float(settings.level_title_font_size) + 20.0
	_add_label(container, "Title", String(page_data.get("title", "")),
		Vector2.ZERO, Vector2(container.size.x, title_h),
		settings.level_title_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	var entities: Array = page_data.get("entities", [])
	var columns := maxi(settings.beast_grid_columns, 1)
	var cell := settings.beast_cell_size
	var gap := settings.beast_grid_gap
	var total_width := float(columns) * cell.x + float(maxi(columns - 1, 0)) * gap.x
	var left := (container.size.x - total_width) / 2.0
	var top := title_h + settings.beast_grid_top_gap
	var caption_h := float(settings.caption_font_size) + 8.0
	for index in entities.size():
		var entity: Dictionary = entities[index]
		var row := index / columns
		var column := index % columns
		var cell_button := Button.new()
		cell_button.name = "EntityCell%d" % index
		cell_button.flat = true
		cell_button.focus_mode = Control.FOCUS_NONE
		cell_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell_button.position = Vector2(
			left + float(column) * (cell.x + gap.x),
			top + float(row) * (cell.y + gap.y))
		cell_button.size = cell
		cell_button.pressed.connect(_jump_to_entity.bind(String(entity.get("key", ""))))
		container.add_child(cell_button)
		var texture := entity.get("texture") as Texture2D
		var thumb_size := _fit_size(texture, settings.beast_thumbnail_size)
		var thumb := TextureRect.new()
		thumb.name = "Thumbnail"
		thumb.texture = texture
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb.position = Vector2((cell.x - thumb_size.x) / 2.0, 0.0)
		thumb.size = Vector2(thumb_size.x, minf(thumb_size.y, cell.y - caption_h))
		cell_button.add_child(thumb)
		var name_label := Label.new()
		name_label.name = "Name"
		name_label.text = String(entity.get("display_name", ""))
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.position = Vector2(0.0, cell.y - caption_h)
		name_label.size = Vector2(cell.x, caption_h)
		name_label.add_theme_font_size_override("font_size", settings.caption_font_size)
		name_label.add_theme_color_override("font_color", settings.ink_color)
		cell_button.add_child(name_label)


func _render_beast_detail(page_data: Dictionary, container: Control) -> void:
	var title_h := float(settings.character_name_font_size) + 18.0
	_add_label(container, "Title", String(page_data.get("title", "")),
		Vector2.ZERO, Vector2(container.size.x, title_h),
		settings.character_name_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	var body := String(page_data.get("body", ""))
	if body.is_empty():
		return
	var body_y := title_h + settings.title_body_gap
	var body_label := _add_label(container, "Body", body,
		Vector2(0.0, body_y), Vector2(container.size.x, maxf(container.size.y - body_y, 0.0)),
		settings.body_font_size, settings.ink_color,
		HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, true)
	# 目录生成器按行距 0 量高做分页（shanhai_lu_catalog.gd 的 _beast_text_height），两处必须一致。
	body_label.add_theme_constant_override("line_spacing", 0)


func _add_label(container: Control, node_name: String, text: String,
		rect_position: Vector2, rect_size: Vector2, font_size: int, color: Color,
		horizontal: int, vertical: int, wrap: bool = false) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 先开自动换行再设 text / size：否则 Label 会先按不换行的最小宽度把 size.x 撑大。
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.text = text
	label.position = rect_position
	label.size = rect_size
	label.horizontal_alignment = horizontal
	label.vertical_alignment = vertical
	container.add_child(label)
	return label


func _fit_size(texture: Texture2D, max_size: Vector2) -> Vector2:
	if texture == null:
		return Vector2.ZERO
	var texture_size := texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return Vector2.ZERO
	var factor := minf(max_size.x / texture_size.x, max_size.y / texture_size.y)
	return (texture_size * factor).round()


# ------------------------------------------------------------------ 导航

func _jump_to_character(role_id: String) -> void:
	var target := character_page(role_id)
	if target >= 0:
		jump_to_page(target)


func _jump_to_level(level_number: int) -> void:
	var target := level_page(level_number)
	if target >= 0:
		jump_to_page(target)


func _jump_to_entity(key: String) -> void:
	var target := entity_page(key)
	if target >= 0:
		jump_to_page(target)


func _refresh_button_states() -> void:
	if _previous_button != null:
		_apply_button_state(_previous_button, _current_page <= 0)
	if _next_button != null:
		_apply_button_state(_next_button,
			_current_page + 2 > _last_left_page())
	if _close_button != null:
		_apply_button_state(_close_button, false)
	for section_id in _section_buttons.keys():
		var button := _section_buttons[section_id] as SmartButton
		if button == null:
			continue
		var start := section_start_page(String(section_id))
		_apply_button_state(button, start < 0 or _current_page == start)


func _apply_button_state(button: SmartButton, is_disabled: bool) -> void:
	button.disabled = is_disabled
	var label := button.get_node_or_null("ButtonLabel") as Label
	if label == null:
		return
	label.add_theme_color_override("font_color",
		settings.button_disabled_text_color if is_disabled else settings.button_text_color)


func _last_left_page() -> int:
	if _pages.size() < 2:
		return 0
	return _pages.size() - 2


func _normalize_page(page: int) -> int:
	if _pages.is_empty():
		return 0
	var value := clampi(page, 0, maxi(_last_left_page(), 0))
	if value % 2 != 0:
		value -= 1
	return maxi(value, 0)


# ------------------------------------------------------------------ 存档

func _read_saved_page() -> int:
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and saves.has_method("get_shanhai_lu_page"):
		return int(saves.get_shanhai_lu_page(0))
	return 0


func _save_page() -> void:
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and saves.has_method("set_shanhai_lu_page"):
		saves.set_shanhai_lu_page(_current_page)