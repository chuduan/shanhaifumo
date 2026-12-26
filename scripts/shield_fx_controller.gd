class_name ShieldFxController
extends RefCounted
## 战斗单位的**护盾特效控制器**（由 `InGame` 持有并每帧 `tick()`，不自己进场景树）。
##
## 职责边界：
## - 只读 `Battle.player_shield` 与每个 `BattleEnemyState.shield`，只往特效层里放/收节点；
## - 不写战斗数值、不碰输入、不暂停游戏、不接存档；
## - 护盾存在期间常驻，护盾归零后播放收盾淡出再释放；
## - 特效节点挂在独立层里，不挂到 `StandingSprite` 下，避免受击反馈带着护盾一起抖。

const PLAYER_KEY := "player"
const ENEMY_KEY_PREFIX := "enemy_"
## 罩住身体的圆壳样式；其余样式是立在身前的侧视护盾。
const SHELL_STYLES: Array[String] = ["white", "gold", "purple"]

var _settings: ShieldFxSettings
var _layer: Control
var _player: StandingSprite
var _enemies: Control
var _battle: Battle
## unit_key -> { "node": Node2D, "style": String, "hide_left": float }
var _active: Dictionary = {}
var _warned_styles: Dictionary = {}


## 绑定配置与场景节点；会先清空旧特效。
func configure(settings: ShieldFxSettings, layer: Control, player: StandingSprite,
		enemies: Control, battle: Battle) -> void:
	clear()
	_settings = settings
	_layer = layer
	_player = player
	_enemies = enemies
	_battle = battle


## 立即释放所有已创建的护盾特效。
func clear() -> void:
	for unit_key in _active.keys():
		_free_node(_active[unit_key].get("node"))
	_active.clear()


## 每帧调用：推进收盾淡出，并按当前护盾值同步节点。
func tick(delta: float) -> void:
	if _settings == null or _layer == null or not is_instance_valid(_layer):
		return
	if not _settings.enabled or not _can_show():
		if not _active.is_empty():
			clear()
		return
	if _player == null or not is_instance_valid(_player):
		clear()
		return
	_advance_fade(delta)
	sync()


## 按当前护盾状态增删/刷新特效节点（可被测试直接调用）。
func sync() -> void:
	if _settings == null or _layer == null or not is_instance_valid(_layer):
		return
	if not _settings.enabled or not _can_show():
		clear()
		return
	if _player == null or not is_instance_valid(_player):
		clear()
		return
	var desired: Dictionary = {}
	if _battle.player_shield > 0:
		desired[PLAYER_KEY] = {
			"sprite": _player,
			"style": _player_style(),
		}
	var enemy_count := _battle.enemy_states.size()
	for index in enemy_count:
		var enemy_state := _battle.enemy_states[index]
		var enemy := _enemy_node(index)
		if enemy_state == null or not enemy_state.is_alive() or enemy == null \
				or not enemy.visible:
			continue
		if enemy_state.shield > 0:
			desired[_enemy_key(index)] = {
				"sprite": enemy,
				"style": _settings.enemy_style,
			}
	for unit_key in desired.keys():
		var entry: Dictionary = desired[unit_key]
		_sync_present(unit_key, entry["sprite"] as StandingSprite, String(entry["style"]))
	for unit_key in _active.keys():
		if not desired.has(unit_key):
			_begin_hide(unit_key)


## 当前单位挂着的护盾样式；没有返回空串。
func active_style_for(unit_key: String) -> String:
	if not _active.has(unit_key):
		return ""
	return String(_active[unit_key].get("style", ""))


## 当前单位挂着的护盾节点；没有返回 null。
func effect_for(unit_key: String) -> Node2D:
	if not _active.has(unit_key):
		return null
	var node = _active[unit_key].get("node")
	if node != null and is_instance_valid(node):
		return node as Node2D
	return null


## 当前存在的护盾特效数量。
func active_effect_count() -> int:
	return _active.size()


## 玩家护盾受击反馈（只有玩家当前挂着护盾时生效）。
func hit_player(strength: float = 1.0) -> void:
	_hit(PLAYER_KEY, strength)


## 敌人护盾受击反馈（只有该敌人当前挂着护盾时生效）。
func hit_enemy(index: int, strength: float = 1.0) -> void:
	_hit(_enemy_key(index), strength)


func _hit(unit_key: String, strength: float) -> void:
	if not _active.has(unit_key):
		return
	var node := effect_for(unit_key)
	if node == null:
		return
	if node.has_method("hit"):
		node.call("hit", clampf(strength, 0.6, 1.6))


func _sync_present(unit_key: String, sprite: StandingSprite, style: String) -> void:
	if sprite == null or not is_instance_valid(sprite):
		return
	var current = _active.get(unit_key)
	if current != null:
		var existing_node = current.get("node")
		if not is_instance_valid(existing_node) or String(current.get("style", "")) != style:
			_free_node(existing_node)
			_active.erase(unit_key)
			current = null
		else:
			if float(current.get("hide_left", 0.0)) > 0.0:
				current["hide_left"] = 0.0
				var revived := existing_node as Node2D
				if revived != null and revived.has_method("activate"):
					revived.call("activate")
			_apply_transform(existing_node as Node2D, sprite, style)
			return
	var node := _create_node(unit_key, style, sprite)
	if node == null:
		return
	_active[unit_key] = {
		"node": node,
		"style": style,
		"hide_left": 0.0,
	}
	_apply_transform(node, sprite, style)


