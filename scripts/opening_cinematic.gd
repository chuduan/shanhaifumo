extends Control
class_name OpeningCinematic

## 开场演出（决策 #306）：全屏暗底 + 序章字幕自下而上滚动 + 旁白朗读 +「Esc 跳过」。
## 由 `MainMenu` 在点击「开始游戏」时创建；`finished(skipped)` 发出后由主菜单负责切场景。
## 文案由调用方传入（`data/shanhai_lu_content.tres` 的 `preface_text`），本类不写死任何剧情文字。

signal finished(skipped: bool)

## 旁白 id（`AudioManager.NARRATION` 的键）。
const NARRATION_ID := "opening"

## 视觉参数（可调）：底色、文字色、提示色、字号、宽度占比、行距、滚动留白。
@export var background_color: Color = Color(0.043, 0.035, 0.024, 1.0)
@export var text_color: Color = Color(0.94, 0.89, 0.79, 1.0)
@export var hint_color: Color = Color(0.72, 0.65, 0.5, 0.9)
@export var text_font_size: int = 36
@export var line_spacing: int = 16
@export var text_width_ratio: float = 0.68
@export var hint_font_size: int = 22
@export var hint_text: String = "按 Esc 跳过"
@export var hint_bottom_margin: float = 40.0
## 开始滚动前的停留时间（秒）。
@export var lead_in_seconds: float = 1.0
## 音频结束后字幕的最小停留时间（秒）。
@export var tail_seconds: float = 1.5
## 没有音频（或资源缺失）时按文字长度估算的每字滚动秒数。
@export var fallback_seconds_per_char: float = 0.16

var _started: bool = false
var _finished: bool = false
var _text_label: Label
var _hint_label: Label
var _clip: Control
var _scroll_tween: Tween
var _duration: float = 0.0
var _elapsed: float = 0.0
var _scrolling: bool = false
var _skipped: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	set_process_unhandled_input(false)


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = background_color
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_clip = Control.new()
	_clip.name = "ScrollClip"
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	# 底部给「按 Esc 跳过」留出一条空带：字幕滚到提示上方就消失，不会从提示后面穿过。
	_clip.offset_bottom = -(hint_bottom_margin + 56.0)
	add_child(_clip)

	_text_label = Label.new()
	_text_label.name = "StoryText"
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", text_font_size)
	_text_label.add_theme_color_override("font_color", text_color)
	_text_label.add_theme_constant_override("line_spacing", line_spacing)
	_clip.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.name = "SkipHint"
	_hint_label.text = hint_text
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", hint_font_size)
	_hint_label.add_theme_color_override("font_color", hint_color)
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_top = -float(hint_bottom_margin) - 30.0
	_hint_label.offset_bottom = -float(hint_bottom_margin)
	add_child(_hint_label)


## 开始播放：`preface_text` 为剧情原文，`narration_id` 为 AudioManager 旁白 id。
func start(preface_text: String, narration_id: String = NARRATION_ID) -> void:
	if _started:
		return
	_started = true
	if _text_label == null:
		_build()
	_text_label.text = preface_text
	var viewport_size := get_viewport_rect().size
	var text_width := maxf(viewport_size.x * text_width_ratio, 320.0)
	_text_label.custom_minimum_size = Vector2(text_width, 0.0)
	_text_label.size = Vector2(text_width, 0.0)
	_text_label.position = Vector2((viewport_size.x - text_width) / 2.0, viewport_size.y)
	# 让 Label 先按宽度完成自动换行排版，再量高度并定滚动终点。
	await get_tree().process_frame
	if _finished:
		return
	var text_height := maxf(_text_label.get_combined_minimum_size().y, 1.0)
	var end_y := -text_height - 40.0
	var audio_length := 0.0
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		if audio.has_method("play_narration"):
			audio.play_narration(narration_id)
		if audio.has_method("narration_length"):
			audio_length = float(audio.narration_length(narration_id))
	_duration = maxf(lead_in_seconds + tail_seconds,
		maxf(audio_length + tail_seconds,
			float(preface_text.length()) * fallback_seconds_per_char + lead_in_seconds))
	_scrolling = true
	set_process_unhandled_input(true)
	_scroll_tween = create_tween()
	_scroll_tween.tween_interval(lead_in_seconds)
	_scroll_tween.tween_property(_text_label, "position:y", end_y,
		maxf(_duration - lead_in_seconds, 0.5)) \
		.set_trans(Tween.TRANS_LINEAR)
	_scroll_tween.tween_callback(_on_scroll_finished)


func _process(delta: float) -> void:
	if _started and not _finished:
		_elapsed += delta


func _unhandled_input(event: InputEvent) -> void:
	if not _started or _finished:
		return
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo \
			and (key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE):
		skip()
		get_viewport().set_input_as_handled()


func _on_scroll_finished() -> void:
	_finish(false)


## 玩家按下 Esc：跳过演出。
func skip() -> void:
	_finish(true)


func _finish(skipped: bool) -> void:
	if _finished:
		return
	_finished = true
	_skipped = skipped
	_scrolling = false
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("stop_narration"):
		audio.stop_narration()
	set_process_unhandled_input(false)
	visible = false
	finished.emit(skipped)
	queue_free()


## 是否正在播放中（测试/界面判断）。
func is_playing() -> bool:
	return _started and not _finished


## 本次演出是否被跳过。
func was_skipped() -> bool:
	return _skipped


## 预计演出时长（秒）；未开始为 0。
func duration_seconds() -> float:
	return _duration


## 已播放时长（秒）。
func elapsed_seconds() -> float:
	return _elapsed


## 剧情字幕文本（测试用）。
func story_text() -> String:
	return _text_label.text if _text_label != null else ""


## 是否已开始滚动。
func is_scrolling() -> bool:
	return _scrolling
