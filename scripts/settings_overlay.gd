extends Control
class_name SettingsOverlay

## 通用「设置」浮层（决策 #191 / #227）。
## 版式：屏幕 75% 宽 × 80% 高的圆角面板；上 10% 标题「设置·settings」，
## 下 20% 按钮「恢复默认 / 返回游戏」，中间左侧导航 + 右侧内容区。

signal confirmed
signal returned
signal defaults_restored

const PANEL_WIDTH_RATIO := 0.75
const PANEL_HEIGHT_RATIO := 0.8
const TITLE_BAND_RATIO := 0.10
const FOOTER_BAND_RATIO := 0.15
const NAV_WIDTH_RATIO := 0.22
const CORNER_RADIUS := 18
## 底部按钮距面板右边缘的距离。
const FOOTER_SIDE_MARGIN := 48.0

const TITLE_COLOR := Color(0.94, 0.9, 0.82, 1)
const TEXT_COLOR := Color(0.929412, 0.901961, 0.839216, 1)
const PANEL_BG := Color(0.16, 0.15, 0.13, 0.98)
const BORDER_COLOR := Color(0.72, 0.64, 0.5, 1)

const NAV_ACTIVE_BG := Color(0.78, 0.68, 0.48, 1)
const NAV_ACTIVE_TEXT := Color(0.14, 0.12, 0.1, 1)
const NAV_IDLE_BG := Color(0.22, 0.2, 0.17, 1)
const NAV_IDLE_TEXT := Color(0.62, 0.58, 0.5, 1)

const SLIDER_MIN := 0.0
const SLIDER_MAX := 100.0
const DEFAULT_VOLUMES := {"master": 100.0, "music": 100.0, "sfx": 100.0}
## 四档难度配置（简单 / 普通 / 困难 / 地狱）。
const DIFFICULTY_SETTINGS: DifficultySettings = preload("res://data/difficulty_settings.tres")
const BUS_BY_KEY := {"master": "Master", "music": "Music", "sfx": "SFX"}

