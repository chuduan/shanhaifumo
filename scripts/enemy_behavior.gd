extends Resource
class_name EnemyBehavior

## 敌人**行为引擎 + 基类**：全部敌人的行为都集中在这一个文件里。
##
## - **声明式**（默认行为，见下面 `intent_names`）：第三方只写几个字段就得到一只有行为的敌人。
## - **钩子式**：需要特殊行为的敌人，在**自己的文件里**重写下面的阶段钩子。
## 两者的说明与交付流程见 `docs/handoff.md`。
##
## **一个敌人 = `res://enemies/` 下的一个 gd 文件，文件名（去掉 .gd）就是敌人名**，
## 交付后不需要改本文件、也不需要改配置。
##
## 钩子严格对应 [`01_core_loop.md`] 里固定的敌人回合阶段，顺序不会变：
## `回合开始 → 敌人行动 → 回合结束`；
## 另有一个战斗开始（进场）钩子。**效果只能挂在这些阶段上**
## （见 `01_core_loop.md` 的「效果挂点原则」），不要自创时机。
##
## **本文件不存任何数值**：敌人技能的具体数值属于「可调数值」，
## 按不变量 2 一律进 [`03_rules.md`] 与 `data/`，因此这里只出现意图的**种类名**。

## 敌人行为文件的目录。**文件名即敌人名**，不要建子目录。
const ENEMY_DIR := "res://enemies/"
const COMBAT_DATA_DIR := "res://data/enemies/"
## 敌人美术目录：`assets/textures/enemies/<敌人名>/`（见 `17_enemy_art_progress.md`）。
const TEXTURE_DIR := "res://assets/textures/enemies/"

## 界面上或日志里显示的名字。留空时用敌人名兜底。
@export var display_name: String = ""

## 敌人美术的路径，例如 `"res://assets/textures/enemies/a.png"`。
## 用**路径字符串**而不是 `Texture2D`：这样美术还没画好时敌人照样能用，
## 缺文件只会在取图时给出警告，不会让整个敌人加载失败。
@export var texture_path: String = ""

## 意图名称的**循环序列**：每个敌人回合开始时按顺序取下一个作为本回合意图，
## 到末尾后从头再来。
##
## 名称由作者自定（建议全小写英文动词，例如 `"attack"` / `"defend"`），
## **只写种类、不写数值**：数值走 `data/`（不变量 2）。
@export var intent_names: PackedStringArray = PackedStringArray()
@export var conditional_intent_names: PackedStringArray = PackedStringArray()

@export_group("受击表现（可选，-1 = 用界面全局配置）")
## 逐怪覆盖受击动画参数：体型小、动作轻的怪可以调小，厚重的怪可以调大。
## 默认 -1 表示不覆盖，统一用 `data/in_game_settings.tres` 里的全局值。
## **只影响视觉**，与战斗数值无关（见 `scripts/enemy_hit_feedback.gd`）。
@export var hit_shake_pixels: float = -1.0
@export var hit_recoil_degrees: float = -1.0
@export var hit_squash_amount: float = -1.0

@export_group("待机动态（可选）")
## 待机动态档位名，取值见 `data/idle_motion_settings.tres` 的 `profiles`。
## 默认 `"humanoid"`（轻微呼吸）；四足兽用 `"beast"`、飞行类可用 `"bird"` / `"float"`、
## 蛇形用 `"serpent"`、厚重领主用 `"heavy"`。**只影响视觉**，与战斗数值无关
## （见 scripts/standing_sprite.gd）。所有敌人都有自己的待机动态，按体型/形态选档。
@export var idle_profile: String = "humanoid"

var _intent_cursor: int = 0
var _current_intent: String = ""
## 本回合被眩晕：下一次意图强制为「眩晕」，该次行动跳过（只跳一次）。
var stun_pending: bool = false
var _pending_conditional_intent: String = ""
## 本敌人的战斗数值配置（`on_combat_start` 时由战斗传入）：被动数值从
## `passive_value` / `passive_threshold` 读取，避免把可调数值写死在脚本里。
var combat_definition: EnemyCombatDefinition = null
## 美术贴图缓存（路径 → Texture2D）：刷新显示时反复调用 get_texture() 不必重新 load。
var _texture_cache: Dictionary = {}
var _warned_missing_texture: bool = false


## 当前预告的意图名。没有声明意图时返回空字符串。
func get_intent() -> String:
	return _current_intent


## 敌人名 = 本脚本的文件名（去掉 `.gd`）。取不到时返回空字符串。
func get_enemy_id() -> String:
	var script := get_script() as Script
	if script == null:
		return ""
	return script.resource_path.get_file().get_basename()


## 显示名：没写 `display_name` 时用敌人名兜底。
func get_display_name() -> String:
	if not display_name.is_empty():
		return display_name
	return get_enemy_id()


