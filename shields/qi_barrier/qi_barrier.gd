extends Node2D
## 气流屏障：一张椭圆盘，盘面是切向气流笔触。
## 三层同图不同缩放/转速 → 剪切出"气流在流动"的层次。
class_name QiBarrier

@export var spin_speed := 26.0        ## 主体转速（度/秒，正=顺时针）
@export var shear_speed := -17.0      ## 外层反向转速
@export var fast_speed := 44.0        ## 内层快转
@export var ellipse_ratio := 0.20     ## 侧视压扁比（0.20 = 很侧，0.46 = 斜立）
@export var diameter := 0.66          ## 整体大小
@export var active_alpha := 1.0
@export var wobble := 0.010           ## 呼吸幅度
@export var breath_speed := 1.8
@export var use_light := false        ## true = 深色底用白气贴图

var _on := false
var _t := 0.0
var _kick := 0.0
var _pop := 1.0
var _tw: Tween

@onready var plane: Node2D = $Plane
@onready var ring: Sprite2D = $Plane/Ring
@onready var shear: Sprite2D = $Plane/RingShear
@onready var fast: Sprite2D = $Plane/RingFast
@onready var ripple: Sprite2D = $Plane/Ripple

var _tex_ink: Texture2D = preload("res://shields/qi_barrier/art/qi_barrier.png")
var _tex_light: Texture2D = preload("res://shields/qi_barrier/art/qi_barrier_bright.png")


func _ready() -> void:
	modulate.a = 0.0
	visible = false
	_apply_shape()
	ring.rotation_degrees = -12.0
	shear.rotation_degrees = 8.0
	fast.rotation_degrees = -30.0
	ripple.modulate.a = 0.0
	if use_light:
		set_dark(true)


func _apply_shape() -> void:
	plane.scale = Vector2(diameter * ellipse_ratio, diameter)


func is_active() -> bool:
	return _on


func set_dark(on: bool) -> void:
	var t := _tex_light if on else _tex_ink
	if is_instance_valid(ring):
		ring.texture = t
		shear.texture = t
		fast.texture = t


func _process(delta: float) -> void:
	if not _on:
		return
	_t += delta
	_kick = move_toward(_kick, 0.0, delta * 4.0)
	var k := 1.0 + _kick * 2.4
	ring.rotation_degrees += spin_speed * k * delta
	shear.rotation_degrees += shear_speed * k * delta
	fast.rotation_degrees += fast_speed * k * delta
	var s := _pop * (1.0 + sin(_t * breath_speed) * wobble)
	ring.scale = Vector2(s, s)
	shear.scale = Vector2(1.14 * s, 1.14 * s)
	fast.scale = Vector2(0.86 * s, 0.86 * s)


func activate(duration := 0.30) -> void:
	visible = true
	_on = true
	_kill_tween()
	modulate.a = 0.0
	ring.modulate.a = 1.0
	shear.modulate.a = 0.30
	fast.modulate.a = 0.20
	_pop = 0.92
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "modulate:a", active_alpha, duration) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "_pop", 1.0, duration * 1.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse_ripple(0.62, 1.16, duration * 2.4, 0.55)


func deactivate(duration := 0.26) -> void:
	_on = false
	_kill_tween()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 0.0, duration) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func():
		visible = false
		_on = false
		_pop = 1.0
		_t = 0.0
		_kick = 0.0
		ripple.modulate.a = 0.0)


func hit(strength := 1.0) -> void:
	if not _on:
		activate(0.2)
	_kick = min(_kick + 0.6 * strength, 1.6)
	_pop = 1.05 + 0.04 * strength
	_kill_tween()
	_tw = create_tween()
	_tw.tween_property(self, "_pop", 1.0, 0.40) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse_ripple(0.62, 1.02 + 0.34 * strength, 0.46, 0.75)


func set_quality(tier: int) -> void:
	match tier:
		0:
			shear.visible = true
			fast.visible = true
		1:
			shear.visible = true
			fast.visible = false
		_:
			shear.visible = false
			fast.visible = false


func _pulse_ripple(from_s: float, to_s: float, time: float, alpha: float) -> void:
	ripple.visible = true
	ripple.modulate.a = 0.0
	ripple.scale = Vector2(from_s, from_s)
	ripple.rotation_degrees = ring.rotation_degrees
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ripple, "modulate:a", alpha, 0.06)
	tw.tween_property(ripple, "scale", Vector2(to_s, to_s), time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(ripple, "modulate:a", 0.0, time * 0.8).set_delay(time * 0.35)


func _kill_tween() -> void:
	if _tw and _tw.is_valid():
		_tw.kill()
	_tw = null