## 画面设置（决策 #228）
const WINDOW_MODE_LABELS := ["窗口", "无边框窗口", "全屏"]
const RESOLUTION_PRESETS := [Vector2i(1280, 720), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const FPS_CAP_OPTIONS := [30, 60, 120, 500, 0]
const FPS_CAP_LABELS := ["30", "60", "120", "500", "无上限"]
const FPS_POSITION_LABELS := ["无", "左上角", "右上角", "左下角", "右下角"]

var _section_pages: Dictionary = {}
var _window_mode_index: int = 0
var _resolution_index: int = 2
var _fps_cap_index: int = 1
var _vsync_enabled: bool = true
var _fps_position_index: int = 0

var _panel: Control
var _title_band: Control
var _footer_band: Control
var _nav_list: VBoxContainer
var _content_area: Control
var _nav_buttons: Dictionary = {}
var _sliders: Dictionary = {}
## 打开时默认停在「游戏设置」页（导航第一项，决策 #246）。
var _active_section: String = "misc"
var _volumes: Dictionary = DEFAULT_VOLUMES.duplicate()
## 「其他」页上给玩家看的重置反馈文字（点过「重新观看新手教程」后改写）。
var _tutorial_hint: Label
## 「下一次点击播放开场」按钮的说明标签（决策 #306）。
var _opening_hint: Label
## 难度一行与下拉框（局内只读）。
var _difficulty_row: Control
var _difficulty_option: OptionButton
## 当前是否从局内（InGame）打开：难度与存档写操作只允许在局外进行。
var _in_game: bool = false
## 存档页：滚动列表与局内只读提示。
var _save_list: VBoxContainer
var _save_readonly_hint: Label
## 重命名弹窗。
var _rename_dialog: Control
var _rename_edit: LineEdit
var _rename_error: Label
var _rename_slot_id: String = ""
## 删除确认弹窗。
var _delete_dialog: Control
var _delete_text: Label
var _delete_slot_id: String = ""


func _ready() -> void:
	name = "SettingsOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_volumes()
	_load_video_state_only()
	_build()
	_refresh_difficulty_state()
	_refresh_save_page()
	var saves := _save_manager()
	if saves != null and saves.has_signal("save_slots_changed") \
			and not saves.is_connected("save_slots_changed",
				Callable(self, "_on_save_slots_changed")):
		saves.connect("save_slots_changed", _on_save_slots_changed)
	visible = false
	get_viewport().size_changed.connect(_relayout)


func open() -> void:
	visible = true
	move_to_front()
	_refresh_difficulty_state()
	_refresh_save_page()
	_relayout()


## 由 EscMenu 在打开设置前调用：局内只允许查看，不能调难度 / 管理存档。
func set_in_game(value: bool) -> void:
	_in_game = value
	_refresh_difficulty_state()
	_refresh_save_page()


func close() -> void:
	visible = false


# ---------- 构建 ----------

func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "SettingsDim"
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	# 用 Control 承载，避免 PanelContainer 强制子节点填满而破坏上下分区。
	_panel = Control.new()
	_panel.name = "SettingsPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var background := Panel.new()
	background.name = "PanelBackground"
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.set_corner_radius_all(CORNER_RADIUS)
	style.set_border_width_all(2)
	style.border_color = BORDER_COLOR
	background.add_theme_stylebox_override("panel", style)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(background)

	_title_band = Control.new()
	_title_band.name = "TitleBand"
	_title_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_title_band)

	var title := Label.new()
	title.name = "SettingsTitle"
	title.text = "设置·settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_band.add_child(title)

	_content_area = Control.new()
	_content_area.name = "SettingsBody"
	_content_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_content_area)

	var nav := PanelContainer.new()
	nav.name = "NavPanel"
	var nav_style := StyleBoxFlat.new()
	nav_style.bg_color = Color(0.12, 0.11, 0.1, 0.9)
	nav_style.set_corner_radius_all(12)
	nav.add_theme_stylebox_override("panel", nav_style)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_area.add_child(nav)

	_nav_list = VBoxContainer.new()
	_nav_list.name = "NavList"
	_nav_list.add_theme_constant_override("separation", 12)
	nav.add_child(_nav_list)
	_add_nav_button("misc", "游戏设置")
	_add_nav_button("audio", "音效设置")
	_add_nav_button("video", "画面设置")
	_add_nav_button("save", "存档")

	var content := PanelContainer.new()
	content.name = "ContentPanel"
	var content_style := StyleBoxFlat.new()
	content_style.bg_color = Color(0.19, 0.18, 0.16, 0.95)
	content_style.set_corner_radius_all(12)
	content.add_theme_stylebox_override("panel", content_style)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_area.add_child(content)
	# 容器被子节点的最小尺寸顶开后不会自动缩回：自动换行的提示标签在宽度还没定下来时，
	# 会把最小高度按「一字一行」算得很大，内容面板随之被夹到 1100px 高、溢出到面板底边之外；
	# 等标签拿到真实宽度、最小尺寸回落时必须重排一次，把它收回设计高度。
	content.minimum_size_changed.connect(_relayout)

	# 两个分区各自一页，靠 visible 切换。
	var audio_box := VBoxContainer.new()
	audio_box.name = "ContentBox_audio"
	audio_box.add_theme_constant_override("separation", 24)
	content.add_child(audio_box)
	audio_box.add_child(_create_section_title("音效设置"))
	audio_box.add_child(_create_volume_row("master", "主音量"))
	audio_box.add_child(_create_volume_row("music", "音乐音量"))
	audio_box.add_child(_create_volume_row("sfx", "音效音量"))
	_section_pages["audio"] = audio_box

	var video_box := VBoxContainer.new()
	video_box.name = "ContentBox_video"
	video_box.add_theme_constant_override("separation", 18)
	content.add_child(video_box)
	video_box.add_child(_create_section_title("画面设置"))
	video_box.add_child(_create_option_row("WindowMode", "全屏模式",
		WINDOW_MODE_LABELS, _window_mode_index, _on_window_mode_selected))
	video_box.add_child(_create_option_row("Resolution", "分辨率",
		_preset_labels(), _resolution_index, _on_resolution_selected))
	video_box.add_child(_create_option_row("FpsCap", "帧数上限",
		FPS_CAP_LABELS, _fps_cap_index, _on_fps_cap_selected))
	video_box.add_child(_create_check_row("Vsync", "垂直同步", _vsync_enabled, _on_vsync_toggled))
	video_box.add_child(_create_option_row("FpsPosition", "显示帧数",
		FPS_POSITION_LABELS, _fps_position_index, _on_fps_position_selected))
	_section_pages["video"] = video_box

	# 「游戏设置」页：目前只有「重新观看新手教程」（决策 #244 / #245）。
	var misc_box := VBoxContainer.new()
	misc_box.name = "ContentBox_misc"
	misc_box.add_theme_constant_override("separation", 18)
	content.add_child(misc_box)
	misc_box.add_child(_create_section_title("游戏设置"))

	_difficulty_row = _create_option_row("Difficulty", "难度",
		DIFFICULTY_SETTINGS.labels(), _current_difficulty_index(),
		_on_difficulty_selected)
	misc_box.add_child(_difficulty_row)
	_difficulty_option = _difficulty_row.get_node("DifficultyOptions") as OptionButton

	var tutorial_row := HBoxContainer.new()
	tutorial_row.name = "TutorialRow"
	tutorial_row.add_theme_constant_override("separation", 24)
	misc_box.add_child(tutorial_row)
	tutorial_row.add_child(_create_button("重新观看新手教程", "ResetTutorialButton",
		_on_reset_tutorial))

	_tutorial_hint = Label.new()
	_tutorial_hint.name = "TutorialHint"
	_tutorial_hint.text = "重玩青丘密林（第 0 关）时会重新播放提示与教学。"
	_tutorial_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_hint.add_theme_font_size_override("font_size", 24)
	_tutorial_hint.add_theme_color_override("font_color", TEXT_COLOR)
	misc_box.add_child(_tutorial_hint)

	# 开场演出：只设「下一次点击开始游戏时播放」的一次性标记（决策 #306）。
	var opening_row := HBoxContainer.new()
	opening_row.name = "OpeningRow"
	opening_row.add_theme_constant_override("separation", 24)
	misc_box.add_child(opening_row)
	opening_row.add_child(_create_button("播放下次开场", "ReplayOpeningButton",
		_on_replay_opening))

	_opening_hint = Label.new()
	_opening_hint.name = "OpeningHint"
	_opening_hint.text = "下次点击主菜单「开始游戏」时会先播放开场演出（含旁白朗读）。"
	_opening_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opening_hint.add_theme_font_size_override("font_size", 24)
	_opening_hint.add_theme_color_override("font_color", TEXT_COLOR)
	misc_box.add_child(_opening_hint)
	_section_pages["misc"] = misc_box

	_build_save_page(content)

	_footer_band = Control.new()
	_footer_band.name = "FooterBand"
	_footer_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_footer_band)

	var footer := HBoxContainer.new()
	footer.name = "SettingsButtons"
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 24)
	footer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	footer.offset_right = -FOOTER_SIDE_MARGIN
	_footer_band.add_child(footer)
	footer.add_child(_create_button("恢复默认", "SettingsDefaultsButton", _on_restore_defaults))
	footer.add_child(_create_button("返回游戏", "SettingsBackButton", _on_back))

	_build_save_dialogs()

	# 页面可见性由 `_on_nav_pressed()` 统一决定（它同时刷高亮），这里不再逐个写死。
	_on_nav_pressed(_active_section)
	_relayout()
	_load_video()


