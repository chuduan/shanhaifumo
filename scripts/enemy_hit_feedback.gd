extends Node
class_name EnemyHitFeedback

## 小怪受击表现：**闪白 / 震动 / 后仰 / 压缩 / 命中停顿**，四种效果同时起跑、
## 各自按不同曲线衰减（决策见 `docs/bible/98_branch_decisions.md`）。
##
## 设计约束（改之前先读）：
## 1. **只动视觉**：不碰 `Battle` 的血量/护盾/意图/结算，动画结束把 position / rotation /
##    scale / 材质参数全部写回基准；
## 2. **不漂移**：每帧的属性都从「脚底中心」这个基准**重新算**（不是 `+=`），
##    连续命中只是把同一条时间轴重播一次，不会越打越偏；
## 3. **站位不变**：基准位置由 `StandingSprite.foot_center` 推出，和 `apply_layout()`
##    的算法完全一致，所以哪怕正在播动画也不会改掉敌人的实际站位；
## 4. **子节点不动**：血条 / 名称 / 状态图标 / 意图框都是敌人节点的子节点，
##    这里对它们做反向补偿（反向位移 + 反向旋转 + 反向缩放），所以本体在抖、UI 纹丝不动。
##
## 挂载方式：由 `InGame._create_enemy_nodes()` 给每个 `Enemy%d` 加一个本节点，
## 命中时由 `InGame._on_enemy_hit_visual()` 调用 `play_hit()`（战斗层的
## `enemy_hit_visual` 信号只发一次，闪白与灵炁粒子共用这一次）。
## **只给小怪用**：精英与领主的关卡不会调用（门控在 `InGame._hit_feedback_enabled()`）。

const SHADER_PATH := "res://assets/shaders/enemy_hit_flash.gdshader"

## 一次受击的完整时长（秒）。到点必然全部归位，与各效果的单独时长无关。
const TOTAL_DURATION := 0.32

## 由 `InGame` 注入的界面参数（数值集中在 data/in_game_settings.tres）。
var settings: InGameSettings

var _sprite: Control
var _material: ShaderMaterial
var _previous_material: Material
var _tween: Tween
var _playing: bool = false

## 基准：脚底中心落位算出来的位置（与 StandingSprite.apply_layout 一致）。
var _base_position: Vector2
var _pivot: Vector2
var _recoil_sign: float = 1.0
var _shake_pixels: float = 0.0
var _recoil_degrees: float = 0.0
var _squash_amount: float = 0.0
var _flash_strength: float = 1.0
var _flash_hold: float = 0.0
var _flash_decay: float = 0.0
## 子节点基准变换：control -> {position, rotation, scale}
var _child_bases: Dictionary = {}


func configure(in_game_settings: InGameSettings) -> void:
	settings = in_game_settings


## 播一次受击。`tier` 是攻击档位（"normal" / "heavy" / "combo" / "block"），
## 兼容旧的伤害数字类型（"damage" 等同普通档）。
## `recoil_sign` = +1 表示朝右后仰（敌人在玩家右侧时的默认方向）。
## `behavior` 只用来取**可选的**逐怪覆盖参数（-1 表示用全局值）。
func play_hit(tier: String, recoil_sign: float, behavior: EnemyBehavior = null) -> void:
	var sprite := get_parent() as Control
	if sprite == null or settings == null:
		return
	_sprite = sprite
	_recoil_sign = recoil_sign
	var is_block := tier == "block"
	var motion := 1.0
	if not is_block:
		if tier == "heavy":
			motion = settings.enemy_hit_heavy_multiplier
		elif tier == "combo":
			motion = settings.enemy_hit_combo_multiplier
	_shake_pixels = 0.0 if is_block else settings.enemy_hit_shake_pixels * motion
	_recoil_degrees = settings.enemy_hit_recoil_degrees * (0.5 if is_block else motion)
	_squash_amount = settings.enemy_hit_squash_amount * (0.6 if is_block else motion)
	_flash_strength = settings.enemy_hit_block_flash_strength if is_block \
		else settings.enemy_hit_flash_strength
	_flash_hold = settings.enemy_hit_stop_seconds
	_flash_decay = settings.enemy_hit_flash_duration
	if tier == "heavy":
		_flash_hold *= 1.5
		_flash_decay *= 1.3
	elif tier == "combo":
		_flash_hold *= 0.7
		_flash_decay *= 0.7
	if behavior != null:
		if behavior.hit_shake_pixels >= 0.0:
			_shake_pixels = behavior.hit_shake_pixels
		if behavior.hit_recoil_degrees >= 0.0:
			_recoil_degrees = behavior.hit_recoil_degrees
		if behavior.hit_squash_amount >= 0.0:
			_squash_amount = behavior.hit_squash_amount
	var flash_color := settings.enemy_hit_block_flash_color if is_block \
		else settings.enemy_hit_flash_color
	_ensure_material(sprite, flash_color)
	_capture_base(sprite)
	if not _playing:
		_capture_children(sprite)
	_playing = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_apply_elapsed, 0.0, TOTAL_DURATION, TOTAL_DURATION)
	_tween.tween_callback(_restore)


