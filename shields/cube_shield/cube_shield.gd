class_name CubeShield
extends Node2D
## 镂空方盾：一堆镂空立方体块排成一面立着的椭圆护盾（侧视压扁比同气流屏障 / 符阵）。
## 纯代码 _draw 绘制，不依赖贴图 / shader / 粒子 / autoload。
##
## 接入：
##   1. 把 cube_shield/ 文件夹拖进项目（例如 res://shields/cube_shield/）
##   2. 把 cube_shield.tscn 实例化到角色节点下，position 摆到角色右侧身前
##   3. 开：shield.activate()   受击：shield.hit(1.0)   收：shield.deactivate()

@export var size_px := 560.0          ## 护盾高度（像素）
@export var ellipse_ratio := 0.36     ## 侧视压扁比（比气流屏障/符阵略宽，盾面更显宽；1.0=正圆）
@export var cube_size := 46.0         ## 单个立方体边长（像素基准）
@export var spacing := 1.30           ## 方块间距（相对 cube_size，越小越密）
@export var active_alpha := 1.0       ## 整体不透明度
@export var spin_speed := 14.0        ## 方块缓慢摇摆的幅度（度），不是持续旋转
@export var wobble := 0.012           ## 呼吸幅度
@export var breath_speed := 1.6       ## 呼吸速度
@export var use_light := false        ## 深色背景改 true（亮青线框）

const CORNERS := [
	Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1),
	Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(-1, 1, 1), Vector3(1, 1, 1),
]
const EDGES := [
	Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5), Vector2i(6, 7),
	Vector2i(0, 2), Vector2i(1, 3), Vector2i(4, 6), Vector2i(5, 7),
	Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7),
]
const FACES := [
	[Vector3(1, 0, 0), [1, 3, 7, 5]],
	[Vector3(-1, 0, 0), [0, 4, 6, 2]],
	[Vector3(0, 1, 0), [2, 6, 7, 3]],
	[Vector3(0, -1, 0), [0, 1, 5, 4]],
	[Vector3(0, 0, 1), [4, 5, 7, 6]],
	[Vector3(0, 0, -1), [0, 2, 3, 1]],
]
const PAL_PAPER := {
	"edge": Color(0.06, 0.34, 0.40, 0.95),
	"face": Color(0.10, 0.50, 0.55, 0.12),
	"glow": Color(0.18, 0.60, 0.64, 0.06),
	"ripple": Color(0.10, 0.46, 0.52, 0.75),
}
const PAL_LIGHT := {
	"edge": Color(0.62, 0.92, 1.00, 0.95),
	"face": Color(0.45, 0.85, 1.00, 0.09),
	"glow": Color(0.35, 0.80, 1.00, 0.12),
	"ripple": Color(0.60, 0.90, 1.00, 0.80),
}

var _cubes: Array[Dictionary] = []
var _t := 0.0
var _alpha := 0.0
var _appear := 0.0
var _kick := 0.0
var _tier := 0
var _ripple_t := 1.0
var _tween: Tween


func _ready() -> void:
	visible = false
	_rebuild()


func _rebuild() -> void:
	_cubes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261226
	var b := size_px * 0.5
	var a := b * ellipse_ratio
	var step := cube_size * spacing
	var y := -b + step * 0.5
	var row := 0
	while y <= b - step * 0.25:
		var yr := clampf(y / (b * 0.97), -0.999, 0.999)
		var half := a * sqrt(maxf(0.0, 1.0 - yr * yr)) - cube_size * 0.40
		if half > 0.0:
			var off := 0.0
			var x := -half + off
			while x <= half:
				_cubes.append({
					"target": Vector2(x + rng.randf_range(-1.5, 1.5), y + rng.randf_range(-1.5, 1.5)),
					"phase": rng.randf_range(0.0, TAU),
					"spin": rng.randf_range(0.75, 1.15),
					"yaw": 0.45 + rng.randf_range(-0.10, 0.10),
					"jitter": rng.randf_range(0.85, 1.15),
					"bright": rng.randf_range(0.84, 1.0),
					"scatter": Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(55.0, 120.0),
					"delay": rng.randf_range(0.0, 1.0),
					"push": Vector2.ZERO,
				})
				x += step
		row += 1
		y += step


func is_active() -> bool:
	return visible and _alpha > 0.01


func _apply_quality() -> void:
	pass


func set_quality(tier: int) -> void:
	_tier = clampi(tier, 0, 2)
	queue_redraw()


func set_dark(on: bool) -> void:
	use_light = on
	queue_redraw()


# ── 开关 ────────────────────────────────────────────────────────────────
func activate(duration := 0.30) -> void:
	_kill_tween()
	visible = true
	_ripple_t = 0.0
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "_alpha", active_alpha, duration)
	_tween.tween_property(self, "_appear", 1.0, duration)
	set_process(true)


func deactivate(duration := 0.26) -> void:
	_kill_tween()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "_alpha", 0.0, duration)
	_tween.tween_property(self, "_appear", 0.0, duration)
	_tween.set_parallel(false)
	_tween.tween_callback(_hide)
	set_process(true)