func _create_button(text: String, node_name: String, callback: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(240, 72)
	button.size = button.custom_minimum_size
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", NAV_ACTIVE_TEXT)
	var style := StyleBoxFlat.new()
	style.bg_color = NAV_IDLE_BG
	style.set_corner_radius_all(10)
	style.set_border_width_all(1)
	style.border_color = BORDER_COLOR
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.30, 0.27, 0.22, 1)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = NAV_ACTIVE_BG
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := style.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.15, 0.14, 0.13, 1)
	disabled.border_color = Color(0.35, 0.33, 0.30, 1)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_disabled_color", Color(0.5, 0.48, 0.44, 1))
	button.pressed.connect(callback)
	return button


func _add_nav_button(section_id: String, text: String) -> void:
	var button := Button.new()
	button.name = "Nav_%s" % section_id
	button.text = text
	button.custom_minimum_size = Vector2(0, 64)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(_on_nav_pressed.bind(section_id))
	_nav_list.add_child(button)
	_nav_buttons[section_id] = button


func _create_section_title(text: String) -> Label:
	var label := Label.new()
	label.name = "ContentTitle"
	label.text = text
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", TITLE_COLOR)
	return label


func _preset_labels() -> Array:
	var labels: Array = []
	for preset in RESOLUTION_PRESETS:
		labels.append("%d × %d" % [preset.x, preset.y])
	return labels


## 一行「标签 + 下拉选择框」。
func _create_option_row(node_prefix: String, label_text: String,
		options: Array, selected: int, callback: Callable) -> Control:
	var row := HBoxContainer.new()
	row.name = "%sRow" % node_prefix
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(0, 52)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(140, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	row.add_child(label)

	var dropdown := OptionButton.new()
	dropdown.name = "%sOptions" % node_prefix
	dropdown.custom_minimum_size = Vector2(0, 44)
	dropdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dropdown.add_theme_font_size_override("font_size", 22)
	dropdown.add_theme_color_override("font_color", TEXT_COLOR)
	dropdown.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = NAV_IDLE_BG
	normal.set_corner_radius_all(8)
	normal.set_border_width_all(1)
	normal.border_color = BORDER_COLOR
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	dropdown.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.30, 0.27, 0.22, 1)
	dropdown.add_theme_stylebox_override("hover", hover)
	dropdown.add_theme_stylebox_override("pressed", normal)
	dropdown.add_theme_stylebox_override("focus", normal)
	for option in options:
		dropdown.add_item(String(option))
	dropdown.select(clampi(selected, 0, maxi(options.size() - 1, 0)))
	dropdown.item_selected.connect(callback)
	row.add_child(dropdown)
	return row


func _set_option_selection(node_prefix: String, index: int) -> void:
	var dropdown := _option_button(node_prefix)
	if dropdown != null:
		dropdown.select(clampi(index, 0, maxi(dropdown.item_count - 1, 0)))


