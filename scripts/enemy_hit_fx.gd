class_name EnemyHitFx
extends Node
## 单个敌人的**受击灵炁特效控制器**（每敌最多一个，由 `InGame` 持有）。
##
## 职责边界：
## - 只负责「往特效层里放节点 + 播完清理」，不读战斗数据、不改任何数值；
## - 与 `EnemyHitFeedback`（闪白/震动/后仰/压缩）完全独立：粒子不阻塞即时反馈；
## - 每次命中是一「组」，同组节点在 `lifetime` 后统一释放；超过并发上限清最旧一组；
## - 敌人死亡/重建/退出战斗时由 `InGame` 调 `clear()` 或 `mark_dying()`，
##   `mark_dying()` 只停新组、让已发射粒子自然播完再释放控制器。

const BASE_RADIUS := 64.0
const RIBBON_SHADER_PATH := "res://assets/shaders/hit_ribbon_flow.gdshader"

var _settings: EnemyHitFxSettings
var _back_layer: Control
var _front_layer: Control
var _ribbon_shader: Shader
var _groups: Array = []
var _dying := false


func configure(settings: EnemyHitFxSettings, back_layer: Control, front_layer: Control) -> void:
	_settings = settings
	_back_layer = back_layer
	_front_layer = front_layer
	_ribbon_shader = load(RIBBON_SHADER_PATH) as Shader


func is_active() -> bool:
	return _settings != null and _settings.enabled and not _dying \
		and is_instance_valid(_back_layer) and is_instance_valid(_front_layer)


func group_count() -> int:
	return _groups.size()


## 敌人死亡：不再接受新组，已发射的粒子播完后自动释放控制器。
func mark_dying() -> void:
	_dying = true
	_maybe_retire()


## 立即清空所有特效组（重建敌人 / 退出战斗时用）。
func clear() -> void:
	for group in _groups.duplicate():
		_free_group(group)
	_groups.clear()


## 播一组受击特效。
## `point` 为特效层局部坐标，`direction` 为灵炁喷出方向（通常是「背离玩家」）。
func play(point: Vector2, direction: Vector2, tier: EnemyHitFxTier) -> void:
	if not is_active() or tier == null or tier.lifetime <= 0.0:
		return
	while _groups.size() >= maxi(_settings.max_groups_per_enemy, 1):
		_free_group(_groups.pop_front())
	var nodes: Array[Node] = []
	var dir := direction.normalized() if direction.length() > 0.001 else Vector2.RIGHT
	if not tier.shield_only:
		_spawn_ribbons(nodes, point, dir, tier)
		_spawn_filaments(nodes, point, dir, tier)
	_spawn_dust(nodes, point, dir, tier)
	_spawn_orbs(nodes, point, dir, tier)
	_spawn_shockwave(nodes, point, tier)
	_groups.append(nodes)
	var timer := get_tree().create_timer(tier.lifetime + 0.2, false)
	timer.timeout.connect(_on_group_expired.bind(nodes))


func _on_group_expired(nodes: Array) -> void:
	if not is_instance_valid(self):
		return
	_free_group(nodes)
	_maybe_retire()


func _free_group(nodes: Array) -> void:
	for node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	_groups.erase(nodes)


func _maybe_retire() -> void:
	if _dying and _groups.is_empty() and is_instance_valid(self):
		queue_free()


# ---------------------------------------------------------------- 元素

func _spawn_ribbons(nodes: Array[Node], point: Vector2, dir: Vector2, tier: EnemyHitFxTier) -> void:
	var textures: Array[Texture2D] = _settings.ribbon_textures
	if textures.is_empty():
		return
	for i in tier.ribbon_count:
		var sprite := Sprite2D.new()
		sprite.texture = textures[i % textures.size()]
		var angle: float = dir.angle() + deg_to_rad(randf_range(-26.0, 26.0))
		sprite.rotation = angle
		sprite.position = point + Vector2.RIGHT.rotated(angle) * randf_range(0.0, 10.0)
		sprite.scale = Vector2.ONE * 0.26 * tier.scale
		_apply_alpha_peak(sprite, _settings.ribbon_tint, randf_range(0.4, 0.6))
		sprite.material = _ribbon_material(randf_range(0.0, 6.28))
		_back_layer.add_child(sprite)
		nodes.append(sprite)
		var life: float = tier.lifetime * randf_range(0.75, 1.0)
		var travel: Vector2 = Vector2.RIGHT.rotated(angle) * tier.radius * randf_range(0.6, 1.0)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "position", sprite.position + travel, life)
		tween.tween_property(sprite, "rotation",
			angle + deg_to_rad(randf_range(-18.0, 18.0)), life)
		tween.tween_property(sprite, "scale",
			Vector2.ONE * randf_range(0.45, 0.62) * tier.scale, life)
		tween.tween_property(sprite, "modulate:a", 0.0, life * 0.75).set_delay(life * 0.25)


