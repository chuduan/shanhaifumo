class_name EndingCinematic
extends Control

## 终章结局演出（决策 #326）：题头 → 五幕（前四幕配图、第五幕黑屏）→ 黑屏等「继续」。
##
## - 由 `InGame` 在击败烛龙后创建；`finished` 发出后由 `InGame` 负责回主菜单。
## - 文案全部来自 `EndingSettings`（`data/ending_settings.tres`），本类不写死剧情文字。
## - **不可跳过**：不提供跳过键；Esc（`ui_cancel`）会被吞掉，避免顺带打开 Esc 菜单。
## - 字幕在屏幕下方的字幕条里，一行一条；每条自带旁白（`AudioManager.play_narration`），
##   旁白的音频时长决定这一条停留多久（缺音频时按字数估算）。

signal finished

const SETTINGS_PATH := "res://data/ending_settings.tres"

@export var ending_settings: EndingSettings

var _steps: Array[Dictionary] = []
var _step_index: int = -1
var _started: bool = false
var _finished: bool = false
var _waiting_for_continue: bool = false
var _step_elapsed: float = 0.0
var _step_duration: float = 0.0
var _audio: Node

var _backdrop: ColorRect
var _image: TextureRect
var _title_shade: ColorRect
var _title_label: Label
var _heading_label: Label
var _subtitle_band: ColorRect
var _subtitle_label: Label
var _continue_hint: Label
var _continue_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	_audio = get_node_or_null("/root/AudioManager")
	if ending_settings == null:
		ending_settings = load(SETTINGS_PATH) as EndingSettings
	_build()
	set_process(false)


func _build() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = Color(0.016, 0.013, 0.010, 1.0)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	_image = TextureRect.new()
	_image.name = "Background"
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_image)

	_title_shade = ColorRect.new()
	_title_shade.name = "TitleShade"
	_title_shade.visible = false
	_title_shade.color = Color(0.0, 0.0, 0.0, 0.45)
	_title_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title_shade)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.visible = false
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_title_label)

	_heading_label = Label.new()
	_heading_label.name = "HeadingLabel"
	_heading_label.visible = false
	_heading_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_heading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_heading_label)

	_subtitle_band = ColorRect.new()
	_subtitle_band.name = "SubtitleBand"
	_subtitle_band.visible = false
	_subtitle_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_band.anchor_left = 0.0
	_subtitle_band.anchor_right = 1.0
	_subtitle_band.anchor_top = 1.0
	_subtitle_band.anchor_bottom = 1.0
	add_child(_subtitle_band)

	_subtitle_label = Label.new()
	_subtitle_label.name = "SubtitleLabel"
	_subtitle_label.visible = false
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# 先铺满字幕条：否则只按偏移量算出来是负宽度，文字会竖着排成一列。
	_subtitle_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_subtitle_band.add_child(_subtitle_label)

	_continue_hint = Label.new()
	_continue_hint.name = "ContinueHint"
	_continue_hint.visible = false
	_continue_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_continue_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_continue_hint.offset_left = -400.0
	_continue_hint.offset_right = 400.0
	_continue_hint.offset_top = -150.0
	_continue_hint.offset_bottom = -100.0
	add_child(_continue_hint)

	_continue_button = Button.new()
	_continue_button.name = "ContinueButton"
	_continue_button.visible = false
	_continue_button.set_anchors_preset(Control.PRESET_CENTER)
	_continue_button.offset_left = -120.0
	_continue_button.offset_right = 120.0
	_continue_button.offset_top = -36.0
	_continue_button.offset_bottom = 36.0
	_continue_button.pressed.connect(_on_continue_pressed)
	add_child(_continue_button)

	if ending_settings != null:
		_apply_style()