func _create_check_row(node_name: String, label_text: String, checked: bool,
		callback: Callable) -> Control:
	var row := HBoxContainer.new()
	row.name = "%sRow" % node_name
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(0, 48)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(140, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	row.add_child(label)

	var check := CheckBox.new()
	check.name = node_name
	check.button_pressed = checked
	check.custom_minimum_size = Vector2(0, 56)
	check.add_theme_font_size_override("font_size", 24)
	check.add_theme_constant_override("h_separation", 14)
	_enlarge_check_icons(check, 36)
	check.toggled.connect(callback)
	row.add_child(check)
	return row


## Godot 的勾选框图标由主题提供，放大需要把图标重采样后覆盖。
func _enlarge_check_icons(check: CheckBox, size_px: int) -> void:
	for state in ["checked", "unchecked", "checked_disabled", "unchecked_disabled"]:
		var icon := check.get_theme_icon(state)
		if icon == null:
			continue
		var image := icon.get_image()
		if image == null:
			continue
		image.resize(size_px, size_px, Image.INTERPOLATE_LANCZOS)
		check.add_theme_icon_override(state, ImageTexture.create_from_image(image))


func _create_volume_row(key: String, label_text: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "Volume_%s" % key
	row.add_theme_constant_override("separation", 20)
	row.custom_minimum_size = Vector2(0, 56)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(160, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	row.add_child(label)

	var slider := HSlider.new()
	slider.name = "Slider_%s" % key
	slider.min_value = SLIDER_MIN
	slider.max_value = SLIDER_MAX
	slider.step = 1.0
	slider.value = float(_volumes.get(key, 100.0))
	slider.custom_minimum_size = Vector2(0, 28)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(_on_volume_changed.bind(key))
	row.add_child(slider)
	_sliders[key] = slider

	var value_label := Label.new()
	value_label.name = "Value_%s" % key
	value_label.custom_minimum_size = Vector2(70, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.add_theme_font_size_override("font_size", 24)
	value_label.add_theme_color_override("font_color", TEXT_COLOR)
	value_label.text = "%d%%" % int(slider.value)
	row.add_child(value_label)
	return row


# ---------- 布局 ----------

func _relayout() -> void:
	if _panel == null:
		return
	var screen := get_viewport().get_visible_rect().size
	var panel_size := Vector2(screen.x * PANEL_WIDTH_RATIO, screen.y * PANEL_HEIGHT_RATIO)
	_panel.size = panel_size
	_panel.position = ((screen - panel_size) / 2.0).floor()

	var title_h := panel_size.y * TITLE_BAND_RATIO
	var footer_h := panel_size.y * FOOTER_BAND_RATIO
	_title_band.position = Vector2.ZERO
	_title_band.size = Vector2(panel_size.x, title_h)

	var body_top := title_h
	var body_h := maxf(panel_size.y - title_h - footer_h, 1.0)
	_content_area.position = Vector2(0, body_top)
	_content_area.size = Vector2(panel_size.x, body_h)

	var margin := 24.0
	var nav_w := panel_size.x * NAV_WIDTH_RATIO
	var nav_panel := _content_area.get_node_or_null("NavPanel") as Control
	if nav_panel != null:
		nav_panel.position = Vector2(margin, margin)
		nav_panel.size = Vector2(nav_w, body_h - margin * 2)
	var content_panel := _content_area.get_node_or_null("ContentPanel") as Control
	if content_panel != null:
		content_panel.position = Vector2(margin * 2 + nav_w, margin)
		content_panel.size = Vector2(panel_size.x - nav_w - margin * 3, body_h - margin * 2)

	_footer_band.position = Vector2(0, panel_size.y - footer_h)
	_footer_band.size = Vector2(panel_size.x, footer_h)


# ---------- 交互 ----------

func _on_nav_pressed(section_id: String) -> void:
	_active_section = section_id
	_refresh_nav_styles()
	for key in _section_pages:
		var page := _section_pages[key] as Control
		if page != null:
			page.visible = key == section_id


func _refresh_nav_styles() -> void:
	for section_id in _nav_buttons:
		var button := _nav_buttons[section_id] as Button
		var active: bool = section_id == _active_section
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.bg_color = NAV_ACTIVE_BG if active else NAV_IDLE_BG
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)
		button.add_theme_color_override("font_color",
			NAV_ACTIVE_TEXT if active else NAV_IDLE_TEXT)
		button.add_theme_color_override("font_hover_color",
			NAV_ACTIVE_TEXT if active else TEXT_COLOR)


func _on_volume_changed(value: float, key: String) -> void:
	_volumes[key] = value
	var slider_node: HSlider = _sliders.get(key) as HSlider
	if slider_node != null:
		var parent: Node = slider_node.get_parent()
		var value_label := parent.get_node_or_null("Value_%s" % key) as Label
		if value_label != null:
			value_label.text = "%d%%" % int(value)
	_apply_volume(key)
	_save_volumes()


func _on_restore_defaults() -> void:
	for key in DEFAULT_VOLUMES:
		_volumes[key] = DEFAULT_VOLUMES[key]
		var slider: HSlider = _sliders.get(key) as HSlider
		if slider != null:
			slider.value = DEFAULT_VOLUMES[key]
		_apply_volume(key)
	_save_volumes()
	_restore_default_video()
	# 局内难度只读：「恢复默认」不能顺手把本场难度改掉。
	if not _in_game:
		var saves := _save_manager()
		if saves != null and saves.has_method("set_difficulty_id"):
			saves.set_difficulty_id(DIFFICULTY_SETTINGS.default_difficulty_id)
	_refresh_difficulty_state()
	defaults_restored.emit()


## 「返回游戏」关闭浮层（决策 #191）。
func _on_back() -> void:
	returned.emit()
	confirmed.emit()
	close()


## 「重新观看新手教程」：把「教程已看过」清回 false，下次进第 0 关重新播放（决策 #244）。
## 只改进度标记，不动任何其它设置。
func _on_reset_tutorial() -> void:
	var saves := _save_manager()
	if saves == null or not saves.has_method("reset_tutorial_seen"):
		push_warning("缺少 SaveManager，无法重置新手教程标记。")
		return
	saves.reset_tutorial_seen()
	if _tutorial_hint != null:
		_tutorial_hint.text = "已重置：下次进入青丘密林（第 0 关）会重新播放教程。"


## 「播放下次开场」（决策 #306）：只置一次性待播标记；下次点「开始游戏」时播放开场，播完自动清掉。
func _on_replay_opening() -> void:
	var saves := _save_manager()
	if saves == null or not saves.has_method("request_opening_replay"):
		push_warning("缺少 SaveManager，无法设置开场重播标记。")
		return
	saves.request_opening_replay()
	if _opening_hint != null:
		_opening_hint.text = "已设置：下次点击主菜单「开始游戏」时会先播放开场演出。"


# ---------- 存档页 ----------

func _build_save_page(content: Control) -> void:
	var save_box := VBoxContainer.new()
	save_box.name = "ContentBox_save"
	save_box.add_theme_constant_override("separation", 16)
	content.add_child(save_box)
	save_box.add_child(_create_section_title("存档"))

	_save_readonly_hint = Label.new()
	_save_readonly_hint.name = "SaveReadonlyHint"
	_save_readonly_hint.text = "存档管理只能在局外进行；当前为只读。"
	_save_readonly_hint.add_theme_font_size_override("font_size", 22)
	_save_readonly_hint.add_theme_color_override("font_color", NAV_ACTIVE_BG)
	_save_readonly_hint.visible = false
	save_box.add_child(_save_readonly_hint)

	var scroll := ScrollContainer.new()
	scroll.name = "SaveScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	save_box.add_child(scroll)

	_save_list = VBoxContainer.new()
	_save_list.name = "SaveList"
	_save_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_list.add_theme_constant_override("separation", 14)
	scroll.add_child(_save_list)
	_section_pages["save"] = save_box


## 建一个全屏遮罩 + 居中面板的弹窗，返回 `{"dialog": Control, "box": VBoxContainer}`。
func _create_modal(node_name: String) -> Dictionary:
	var dialog := Control.new()
	dialog.name = node_name
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog.visible = false
	add_child(dialog)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog.add_child(dim)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "DialogPanel"
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.set_corner_radius_all(16)
	style.set_border_width_all(2)
	style.border_color = BORDER_COLOR
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.name = "DialogBox"
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	return {"dialog": dialog, "box": box}


func _build_save_dialogs() -> void:
	var rename_modal := _create_modal("SaveNameDialog")
	_rename_dialog = rename_modal["dialog"] as Control
	var rename_box := rename_modal["box"] as VBoxContainer
	rename_box.add_child(_create_section_title("重命名存档"))
	_rename_edit = LineEdit.new()
	_rename_edit.name = "NameEdit"
	_rename_edit.max_length = 16
	_rename_edit.custom_minimum_size = Vector2(480, 56)
	_rename_edit.add_theme_font_size_override("font_size", 26)
	_rename_edit.add_theme_color_override("font_color", TEXT_COLOR)
	rename_box.add_child(_rename_edit)
	_rename_error = Label.new()
	_rename_error.name = "NameError"
	_rename_error.text = "名称不能为空，且最多 16 个字。"
	_rename_error.add_theme_font_size_override("font_size", 20)
	_rename_error.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35, 1.0))
	_rename_error.visible = false
	rename_box.add_child(_rename_error)
	var rename_buttons := HBoxContainer.new()
	rename_buttons.alignment = BoxContainer.ALIGNMENT_END
	rename_buttons.add_theme_constant_override("separation", 16)
	rename_box.add_child(rename_buttons)
	var rename_cancel := _create_button("取消", "NameCancel", _on_rename_cancel)
	rename_cancel.custom_minimum_size = Vector2(160, 64)
	rename_buttons.add_child(rename_cancel)
	var rename_confirm := _create_button("确定", "NameConfirm", _on_rename_confirm)
	rename_confirm.custom_minimum_size = Vector2(160, 64)
	rename_buttons.add_child(rename_confirm)

	var delete_modal := _create_modal("SaveDeleteDialog")
	_delete_dialog = delete_modal["dialog"] as Control
	var delete_box := delete_modal["box"] as VBoxContainer
	delete_box.add_child(_create_section_title("删除存档"))
	_delete_text = Label.new()
	_delete_text.name = "DeleteText"
	_delete_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_delete_text.add_theme_font_size_override("font_size", 24)
	_delete_text.add_theme_color_override("font_color", TEXT_COLOR)
	delete_box.add_child(_delete_text)
	var delete_buttons := HBoxContainer.new()
	delete_buttons.alignment = BoxContainer.ALIGNMENT_END
	delete_buttons.add_theme_constant_override("separation", 16)
	delete_box.add_child(delete_buttons)
	var delete_cancel := _create_button("取消", "DeleteCancel", _on_delete_cancel)
	delete_cancel.custom_minimum_size = Vector2(160, 64)
	delete_buttons.add_child(delete_cancel)
	var delete_confirm := _create_button("确认删除", "DeleteConfirm", _on_delete_confirm)
	delete_confirm.custom_minimum_size = Vector2(200, 64)
	delete_buttons.add_child(delete_confirm)


func _refresh_save_page() -> void:
	if _save_list == null:
		return
	for child in _save_list.get_children():
		_save_list.remove_child(child)
		child.queue_free()
	if _save_readonly_hint != null:
		_save_readonly_hint.visible = _in_game
	var saves := _save_manager()
	if saves == null or not saves.has_method("get_save_slots"):
		var missing := Label.new()
		missing.name = "SaveMissingLabel"
		missing.text = "存档系统不可用。"
		missing.add_theme_font_size_override("font_size", 24)
		missing.add_theme_color_override("font_color", TEXT_COLOR)
		_save_list.add_child(missing)
		return
	var current_id := str(saves.get_current_save_id())
	var slots: Array = saves.get_save_slots()
	for raw in slots:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		_save_list.add_child(_create_save_row(raw as Dictionary, current_id, saves))
	var new_button := _create_button("新建存档", "NewSaveButton", _on_new_save_pressed)
	new_button.custom_minimum_size = Vector2(0, 92)
	new_button.add_theme_font_size_override("font_size", 28)
	new_button.disabled = _in_game
	_save_list.add_child(new_button)


func _create_save_row(slot: Dictionary, current_id: String, saves) -> Control:
	var slot_id := str(slot.get("id", ""))
	var is_current := slot_id == current_id
	var row := HBoxContainer.new()
	row.name = "SaveRow_%s" % slot_id
	row.add_theme_constant_override("separation", 14)

	var panel := PanelContainer.new()
	panel.name = "SavePanel_%s" % slot_id
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.27, 0.23, 0.17, 1) if is_current else Color(0.22, 0.20, 0.17, 1)
	style.set_corner_radius_all(16)
	style.set_border_width_all(2 if is_current else 1)
	style.border_color = NAV_ACTIVE_BG if is_current else BORDER_COLOR
	style.content_margin_left = 24
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	row.add_child(panel)

	var inner := HBoxContainer.new()
	inner.name = "Inner"
	inner.add_theme_constant_override("separation", 16)
	panel.add_child(inner)

	var select := Button.new()
	select.name = "SaveSelect_%s" % slot_id
	select.flat = true
	select.custom_minimum_size = Vector2(0, 92)
	select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	select.disabled = _in_game
	select.pressed.connect(_on_save_selected.bind(slot_id))
	inner.add_child(select)

	var labels := VBoxContainer.new()
	labels.name = "Labels"
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	labels.offset_left = 20
	labels.offset_right = -12
	labels.add_theme_constant_override("separation", 0)
	select.add_child(labels)
	var name_label := Label.new()
	name_label.name = "NameLabel"
	name_label.text = str(slot.get("name", ""))
	name_label.add_theme_font_size_override("font_size", 30)
	name_label.add_theme_color_override("font_color", TITLE_COLOR if is_current else TEXT_COLOR)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(name_label)
	var level_label := Label.new()
	level_label.name = "LevelLabel"
	level_label.text = str(saves.save_progress_text(slot))
	level_label.add_theme_font_size_override("font_size", 20)
	level_label.add_theme_color_override("font_color", TEXT_COLOR)
	level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(level_label)

	var rename_button := _create_button("重命名", "RenameSave_%s" % slot_id,
		_on_rename_requested.bind(slot_id))
	rename_button.custom_minimum_size = Vector2(150, 64)
	rename_button.add_theme_font_size_override("font_size", 24)
	rename_button.disabled = _in_game
	inner.add_child(rename_button)

	var delete_button := _create_button("删除存档", "DeleteSave_%s" % slot_id,
		_on_delete_requested.bind(slot_id))
	delete_button.custom_minimum_size = Vector2(118, 100)
	delete_button.add_theme_font_size_override("font_size", 22)
	delete_button.disabled = _in_game
	row.add_child(delete_button)
	return row