## 立刻取消动画并归位（换贴图、换形态、节点重建前调用）。
func reset() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	# 没在播时不要调 `_restore()`：基准位置只在 `play_hit()` 里捕获，
	# 提前归位会把立绘挪到 (0,0)（倒地换图时会走到这条路径）。
	if not _playing:
		return
	_restore()


func is_playing() -> bool:
	return _playing


# ---------------------------------------------------------------- 内部

func _ensure_material(sprite: Control, flash_color: Color) -> void:
	if _material == null:
		# StandingSprite 会提前挂好同一个 shader（待机动态与闪白共用），直接复用，
		# 这样受击不会把待机参数冲掉。
		var existing := sprite.material as ShaderMaterial
		if existing != null and existing.shader != null \
				and existing.shader.resource_path == SHADER_PATH:
			_material = existing
		else:
			var shader := load(SHADER_PATH) as Shader
			if shader == null:
				push_warning("受击闪白 shader 缺失：%s" % SHADER_PATH)
				return
			_material = ShaderMaterial.new()
			_material.shader = shader
			_previous_material = sprite.material
			sprite.material = _material
	_material.set_shader_parameter("flash_color", flash_color)
	_material.set_shader_parameter("flash_strength", 0.0)


## 基准位置永远从脚底中心推出来，**不读当前 position**——这样连续命中也不会把
## 上一帧的偏移当成新的基准。
func _capture_base(sprite: Control) -> void:
	var foot := Vector2.ZERO
	if sprite is StandingSprite:
		foot = (sprite as StandingSprite).foot_center
	else:
		foot = sprite.global_position + Vector2(sprite.size.x * 0.5, sprite.size.y)
	_base_position = (foot - Vector2(sprite.size.x * 0.5, sprite.size.y)).round()
	_pivot = Vector2(sprite.size.x * 0.5, sprite.size.y)
	sprite.pivot_offset = _pivot


func _capture_children(sprite: Control) -> void:
	_child_bases.clear()
	for child in sprite.get_children():
		if child is Control:
			var control := child as Control
			_child_bases[control] = {
				"position": control.position,
				"rotation": control.rotation,
				"scale": control.scale,
			}


func _apply_elapsed(elapsed: float) -> void:
	if _sprite == null or not is_instance_valid(_sprite) or settings == null:
		return
	if _material != null:
		_material.set_shader_parameter("flash_strength", _flash_at(elapsed))
	var shake := _shake_at(elapsed)
	var recoil := _recoil_at(elapsed)
	var squash := _squash_at(elapsed)
	_sprite.position = _base_position + Vector2(shake, 0.0)
	_sprite.rotation = deg_to_rad(_recoil_degrees * _recoil_sign * recoil)
	_sprite.scale = Vector2(1.0 + squash * 0.5, 1.0 - squash)
	_compensate_children()