func _apply_style() -> void:
	if ending_settings == null:
		return
	_subtitle_band.color = ending_settings.subtitle_band_color
	_subtitle_band.offset_top = -ending_settings.subtitle_band_height
	_subtitle_band.offset_bottom = 0.0
	_subtitle_label.offset_left = ending_settings.subtitle_side_margin
	_subtitle_label.offset_right = -ending_settings.subtitle_side_margin
	_subtitle_label.offset_top = 18.0
	_subtitle_label.offset_bottom = -18.0
	_subtitle_label.add_theme_font_size_override("font_size", ending_settings.subtitle_font_size)
	_subtitle_label.add_theme_color_override("font_color", ending_settings.subtitle_color)
	_subtitle_label.add_theme_color_override("font_outline_color", ending_settings.subtitle_outline_color)
	_subtitle_label.add_theme_constant_override("outline_size", ending_settings.subtitle_outline_size)
	_subtitle_label.add_theme_constant_override("line_spacing", ending_settings.subtitle_line_spacing)

	_title_label.add_theme_font_size_override("font_size", ending_settings.title_font_size)
	_title_label.add_theme_color_override("font_color", ending_settings.title_color)
	_title_label.add_theme_color_override("font_outline_color", ending_settings.title_outline_color)
	_title_label.add_theme_constant_override("outline_size", ending_settings.title_outline_size)

	_heading_label.add_theme_font_size_override("font_size", ending_settings.heading_font_size)
	_heading_label.add_theme_color_override("font_color", ending_settings.heading_color)
	_heading_label.add_theme_color_override("font_outline_color", ending_settings.heading_outline_color)
	_heading_label.add_theme_constant_override("outline_size", ending_settings.heading_outline_size)
	_heading_label.offset_top = ending_settings.heading_top_margin
	_heading_label.offset_bottom = ending_settings.heading_top_margin + ending_settings.heading_font_size * 1.6

	_continue_button.text = ending_settings.continue_text
	_continue_button.add_theme_font_size_override("font_size", ending_settings.heading_font_size)
	_continue_hint.text = ending_settings.continue_hint_text
	_continue_hint.add_theme_font_size_override("font_size", ending_settings.subtitle_font_size)
	_continue_hint.add_theme_color_override("font_color", ending_settings.subtitle_color)


## 开始演出。可重复调用：只生效一次。
func start() -> void:
	if _started:
		return
	if ending_settings == null:
		push_error("EndingCinematic 缺少 EndingSettings。")
		return
	_apply_style()
	_build_steps()
	_started = true
	set_process(true)
	_advance_step()


## 把结局拆成按顺序展示的「步骤」：片头题头 → 引子 → 每幕（幕名 → 逐行字幕）。
func _build_steps() -> void:
	_steps.clear()
	var s := ending_settings
	_steps.append({
		"kind": "title",
		"title": s.title_text,
		"heading": "",
		"subtitle": "",
		"image": s.title_image,
		"narration": s.title_narration_id,
		"timing_text": s.title_text,
	})
	_steps.append({
		"kind": "prologue",
		"title": s.title_text,
		"heading": "",
		"subtitle": s.prologue_text,
		"image": s.title_image,
		"narration": s.prologue_narration_id,
		"timing_text": s.prologue_text,
	})
	for act_index in s.acts.size():
		var act: EndingActDefinition = s.acts[act_index]
		if act == null:
			continue
		var heading_text := "【%s】" % act.heading
		_steps.append({
			"kind": "heading",
			"title": "",
			"heading": heading_text,
			"subtitle": "",
			"image": act.image,
			"narration": s.heading_narration_id(act_index),
			"timing_text": act.heading,
		})
		for line_index in act.lines.size():
			_steps.append({
				"kind": "line",
				"title": "",
				"heading": heading_text,
				"subtitle": act.lines[line_index],
				"image": act.image,
				"narration": s.line_narration_id(act_index, line_index),
				"timing_text": act.lines[line_index],
			})


## 展示下一步；越界时进入「黑屏等继续」。
func _advance_step() -> void:
	if _finished:
		return
	_step_index += 1
	if _step_index >= _steps.size():
		_enter_continue_state()
		return
	_apply_step(_steps[_step_index])