func _find_save_slot(slot_id: String) -> Dictionary:
	var saves := _save_manager()
	if saves == null or not saves.has_method("get_save_slots"):
		return {}
	for raw in saves.get_save_slots():
		if typeof(raw) == TYPE_DICTIONARY \
				and str((raw as Dictionary).get("id", "")) == slot_id:
			return raw
	return {}


func _on_save_selected(slot_id: String) -> void:
	if _in_game:
		return
	var saves := _save_manager()
	if saves != null and saves.has_method("select_save"):
		saves.select_save(slot_id)


func _on_new_save_pressed() -> void:
	if _in_game:
		return
	var saves := _save_manager()
	if saves != null and saves.has_method("create_save"):
		saves.create_save()


func _on_rename_requested(slot_id: String) -> void:
	if _in_game:
		return
	var slot := _find_save_slot(slot_id)
	if slot.is_empty():
		return
	_rename_slot_id = slot_id
	_rename_edit.text = str(slot.get("name", ""))
	_rename_error.visible = false
	_rename_dialog.visible = true
	_rename_dialog.move_to_front()
	_rename_edit.grab_focus()
	_rename_edit.select_all()


func _on_rename_confirm() -> void:
	if _rename_slot_id.is_empty():
		return
	var saves := _save_manager()
	if saves == null or not saves.has_method("rename_save"):
		return
	if not saves.rename_save(_rename_slot_id, _rename_edit.text):
		_rename_error.visible = true
		return
	_close_rename_dialog()