## 闪白：命中瞬间满强度（= 命中停顿的视觉"定格"），保持 `enemy_hit_stop_seconds`
## 后线性衰减到 0。
func _flash_at(elapsed: float) -> float:
	var hold := _flash_hold
	var decay := _flash_decay
	if elapsed <= hold:
		return _flash_strength
	var left := elapsed - hold
	if decay <= 0.0 or left >= decay:
		return 0.0
	return _flash_strength * (1.0 - left / decay)


## 震动：左右来回、幅度随时间线性收敛，t=0 时偏移为 0（不会突然跳开）。
func _shake_at(elapsed: float) -> float:
	var duration := settings.enemy_hit_shake_duration
	if _shake_pixels <= 0.0 or duration <= 0.0 or elapsed >= duration:
		return 0.0
	var progress := elapsed / duration
	var wave := sin(progress * TAU * settings.enemy_hit_shake_cycles)
	return wave * _shake_pixels * (1.0 - progress)


## 后仰：先升到峰值再平滑回正（峰值角度在 `_recoil_degrees`）。
func _recoil_at(elapsed: float) -> float:
	var duration := settings.enemy_hit_recoil_duration
	var rise := minf(settings.enemy_hit_recoil_rise_seconds, duration)
	if _recoil_degrees <= 0.0 or duration <= 0.0 or elapsed >= duration:
		return 0.0
	if elapsed <= rise:
		return elapsed / rise
	return 1.0 - (elapsed - rise) / (duration - rise)


## 压缩：以脚底为轴纵向压扁、横向略撑，随后回正。
func _squash_at(elapsed: float) -> float:
	var duration := settings.enemy_hit_squash_duration
	var rise := minf(settings.enemy_hit_squash_rise_seconds, duration)
	if _squash_amount <= 0.0 or duration <= 0.0 or elapsed >= duration:
		return 0.0
	if elapsed <= rise:
		return _squash_amount * (elapsed / rise)
	return _squash_amount * (1.0 - (elapsed - rise) / (duration - rise))


## 反向补偿子节点：让血条/名称/状态图标/意图框在**屏幕上**完全不跟着动。
##
## 父节点对子节点局部点 x 的渲染位置是 `P + R * S * (x - P)`（P = pivot）；
## 要让子节点仍停在动画前的本地位置 b，就需要
## `x = P + S⁻¹ · R⁻¹ · (b + 基准位置 - 当前位置 - P)`：
## 先抵消父节点的位移（震动/上浮），再抵消旋转，最后抵消缩放。
## 子节点自身的 scale / rotation 也一并反向抵消。
func _compensate_children() -> void:
	if _sprite == null or not is_instance_valid(_sprite):
		return
	var sprite_scale := _sprite.scale
	if absf(sprite_scale.x) <= 0.001 or absf(sprite_scale.y) <= 0.001:
		return
	var inverse_rotation := -_sprite.rotation
	var position_shift: Vector2 = _base_position - _sprite.position
	for child in _child_bases.keys():
		var control := child as Control
		if control == null or not is_instance_valid(control):
			continue
		var base: Dictionary = _child_bases[child]
		var target: Vector2 = (base["position"] as Vector2) + position_shift
		var rotated: Vector2 = (target - _pivot).rotated(inverse_rotation)
		control.position = _pivot + rotated / sprite_scale
		control.rotation = float(base["rotation"]) + inverse_rotation
		control.scale = (base["scale"] as Vector2) / sprite_scale


func _restore() -> void:
	_playing = false
	if _material != null:
		_material.set_shader_parameter("flash_strength", 0.0)
	if _sprite == null or not is_instance_valid(_sprite):
		return
	_sprite.position = _base_position
	_sprite.rotation = 0.0
	_sprite.scale = Vector2.ONE
	for child in _child_bases.keys():
		var control := child as Control
		if control == null or not is_instance_valid(control):
			continue
		var base: Dictionary = _child_bases[child]
		control.position = base["position"]
		control.rotation = float(base["rotation"])
		control.scale = base["scale"]