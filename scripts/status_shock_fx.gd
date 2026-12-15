extends StatusFxNode
## 状态特效 · 感电（正方形范围内的流窜电弧）
## 电弧在角色身体所在的一个"方形区域"里随机方向划过：横、斜、竖都有，
## 每道之间留空档，速度偏慢（能看清它划过去的路径）。

@export var spark_tex: Texture2D
@export var size := 230.0              # 方形区域边长（横向=纵向）
@export var gap_min := 0.90            # 两道电弧间隔
@export var gap_max := 1.55
@export var travel_time := 0.42        # 划过时间（越大越慢）
@export var hold_time := 0.12
@export var fade_time := 0.20
@export var arc_color := Color(0.62, 0.88, 1.0, 1.0)
@export var core_color := Color(0.95, 0.99, 1.0, 1.0)
@export var sparks := 6                # 区域内零星火花
@export var intensity := 1.0

var _rng := RandomNumberGenerator.new()
var _gap := 0.0
var _bolts: Array[Dictionary] = []


func _ready() -> void:
	fit_size()
	_rng.seed = 20261215
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	if spark_tex == null:
		spark_tex = load("res://assets/textures/effects/status/spark_electric.png")
	if spark_tex != null:
		var sp := GPUParticles2D.new()
		sp.texture = spark_tex
		sp.amount = sparks
		sp.lifetime = 0.34
		sp.preprocess = 0.2
		sp.z_index = 20
		sp.explosiveness = 0.85
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(size * 0.45, size * 0.45, 1.0)
		pm.direction = Vector3(0, -1, 0)
		pm.spread = 100.0
		pm.initial_velocity_min = 30.0
		pm.initial_velocity_max = 90.0
		pm.gravity = Vector3(0, 80.0, 0)
		pm.scale_min = 0.12
		pm.scale_max = 0.30
		pm.color_ramp = _ramp(
			Color(0.75, 0.95, 1.0, 0.0),
			Color(0.88, 0.97, 1.0, 1.0),
			Color(0.45, 0.70, 1.0, 0.0))
		sp.process_material = pm
		add_child(sp)
	_gap = _rng.randf_range(gap_min, gap_max) * 0.3


func _ramp(c0: Color, c1: Color, c2: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([c0, c1, c2])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## 生成一道"随机游走"式的短电弧：边走边拐弯，偶尔分叉
func _spawn_bolt() -> void:
	var half := size * 0.5
	var start := Vector2(_rng.randf_range(-half * 0.8, half * 0.8), _rng.randf_range(-half * 0.8, half * 0.8))
	var ang := _rng.randf_range(0.0, TAU)
	var dir := Vector2(cos(ang), sin(ang))
	var perp := Vector2(-dir.y, dir.x)
	var ln := size * _rng.randf_range(0.30, 0.50)
	var n := _rng.randi_range(4, 6)          # 折点更多 = 更曲折
	var step := ln / float(n - 1)
	var amp := ln * 0.095                       # 横向摆幅占长度比例，克制
	var pts := PackedVector2Array()
	var sign := -1.0 if _rng.randf() > 0.5 else 1.0
	for i in n:
		var base := start + dir * (step * float(i))
		var off := sign * _rng.randf_range(amp * 0.45, amp)
		sign = -sign                            # 交替左右 = 锯齿
		var v := base + perp * off
		if absf(v.x) > half:
			v.x = clampf(v.x, -half, half)
		if absf(v.y) > half:
			v.y = clampf(v.y, -half, half)
		pts.append(v)
	var branches: Array[PackedVector2Array] = []
	if _rng.randf() < 0.45 and pts.size() > 3:
		var bi := _rng.randi_range(1, pts.size() - 2)
		var bpts := PackedVector2Array([pts[bi]])
		var bang := ang + _rng.randf_range(-1.5, 1.5)
		var bc := pts[bi]
		for k in 2:
			bang += _rng.randf_range(-0.5, 0.5)
			bc += Vector2(cos(bang), sin(bang)) * step * _rng.randf_range(0.6, 1.0)
			bpts.append(bc)
		branches.append(bpts)

	_bolts.append({"pts": pts, "branches": branches, "t": 0.0})


func _process(delta: float) -> void:
	_gap -= delta
	if _gap <= 0.0:
		_spawn_bolt()
		_gap = _rng.randf_range(gap_min, gap_max)

	var total := travel_time + hold_time + fade_time
	var i := _bolts.size() - 1
	while i >= 0:
		var b: Dictionary = _bolts[i]
		b["t"] = float(b["t"]) + delta
		if float(b["t"]) >= total:
			_bolts.remove_at(i)
		i -= 1
	queue_redraw()


func _draw() -> void:
	if intensity <= 0.01:
		return
	for b in _bolts:
		var pts: PackedVector2Array = b["pts"]
		var t := float(b["t"])
		var p := clampf(t / maxf(travel_time, 0.01), 0.0, 1.0)
		var a := intensity
		if t > travel_time + hold_time:
			a *= 1.0 - clampf((t - travel_time - hold_time) / maxf(fade_time, 0.01), 0.0, 1.0)
		var seg := int(ceil(float(pts.size() - 1) * p)) + 1
		seg = mini(seg, pts.size())
		if seg >= 2:
			_trace(pts.slice(0, seg), a)
			if p < 1.0:
				draw_circle(pts[seg - 1], 2.2, Color(core_color.r, core_color.g, core_color.b, a))
		if p > 0.45:
			for bp in b["branches"]:
				_trace(bp, a * 0.75)


func _trace(pts: PackedVector2Array, a: float) -> void:
	if pts.size() < 2 or a <= 0.0:
		return
	draw_polyline(pts, Color(arc_color.r, arc_color.g, arc_color.b, a * 0.20), 7.0, true)
	draw_polyline(pts, Color(arc_color.r, arc_color.g, arc_color.b, a * 0.85), 2.2, true)
