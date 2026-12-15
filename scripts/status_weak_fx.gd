extends StatusFxNode
## 状态特效 · 虚弱：蓝紫浊点从身上往下沉、贴地闷环 + 向内收束的泄气环
## 纯代码绘制，不依赖贴图

@export var motes := 13
@export var tint := Color(0.52, 0.52, 1.0, 1.0)
@export var body_height := 150.0
@export var spread := 44.0
@export var sink_speed := 24.0
@export var pulse_interval := 1.6

var _t := 0.0
var _ps: Array[Dictionary] = []
var _rings: Array[float] = []


func _ready() -> void:
	fit_size()
	for i in motes:
		_ps.append(_new(randf()))


func _new(p: float) -> Dictionary:
	return {
		"pos": Vector2(randf_range(-spread, spread), -body_height * (0.10 + 0.90 * p)),
		"r": randf_range(1.4, 2.8),
		"vy": sink_speed * randf_range(0.8, 1.3),
		"ph": randf() * TAU,
		"fr": randf_range(1.2, 2.6),
	}


func _process(delta: float) -> void:
	_t += delta
	if _rings.is_empty() or _rings[_rings.size() - 1] > pulse_interval * 0.5:
		_rings.append(0.0)
	var i2 := 0
	while i2 < _rings.size():
		_rings[i2] += delta
		if _rings[i2] > pulse_interval:
			_rings.remove_at(i2)
		else:
			i2 += 1
	for s in _ps:
		s.pos.y += s.vy * delta
		s.pos.x += sin(_t * s.fr + s.ph) * 7.0 * delta
		if s.pos.y > -3.0:
			s.merge(_new(1.0), true)
	queue_redraw()


func _draw() -> void:
	# 向内收束的环（"气势被抽走"）
	for age in _rings:
		var k: float = age / pulse_interval
		var r: float = 78.0 - 62.0 * pow(k, 0.7)
		var a: float = 0.55 * (1.0 - k) * (0.35 + 0.65 * k)
		draw_set_transform(Vector2(0, -body_height * 0.45), 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 44, Color(tint.r, tint.g, tint.b, a), 2.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 贴地闷环
	for i in 5:
		var t := float(i) / 4.0
		var w2: float = 60.0 - t * 32.0
		var a2: float = 0.085 * (1.0 - t * 0.55)
		draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.15))
		draw_circle(Vector2.ZERO, w2, Color(tint.r, tint.g, tint.b, a2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 下沉浊点：整段可见，带一条向上拖尾（表现"往下沉"）
	for s in _ps:
		var a: float = 0.60
		draw_circle(s.pos, s.r * 3.0, Color(tint.r, tint.g, tint.b, a * 0.13))
		draw_circle(s.pos, s.r, Color(tint.r, tint.g, tint.b, a * 0.85))
		draw_circle(s.pos, s.r * 0.42, Color(0.88, 0.88, 1.0, a))
		draw_line(s.pos, s.pos - Vector2(0, s.r * 1.2 + 10.0), Color(tint.r, tint.g, tint.b, a * 0.22), 2.0, true)
		draw_line(s.pos, s.pos - Vector2(0, s.r * 1.2 + 4.0), Color(0.88, 0.88, 1.0, a * 0.35), 1.0, true)
