class_name StatusFxController
extends RefCounted
## 战斗单位的**状态特效控制器**（由 `InGame` 持有并每帧 `tick()`，不自己进场景树）。
##
## 职责边界：
## - 只读 `Battle` 的玩家状态栏与敌人状态栏，只往特效层里放/收节点；
## - 不写战斗数值、不碰输入、不暂停游戏、不接存档；
## - 持续状态（中毒 / 流血 / 燃烧 / 虚弱 / 属性增幅）**存在期间常驻循环**，状态消失即收起；
## - 回血是一次性特效：由 `InGame` 收到 `combat_number("heal","player")` 时调用 `play_heal()`；
## - 特效节点不挂到 `StandingSprite` 下，避免敌人受击反馈的位移/旋转/缩放带着状态特效一起抖。

const PLAYER_KEY := "player"
const ENEMY_KEY_PREFIX := "enemy_"

var _settings: StatusFxSettings
var _layer: Control
var _player: StandingSprite
var _enemies: Control
var _battle: Battle

## unit_key -> { status_id -> Node2D }
var _active: Dictionary = {}
var _heal_fx: Node2D
var _heal_remaining: float = 0.0


## 绑定配置与场景节点；会先清空旧特效。
func configure(settings: StatusFxSettings, layer: Control, player: StandingSprite,
		enemies: Control, battle: Battle) -> void:
	clear()
	_settings = settings
	_layer = layer
	_player = player
	_enemies = enemies
	_battle = battle


## 立即释放所有已创建的状态特效与回血特效。
func clear() -> void:
	for unit_key in _active.keys():
		var by_status: Dictionary = _active[unit_key]
		for status_id in by_status.keys():
			_free_node(by_status[status_id])
	_active.clear()
	_free_node(_heal_fx)
	_heal_fx = null
	_heal_remaining = 0.0


## 每帧调用：同步状态与位置/缩放，并推进回血特效计时。
func tick(delta: float) -> void:
	if _settings == null or _layer == null or not is_instance_valid(_layer):
		return
	if not _settings.enabled:
		if not _active.is_empty() or _heal_fx != null:
			clear()
		return
	if not _can_show():
		if not _active.is_empty() or _heal_fx != null:
			clear()
		return
	sync()
	_tick_heal(delta)


## 按当前战斗状态增删特效节点（可被测试直接调用）。
func sync() -> void:
	if _settings == null or _layer == null or not is_instance_valid(_layer):
		return
	if not _can_show():
		clear()
		return
	if _player == null or not is_instance_valid(_player):
		clear()
		return
	var desired_units: Dictionary = {}
	desired_units[PLAYER_KEY] = true
	_sync_unit(PLAYER_KEY, _player, _battle.player_status_bag)
	var enemy_count := _battle.enemy_states.size()
	for index in enemy_count:
		var enemy_state := _battle.enemy_states[index]
		var enemy := _enemy_node(index)
		var enemy_key := _enemy_key(index)
		if enemy_state == null or not enemy_state.is_alive() or enemy == null \
				or not enemy.visible:
			continue
		desired_units[enemy_key] = true
		_sync_unit(enemy_key, enemy, enemy_state.status_bag)
	# 敌人数量变少 / 战斗重建后，清掉已经不在场上的单位。
	for unit_key in _active.keys():
		if not desired_units.has(unit_key):
			_clear_unit(unit_key)


## 按 (玩家 / 敌人序号, 状态 id) 取当前特效节点；没有返回 null。
func effect_for(unit_key: String, status_id: String) -> Node2D:
	if not _active.has(unit_key):
		return null
	var node = (_active[unit_key] as Dictionary).get(status_id)
	if node != null and is_instance_valid(node):
		return node as Node2D
	return null


## 当前存在的状态特效数量（不含回血特效）。
func active_effect_count() -> int:
	var count := 0
	for unit_key in _active.keys():
		count += (_active[unit_key] as Dictionary).size()
	return count


## 当前回血特效节点；没有返回 null。
func heal_effect() -> Node2D:
	if _heal_fx != null and is_instance_valid(_heal_fx):
		return _heal_fx
	return null


## 播放一次玩家回血特效；重复触发会重启同一节点并重置计时。
func play_heal() -> void:
	if _settings == null or not _settings.enabled or _layer == null \
			or not is_instance_valid(_layer):
		return
	if not _can_show() or _player == null or not is_instance_valid(_player):
		return
	if _settings.heal_effect_script == null:
		push_warning("状态特效：未配置回血特效脚本")
		return
	if _heal_fx == null or not is_instance_valid(_heal_fx):
		_heal_fx = _create_effect(_settings.heal_effect_script, "PlayerHeal", {})
		if _heal_fx == null:
			return
	if _heal_fx.has_method("play"):
		_heal_fx.call("play")
	_heal_remaining = maxf(_settings.heal_duration, 0.05)
	_apply_transform(_heal_fx, _player, _settings.heal_anchor_mode,
		_settings.heal_scale_multiplier)


