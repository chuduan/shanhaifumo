extends StatusFxNode
## 状态特效 · 中毒：少量绿色毒泡从身下沿身体上浮，边浮边摆，到顶破裂消失
## 纯代码绘制，不依赖贴图

@export var rate := 4.0              # 每秒冒几个泡（宁少勿多）
@export var body_height := 130.0     # 泡泡从脚往上涨多高
@export var spread := 26.0           # 横向铺开
@export var rise_speed := 32.0       # 上浮速度 px/s
@export var bubble_r := 4.0          # 基础半径
@export var tint := Color(0.38, 0.95, 0.44, 1.0)
@export var mist := false            # 脚底很淡的贴地毒雾（默认关，避免叠太多）

var _bubbles: Array[Dictionary] = []
var _acc := 0.0


func _process(delta: float) -> void:
	_acc += delta * rate
	while _acc >= 1.0:
		_acc -= 1.0
		_spawn()
	var alive: Array[Dictionary] = []
	for b in _bubbles:
		b.life += delta
		b.pos.x += sin(b.life * b.wob_f + b.phase) * b.wob_a * delta
		b.pos.y -= b.speed * delta
		if b.life >= b.ttl:
			continue
		alive.append(b)
	_bubbles = alive
	queue_redraw()


func _spawn() -> void:
	var y := randf_range(-body_height * 0.14, -body_height * 0.02)
	_bubbles.append({
		"pos": Vector2(randf_range(-spread, spread), y),
		"r": bubble_r * randf_range(0.7, 1.3),
		"speed": rise_speed * randf_range(0.85, 1.2),
		"life": 0.0,
		"ttl": randf_range(2.0, 3.2),
		"wob_f": randf_range(1.4, 3.0),
		"wob_a": randf_range(4.0, 12.0),
		"phase": randf() * TAU,
	})


func _draw() -> void:
	if mist:
		for i in 6:
			var t := float(i) / 5.0
			var w := spread * (2.1 - t * 1.4)
			var h := w * (0.10 + t * 0.05)
			var a := 0.014 * (1.0 - t * 0.7)
			draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, h / maxf(w, 1.0)))
			draw_circle(Vector2.ZERO, w, Color(tint.r, tint.g, tint.b, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for b in _bubbles:
		var p: Vector2 = b.pos
		var r: float = b.r
		var k: float = b.life / b.ttl
		var pop := clampf((k - 0.86) / 0.14, 0.0, 1.0)
		r *= 1.0 + pop * 0.7
		var a := (1.0 - pop) * clampf(b.life * 6.0, 0.0, 1.0)
		var c: Color = tint
		draw_circle(p, r, Color(c.r, c.g, c.b, 0.26 * a))
		draw_arc(p, r, 0.0, TAU, 18, Color(c.r * 0.5, c.g * 0.72, c.b * 0.58, 0.8 * a), 1.3, true)
		draw_circle(p + Vector2(-r * 0.3, -r * 0.34), r * 0.26, Color(0.86, 1.0, 0.88, 0.5 * a))

func _ready() -> void:
	fit_size()