func _on_rename_cancel() -> void:
	_close_rename_dialog()


func _close_rename_dialog() -> void:
	_rename_slot_id = ""
	if _rename_dialog != null:
		_rename_dialog.visible = false


func _on_delete_requested(slot_id: String) -> void:
	if _in_game:
		return
	var slot := _find_save_slot(slot_id)
	if slot.is_empty():
		return
	_delete_slot_id = slot_id
	_delete_text.text = "确定删除「%s」吗？\n删除后无法恢复。" % str(slot.get("name", ""))
	_delete_dialog.visible = true
	_delete_dialog.move_to_front()


func _on_delete_confirm() -> void:
	if _delete_slot_id.is_empty():
		return
	var saves := _save_manager()
	if saves != null and saves.has_method("delete_save"):
		saves.delete_save(_delete_slot_id)
	_close_delete_dialog()


func _on_delete_cancel() -> void:
	_close_delete_dialog()


func _close_delete_dialog() -> void:
	_delete_slot_id = ""
	if _delete_dialog != null:
		_delete_dialog.visible = false


func _on_save_slots_changed() -> void:
	if _rename_dialog != null and _rename_dialog.visible \
			and _find_save_slot(_rename_slot_id).is_empty():
		_close_rename_dialog()
	if _delete_dialog != null and _delete_dialog.visible \
			and _find_save_slot(_delete_slot_id).is_empty():
		_close_delete_dialog()
	_refresh_save_page()


