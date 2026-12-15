extends StatusFxNode
## 状态特效 · 属性增幅：金红光粒上浮 + 向上冲刷的彗尾 + 脚下扩散环
## 纯代码绘制，不依赖贴图

@export var tint := Color(1.0, 0.72, 0.28, 1.0)
@export var motes := 12
@export var body_height := 170.0
@export var spread := 44.0
@export var ring_interval := 0.95

var _t := 0.0
var _ps: Array[Dictionary] = []
var _rings: Array[float] = []


func _ready() -> void:
	fit_size()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	for i in motes:
		_ps.append(_new(randf()))


func _new(p: float) -> Dictionary:
	return {
		"pos": Vector2(randf_range(-spread, spread), -body_height * (0.08 + 0.92 * p)),
		"r": randf_range(1.5, 3.2),
		"vy": randf_range(30.0, 58.0),
		"ph": randf() * TAU,
		"fr": randf_range(1.6, 3.4),
	}


func _process(delta: float) -> void:
	_t += delta
	if _rings.is_empty() or _rings[_rings.size() - 1] > ring_interval * 0.5:
		_rings.append(0.0)
	var i2 := 0
	while i2 < _rings.size():
		_rings[i2] += delta
		if _rings[i2] > ring_interval:
			_rings.remove_at(i2)
		else:
			i2 += 1
	for s in _ps:
		s.pos.y -= s.vy * delta
		s.pos.x += sin(_t * s.fr + s.ph) * 9.0 * delta
		if s.pos.y < -body_height:
			s.merge(_new(0.0), true)
	queue_redraw()


func _draw() -> void:
	# 脚下扩散环（两层交错）
	for age in _rings:
		var k: float = age / ring_interval
		var r: float = 16.0 + 92.0 * pow(k, 0.75)
		var a: float = 0.55 * (1.0 - k)
		draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.18))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(tint.r, tint.g, tint.b, a), 3.2, true)
		draw_arc(Vector2.ZERO, r * 0.86, 0.0, TAU, 40, Color(tint.r, tint.g, tint.b, a * 0.35), 1.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 光粒
	for s in _ps:
		var tw: float = 0.6 + 0.4 * sin(_t * s.fr * 1.8 + s.ph)
		var a: float = 0.95 * tw
		draw_circle(s.pos, s.r * 2.8, Color(tint.r, tint.g, tint.b, a * 0.16))
		draw_circle(s.pos, s.r, Color(tint.r, tint.g, tint.b, a * 0.85))
		draw_circle(s.pos, s.r * 0.45, Color(1.0, 0.96, 0.88, a))
		draw_line(s.pos + Vector2(0, 4), s.pos + Vector2(0, 16), Color(tint.r, tint.g, tint.b, a * 0.22), 1.6, true)
