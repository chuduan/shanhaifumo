extends StatusFxNode
## 状态特效 · 燃烧（纯粒子，不含任何火焰贴图）
## 沿身体高度分 4 段，每段两层粒子：柔光火点 + 细碎火星，向上飘并闪烁。

@export var ember_tex: Texture2D        # 细火星（小点）
@export var soft_tex: Texture2D         # 柔光火点
@export var width := 150.0              # 目标身宽
@export var height := 250.0             # 目标身高
@export var bands := 1                  # 身体分段数
@export var sparks_per_band := 16
@export var soft_per_band := 8
@export var flicker := 0.22             # 闪烁强度 0..1

var _emitters: Array[GPUParticles2D] = []
var _phase: Array[float] = []
var _t := 0.0


func _ready() -> void:
	fit_size()
	if ember_tex == null:
		ember_tex = load("res://assets/textures/effects/status/ember.png")
	if soft_tex == null:
		soft_tex = load("res://assets/textures/effects/status/glow_warm.png")
	if ember_tex == null or soft_tex == null:
		push_warning("burn: 缺少粒子贴图")
		return

	for i in bands:
		var y := -height * float(i) / float(maxi(bands - 1, 1))
		# 越往上越稀疏（体重感），底段最旺
		var k := 1.0 - 0.55 * float(i) / float(maxi(bands - 1, 1))
		_emitters.append(_make_sparks(Vector2(0, y), k))
		_emitters.append(_make_soft(Vector2(0, y), k))
		_phase.append(float(i) * 1.7)
		_phase.append(float(i) * 1.7 + 0.9)


## 细碎火星：小而快，向上飞散
func _make_sparks(pos: Vector2, k: float) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.texture = ember_tex
	p.amount = maxi(3, int(round(sparks_per_band * k)))
	p.lifetime = 0.70
	p.preprocess = 0.5
	p.position = pos
	p.z_index = 20
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(width * 0.50, 5.0, 1.0)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 32.0
	pm.initial_velocity_min = 55.0 * k + 20.0
	pm.initial_velocity_max = 115.0 * k + 35.0
	pm.gravity = Vector3(0, -60.0, 0)
	pm.scale_min = 0.16
	pm.scale_max = 0.42
	pm.color_ramp = _ramp(Color(1.0, 0.90, 0.60, 0.0), Color(1.0, 0.70, 0.25, 1.0), Color(0.85, 0.16, 0.04, 0.0))
	p.process_material = pm
	add_child(p)
	return p


## 柔光火点：大而慢，负责"亮度"
func _make_soft(pos: Vector2, k: float) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.texture = soft_tex
	p.amount = maxi(2, int(round(soft_per_band * k)))
	p.lifetime = 0.78
	p.preprocess = 0.6
	p.position = pos
	p.z_index = 19
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(width * 0.44, 8.0, 1.0)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 22.0
	pm.initial_velocity_min = 30.0 * k + 10.0
	pm.initial_velocity_max = 75.0 * k + 20.0
	pm.gravity = Vector3(0, -22.0, 0)
	pm.scale_min = 0.22
	pm.scale_max = 0.55
	pm.color_ramp = _ramp(Color(1.0, 0.72, 0.35, 0.0), Color(1.0, 0.55, 0.16, 0.85), Color(0.8, 0.14, 0.03, 0.0))
	p.process_material = pm
	add_child(p)
	return p


func _ramp(c0: Color, c1: Color, c2: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray([c0, c1, c2])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _process(delta: float) -> void:
	_t += delta
	for i in _emitters.size():
		if not is_instance_valid(_emitters[i]):
			continue
		var f := sin(_t * (6.0 + 2.5 * float(i % 3)) + _phase[i])
		_emitters[i].self_modulate.a = clampf(1.0 - flicker * 0.5 + flicker * 0.5 * f, 0.0, 1.0)
