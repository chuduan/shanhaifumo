class_name PollutionOrb
extends Control

## 污染值灵核：把「污染 0–100」显示成一颗被侵蚀的青玉灵珠。
##
## 一个 shader 画完玉壳/灵炁/污染场/裂纹/封印环，四组 CPUParticles2D 补
## 流动感与崩坏碎片。数值是**连续**驱动的，没有切图。
## 参数全部来自 `PollutionOrbSettings`，本脚本不写死颜色与时长。

const SHADER_PATH := "res://assets/shaders/pollution_orb.gdshader"

var _settings: PollutionOrbSettings
var _material: ShaderMaterial
var _orb_rect: ColorRect
var _jade_particles: CPUParticles2D
var _corruption_particles: CPUParticles2D
var _seal_particles: CPUParticles2D
var _collapse_particles: CPUParticles2D

var _target := 0.0
var _corruption := 0.0
var _collapse_elapsed := -1.0
var _burst_played := false


func setup(settings: PollutionOrbSettings) -> void:
	_settings = settings
	if _settings == null:
		push_warning("PollutionOrb.setup() 收到空资源，灵核将不显示。")
		return
	custom_minimum_size = _settings.orb_size
	size = _settings.orb_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_visuals()


## 设置当前污染值；只要跨过上限那一下，就播一次崩坏。
func set_pollution(value: float, max_value: float) -> void:
	var previous := _target
	_target = clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
	if _target >= 1.0 and previous < 1.0 and not _burst_played:
		_play_collapse()
	if _target < 1.0:
		_burst_played = false


## 立即把显示状态设成给定比例（测试与读档用，跳过平滑）。
func snap_to(value: float, max_value: float) -> void:
	set_pollution(value, max_value)
	_corruption = _target
	_apply_corruption()


## 清空到 0（新的一局 / 离开战斗）。
func reset() -> void:
	_target = 0.0
	_corruption = 0.0
	_collapse_elapsed = -1.0
	_burst_played = false
	_apply_corruption()


func get_corruption_ratio() -> float:
	return _corruption


func is_collapsing() -> bool:
	var duration := _collapse_duration()
	return duration > 0.0 and _collapse_elapsed >= 0.0 and _collapse_elapsed < duration


func _collapse_duration() -> float:
	return _settings.collapse_duration if _settings != null else 0.0


func _build_visuals() -> void:
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER_PATH) as Shader
	_apply_settings_uniforms()

	_orb_rect = ColorRect.new()
	_orb_rect.name = "Orb"
	_orb_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_orb_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_orb_rect.material = _material
	add_child(_orb_rect)

	_jade_particles = _make_particles(
		"JadeParticles",
		_settings.jade_particle_color,
		_settings.jade_particle_amount,
		_settings.jade_particle_speed,
		2.4,
		Vector2(0, -1),
		42.0,
		Vector2(0, -6),
		Vector2(_settings.orb_size.x * 0.22, _settings.orb_size.y * 0.22),
		false,
		_settings.orb_size.x * 0.045
	)
	_corruption_particles = _make_particles(
		"CorruptionParticles",
		_settings.corruption_particle_color,
		_settings.corruption_particle_amount,
		_settings.corruption_particle_speed,
		1.6,
		Vector2(-0.6, 0.8),
		70.0,
		Vector2(6, 10),
		Vector2(_settings.orb_size.x * 0.3, _settings.orb_size.y * 0.3),
		false,
		_settings.orb_size.x * 0.05
	)
	_seal_particles = _make_particles(
		"SealParticles",
		_settings.seal_particle_color,
		_settings.seal_particle_amount,
		_settings.seal_particle_speed,
		2.8,
		Vector2(0, -1),
		360.0,
		Vector2.ZERO,
		Vector2(_settings.orb_size.x * 0.36, _settings.orb_size.y * 0.36),
		false,
		_settings.orb_size.x * 0.035
	)
	_collapse_particles = _make_particles(
		"CollapseParticles",
		_settings.collapse_particle_color,
		_settings.collapse_particle_amount,
		_settings.collapse_particle_speed,
		0.55,
		Vector2(1, 0),
		180.0,
		Vector2.ZERO,
		Vector2(2, 2),
		true,
		_settings.collapse_particle_size
	)
	_collapse_particles.emitting = false

	_apply_corruption()


