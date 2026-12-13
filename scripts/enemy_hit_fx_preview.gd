extends Control
## **仅 Debug 可用**的小怪受击特效预览场景（需求文档 §九）。
##
## 打开后按数字键播放四档：
## `1` 普通攻击 / `2` 重击 / `3` 连击 / `4` 护盾吸收 / `R` 清空。
## 它只验证特效本身（流带、光丝、光尘、光珠、冲击波），不模拟战斗数值。

const HIT_FX_SETTINGS_PATH := "res://data/enemy_hit_fx_settings.tres"
const TIERS := {
	KEY_1: "normal",
	KEY_2: "heavy",
	KEY_3: "combo",
	KEY_4: "block",
}

var _settings: EnemyHitFxSettings
var _fx: EnemyHitFx
var _back: Control
var _front: Control
var _enemy: StandingSprite
var _hint: Label
var _last_tier := "normal"


func _ready() -> void:
	if not OS.is_debug_build():
		push_warning("受击特效预览只允许在 Debug 构建中打开。")
		queue_free()
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("#1B1714")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_back = _layer("EffectsBack")
	_enemy = StandingSprite.new()
	_enemy.name = "PreviewEnemy"
	_enemy.foot_center = Vector2(960.0, 760.0)
	_enemy.max_size = Vector2(190.0, 330.0)
	add_child(_enemy)
	_enemy.set_sprite(load("res://assets/textures/enemies/enemy_placeholder.png") as Texture2D)
	_front = _layer("EffectsFront")
	_hint = Label.new()
	_hint.position = Vector2(48.0, 40.0)
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color("#E9E1D2"))
	_hint.text = "受击特效预览（仅 Debug）\n1 普通 / 2 重击 / 3 连击 / 4 护盾吸收 / R 清空"
	add_child(_hint)
	_settings = load(HIT_FX_SETTINGS_PATH) as EnemyHitFxSettings
	if _settings == null:
		push_error("缺少受击特效配置：%s" % HIT_FX_SETTINGS_PATH)
		return
	_fx = EnemyHitFx.new()
	_fx.name = "PreviewHitFx"
	add_child(_fx)
	_fx.configure(_settings, _back, _front)


func _layer(node_name: String) -> Control:
	var layer := Control.new()
	layer.name = node_name
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _unhandled_input(event: InputEvent) -> void:
	if _fx == null:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_R:
		_fx.clear()
		return
	if not TIERS.has(key.keycode):
		return
	_last_tier = TIERS[key.keycode]
	var point := Vector2(960.0, 620.0)
	var direction := Vector2(-1.0, -0.45)
	_fx.play(point, direction, _settings.tier(_last_tier))
	_hint.text = "受击特效预览（仅 Debug）\n1 普通 / 2 重击 / 3 连击 / 4 护盾吸收 / R 清空\n最近播放：%s" % _last_tier
