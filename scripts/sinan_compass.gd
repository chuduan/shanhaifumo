class_name SinanCompass
extends Control

## 司南（污染值图标）：司南圆盘 + 司南柄（决策 #308）。
##
## - 圆盘镂空处画白底；局内按污染比例把柄扫过的扇区涂黑（角度 = 360° × 污染 / 上限）。
## - 局外（角色选择等）不扫黑，柄缓慢自转（`auto_spin_enabled`）。
## - 贴图与颜色、比例全部来自 `SinanCompassSettings`，本脚本不写死数值。

@export var sinan_settings: SinanCompassSettings

## 当前污染比例（0..1），决定柄的角度与黑色扫过扇区。
var _ratio: float = 0.0
## 是否显示黑色扫过扇区（局内为 true）。
var _sweep_enabled: bool = true
## 是否缓慢自转（局外为 true）。
var _auto_spin_enabled: bool = false
## 自转累计角度（度）。
var _spin_degrees: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)


## 设置配置资源（可选；不设时使用控件自己的 `sinan_settings`）。
func setup(settings: SinanCompassSettings) -> void:
	sinan_settings = settings
	queue_redraw()


## 局内：按当前污染值 / 上限更新角度与黑色扫过扇区。
func set_pollution(current: int, max_value: int) -> void:
	_ratio = clampf(float(current) / float(max_value), 0.0, 1.0) if max_value > 0 else 0.0
	_sweep_enabled = true
	queue_redraw()


## 直接设置比例（测试用）。
func set_ratio(ratio: float) -> void:
	_ratio = clampf(ratio, 0.0, 1.0)
	queue_redraw()


## 设置是否显示扫过扇区（局外关掉）。
func set_sweep_enabled(enabled: bool) -> void:
	_sweep_enabled = enabled
	queue_redraw()


## 开启 / 关闭缓慢自转（局外开启）。
func set_auto_spin(enabled: bool) -> void:
	_auto_spin_enabled = enabled
	set_process(enabled)
	queue_redraw()


func is_auto_spinning() -> bool:
	return _auto_spin_enabled


## 当前柄的角度（度；0 = 向右，顺时针为正）。
func handle_angle_degrees() -> float:
	if sinan_settings == null:
		return 0.0
	var base := sinan_settings.handle_base_angle_degrees
	if _auto_spin_enabled:
		return base + _spin_degrees
	return base + 360.0 * _ratio


## 当前柄的朝向（0 = 向右，顺时针为正，弧度）。
func handle_angle_radians() -> float:
	return deg_to_rad(handle_angle_degrees())


func get_ratio() -> float:
	return _ratio


func _process(delta: float) -> void:
	if not _auto_spin_enabled or sinan_settings == null:
		return
	_spin_degrees = fmod(_spin_degrees + sinan_settings.auto_spin_degrees_per_second * delta, 360.0)
	queue_redraw()


func _draw() -> void:
	if sinan_settings == null:
		return
	var half := minf(size.x, size.y) * 0.5
	if half <= 0.0:
		return
	var center := size * 0.5
	var hollow_radius := half * sinan_settings.hollow_outer_ratio

	# 镂空部分：白底。
	draw_circle(center, hollow_radius, sinan_settings.hollow_color)

	# 扫过部分：从基准角顺时针扫到当前角，涂黑。
	if _sweep_enabled and _ratio > 0.0 and sinan_settings.swept_color.a > 0.0:
		_draw_swept_sector(center, hollow_radius, sinan_settings.swept_color)

	# 圆盘（镂空是透明的，外圈/中心盘是贴图）。
	if sinan_settings.disc_texture != null:
		draw_texture_rect(sinan_settings.disc_texture,
			Rect2(center - Vector2(half, half), Vector2(half, half) * 2.0), false)

	# 司南柄：以圆心为轴旋转。
	if sinan_settings.handle_texture != null:
		draw_set_transform(center, handle_angle_radians(), Vector2.ONE)
		draw_texture_rect(sinan_settings.handle_texture,
			Rect2(-Vector2(half, half), Vector2(half, half) * 2.0), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_swept_sector(center: Vector2, radius: float, color: Color) -> void:
	var start := deg_to_rad(sinan_settings.handle_base_angle_degrees)
	var sweep := deg_to_rad(360.0 * _ratio)
	var steps := maxi(8, int(ceil(360.0 * _ratio / 4.0)))
	var points := PackedVector2Array()
	points.append(center)
	for index in steps + 1:
		var angle := start + sweep * float(index) / float(steps)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(points, color)