## **美术变体键**：默认没有变体，返回空字符串。
## 多阶段 / 多形态 / 多场地的敌人在自己文件里重写它，返回 `enemies/<敌人名>/<键>.png`
## 里那个键（例如九尾狐的 `three_tail` / 马腹的 `human` / 蜚的 `field1`）。
## 与 [`ZhulongBehavior.environment_key()`] 是同一套「行为驱动视觉」的写法。
func art_variant_key() -> String:
	return ""


## 美术候选路径，按顺序取第一个存在的：
## 1. 显式 `texture_path`（保留手写覆盖能力）；
## 2. `enemies/<敌人名>/<变体键>.png`（变体键非空时）；
## 3. `enemies/<敌人名>/texture.png`。
## 所以接新美术**不用改任何 `data/enemies/*.tres`**。
func art_texture_candidates() -> PackedStringArray:
	var paths := PackedStringArray()
	if not texture_path.is_empty():
		paths.append(texture_path)
	var base := TEXTURE_DIR + get_enemy_id() + "/"
	var variant := art_variant_key()
	if not variant.is_empty():
		paths.append(base + variant + ".png")
	paths.append(base + "texture.png")
	return paths


## 敌人美术。没有任何候选存在时返回 null（并只警告一次）。
func get_texture() -> Texture2D:
	for path in art_texture_candidates():
		var texture := _load_cached_texture(path)
		if texture != null:
			return texture
	if not _warned_missing_texture:
		_warned_missing_texture = true
		push_warning("敌人 %s 的美术没找到：%s" % [get_enemy_id(), art_texture_candidates()])
	return null


## **倒地立绘**候选路径：只有一条——`enemies/<敌人名>/<变体键>_fallen.png`。
## 多阶段 BOSS 的某一阶段被打空血、进入「倒地 → 重生」时用这张图；
## 没有倒地图时由 [`get_downed_texture()`] 回退到站立图，所以单阶段敌人
## 与还没画倒地图的 BOSS 不需要任何配置。
func downed_texture_candidates() -> PackedStringArray:
	var variant := art_variant_key()
	if variant.is_empty():
		return PackedStringArray()
	return PackedStringArray([TEXTURE_DIR + get_enemy_id() + "/" + variant + "_fallen.png"])


## 倒地时该用的贴图：优先倒地图，没有就回退站立图（绝不返回 null 之外的占位）。
func get_downed_texture() -> Texture2D:
	for path in downed_texture_candidates():
		var texture := _load_cached_texture(path)
		if texture != null:
			return texture
	return get_texture()


func _load_cached_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	if _texture_cache.has(path):
		return _texture_cache[path]
	var texture := load(path) as Texture2D
	if texture != null:
		_texture_cache[path] = texture
	return texture


func get_combat_definition() -> EnemyCombatDefinition:
	var path := COMBAT_DATA_DIR + get_enemy_id() + ".tres"
	if not ResourceLoader.exists(path):
		push_error("敌人 %s 缺少战斗数值配置：%s" % [get_enemy_id(), path])
		return null
	var definition := load(path) as EnemyCombatDefinition
	if definition == null or definition.enemy_id != get_enemy_id():
		push_error("敌人 %s 的战斗数值配置无效：%s" % [get_enemy_id(), path])
		return null
	if definition.max_health <= 0:
		push_error("敌人 %s 的生命值必须大于 0。" % get_enemy_id())
		return null
	for intent_name in required_action_names():
		if not intent_name.is_empty() and definition.action_for(intent_name) == null:
			push_error("敌人 %s 的意图 %s 缺少数值配置。" % [get_enemy_id(), intent_name])
			return null
	for action in definition.actions:
		if action != null and action.required_player_bleed > 0 \
				and not conditional_intent_names.has(action.intent_name):
			push_error("敌人 %s 的流血条件意图 %s 未在行为脚本中登记。" % [
				get_enemy_id(), action.intent_name])
			return null
	return definition


func required_action_names() -> PackedStringArray:
	var action_names := intent_names.duplicate()
	action_names.append_array(conditional_intent_names)
	return action_names


# ---- 阶段钩子：下面是「声明式」的默认行为，需要特殊行为时在自己的文件里重写 ----

## **战斗开始（进场）**时调用一次：清空回合状态。
func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	combat_definition = definition
	_intent_cursor = 0
	_current_intent = ""
	_pending_conditional_intent = ""


## 玩家回合开始时预选下一次敌人行动，便于玩家在出牌阶段看到预告。
## `turn_index` 是本场战斗里的第几个敌人回合，从 1 开始。
func prepare_enemy_intent(_turn_index: int) -> void:
	if not _pending_conditional_intent.is_empty():
		_current_intent = _pending_conditional_intent
		return
	if intent_names.is_empty():
		_current_intent = ""
		return
	_current_intent = intent_names[_intent_cursor % intent_names.size()]
	_intent_cursor += 1