func _tick_heal(delta: float) -> void:
	if _heal_fx == null:
		_heal_remaining = 0.0
		return
	if not is_instance_valid(_heal_fx):
		_heal_fx = null
		_heal_remaining = 0.0
		return
	_heal_remaining -= delta
	if _heal_remaining > 0.0 and _player != null and is_instance_valid(_player):
		_apply_transform(_heal_fx, _player, _settings.heal_anchor_mode,
			_settings.heal_scale_multiplier)
		return
	_free_node(_heal_fx)
	_heal_fx = null
	_heal_remaining = 0.0


func _can_show() -> bool:
	if _battle == null:
		return false
	if _battle.phase == Battle.Phase.NOT_STARTED or _battle.phase == Battle.Phase.FINISHED:
		return false
	return true


func _sync_unit(unit_key: String, sprite: StandingSprite, status_bag: StatusBag) -> void:
	var desired: Dictionary = {}
	if status_bag != null and _settings != null:
		for binding in _settings.bindings:
			if binding == null or binding.status_id.is_empty():
				continue
			if binding.effect_script == null:
				push_warning("状态特效：状态 %s 没有特效脚本" % binding.status_id)
				continue
			if status_bag.value_of(binding.status_id) > 0:
				desired[binding.status_id] = binding
	var current: Dictionary = _active.get(unit_key, {})
	# 收起已经消失的状态。
	for status_id in current.keys():
		if desired.has(status_id):
			continue
		_free_node(current[status_id])
		current.erase(status_id)
	# 新增 / 刷新仍然存在的状态。
	for status_id in desired.keys():
		var binding: StatusFxBinding = desired[status_id]
		var node: Node2D = null
		if current.has(status_id) and is_instance_valid(current[status_id]):
			node = current[status_id] as Node2D
		else:
			node = _create_effect(binding.effect_script,
				_unit_node_name(unit_key, status_id), binding.parameter_overrides)
			if node == null:
				continue
			current[status_id] = node
		_apply_transform(node, sprite, binding.anchor_mode, binding.scale_multiplier)
	if current.is_empty():
		_active.erase(unit_key)
	else:
		_active[unit_key] = current


func _create_effect(effect_script: Script, node_name: String, overrides: Dictionary) -> Node2D:
	var node := effect_script.new() as Node2D
	if node == null:
		push_warning("状态特效：脚本不能实例化为 Node2D：%s" % str(effect_script))
		return null
	for key in overrides.keys():
		var property_name := String(key)
		if property_name in node:
			node.set(property_name, overrides[key])
		else:
			push_warning("状态特效：特效 %s 没有导出参数 %s" % [node_name, property_name])
	node.name = node_name
	if "auto_fit" in node:
		node.set("auto_fit", false)
	_layer.add_child(node)
	return node


func _apply_transform(node: Node2D, sprite: StandingSprite, anchor_mode: int,
		scale_multiplier: float) -> void:
	if node == null or not is_instance_valid(node) or sprite == null \
			or not is_instance_valid(sprite):
		return
	var shown_height := maxf(sprite.size.y, 0.0)
	var scale_value := _scale_for_height(shown_height, scale_multiplier)
	if "auto_fit" in node:
		node.set("auto_fit", false)
	if "effect_scale" in node:
		node.set("effect_scale", scale_value)
	if node.has_method("fit_size"):
		node.call("fit_size")
	else:
		node.scale = Vector2(scale_value, scale_value)
	node.position = _anchor_position(sprite, anchor_mode, shown_height)


func _scale_for_height(shown_height: float, scale_multiplier: float) -> float:
	var reference := maxf(_settings.reference_body_height, 1.0)
	var value := shown_height / reference * maxf(scale_multiplier, 0.01)
	return clampf(value, maxf(_settings.min_scale, 0.01),
		maxf(_settings.max_scale, maxf(_settings.min_scale, 0.01)))


func _anchor_position(sprite: StandingSprite, anchor_mode: int,
		shown_height: float) -> Vector2:
	var local: Vector2 = sprite.foot_center
	if is_instance_valid(_layer):
		local = _layer.get_global_transform().affine_inverse() * local
	if anchor_mode == StatusFxBinding.AnchorMode.BODY_CENTER:
		local.y -= shown_height * 0.5
	return local


func _enemy_node(index: int) -> StandingSprite:
	if _enemies == null or not is_instance_valid(_enemies):
		return null
	if index < 0 or index >= _enemies.get_child_count():
		return null
	return _enemies.get_child(index) as StandingSprite


func _enemy_key(index: int) -> String:
	return "%s%d" % [ENEMY_KEY_PREFIX, index]


func _unit_node_name(unit_key: String, status_id: String) -> String:
	var prefix := "Player"
	if unit_key != PLAYER_KEY:
		prefix = "Enemy%s" % unit_key.trim_prefix(ENEMY_KEY_PREFIX)
	return "%s%s" % [prefix, status_id.to_pascal_case()]


func _clear_unit(unit_key: String) -> void:
	if not _active.has(unit_key):
		return
	var by_status: Dictionary = _active[unit_key]
	for status_id in by_status.keys():
		_free_node(by_status[status_id])
	_active.erase(unit_key)


func _free_node(node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()