# ---------- 音量与持久化 ----------

func _apply_volume(key: String) -> void:
	var bus_name: String = String(BUS_BY_KEY.get(key, "Master"))
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var linear := clampf(float(_volumes.get(key, 100.0)) / 100.0, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.001)


## 确保 Music / SFX 总线存在（Godot 默认只有 Master）。
func _ensure_buses() -> void:
	for key in BUS_BY_KEY:
		var bus_name: String = BUS_BY_KEY[key]
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


func _load_volumes() -> void:
	_ensure_buses()
	var store := _save_manager()
	if store == null:
		return
	var config: ConfigFile = store.load_settings()
	for key in DEFAULT_VOLUMES:
		_volumes[key] = float(config.get_value(store.SECTION_AUDIO, key, DEFAULT_VOLUMES[key]))
	for key in _volumes:
		_apply_volume(key)


func _save_volumes() -> void:
	var store := _save_manager()
	if store == null:
		return
	var config: ConfigFile = store.load_settings()
	for key in _volumes:
		config.set_value(store.SECTION_AUDIO, key, float(_volumes[key]))
	store.save_settings(config)


## 统一存档入口（autoload SaveManager）。
func _save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func _display_settings() -> Node:
	return get_node_or_null("/root/DisplaySettings")


## 供测试读取当前滑条数值。
func volume_of(key: String) -> float:
	return float(_volumes.get(key, 0.0))


# ---------- 画面设置 ----------

func _on_window_mode_selected(index: int) -> void:
	_window_mode_index = index
	_set_option_selection("WindowMode", index)
	_apply_window_mode()
	_save_video()


func _on_resolution_selected(index: int) -> void:
	_resolution_index = index
	_set_option_selection("Resolution", index)
	_apply_resolution()
	_save_video()


func _on_fps_cap_selected(index: int) -> void:
	_fps_cap_index = index
	_set_option_selection("FpsCap", index)
	_apply_fps_cap()
	_save_video()
	_refresh_fps_label_position()


func _on_vsync_toggled(pressed: bool) -> void:
	_vsync_enabled = pressed
	_apply_vsync()
	_save_video()


func _on_fps_position_selected(index: int) -> void:
	_fps_position_index = index
	_set_option_selection("FpsPosition", index)
	# 先存盘，再让常驻 FpsDisplay 读取新配置。
	_save_video()
	_refresh_fps_label_position()


# ---------- 难度 ----------