func _hide() -> void:
	visible = false
	_alpha = 0.0
	_appear = 0.0


func hit(strength := 1.0) -> void:
	var s := clampf(strength, 0.2, 3.0)
	_kick = minf(1.6, _kick + s * 0.9)
	_ripple_t = 0.0
	for c in _cubes:
		var target: Vector2 = c.target
		var dir := target.normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		var jitter := Vector2.from_angle(randf() * TAU) * randf() * 0.35
		c.push = (c.push as Vector2) + (dir + jitter) * randf_range(7.0, 15.0) * s


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()


func _process(delta: float) -> void:
	_t += delta
	if _kick > 0.0001:
		_kick = maxf(0.0, _kick - delta * 2.2)
	if _ripple_t < 1.0:
		_ripple_t = minf(1.0, _ripple_t + delta * 2.6)
	var k := exp(-delta * 8.0)
	for c in _cubes:
		c.push = (c.push as Vector2) * k
	if visible:
		queue_redraw()


# ── 绘制 ────────────────────────────────────────────────────────────────
func _draw() -> void:
	if _alpha <= 0.001 or _appear <= 0.001:
		return
	var pal: Dictionary = PAL_LIGHT if use_light else PAL_PAPER
	var breath := 1.0 + sin(_t * breath_speed) * wobble
	var pitch := deg_to_rad(-22.0)
	var cp := cos(pitch)
	var sp := sin(pitch)
	var line_w := maxf(1.2, cube_size * 0.05)

	if _ripple_t < 1.0:
		_draw_ripple(pal)

	for c in _cubes:
		var p := clampf((_appear - float(c.delay) * 0.40) / 0.60, 0.0, 1.0)
		if p <= 0.001:
			continue
		var e := 1.0 - pow(1.0 - p, 3.0)
		var center: Vector2 = (c.target as Vector2) * Vector2(1.0, breath) \
			+ (c.scatter as Vector2) * (1.0 - e) + (c.push as Vector2)
		var s: float = cube_size * (0.55 + 0.45 * e) * float(c.jitter)
		var bright: float = float(c.bright) * (0.82 + 0.18 * e)
		var yaw: float = float(c.yaw) \
			+ deg_to_rad(spin_speed) * sin(_t * 0.7 + float(c.phase)) * float(c.spin) \
			+ sin(_t * 1.1 + float(c.phase)) * 0.05 \
			+ sin(_t * 24.0 + float(c.phase)) * _kick * 0.22
		var cy := cos(yaw)
		var sy := sin(yaw)
		var pts := PackedVector2Array()
		pts.resize(8)
		for vi in 8:
			var v: Vector3 = (CORNERS[vi] as Vector3) * (s * 0.5)
			var x1 := v.x * cy + v.z * sy
			var z1 := -v.x * sy + v.z * cy
			var y2 := v.y * cp - z1 * sp
			var z2 := v.y * sp + z1 * cp
			pts[vi] = center + Vector2(x1 + z2 * 0.30, y2 - z2 * 0.22)
		if _tier < 1:
			for f in FACES:
				var n: Vector3 = f[0]
				var nz1 := -n.x * sy + n.z * cy
				var n_y := n.y * cp - nz1 * sp
				var n_z := n.y * sp + nz1 * cp
				if n_z > 0.05:
					var idx: Array = f[1]
					var poly := PackedVector2Array([pts[idx[0]], pts[idx[1]], pts[idx[2]], pts[idx[3]]])
					var fc: Color = pal.face as Color
					fc.a *= (0.45 + 0.55 * n_z) * bright * _alpha
					draw_colored_polygon(poly, fc)
		var segs := PackedVector2Array()
		segs.resize(24)
		for ei in EDGES.size():
			var ed: Vector2i = EDGES[ei]
			segs[ei * 2] = pts[ed.x]
			segs[ei * 2 + 1] = pts[ed.y]
		if _tier < 2:
			var gc: Color = pal.glow as Color
			gc.a *= _alpha * bright * (1.0 + _kick * 0.8)
			draw_multiline(segs, gc, line_w * 2.8, true)
		var edge: Color = pal.edge as Color
		edge.a *= _alpha * bright
		edge = edge.lerp(Color(1, 1, 1, edge.a), clampf(_kick * 0.25, 0.0, 0.4))
		draw_multiline(segs, edge, line_w, true)


func _draw_ripple(pal: Dictionary) -> void:
	var k := 1.0 + _ripple_t * 0.38
	var b := size_px * 0.5 * k
	var a := b * ellipse_ratio
	var pts := PackedVector2Array()
	for i in 49:
		var ang := TAU * float(i) / 48.0
		pts.append(Vector2(cos(ang) * a, sin(ang) * b))
	var c: Color = pal.ripple as Color
	c.a *= (1.0 - _ripple_t) * _alpha
	draw_polyline(pts, c, maxf(1.5, size_px * 0.004), true)
