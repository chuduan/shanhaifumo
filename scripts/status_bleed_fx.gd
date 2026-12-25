extends StatusFxNode
## 状态特效 · 流血：血珠从伤口位置滴落、落地留下渐隐血点
## 伤口用贴图（art/wound.png），血珠仍为代码绘制

@export var drop_color := Color(0.62, 0.05, 0.07, 1.0)
## 血珠 / 高光 / 落地血点半径（像素，基准身高 150 时；小怪还会按身高整体缩放）
@export var drop_radius := 4.0
@export var drop_highlight_radius := 1.1
@export var pool_radius := 4.5
## 伤口图案默认关闭（纯代码画的撕裂口不够像伤口）；需要时置 true
@export var show_wound := true
@export var rate := 0.3          # 每秒滴数
@export var gravity := 480.0
@export var origin_height := -110.0
@export var spread := 26.0
## 伤口贴图；留空时若 assets/textures/effects/status/wound.png 存在则自动加载
@export var wound_tex: Texture2D
## 伤口显示宽度（像素）
@export var wound_width := 58.0
const WOUND_TEXTURE_PATH := "res://assets/textures/effects/status/wound.png"

var _drops: Array[Dictionary] = []
var _acc := 0.0
var _t := 0.0
var _wound: Node2D
var _wimg: Image
var _wdim := Vector2(58.0, 56.0)


func _ready() -> void:
	fit_size()
	_wound = Node2D.new()
	_wound.position = Vector2(0, origin_height)
	_wound.visible = show_wound
	add_child(_wound)
	if wound_tex == null and ResourceLoader.exists(WOUND_TEXTURE_PATH):
		var t = load(WOUND_TEXTURE_PATH)
		if t is Texture2D:
			wound_tex = t
	if wound_tex != null:
		var sp := Sprite2D.new()
		sp.texture = wound_tex
		var tex_w := float(wound_tex.get_width())
		var tex_h := float(wound_tex.get_height())
		var sc: float = wound_width / maxf(tex_w, 1.0)
		sp.self_modulate = Color(1.18, 1.06, 1.06, 1.0)
		_wdim = Vector2(wound_width, wound_width * float(tex_h) / maxf(tex_w, 1.0))
		_wimg = wound_tex.get_image()
		sp.scale = Vector2(sc, sc)
		_wound.add_child(sp)


func _process(delta: float) -> void:
	_t += delta
	_acc += delta * rate
	while _acc >= 1.0:
		_acc -= 1.0
		_spawn()
	for d in _drops:
		d.pos.y += d.vy * delta
		d.vy += gravity * delta
		d.life += delta
	queue_redraw()
	while _pool.size() > 24:
		_pool.remove_at(0)
	for i in range(_drops.size() - 1, -1, -1):
		var d: Dictionary = _drops[i]
		if d.pos.y > 4.0:
			# 落地即消失，不留血点
			_drops.remove_at(i)


var _pool: Array[Vector2] = []


func _spawn() -> void:
	var p := _random_wound_point()
	_drops.append({
		"pos": p,
		"vy": randf_range(-4.0, 8.0),
		"life": 0.0,
	})


## 在伤口贴图上按 alpha 随机取一个点，血就从伤口的不同位置渗出
func _random_wound_point() -> Vector2:
	var origin := Vector2(0.0, origin_height)
	if _wimg == null:
		return origin + Vector2(randf_range(-spread, spread) * 0.4, randf_range(-6.0, 6.0))
	var iw := _wimg.get_width()
	var ih := _wimg.get_height()
	# 沿伤口横向随机取一列，再自下往上找第一块有肉的地方 → 血从下缘渗出
	for k in 20:
		var u := randf_range(0.08, 0.92)
		var px := clampi(int(u * iw), 0, iw - 1)
		for y in range(ih - 1, int(ih * 0.45), -1):
			if _wimg.get_pixel(px, y).a > 0.55:
				var v := float(y) / float(ih)
				return origin + Vector2((u - 0.5) * _wdim.x, (v - 0.5) * _wdim.y)
	return origin + Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0))


func _draw() -> void:
	# 地上的血点
	for p in _pool:
		draw_circle(Vector2(p.x, 0), pool_radius, Color(drop_color.r, drop_color.g, drop_color.b, 0.5))
	# 飞行中的血珠
	for d in _drops:
		var p: Vector2 = d.pos
		var stretch := clampf(d.vy / 900.0, 0.0, 1.6)
		draw_set_transform(p, 0.0, Vector2(1.0, 1.0 + stretch))
		draw_circle(Vector2.ZERO, drop_radius, drop_color)
		draw_circle(Vector2(0, -1.2 * drop_highlight_radius / 1.1), drop_highlight_radius,
			Color(1.0, 0.42, 0.36, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
