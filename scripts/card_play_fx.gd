extends Control
class_name CardPlayFx

## 卡牌打出后的屏幕中央书法特效层。
## 只负责显示与清理：不暂停、不占输入、不改任何战斗数值。
## 观感参数全部来自 data/card_play_fx_settings.tres（CardPlayFxSettings）。

const SETTINGS_PATH := "res://data/card_play_fx_settings.tres"

@export var settings: CardPlayFxSettings

var _active: Array[TextureRect] = []
var _last_display_name := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60
	if settings == null:
		settings = load(SETTINGS_PATH) as CardPlayFxSettings
	if settings == null:
		push_error("卡牌打出特效缺少配置：%s" % SETTINGS_PATH)


## 播放某个卡名的书法特效；没有配置对应贴图或总开关关闭时返回 false。
func play(display_name: String) -> bool:
	if settings == null or not settings.enabled or display_name.is_empty():
		return false
	var texture := settings.texture_for(display_name)
	if texture == null:
		return false
	_last_display_name = display_name
	return play_texture(texture)


## 直接播放一张全屏 / 任意贴图（秘技特写复用同一套层与清理逻辑）。
func play_texture(texture: Texture2D) -> bool:
	if settings == null or not settings.enabled or texture == null:
		return false
	while _active.size() >= maxi(settings.max_active, 1):
		_remove_effect(_active[0])
	var effect := TextureRect.new()
	effect.name = "CardPlayEffect"
	effect.texture = texture
	effect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	effect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.size = settings.image_size
	effect.pivot_offset = settings.image_size / 2.0
	var viewport_size := get_viewport_rect().size
	effect.position = (viewport_size - settings.image_size) / 2.0 + settings.center_offset
	effect.rotation = deg_to_rad(settings.start_rotation_degrees)
	effect.scale = Vector2.ONE * settings.start_scale
	effect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(effect)
	_active.append(effect)

	var fade := effect.create_tween()
	var fade_in := maxf(settings.fade_in_duration, 0.0)
	var fade_out := maxf(settings.fade_out_duration, 0.0)
	var hold := maxf(settings.duration - fade_in - fade_out, 0.0)
	fade.tween_property(effect, "modulate:a", 1.0, fade_in)
	fade.tween_interval(hold)
	fade.tween_property(effect, "modulate:a", 0.0, fade_out)
	fade.tween_callback(_on_effect_finished.bind(effect))

	var motion := effect.create_tween()
	motion.set_parallel(true)
	motion.tween_property(effect, "scale", Vector2.ONE * settings.end_scale, settings.duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(effect, "rotation", 0.0, maxf(settings.duration * 0.62, 0.01)) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_property(effect, "position:y",
		effect.position.y - settings.rise_distance, settings.duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return true


func active_count() -> int:
	return _active.size()


func last_display_name() -> String:
	return _last_display_name


## 立即清空所有正在播放的书法特效（重开战斗 / 退出场景时用）。
func clear() -> void:
	for effect in _active.duplicate():
		_remove_effect(effect)
	_active.clear()


func _on_effect_finished(effect: TextureRect) -> void:
	if not is_instance_valid(effect):
		return
	_active.erase(effect)
	effect.queue_free()


func _remove_effect(effect: TextureRect) -> void:
	_active.erase(effect)
	if is_instance_valid(effect):
		effect.queue_free()