func _spawn_filaments(nodes: Array[Node], point: Vector2, dir: Vector2, tier: EnemyHitFxTier) -> void:
	var textures: Array[Texture2D] = _settings.filament_textures
	if textures.is_empty():
		return
	for i in tier.filament_count:
		var sprite := Sprite2D.new()
		sprite.texture = textures[i % textures.size()]
		var angle: float = dir.angle() + deg_to_rad(randf_range(-40.0, 40.0))
		sprite.rotation = angle
		sprite.position = point + Vector2.RIGHT.rotated(angle) * randf_range(0.0, 16.0)
		sprite.scale = Vector2(0.30, 0.17) * tier.scale
		_apply_alpha_peak(sprite, _settings.filament_tint, randf_range(0.45, 0.65))
		sprite.material = _additive_material()
		_front_layer.add_child(sprite)
		nodes.append(sprite)
		var life: float = tier.lifetime * randf_range(0.55, 0.85)
		var travel: Vector2 = Vector2.RIGHT.rotated(angle) * tier.radius * randf_range(0.9, 1.25)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "position", sprite.position + travel, life)
		tween.tween_property(sprite, "modulate:a", 0.0, life * 0.7).set_delay(life * 0.3)


func _spawn_dust(nodes: Array[Node], point: Vector2, dir: Vector2, tier: EnemyHitFxTier) -> void:
	var textures: Array[Texture2D] = _settings.dust_textures
	if textures.is_empty() or tier.dust_amount <= 0:
		return
	var particles := CPUParticles2D.new()
	particles.texture = textures[randi() % textures.size()]
	particles.position = point
	particles.amount = tier.dust_amount
	particles.one_shot = true
	particles.explosiveness = 0.85
	particles.lifetime = maxf(tier.lifetime * 0.8, 0.1)
	particles.preprocess = 0.0
	particles.emitting = false
	particles.direction = dir
	particles.spread = 180.0
	particles.gravity = Vector2(0.0, -30.0)
	particles.initial_velocity_min = 40.0 * tier.speed
	particles.initial_velocity_max = 130.0 * tier.speed
	particles.damping_min = 30.0
	particles.damping_max = 70.0
	particles.scale_amount_min = 0.10 * tier.scale
	particles.scale_amount_max = 0.26 * tier.scale
	var dust_color: Color = _settings.dust_tint
	dust_color.a *= 0.75
	particles.color = dust_color
	particles.material = _additive_material()
	_back_layer.add_child(particles)
	particles.emitting = true
	nodes.append(particles)


func _spawn_orbs(nodes: Array[Node], point: Vector2, dir: Vector2, tier: EnemyHitFxTier) -> void:
	var textures: Array[Texture2D] = _settings.orb_textures
	if textures.is_empty() or tier.orb_count <= 0:
		return
	for i in tier.orb_count:
		var sprite := Sprite2D.new()
		sprite.texture = textures[i % textures.size()]
		var angle: float = dir.angle() + randf_range(-0.9, 0.9)
		sprite.position = point + Vector2.RIGHT.rotated(angle) * randf_range(4.0, 18.0)
		sprite.scale = Vector2.ONE * 0.12 * tier.scale
		_apply_alpha_peak(sprite, _settings.orb_tint, randf_range(0.5, 0.7))
		sprite.material = _additive_material()
		_front_layer.add_child(sprite)
		nodes.append(sprite)
		var life: float = tier.lifetime * randf_range(0.6, 0.9)
		var travel: Vector2 = Vector2.RIGHT.rotated(angle) * tier.radius * randf_range(0.5, 0.9)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "position", sprite.position + travel, life)
		tween.tween_property(sprite, "scale", Vector2.ONE * 0.26 * tier.scale, life)
		tween.tween_property(sprite, "modulate:a", 0.0, life * 0.65).set_delay(life * 0.35)


func _spawn_shockwave(nodes: Array[Node], point: Vector2, tier: EnemyHitFxTier) -> void:
	if _settings.shockwave_texture == null or tier.shockwave_count <= 0:
		return
	var tint: Color = _settings.block_tint if tier.shield_only else _settings.shockwave_tint
	for i in tier.shockwave_count:
		var sprite := Sprite2D.new()
		sprite.texture = _settings.shockwave_texture
		sprite.position = point
		sprite.scale = Vector2.ONE * 0.10 * tier.scale
		_apply_alpha_peak(sprite, tint, 0.6)
		sprite.material = _additive_material()
		_front_layer.add_child(sprite)
		nodes.append(sprite)
		var life: float = tier.lifetime * (0.45 if tier.shield_only else 0.6)
		var final_scale: float = (tier.radius / BASE_RADIUS) * 1.0 * tier.scale
		if tier.shield_only:
			final_scale *= 0.7
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "scale", Vector2.ONE * final_scale, life)
		tween.tween_property(sprite, "modulate:a", 0.0, life * 0.6).set_delay(life * 0.4)


# ---------------------------------------------------------------- 小工具

## 起点就是最高亮度，只做淡出——避免淡入造成「先亮后暗再消失」的观感断层。
func _apply_alpha_peak(sprite: Sprite2D, tint: Color, peak: float) -> void:
	sprite.modulate = Color(tint.r, tint.g, tint.b, peak)


func _additive_material() -> CanvasItemMaterial:
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return material


func _ribbon_material(phase: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	if _ribbon_shader != null:
		material.shader = _ribbon_shader
		material.set_shader_parameter("tint", _settings.ribbon_tint)
		material.set_shader_parameter("phase", phase)
	return material
