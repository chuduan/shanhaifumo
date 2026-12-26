class_name JinGuangPurple
extends Node2D
## 暗紫护体：罩住角色的一层薄而淡的暗紫色能量罩（外圈一道紫边，默认无气浪、无高光、无光点）。
##
## 接入：
##   1. 把这个文件夹拖进项目（例如 res://shields/jinguang_purple/）
##   2. 在该场景里实例化 jinguang.tscn，挂到角色节点下，position 摆到身体中心
##   3. 调 width_px 让它正好包住角色，height_ratio 控制竖向拉长
##   4. 开：jin.activate()    收：jin.deactivate()    受击：jin.hit(1.0)
##
## 不依赖 autoload、shader、插件；贴图 + 内建 GPUParticles2D。

@export var width_px := 420.0          ## 罩的宽度（屏幕像素），高度 = width_px * height_ratio
@export var height_ratio := 1.55       ## 竖向拉长倍数
@export var active_alpha := 0.90       ## 稳态整体不透明度（淡淡的，别超过 1.0 太多）
@export var breathe := 0.016           ## 呼吸幅度（0 关闭）
@export var breathe_speed := 1.2
@export var flow_speed := 16.0          ## 金色气流的流动速度（度/秒），负值反向
@export var flow_alpha := 0.0          ## 气流纹路浓度（默认 0 = 只留外圈薄边，要气浪调到 0.7）
@export var rim_alpha := 0.40          ## 边缘薄光的强度
@export var use_light := false         ## 深色背景改 true
@export var motes_enabled := false     ## 罩面浮起的小光点（默认关）

const AURA_DARK := preload("res://shields/jinguang_purple/art/aura.png")
const AURA_LIGHT := preload("res://shields/jinguang_purple/art/aura_light.png")
const SPARK := preload("res://shields/jinguang_purple/art/spark.png")
const TEX_SIZE := 1024.0

@onready var plane: Node2D = $Plane
@onready var aura: Sprite2D = $Plane/Aura
@onready var rim: Sprite2D = $Plane/Rim
@onready var flow_a: Sprite2D = $Plane/FlowA
@onready var flow_b: Sprite2D = $Plane/FlowB
@onready var ripple: Sprite2D = $Plane/Ripple

var _time := 0.0
var _kick := 0.0
var _pop := 1.0
var _motes: GPUParticles2D
var _mote_burst: GPUParticles2D
var _tween: Tween
var _ripple_tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	visible = false
	ripple.visible = false
	rim.modulate.a = rim_alpha
	flow_a.modulate.a = flow_alpha
	flow_b.modulate.a = flow_alpha * 0.55
	_apply_texture(use_light)
	_apply_shape()
	if motes_enabled:
		_build_motes()


func is_active() -> bool:
	return visible and modulate.a > 0.01


# ── 外观 ────────────────────────────────────────────────────────────────
func _apply_shape() -> void:
	var h := width_px * height_ratio
	plane.scale = Vector2(width_px, h) / TEX_SIZE


func _apply_texture(light: bool) -> void:
	var tex := AURA_LIGHT if light else AURA_DARK
	aura.texture = tex
	rim.texture = tex


func set_dark(light: bool) -> void:
	use_light = light
	_apply_texture(light)


func set_quality(tier: int) -> void:
	# 0 全开 / 1 减一层气流 / 2 只留薄边
	flow_b.visible = tier < 1
	flow_a.visible = tier < 2
	if _motes:
		_motes.amount = 18 if tier < 1 else 10
		_motes.emitting = motes_enabled and visible


# ── 粒子 ────────────────────────────────────────────────────────────────
func _build_motes() -> void:
	_motes = _make_motes(18, width_px * 0.38, 24.0, 58.0, 2.0)
	add_child(_motes)
	_motes.emitting = false
	_mote_burst = _make_motes(14, width_px * 0.42, 80.0, 170.0, 0.9)
	add_child(_mote_burst)
	_mote_burst.one_shot = true
	_mote_burst.emitting = false