func queue_conditional_intent(intent_name: String) -> bool:
	if not conditional_intent_names.has(intent_name):
		push_error("敌人 %s 未登记条件意图：%s。" % [get_enemy_id(), intent_name])
		return false
	if not _pending_conditional_intent.is_empty():
		if _pending_conditional_intent != intent_name:
			push_error("敌人 %s 已有待执行条件意图 %s，不能改为 %s。" % [
				get_enemy_id(), _pending_conditional_intent, intent_name])
		return false
	_pending_conditional_intent = intent_name
	_current_intent = intent_name
	return true


## 敌人回合的**敌人行动阶段**：执行本回合的意图。
## 返回意图描述供日志与调试使用；数值结算由 Battle 按对应 data 资源执行。
func on_enemy_act() -> String:
	if _current_intent.is_empty():
		return "%s 本回合没有意图，跳过行动" % get_display_name()
	var acted_intent := _current_intent
	if acted_intent == _pending_conditional_intent:
		_pending_conditional_intent = ""
	return "%s 执行「%s」" % [get_display_name(), acted_intent]


## 敌人回合的**回合结束阶段**：清理只在本回合内有效的临时状态。默认什么都不做。
func on_enemy_turn_end(_turn_index: int) -> void:
	pass


## 当前护盾被打破时调用；需要特殊反应的敌人在子类中重写。
func on_enemy_shield_broken() -> void:
	pass


## 当前行动因条件不足而取消时调用；默认行为保持原意图循环。
func on_enemy_action_cancelled(_intent_name: String) -> void:
	pass


## 玩家**成功打出一张牌**后调用（飞鱼「赤文蓄雷」按张数蓄增伤）。
func on_player_card_played() -> void:
	pass


## 该敌人本回合攻击的**额外基础伤害**（飞鱼蓄雷）；只在该敌人的攻击意图上生效。
func attack_bonus() -> int:
	return 0


## 该敌人**实际损失生命**后调用，返回因此获得的力量层数（犨「啼声伪弱」）。
func on_enemy_damaged(_amount: int) -> int:
	return 0


## **玩家回合结束时**调用：清理只在本玩家回合内有效的累计值。
func on_player_turn_end() -> void:
	pass


## 该敌人**本次行动结算完毕**后调用：清理只在本回合内有效的增伤。
func on_enemy_action_resolved() -> void:
	pass


## **战斗开始时**获得的「覆甲」层数（犀渠「苍身厚甲」，数值取自 `passive_value`）。
## 受到实际伤害时，把伤害累加到哪个状态（返回空串 = 不累计）。
func damage_accumulates_status() -> String:
	return ""


## 玩家回合结束时：按该状态结算后清空（返回空串 = 无）。
func player_turn_end_status() -> String:
	return ""


## 某些行动结算后需要把状态重置为指定值（如蛰伏结束重置冬见夏蛰）；空字典 = 不重置。
func resets_status_after_action() -> Dictionary:
	return {}


## 「征兆类」状态是否暂停递减（例如正在蛰伏的橐蜚）。
func blocks_status_tick() -> bool:
	return false


## 战斗开始时自带的状态（状态 id → 数值），Battle 会写进该敌人的状态栏。
func starting_statuses() -> Dictionary:
	return {}


## 某个「征兆」状态在回合结束降到 0 时的回调（Battle 负责把数值重置）。
func on_status_reached_zero(_status_id: String) -> void:
	pass


func starting_armor() -> int:
	return 0


## 预告之后按当前局面调整意图（犀渠覆甲为 0 时把「犀甲崩」改为「覆甲重整」；
## 天犬场上已有自己的兵犬时把「天降」换成「兵戈起」）。
## `allies` 是本场战斗的全部敌人（含自己），用于判断同场状态。
func adjust_intent(intent_name: String, _enemy_state: BattleEnemyState,
		_allies: Array = []) -> String:
	return intent_name


## 覆盖当前预告意图，供 `adjust_intent()` 之后由战斗调用。
func override_intent(intent_name: String) -> void:
	_current_intent = intent_name


## 多阶段 BOSS 进入新阶段时调用（重生后、下一个意图预告之前）：
## 在这里换上该阶段的意图序列并重置游标（九尾狐三阶段各有一套循环）。
func on_stage_changed(_stage: int) -> void:
	pass


## **战斗开始时**获得的「无实体」层数（诸怀「三障护体」，数值取自 `passive_value`）。
func starting_intangible() -> int:
	return 0


## 意图预告后面追加的提示文字（马腹「下回合：褪面现虎」这类形态切换预告）。
func intent_suffix() -> String:
	return ""