func _current_difficulty_index() -> int:
	var current := DIFFICULTY_SETTINGS.default_difficulty_id
	var saves := _save_manager()
	if saves != null and saves.has_method("get_difficulty_id"):
		current = saves.get_difficulty_id()
	var index := DIFFICULTY_SETTINGS.index_of(current)
	if index < 0:
		index = DIFFICULTY_SETTINGS.index_of(DIFFICULTY_SETTINGS.default_difficulty_id)
	return maxi(index, 0)


func _on_difficulty_selected(index: int) -> void:
	if _in_game:
		_refresh_difficulty_state()
		return
	if index < 0 or index >= DIFFICULTY_SETTINGS.levels.size():
		return
	var level := DIFFICULTY_SETTINGS.levels[index]
	var saves := _save_manager()
	if saves == null or not saves.has_method("set_difficulty_id"):
		return
	saves.set_difficulty_id(level.difficulty_id)
	_refresh_difficulty_state()


## 同步下拉选中项与「局内只读」外观；局外恢复为正常亮度。
func _refresh_difficulty_state() -> void:
	if _difficulty_option != null:
		_difficulty_option.select(_current_difficulty_index())
		_difficulty_option.disabled = _in_game
		_difficulty_option.tooltip_text = "只能在局外调整难度。" if _in_game else ""
	if _difficulty_row != null:
		_difficulty_row.modulate = Color(0.62, 0.62, 0.62, 1.0) if _in_game else Color.WHITE


func _option_button(node_prefix: String) -> OptionButton:
	if _section_pages.is_empty():
		return null
	var page := _section_pages.get("video") as Control
	if page == null:
		return null
	var row := page.get_node_or_null("%sRow" % node_prefix)
	if row == null:
		return null
	return row.get_node_or_null("%sOptions" % node_prefix) as OptionButton


func _apply_window_mode() -> void:
	var display := _display_settings()
	if display != null:
		display.set_window_mode(_window_mode_index)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_relayout()


func _apply_resolution() -> void:
	var display := _display_settings()
	if display != null:
		display.set_resolution(_resolution_index)
	_relayout()


func _apply_fps_cap() -> void:
	var display := _display_settings()
	if display != null:
		display.set_fps_cap(_fps_cap_index)
		return
	Engine.max_fps = FPS_CAP_OPTIONS[clampi(_fps_cap_index, 0, FPS_CAP_OPTIONS.size() - 1)]


func _apply_vsync() -> void:
	var display := _display_settings()
	if display != null:
		display.set_vsync(_vsync_enabled)
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if _vsync_enabled else DisplayServer.VSYNC_DISABLED)


# ---------- 帧数显示 ----------

## 帧数显示交给常驻 FpsDisplay（决策 #228），这里只负责通知它刷新。
func _ensure_fps_label() -> void:
	var fps_display := get_node_or_null("/root/FpsDisplay")
	if fps_display != null and fps_display.has_method("reload"):
		fps_display.reload()


func _refresh_fps_label_position() -> void:
	_ensure_fps_label()


# ---------- 画面持久化 ----------

func _load_video_state_only() -> void:
	var display := _display_settings()
	if display != null:
		_window_mode_index = display.window_mode_index
		_resolution_index = display.resolution_index
		_fps_cap_index = display.fps_cap_index
		_vsync_enabled = display.vsync_enabled
	var store := _save_manager()
	if store != null:
		var config: ConfigFile = store.load_settings()
		_fps_position_index = int(config.get_value(store.SECTION_VIDEO, "fps_position", _fps_position_index))


## 构建完成后应用画面设置并创建帧数显示。
func _load_video() -> void:
	_load_video_state_only()
	_ensure_fps_label()


func _save_video() -> void:
	_save_fps_position()

## 画面设置本体由 DisplaySettings 保存，这里只需写上帧数显示位置。
func _save_fps_position() -> void:
	var store := _save_manager()
	if store == null:
		return
	var config: ConfigFile = store.load_settings()
	config.set_value(store.SECTION_VIDEO, "fps_position", _fps_position_index)
	store.save_settings(config)


## 供测试读取当前选择。
func video_selection() -> Dictionary:
	return {
		"window_mode": _window_mode_index,
		"resolution": _resolution_index,
		"fps_cap": _fps_cap_index,
		"vsync": _vsync_enabled,
		"fps_position": _fps_position_index,
	}


func _restore_default_video() -> void:
	_window_mode_index = 0
	_resolution_index = 2
	_fps_cap_index = 1
	_vsync_enabled = true
	_fps_position_index = 0
	var groups := {
		"WindowMode": _window_mode_index,
		"Resolution": _resolution_index,
		"FpsCap": _fps_cap_index,
		"FpsPosition": _fps_position_index,
	}
	for prefix in groups:
		_set_option_selection(prefix, int(groups[prefix]))
	var video_page := _section_pages.get("video") as Control
	if video_page != null:
		var vsync_box := video_page.get_node_or_null("VsyncRow/Vsync") as CheckBox
		if vsync_box != null:
			vsync_box.button_pressed = true
	_apply_window_mode()
	_apply_resolution()
	_apply_fps_cap()
	_apply_vsync()
	_refresh_fps_label_position()
	_save_video()