func _apply_settings_uniforms() -> void:
	_material.set_shader_parameter("flow_speed", _settings.flow_speed)
	_material.set_shader_parameter("halo_strength", _settings.halo_strength)
	_material.set_shader_parameter("orb_radius", _settings.orb_radius)
	_material.set_shader_parameter("seal_segments", _settings.seal_segments)
	_material.set_shader_parameter("jade_deep", _settings.jade_deep)
	_material.set_shader_parameter("jade_mid", _settings.jade_mid)
	_material.set_shader_parameter("jade_light", _settings.jade_light)
	_material.set_shader_parameter("jade_hi", _settings.jade_hi)
	_material.set_shader_parameter("core_color", _settings.core_color)
	_material.set_shader_parameter("cor_dark", _settings.cor_dark)
	_material.set_shader_parameter("cor_mid", _settings.cor_mid)
	_material.set_shader_parameter("cor_hot", _settings.cor_hot)
	_material.set_shader_parameter("seal_color", _settings.seal_color)


func _make_particles(
	node_name: String,
	color: Color,
	amount: int,
	speed: float,
	lifetime: float,
	direction: Vector2,
	spread_degrees: float,
	gravity: Vector2,
	emission_radius: Vector2,
	one_shot: bool,
	particle_size: float
) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.name = node_name
	particles.texture = _settings.particle_texture
	particles.amount = maxi(amount, 1)
	particles.lifetime = maxf(lifetime, 0.1)
	particles.one_shot = one_shot
	particles.explosiveness = 1.0 if one_shot else 0.55
	particles.randomness = 0.6
	particles.local_coords = true
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = maxf(emission_radius.x, 1.0)
	particles.direction = direction
	particles.spread = spread_degrees
	particles.gravity = gravity
	particles.initial_velocity_min = speed * 0.35
	particles.initial_velocity_max = speed
	# CPUParticles2D 的 scale_amount 是**贴图尺寸的倍数**，不是像素：
	# 先按「想要的像素大小 / 贴图宽度」换算，否则一颗 64px 的柔光点会被放大成一片白。
	var texture_width := 64.0
	if _settings.particle_texture != null:
		texture_width = float(maxi(_settings.particle_texture.get_width(), 1))
	var scale_factor := particle_size / texture_width
	particles.scale_amount_min = scale_factor * 0.6
	particles.scale_amount_max = scale_factor
	particles.color = color
	particles.position = _settings.orb_size * 0.5
	particles.z_index = 1

	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	particles.material = additive
	add_child(particles)
	return particles


func _process(delta: float) -> void:
	if _settings == null:
		return

	var speed := _settings.corruption_lerp_speed
	_corruption = move_toward(_corruption, _target, maxf(speed, 0.1) * delta)
	_apply_corruption()
	_update_collapse(delta)


func _apply_corruption() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("corruption", _corruption)
	_material.set_shader_parameter("seal_strength", clampf(1.0 - _corruption * 0.75, 0.0, 1.0))
	_material.set_shader_parameter("crack_strength", smoothstep(0.35, 1.0, _corruption))
	if _jade_particles != null:
		_jade_particles.modulate.a = clampf(1.0 - _corruption * 0.7, 0.0, 1.0)
	if _corruption_particles != null:
		_corruption_particles.modulate.a = _corruption
	if _seal_particles != null:
		_seal_particles.modulate.a = clampf(1.0 - _corruption * 0.9, 0.0, 1.0)


func _update_collapse(delta: float) -> void:
	if _collapse_elapsed < 0.0:
		return
	var duration := _collapse_duration()
	_collapse_elapsed += delta
	if duration <= 0.0:
		_collapse_elapsed = -1.0
		_material.set_shader_parameter("collapse", 0.0)
		return
	if _collapse_elapsed >= duration:
		_collapse_elapsed = -1.0
		_material.set_shader_parameter("collapse", 0.0)
		return
	_material.set_shader_parameter("collapse", _collapse_elapsed / duration)


func _play_collapse() -> void:
	_burst_played = true
	if _collapse_particles != null:
		_collapse_particles.restart()
		_collapse_particles.emitting = true
	if _collapse_duration() <= 0.0:
		return
	_collapse_elapsed = 0.0
	_material.set_shader_parameter("collapse", 0.0)