func _make_motes(amount: int, rad: float, vmin: float, vmax: float, life: float) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = 1.0
	p.local_coords = true
	p.z_index = 3
	p.texture = SPARK
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	mat.emission_sphere_radius = rad
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 28.0
	mat.initial_velocity_min = vmin
	mat.initial_velocity_max = vmax
	mat.gravity = Vector3(0, -12, 0)
	mat.scale_min = 0.24
	mat.scale_max = 0.60
	mat.damping_min = 4.0
	mat.damping_max = 12.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.93, 0.68, 0.0))
	ramp.set_color(1, Color(1.0, 0.93, 0.68, 0.0))
	ramp.add_point(0.2, Color(1.0, 0.91, 0.62, 0.75))
	ramp.add_point(0.75, Color(1.0, 0.86, 0.50, 0.25))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	mat.color_ramp = gt
	p.process_material = mat
	var cim := CanvasItemMaterial.new()
	cim.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cim
	return p


# ── 开关 ────────────────────────────────────────────────────────────────
func activate(duration := 0.32) -> void:
	visible = true
	ripple.visible = false
	_kick = 0.0
	_pop = 1.0
	_kill_tween()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "modulate:a", active_alpha, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "_pop", 1.05, duration * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_property(self, "_pop", 1.0, duration).set_trans(Tween.TRANS_SINE)
	if _motes:
		_motes.emitting = motes_enabled
	if _mote_burst:
		_mote_burst.restart()
		_mote_burst.emitting = true
	_pulse_ripple(0.66, 1.14, duration * 3.0, 0.45)


func deactivate(duration := 0.26) -> void:
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_stop_all)


func hit(strength := 1.0) -> void:
	if not visible:
		return
	_kick = 0.75 * strength
	_pop = 1.0 + 0.04 * strength
	_kill_tween()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "_pop", 1.0, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(rim, "modulate:a", rim_alpha * 2.6, 0.08).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(flow_a, "modulate:a", flow_alpha * 1.7, 0.10).set_trans(Tween.TRANS_SINE)
	_tween.chain().tween_property(rim, "modulate:a", rim_alpha, 0.42).set_trans(Tween.TRANS_SINE)
	_tween.chain().tween_property(flow_a, "modulate:a", flow_alpha, 0.42).set_trans(Tween.TRANS_SINE)
	_pulse_ripple(0.70, 1.04 + 0.08 * strength, 0.5, 0.75)
	if _mote_burst:
		_mote_burst.restart()
		_mote_burst.emitting = true


func _stop_all() -> void:
	visible = false
	modulate.a = 0.0
	_pop = 1.0
	_kick = 0.0
	ripple.visible = false
	rim.modulate.a = rim_alpha
	flow_a.modulate.a = flow_alpha
	flow_b.modulate.a = flow_alpha * 0.55
	if _motes:
		_motes.emitting = false
	if _mote_burst:
		_mote_burst.emitting = false


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()


# ── 每帧：呼吸 + 气流流动 + 受击衰减 ───────────────────────────────────
func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_kick = max(0.0, _kick - delta * 1.6)
	var s := _pop * (1.0 + sin(_time * breathe_speed) * breathe)
	plane.scale = Vector2(width_px / TEX_SIZE, width_px * height_ratio / TEX_SIZE) * s
	var spd := flow_speed * (1.0 + _kick * 2.0)
	flow_a.rotation += deg_to_rad(spd) * delta
	flow_b.rotation -= deg_to_rad(spd * 0.62) * delta
	if _kick > 0.0:
		rim.modulate.a = max(rim.modulate.a, rim_alpha + _kick * 1.8)


# ── 涟漪 ────────────────────────────────────────────────────────────────
func _pulse_ripple(from_s: float, to_s: float, time: float, alpha: float) -> void:
	ripple.visible = true
	ripple.scale = Vector2(from_s, from_s)
	ripple.modulate.a = alpha
	if _ripple_tween and _ripple_tween.is_valid():
		_ripple_tween.kill()
	_ripple_tween = create_tween()
	_ripple_tween.set_parallel(true)
	_ripple_tween.tween_property(ripple, "scale", Vector2(to_s, to_s), time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_ripple_tween.tween_property(ripple, "modulate:a", 0.0, time).set_trans(Tween.TRANS_SINE)
	_ripple_tween.chain().tween_callback(_hide_ripple)


func _hide_ripple() -> void:
	ripple.visible = false