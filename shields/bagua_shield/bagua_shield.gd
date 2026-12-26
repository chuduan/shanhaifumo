class_name BaguaShield
extends Node2D
## 八卦护盾：一圈刻着八卦（乾兑离震巽坎艮坤）的金色符阵，立在角色身前、缓慢旋转。
##
## 侧视：符阵盘面不是正对着镜头的正圆，而是被压扁成一个"椭圆"（ellipse_ratio 控制），
## 看起来像一面立在角色右侧、朝向敌人的圆盘。压扁做在最外层的 Plane 上，
## 所以里面的八卦照样能转，而椭圆的朝向保持稳定。
##
## 接口（和气流护盾一致）：
##   activate(duration := 0.30)   开盾：淡入 + 转正 + 起势涟漪
##   deactivate(duration := 0.26) 收盾：淡出后隐藏（可重复调用）
##   hit(strength := 1.0)         受击：转盘被"撞快"一下 + 外扩涟漪 + 回弹
##   set_quality(tier)            画质档：0 全开 / 1 去掉外层符阵 / 2 再去掉金晕
##   is_active() -> bool

@export var spin_speed := 32.0          ## 主体旋转速度（度/秒，正数=顺时针）
@export var far_spin_speed := -11.0     ## 外层符阵的转速（反向，慢一些，做出双层符阵的层次）
@export var ellipse_ratio := 0.20       ## 侧视压扁：1.0=正圆，越小越"侧"，0.42 是侧身看盘面的感觉
@export var diameter := 0.66            ## 整块符阵的尺寸（相对贴图，贴图 1024px）
@export var active_alpha := 1.0         ## 开盾后的整体不透明度
@export var wobble := 0.008             ## 呼吸幅度（0=完全不呼吸）
@export var breath_speed := 1.6

@onready var plane: Node2D = $Plane
@onready var ring: Sprite2D = $Plane/Ring
@onready var far: Sprite2D = $Plane/RingFar
@onready var halo: Sprite2D = $Plane/Halo
@onready var ripple: Sprite2D = $Plane/Ripple

var _active := false
var _pop := 1.0
var _kick := 0.0
var _t := 0.0
var _base_halo := 0.55
var _tween: Tween

func _ready() -> void:
	modulate.a = 0.0
	visible = false
	_base_halo = halo.modulate.a
	_apply_shape()
	_apply_tier(0)
	ring.rotation_degrees = -18.0
	far.rotation_degrees = 12.0

func is_active() -> bool:
	return _active

func _apply_shape() -> void:
	# 侧视压扁：整体先缩到 diameter，再把横向压到 ellipse_ratio
	plane.scale = Vector2(diameter * ellipse_ratio, diameter)

func _process(delta: float) -> void:
	_t += delta
	if _active:
		_kick = maxf(0.0, _kick - delta * 2.4)
		var k := 1.0 + _kick * 6.0
		ring.rotation_degrees += spin_speed * k * delta
		far.rotation_degrees += far_spin_speed * k * delta
	var s := _pop * (1.0 + sin(_t * breath_speed) * wobble)
	ring.scale = Vector2(s, s)
	far.scale = Vector2(1.16 * s, 1.16 * s)

func activate(duration := 0.30) -> void:
	_active = true
	visible = true
	_kill_tween()
	modulate.a = 0.0
	_pop = 0.84
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", active_alpha, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_pop", 1.0, duration * 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse_ripple(0.72, 1.10, duration * 1.5, 0.65)

func deactivate(duration := 0.26) -> void:
	if not _active and not visible:
		return
	_active = false
	_kill_tween()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		visible = false
		modulate.a = 0.0)

func hit(strength := 1.0) -> void:
	var s := clampf(strength, 0.15, 3.0)
	_kick = clampf(_kick + 0.55 * s, 0.0, 1.6)
	_pop = 1.08 + 0.04 * s
	_kill_tween()
	var tw := create_tween()
	tw.tween_property(self, "_pop", 1.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse_ripple(0.86, 0.86 + 0.42 * s, 0.50, clampf(0.55 + 0.35 * s, 0.0, 1.0))

func set_quality(tier: int) -> void:
	_apply_tier(clampi(tier, 0, 2))

func _apply_tier(tier: int) -> void:
	far.visible = tier < 1
	halo.modulate.a = _base_halo if tier < 2 else _base_halo * 0.35

func _pulse_ripple(from_s: float, to_s: float, time: float, alpha: float) -> void:
	ripple.scale = Vector2(from_s, from_s)
	ripple.modulate.a = alpha
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ripple, "scale", Vector2(to_s, to_s), time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ripple, "modulate:a", 0.0, time)

func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.kill()