func _create_node(unit_key: String, style: String, sprite: StandingSprite) -> Node2D:
	var scene := _settings.scene_for_style(style)
	if scene == null:
		if not _warned_styles.has(style):
			_warned_styles[style] = true
			push_warning("护盾特效：未配置样式 %s 的场景" % style)
		return null
	var node := scene.instantiate() as Node2D
	if node == null:
		push_warning("护盾特效：样式 %s 的场景不能实例化为 Node2D" % style)
		return null
	node.name = _node_name(unit_key)
	_apply_visual(node, style, sprite)
	_layer.add_child(node)
	if node.has_method("activate"):
		node.call("activate")
	return node


func _node_name(unit_key: String) -> String:
	var prefix := "Player"
	if unit_key != PLAYER_KEY:
		prefix = "Enemy%s" % unit_key.trim_prefix(ENEMY_KEY_PREFIX)
	return "%sShield" % prefix


func _apply_visual(node: Node2D, style: String, sprite: StandingSprite) -> void:
	if node == null or not is_instance_valid(node):
		return
	var shown_height := maxf(sprite.size.y, 0.0)
	if style in SHELL_STYLES:
		if "width_px" in node:
			node.set("width_px", shown_height * _settings.shell_width_ratio)
		if "use_light" in node:
			node.set("use_light", _settings.use_light)
	elif style == "cube":
		var size := shown_height * _settings.front_height_ratio
		if "size_px" in node:
			node.set("size_px", size)
		if "cube_size" in node:
			node.set("cube_size", size * _settings.cube_size_ratio)
		if "use_light" in node:
			node.set("use_light", _settings.use_light)
	elif style == "qi_barrier":
		if "diameter" in node:
			node.set("diameter", shown_height * _settings.front_height_ratio / 1024.0)
		if "use_light" in node:
			node.set("use_light", _settings.qi_barrier_use_light)
	else:
		if "diameter" in node:
			node.set("diameter", shown_height * _settings.front_height_ratio / 1024.0)
		if "use_light" in node:
			node.set("use_light", _settings.use_light)


func _apply_transform(node: Node2D, sprite: StandingSprite, style: String) -> void:
	if node == null or not is_instance_valid(node) or sprite == null \
			or not is_instance_valid(sprite):
		return
	var shown_height := maxf(sprite.size.y, 0.0)
	var local: Vector2 = sprite.foot_center
	if is_instance_valid(_layer):
		local = _layer.get_global_transform().affine_inverse() * local
	if style in SHELL_STYLES:
		local.y -= shown_height * 0.5
	else:
		local += Vector2(shown_height * _settings.front_offset_ratio.x,
			shown_height * _settings.front_offset_ratio.y)
	node.position = local


func _begin_hide(unit_key: String) -> void:
	if not _active.has(unit_key):
		return
	var current: Dictionary = _active[unit_key]
	if float(current.get("hide_left", 0.0)) > 0.0:
		return
	var node := effect_for(unit_key)
	if node != null and node.has_method("deactivate"):
		node.call("deactivate")
	if _settings.fade_time <= 0.0:
		_free_node(node)
		_active.erase(unit_key)
		return
	current["node"] = node
	current["hide_left"] = _settings.fade_time


func _advance_fade(delta: float) -> void:
	for unit_key in _active.keys():
		var current: Dictionary = _active[unit_key]
		var hide_left := float(current.get("hide_left", 0.0))
		if hide_left <= 0.0:
			continue
		hide_left -= delta
		if hide_left > 0.0:
			current["hide_left"] = hide_left
			var node := effect_for(unit_key)
			var sprite := _sprite_for(unit_key)
			if node != null and sprite != null:
				_apply_transform(node, sprite, String(current.get("style", "")))
			continue
		_free_node(current.get("node"))
		_active.erase(unit_key)


func _sprite_for(unit_key: String) -> StandingSprite:
	if unit_key == PLAYER_KEY:
		return _player
	if unit_key.begins_with(ENEMY_KEY_PREFIX):
		var index := int(unit_key.trim_prefix(ENEMY_KEY_PREFIX))
		return _enemy_node(index)
	return null


func _player_style() -> String:
	if _battle == null or _battle.role == null:
		return _settings.fallback_style
	var role_id := String(_battle.role.role_id)
	var form_id := _battle.current_form_id()
	return _settings.style_for(role_id, form_id)


func _can_show() -> bool:
	if _battle == null:
		return false
	if _battle.phase == Battle.Phase.NOT_STARTED or _battle.phase == Battle.Phase.FINISHED:
		return false
	return true


func _enemy_node(index: int) -> StandingSprite:
	if _enemies == null or not is_instance_valid(_enemies):
		return null
	if index < 0 or index >= _enemies.get_child_count():
		return null
	return _enemies.get_child(index) as StandingSprite


func _enemy_key(index: int) -> String:
	return "%s%d" % [ENEMY_KEY_PREFIX, index]


func _free_node(node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