## 被眩晕时是否**保持当前意图、不推进游标**（诸怀本体：眩晕结束后从原进度继续）。
## 施加眩晕：只打标记（显示层替换为「眩晕」，行动层跳过），不覆盖底层意图，
## 这样「眩晕时保留原意图与游标」的敌人（诸怀本体）仍能继续原进度。
func apply_stun_intent() -> void:
	stun_pending = true


func hold_intent_when_stunned() -> bool:
	return false


## **玩家回合开始**时调用：返回要施加给玩家的「旱兆」层数（䖺䗤「见则大旱」）。
func on_player_turn_start() -> int:
	return 0


## 玩家**实际受到伤害**后调用（中毒、缠绞不触发），返回因此获得的力量层数（猲狙「嗜血追腥」）。
func on_player_damaged(_amount: int) -> int:
	return 0


## **敌人回合开始**时调用（荆棘清除之后、敌人行动之前）。
func on_enemy_turn_start(_enemy_state: BattleEnemyState) -> void:
	pass


## **敌人行动之前**调用：`player_feared_last_turn` 表示玩家在上个回合是否处于恐惧（朱獳「自詨」）。
func on_enemy_action_start(_enemy_state: BattleEnemyState,
		_player_feared_last_turn: bool) -> void:
	pass


## 该敌人本次意图的**额外每段伤害**（相繇「九首暴怒」按已砍头数递增）。
func damage_bonus(_intent_name: String, _enemy_state: BattleEnemyState) -> int:
	return 0


## 该敌人本次意图的**段数增减**（相繇「九首齐出」每砍一头 -1 段）。
func hit_count_bonus(_intent_name: String,
		_enemy_state: BattleEnemyState = null) -> int:
	return 0


## 战斗开始时获得的「斗志」层数（凫徯由意图施加，初始 0）。
func starting_morale() -> int:
	return 0


## 战斗开始时拥有的「九首」层数（相繇取 `passive_value`）。
func starting_heads() -> int:
	return 0


## 敌人状态栏里由行为脚本追加的标记：`[{"id": "morale", "count": 2}, ...]`。
func status_marks(_enemy_state: BattleEnemyState) -> Array:
	return []


# ---- 交付机制：把 `<敌人名>.gd` 放进 ENEMY_DIR 就能按名字取用 ----

## 扫描目录，返回 `{敌人名: 实例}`；每个敌人都是**新实例**（各自独立的状态）。
## 不是 `EnemyBehavior` 子类的文件会被跳过并给出警告。
static func load_all() -> Dictionary:
	var enemies := {}
	for enemy_id in get_enemy_ids():
		var enemy := load_enemy(enemy_id)
		if enemy != null:
			enemies[enemy_id] = enemy
	return enemies


## 按敌人名取一个**新实例**；没有这个敌人时返回 null。
static func load_enemy(enemy_id: String) -> EnemyBehavior:
	if enemy_id.is_empty():
		return null
	var path := ENEMY_DIR + enemy_id + ".gd"
	if not _file_exists(path):
		return null
	var script := load(path) as Script
	if script == null:
		push_warning("%s 不是有效的脚本，已跳过。" % path)
		return null
	var instance = script.new()
	if not (instance is EnemyBehavior):
		push_warning("敌人 %s 必须 extends EnemyBehavior，已跳过。" % enemy_id)
		# 对方若是误写了 extends Node，这里顺手释放，免得留下泄漏
		if instance is Node:
			instance.free()
		return null
	return instance


## 目录里现有的敌人名，按字母序。
static func get_enemy_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for file_name in _enemy_file_names():
		ids.append(file_name.get_basename())
	return ids


## 目录里有没有这个敌人。
static func has_enemy(enemy_id: String) -> bool:
	if enemy_id.is_empty():
		return false
	return _file_exists(ENEMY_DIR + enemy_id + ".gd")


## 文件在不在。**以磁盘为准**：交付方新拷进来的文件必须立刻可用，
## 删掉的文件也必须立刻不可用——`ResourceLoader.exists` 会记住已加载过的脚本，做不到后者；
## 而 `FileAccess` 读的是真实文件（导出后读的是包内条目），两种情况都准确。
static func _file_exists(path: String) -> bool:
	return FileAccess.file_exists(path)


## 目录下所有敌人文件名（`*_` 开头的文件视为草稿，跳过；子目录不递归）。
static func _enemy_file_names() -> PackedStringArray:
	var names := PackedStringArray()
	var dir := DirAccess.open(ENEMY_DIR)
	if dir == null:
		return names
	for file_name in dir.get_files():
		if not file_name.ends_with(".gd") or file_name.begins_with("_"):
			continue
		names.append(file_name)
	names.sort()
	return names