func _apply_step(step: Dictionary) -> void:
	var s := ending_settings
	# 背景图
	var texture := step.get("image") as Texture2D
	_image.texture = texture
	_image.visible = texture != null
	# 大标题（只出现在题头）
	var title_text := String(step.get("title", ""))
	_title_label.text = title_text
	_title_label.visible = not title_text.is_empty()
	_title_shade.visible = not title_text.is_empty()
	# 幕名：幕名步骤与正文行都带着幕名，整幕期间保留；题头 / 引子没有幕名。
	var heading := String(step.get("heading", ""))
	_heading_label.text = heading
	_heading_label.visible = not heading.is_empty()
	# 字幕条
	var subtitle := String(step.get("subtitle", ""))
	_subtitle_label.text = subtitle
	_subtitle_label.visible = not subtitle.is_empty()
	_subtitle_band.visible = not subtitle.is_empty()
	if step.get("kind") == "heading":
		_subtitle_label.add_theme_color_override("font_color", s.subtitle_heading_color)
	else:
		_subtitle_label.add_theme_color_override("font_color", s.subtitle_color)
	# 旁白
	var narration_id := String(step.get("narration", ""))
	if _audio != null and narration_id != "" and _audio.has_method("play_narration"):
		_audio.play_narration(narration_id)
	_step_elapsed = 0.0
	_step_duration = _step_seconds(step)


## 一条步骤应停留的时间：旁白音频时长优先，缺失时按字数估算。
func _step_seconds(step: Dictionary) -> float:
	var s := ending_settings
	var narration_id := String(step.get("narration", ""))
	var audio_length := 0.0
	if _audio != null and narration_id != "" and _audio.has_method("narration_length"):
		audio_length = float(_audio.narration_length(narration_id))
	if audio_length <= 0.0:
		var timing_text := String(step.get("timing_text", ""))
		audio_length = timing_text.length() * s.fallback_seconds_per_char
	var seconds := maxf(audio_length, s.min_step_seconds) + s.step_gap_seconds
	if step.get("kind") == "title":
		seconds += s.title_lead_in_seconds
	return seconds


func _process(delta: float) -> void:
	if not _started or _finished or _waiting_for_continue:
		return
	_step_elapsed += delta
	if _step_elapsed >= _step_duration:
		_advance_step()


## 最后一幕播完：停在黑屏，等玩家点「继续」。
func _enter_continue_state() -> void:
	_waiting_for_continue = true
	_image.texture = null
	_image.visible = false
	_title_shade.visible = false
	_title_label.visible = false
	_heading_label.visible = false
	_subtitle_label.visible = false
	_subtitle_band.visible = false
	_continue_hint.visible = true
	_continue_button.visible = true
	_continue_button.grab_focus()


func _on_continue_pressed() -> void:
	_finish()


## 先于 GUI / `_unhandled_input` 吞掉 Esc，防止演出中打开全局 Esc 菜单（不可跳过）。
func _input(event: InputEvent) -> void:
	if not _started or _finished:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if _waiting_for_continue and event is InputEventMouseButton and event.pressed:
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if not _started or _finished:
		return
	if _waiting_for_continue and event.is_action_pressed("ui_accept"):
		_finish()
		get_viewport().set_input_as_handled()
		return
	# 不可跳过：Esc 吞掉，避免顺带打开全局 Esc 菜单。
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_waiting_for_continue = false
	if _audio != null and _audio.has_method("stop_narration"):
		_audio.stop_narration()
	finished.emit()
	queue_free()


## 是否正在演出中（测试 / 界面判断）。
func is_playing() -> bool:
	return _started and not _finished


## 是否已到「黑屏等继续」。
func is_waiting_for_continue() -> bool:
	return _waiting_for_continue


## 当前步骤下标（片头之前为 -1）。
func current_step_index() -> int:
	return _step_index


## 总步骤数。
func step_count() -> int:
	return _steps.size()


## 当前步骤字典（测试用；无则空）。
func current_step() -> Dictionary:
	if _step_index >= 0 and _step_index < _steps.size():
		return _steps[_step_index]
	return {}


## 当前字幕文本（没有时不显示时为空串）。
func subtitle_text() -> String:
	return _subtitle_label.text if _subtitle_label != null else ""
