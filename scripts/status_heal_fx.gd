extends StatusFxNode
## 状态特效 · 回血：一次性——脚下绿色光圈一波波扩散 + 几片木叶旋升
## 纯代码绘制，不依赖贴图。触发式：play()

@export var tint := Color(0.45, 1.0, 0.55, 1.0)
@export var flash_tint := Color(0.80, 1.0, 0.85, 1.0)
@export var dur := 1.10
@export var leaves := 7
@export var spread := 48.0
@export var loop := false

var _t := -1.0
var _lf: Array[Dictionary] = []
var _rings: Array[float] = []


func _ready() -> void:
	fit_size()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func play() -> void:
	_t = 0.0
	_rings.clear()
	_rings.append(0.0)
	_rings.append(-0.18)
	_rings.append(-0.36)
	_rings.append(-0.54)
	_lf.clear()
	for i in leaves:
		_lf.append({
			"x": randf_range(-spread * 0.85, spread * 0.85),
			"y0": randf_range(-20.0, -155.0),
			"rise": randf_range(60.0, 120.0),
			"sw": randf_range(0.5, 1.0),
			"ph": randf() * TAU,
			"r": randf_range(8.5, 12.5),
			"delay": randf_range(0.0, 0.24),
		})


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	for i in _rings.size():
		_rings[i] += delta
	if _t > dur:
		if loop:
			play()
		else:
			_t = -1.0
	queue_redraw()


func _draw() -> void:
	if _t < 0.0:
		return
	var g: float = 1.0 - smoothstep(dur * 0.66, dur, _t)

	# 1) 脚下绿光环，一波波往外扩
	# 地面：两圈涟漪（只在地面，向外扩）
	for a in _rings:
		if a < 0.0:
			continue
		var k: float = clampf(a / 0.85, 0.0, 1.0)
		var r: float = 16.0 + 104.0 * pow(k, 0.78)
		var al: float = 0.62 * (1.0 - k) * g
		draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.20))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(tint.r, tint.g, tint.b, al), 2.8, true)
		if a < 0.02:
			draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 48, Color(flash_tint.r, flash_tint.g, flash_tint.b, al * 0.4), 1.2, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 身上：两圈固定光环（不扩散，只随整段一起亮起/淡出）
	var hk: float = smoothstep(0.02, 0.16, _t) * (1.0 - smoothstep(dur * 0.55, dur * 0.98, _t))
	if hk > 0.001:
		for hi in 2:
			var hy: float = -64.0 - 74.0 * float(hi)
			var hr: float = 102.0 - 24.0 * float(hi)
			var ha: float = (0.52 - 0.18 * float(hi)) * hk * g
			draw_set_transform(Vector2(0, hy), 0.0, Vector2(1.0, 0.26))
			draw_arc(Vector2.ZERO, hr, 0.0, TAU, 56, Color(tint.r, tint.g, tint.b, ha), 2.8, true)
			draw_arc(Vector2.ZERO, hr * 0.93, 0.0, TAU, 48, Color(flash_tint.r, flash_tint.g, flash_tint.b, ha * 0.35), 1.2, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3) 木叶旋升
	for lf in _lf:
		var k3: float = clampf((_t - lf.delay - 0.04) / (dur * 0.78), 0.0, 1.0)
		if k3 <= 0.0:
			continue
		var y: float = lf.y0 - lf.rise * pow(k3, 0.85)
		var x: float = lf.x + sin(k3 * TAU * lf.sw + lf.ph) * 14.0
		var rot: float = lf.ph + k3 * 3.2
		var a2: float = 0.88 * sin(PI * k3) * g
		var r2: float = lf.r * (0.75 + 0.25 * k3)
		var cs: float = cos(rot)
		var sn: float = sin(rot)
		var pts := PackedVector2Array()
		var n := 10
		for k4 in n + 1:
			var f2: float = float(k4) / float(n)
			var lx: float = lerpf(-r2, r2, f2)
			var ly: float = -r2 * 0.42 * pow(sin(PI * f2), 0.65)
			pts.append(Vector2(x + lx * cs - ly * sn, y + lx * sn + ly * cs))
		for k5 in n:
			var f3: float = 1.0 - float(k5) / float(n)
			var lx2: float = lerpf(-r2, r2, f3)
			var ly2: float = r2 * 0.42 * pow(sin(PI * f3), 0.65)
			pts.append(Vector2(x + lx2 * cs - ly2 * sn, y + lx2 * sn + ly2 * cs))
		draw_colored_polygon(pts, Color(tint.r * 0.95, tint.g * 1.15, tint.b * 0.85, a2 * 0.95))
		draw_polyline(pts, Color(0.78, 1.0, 0.80, a2 * 0.75), 1.4, true)
		draw_line(Vector2(x - r2 * cs, y - r2 * sn), Vector2(x + r2 * cs, y + r2 * sn), Color(0.9, 1.0, 0.9, a2 * 0.7), 1.0, true)
