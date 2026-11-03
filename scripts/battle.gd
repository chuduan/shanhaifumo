extends RefCounted
class_name Battle

## 战斗阶段机、牌堆、敌人状态与数值结算；所有可调战斗数值存于 data 资源。

const COMBAT_RULES: CombatRules = preload("res://data/combat_rules.tres")

## 阶段改变时发出（参数是 `Phase`）。
signal phase_changed(next_phase: int)
## 一条战斗日志。
signal logged(message: String)
## 手牌变化（界面据此刷新手牌与牌堆数字）。
signal hand_changed()
signal enemy_states_changed()
signal pollution_changed()
signal player_status_changed()
signal combat_ended(victory: bool)

## 一局战斗的全部阶段，顺序与 [`01_core_loop.md`] 一致。
enum Phase {
	NOT_STARTED,
	## 玩家回合
	PLAYER_TURN_START,
	PLAYER_DRAW,
	PLAYER_PLAY,
	PLAYER_RESOLVE,
	PLAYER_DISCARD,
	## 敌人回合
	ENEMY_TURN_START,
	ENEMY_ACT,
	ENEMY_TURN_END,
	## 已结束
	FINISHED,
}

enum CombatResult {
	NONE,
	VICTORY,
	DEFEAT,
}

## 四个牌堆（规则见 [`09_cards.md`]）。
var piles := CardPiles.new()

## 当前角色（取自它的抽牌数、能量、卡组）。
var role: RoleDefinition

## 当前能量。开局 = `RoleDefinition.starting_energy`，此后每个玩家回合开始时 +`energy_per_turn`；
## 成功释放目标卡时会扣除已提取并注入的炁，普通出牌不另收费用。
var energy: int = 0
## 当前能量中的临时部分；使用或回合结束时会消失。
var temporary_energy: int = 0

## 当前轮数，从 1 开始。
var round_number: int = 1

## 当前阶段。
var phase: Phase = Phase.NOT_STARTED

## 本次战斗造成的伤害总量。
var total_damage: int = 0

## 最近一次出牌造成的伤害。
var last_damage: int = 0
## 当前遭遇中的敌人状态。
var enemy_states: Array[BattleEnemyState] = []
## 玩家当前污染值与上限。
var pollution: int = 0
var pollution_max: int = 0
## 玩家劳役层数，猾褢被动与行动直接施加于玩家。
var player_labor: int = 0
## 玩家虚弱剩余的玩家回合数。
var player_weak_turns: int = 0
## 玩家流血层数，在玩家回合结算阶段按层数增加污染。
var player_bleed: int = 0
## 玩家护盾值，在下一玩家回合开始时清除。
var player_shield: int = 0
## 玩家卸力比例，在下一玩家回合开始时清除。
var player_unload_percent: int = 0
## 玩家造成伤害与获得护盾的增幅，在下一玩家回合开始时清除。
var player_attribute_buff_percent: int = 0
## 下个玩家回合开始时获得的炁。
var pending_energy: int = 0

var _encounter_active: bool = false
var _combat_result: CombatResult = CombatResult.NONE
var _active_target_index: int = -1

## 正在瞄准的卡（`begin_aim()` 之后、`release_aim()` / `cancel_aim()` 之前）。
## 它**仍然属于手牌**，所以四个牌堆的张数守恒不会被破坏。
var _aimed_card: CardDefinition
## 已提取、尚未因卡牌使用而消耗的炁。
var _extracted_points: int = 0
var _extracted_temporary_points: int = 0
var _extracted_energy_temporary_flags: Array[bool] = []
var _ultimate_used_round: int = -1


## **战斗开始**（[`04_combat.md`] 生命周期第 1 步）：
## 卡组里的卡全部进抽牌堆、其余三堆清空 → 取开局能量 → 进入第一轮玩家回合。
## `starting_energy_override` 非负时覆盖角色的开局能量。
func start(new_role: RoleDefinition,
		enemy_ids: PackedStringArray = PackedStringArray(),
		starting_energy_override: int = -1,
		deck_override: DeckDefinition = null) -> bool:
	var starting_deck := deck_override
	if starting_deck == null and new_role != null:
		starting_deck = new_role.deck
	if not enemy_ids.is_empty():
		if new_role == null or new_role.pollution_max <= 0 or starting_deck == null \
				or starting_deck.total_count() <= 0:
			push_error("已配置敌人遭遇需要有效角色生命上限与非空卡组。")
			return false
	var new_enemy_states: Array[BattleEnemyState] = []
	for enemy_id in enemy_ids:
		var behavior := EnemyBehavior.load_enemy(enemy_id)
		if behavior == null:
			push_error("遭遇中配置了不存在的敌人：%s" % enemy_id)
			return false
		var definition := behavior.get_combat_definition()
		if definition == null:
			return false
		new_enemy_states.append(BattleEnemyState.new(behavior, definition))

	role = new_role
	enemy_states = new_enemy_states
	_encounter_active = not enemy_ids.is_empty()
	_combat_result = CombatResult.NONE
	pollution = 0
	pollution_max = role.pollution_max if role != null else 0
	player_labor = 0
	player_weak_turns = 0
	player_bleed = 0
	player_shield = 0
	player_unload_percent = 0
	player_attribute_buff_percent = 0
	pending_energy = 0
	round_number = 1
	total_damage = 0
	last_damage = 0
	_aimed_card = null
	_extracted_points = 0
	_extracted_temporary_points = 0
	_extracted_energy_temporary_flags.clear()
	temporary_energy = 0
	_ultimate_used_round = -1
	_active_target_index = -1
	var deck: Array[CardDefinition] = []
	if starting_deck != null:
		deck = starting_deck.expand()
	piles.start_battle(deck)
	energy = role.starting_energy if role != null else 0
	if starting_energy_override >= 0:
		energy = starting_energy_override
	for enemy_state in enemy_states:
		enemy_state.behavior.on_combat_start()
		if enemy_state.definition.starting_labor_gain > 0:
			_gain_labor(enemy_state.definition.starting_labor_gain)
	enemy_states_changed.emit()
	pollution_changed.emit()
	player_status_changed.emit()
	_log("战斗开始：卡组 %d 张全部进抽牌堆，开局%s %d 点，敌人 %d 名。" % [
		deck.size(), _energy_name(), energy, enemy_states.size()])
	hand_changed.emit()
	_enter_phase(Phase.PLAYER_TURN_START)
	return true


## 出牌。**只允许在出牌阶段**，且这张牌必须在手牌里。
## 打出的牌进弃牌堆，效果**立刻结算**（[`01_core_loop.md`] 的「出牌即时生效」）。
## **带目标的卡不要用它**：先 `begin_aim()` → 瞄准 → `release_aim()`。
func play_card(card: CardDefinition) -> bool:
	if phase != Phase.PLAYER_PLAY:
		_log("现在不是出牌阶段，不能出牌。")
		return false
	if card == null or not piles.hand.has_card(card):
		_log("这张牌不在手牌里，不能出牌。")
		return false
	if card.needs_target():
		_log("「%s」需要指定目标，不能直接打出。" % card.display_name)
		return false
	if not piles.play_card(card):
		return false
	var injected := _extracted_points
	last_damage = 0
	_log("打出「%s」（注入 %d 点%s）。" % [
		card.display_name, injected, _energy_name()])
	_apply_effects(card, injected)
	_clear_extracted_energy()
	hand_changed.emit()
	return true


## **开始瞄准**一张带目标的卡：它**留在手牌里**（四堆守恒不破），只是界面不再显示它。
## 已提取的能量保留为待注入状态；使用卡牌时注入，取消瞄准后仍可继续携带。
func begin_aim(card: CardDefinition) -> bool:
	if phase != Phase.PLAYER_PLAY:
		_log("现在不是出牌阶段，不能出牌。")
		return false
	if card == null or not piles.hand.has_card(card):
		_log("这张牌不在手牌里，不能出牌。")
		return false
	if not card.needs_target():
		_log("「%s」不需要目标，点击即结算。" % card.display_name)
		return false
	_aimed_card = card
	_log("拿起「%s」（待注入 %d 点%s，预计伤害 %d）：移动到目标上释放。" % [
		card.display_name, _extracted_points, _energy_name(), aimed_damage()])
	return true


## 从当前能量中提取 1 点，等待注入下一张瞄准的卡。
func extract_point() -> bool:
	if phase != Phase.PLAYER_PLAY or _aimed_card != null:
		return false
	if energy <= 0:
		_log("没有%s可提取了。" % _energy_name())
		return false
	energy -= 1
	_extracted_points += 1
	var extracted_temporary := temporary_energy > 0
	_extracted_energy_temporary_flags.append(extracted_temporary)
	if extracted_temporary:
		temporary_energy -= 1
		_extracted_temporary_points += 1
	_log("提取 1 点%s（待注入 %d 点）。" % [_energy_name(), _extracted_points])
	return true


## 退还 1 点已提取、尚未注入卡牌的能量。
func cancel_extraction() -> bool:
	if _aimed_card != null or _extracted_points <= 0:
		return false
	energy += 1
	_extracted_points -= 1
	var restored_temporary: bool = _extracted_energy_temporary_flags.pop_back()
	if restored_temporary:
		temporary_energy += 1
		_extracted_temporary_points -= 1
	_log("取消提取，退回 1 点%s（剩余待注入 %d 点）。" % [
		_energy_name(), _extracted_points])
	return true


## **取消瞄准**：卡牌留在手牌，已提取的炁保留并可继续携带。
func cancel_aim() -> void:
	if _aimed_card == null:
		return
	var card := _aimed_card
	_aimed_card = null
	_log("取消使用「%s」，保留待注入的 %d 点%s。" % [
		card.display_name, _extracted_points, _energy_name()])


## **使用瞄准的卡**：进弃牌堆、使用时注入全部已提取的炁并结算效果。
func release_aim(target: Node = null, target_index: int = -1) -> bool:
	if _aimed_card == null:
		return false
	if _encounter_active and not _is_live_enemy(target_index):
		_log("释放失败：必须指定一名仍在战斗中的敌人。")
		return false
	var card := _aimed_card
	if not piles.play_card(card):
		return false
	var injected := _extracted_points
	_aimed_card = null
	_active_target_index = target_index
	last_damage = 0
	_log("对%s释放「%s」（注入 %d 点）。" % [
		_target_label(target), card.display_name, injected])
	_apply_effects(card, injected)
	_active_target_index = -1
	_clear_extracted_energy()
	hand_changed.emit()
	return true


## 正在瞄准的卡；没有在瞄准时为 null。
func aimed_card() -> CardDefinition:
	return _aimed_card


## 已提取、尚未注入卡牌的点数。
func extracted_points() -> int:
	return _extracted_points


## 如果现在释放，会打出多少伤害（准星上显示的就是这个数）。
## 只统计 `DAMAGE` 类效果，包含注入加成与多段命中。
func aimed_damage() -> int:
	if _aimed_card == null:
		return 0
	return damage_of(_aimed_card, _extracted_points)


## 一张卡在给定注入点数下的伤害合计。
func damage_of(card: CardDefinition, injected: int) -> int:
	if card == null:
		return 0
	var total := 0
	for effect in card.effects:
		if effect == null:
			continue
		if effect.kind == CardEffectDefinition.Kind.DAMAGE:
			var amount := _player_damage_after_modifiers(
				_effect_value(effect, injected))
			var hits := maxi(
				effect.hit_count + effect.inject_hits_per_point * injected, 1)
			total += amount * hits
	return total


## 结束出牌阶段（界面的「回合结束」按钮）。之后自动推进到下一轮或战斗结束。
func end_turn() -> void:
	if phase != Phase.PLAYER_PLAY:
		_log("当前阶段不能结束回合。")
		return
	if _aimed_card != null:
		# 结束回合时还在瞄准：按取消使用处理，保留炁，随后统一退还未使用的提取点数。
		cancel_aim()
	while cancel_extraction():
		pass
	_enter_phase(Phase.PLAYER_RESOLVE)


## 是否正在等玩家出牌（界面据此决定「回合结束」按钮能不能点）。
func is_playable() -> bool:
	return phase == Phase.PLAYER_PLAY


## 当前出牌阶段是否可以使用角色奥义。
func can_use_ultimate() -> bool:
	return phase == Phase.PLAYER_PLAY and role != null \
		and _aimed_card == null \
		and role.ultimate_temporary_energy_multiplier > 0 \
		and (_ultimate_used_round < 0
			or round_number - _ultimate_used_round > role.ultimate_cooldown_rounds) \
		and _current_non_temporary_energy() > 0


## 使用角色奥义：把当前非临时能量按角色配置转为临时能量。
func activate_ultimate() -> bool:
	if not can_use_ultimate():
		return false
	var base_energy := _current_non_temporary_energy()
	var gained_energy := base_energy * role.ultimate_temporary_energy_multiplier
	energy += gained_energy
	temporary_energy += gained_energy
	_ultimate_used_round = round_number
	_log("%s：获得 %d 点临时%s。" % [
		role.ultimate_name, gained_energy, _energy_name()])
	return true


func _current_non_temporary_energy() -> int:
	return maxi(energy - temporary_energy + _extracted_points - _extracted_temporary_points, 0)


func enemy_intent_action(index: int) -> EnemyCombatAction:
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive():
		return null
	var intent := enemy.behavior.get_intent()
	if intent.is_empty():
		return null
	return enemy.definition.action_for(intent)


func enemy_intent_damage_per_hit(index: int) -> int:
	var action := enemy_intent_action(index)
	if action == null or action.skip_action or player_labor < action.required_labor:
		return 0
	return _enemy_damage_per_hit(action)


func enemy_intent_display_value(index: int) -> String:
	var action := enemy_intent_action(index)
	if action == null:
		return ""
	match action.intent_type:
		EnemyCombatAction.IntentType.ATTACK:
			var damage_per_hit := enemy_intent_damage_per_hit(index)
			if damage_per_hit <= 0:
				return ""
			var hit_count := maxi(action.hit_count, 1)
			if hit_count > 1:
				return "（%d*%d）" % [damage_per_hit, hit_count]
			return str(damage_per_hit)
		EnemyCombatAction.IntentType.DEFENSE:
			return str(action.shield_gain) if action.shield_gain > 0 else ""
		EnemyCombatAction.IntentType.BUFF, EnemyCombatAction.IntentType.DEBUFF:
			return str(action.intent_value) if action.intent_value > 0 else ""
	return ""


## 手牌张数。
func hand_size() -> int:
	return piles.hand.size()


## 三个牌堆的当前张数，键与 `CardPiles.get_sizes()` 一致（`draw` / `discard` / `hand` / `exhaust`）。
func pile_sizes() -> Dictionary:
	return piles.get_sizes()


func is_victory() -> bool:
	return _combat_result == CombatResult.VICTORY


func is_defeat() -> bool:
	return _combat_result == CombatResult.DEFEAT


func has_encounter() -> bool:
	return _encounter_active


func enemy_state(index: int) -> BattleEnemyState:
	if index < 0 or index >= enemy_states.size():
		return null
	return enemy_states[index]


## 阶段的中文名（日志与界面提示用）。
static func phase_name(value: int) -> String:
	match value:
		Phase.PLAYER_TURN_START:
			return "玩家回合 · 回合开始阶段"
		Phase.PLAYER_DRAW:
			return "玩家回合 · 抽牌阶段"
		Phase.PLAYER_PLAY:
			return "玩家回合 · 出牌阶段"
		Phase.PLAYER_RESOLVE:
			return "玩家回合 · 结算阶段"
		Phase.PLAYER_DISCARD:
			return "玩家回合 · 弃牌阶段"
		Phase.ENEMY_TURN_START:
			return "敌人回合 · 回合开始阶段"
		Phase.ENEMY_ACT:
			return "敌人回合 · 敌人行动阶段"
		Phase.ENEMY_TURN_END:
			return "敌人回合 · 回合结束阶段"
		Phase.FINISHED:
			return "战斗结束"
		_:
			return "未开始"


## 进入某个阶段并执行该阶段的逻辑。**自动阶段会继续往下走，出牌阶段停下等玩家。**
func _enter_phase(next_phase: Phase) -> void:
	if _combat_result != CombatResult.NONE and next_phase != Phase.FINISHED:
		return
	phase = next_phase
	phase_changed.emit(phase)
	match phase:
		Phase.PLAYER_TURN_START:
			_player_turn_start()
		Phase.PLAYER_DRAW:
			_player_draw()
		Phase.PLAYER_PLAY:
			_log("第 %d 轮 · 出牌阶段：可以出牌了。" % round_number)
		Phase.PLAYER_RESOLVE:
			_player_resolve()
		Phase.PLAYER_DISCARD:
			_player_discard()
		Phase.ENEMY_TURN_START:
			_enemy_turn_start()
		Phase.ENEMY_ACT:
			_enemy_act()
		Phase.ENEMY_TURN_END:
			_enemy_turn_end()


## 第 1 轮**不再回复**：开局已经给过 `starting_energy`，第 1 轮再 +1 会变成 4 点。
## 规则见 [`03_rules.md`](03_rules.md) 的「已定的数值」。
func _player_turn_start() -> void:
	var status_changed := false
	if player_shield > 0:
		player_shield = 0
		status_changed = true
	if player_unload_percent > 0:
		player_unload_percent = 0
		status_changed = true
	if player_attribute_buff_percent > 0:
		player_attribute_buff_percent = 0
		status_changed = true
	if pending_energy > 0:
		energy += pending_energy
		_log("回合开始：炁行丹田获得 %d 点%s，当前 %d 点。" % [
			pending_energy, _energy_name(), energy])
		pending_energy = 0
		status_changed = true
	if status_changed:
		player_status_changed.emit()
	if _encounter_active:
		for enemy in enemy_states:
			if enemy.is_alive():
				enemy.behavior.prepare_enemy_intent(round_number)
				_log("%s 的意图：%s。" % [
					enemy.behavior.get_display_name(), enemy.behavior.get_intent()])
		enemy_states_changed.emit()
	if round_number > 1 and role != null and role.energy_per_turn > 0:
		energy += role.energy_per_turn
		_log("回合开始：回复 %d 点%s，当前 %d 点。" % [
			role.energy_per_turn, _energy_name(), energy])
	_enter_phase(Phase.PLAYER_DRAW)


## 抽牌阶段：**补到手牌数 = 角色的抽牌数**（[`01_core_loop.md`] 已定）。
func _player_draw() -> void:
	var target := role.draw_count if role != null else 0
	var before := piles.hand.size()
	var drawn := piles.draw_up_to(target)
	_log("抽牌阶段：手牌 %d → %d（抽牌数 %d，实际抽到 %d 张）。" % [
		before, piles.hand.size(), target, drawn.size()])
	hand_changed.emit()
	_enter_phase(Phase.PLAYER_PLAY)


## 结算阶段：清除只持续到本阶段的敌人护盾，并结算玩家流血与虚弱时长。
func _player_resolve() -> void:
	_expire_enemy_shields(EnemyCombatAction.ShieldExpiry.AFTER_PLAYER_RESOLVE)
	if player_bleed > 0:
		var pollution_gain := player_bleed * COMBAT_RULES.player_bleed_pollution_per_layer
		player_bleed -= 1
		pollution += pollution_gain
		pollution_changed.emit()
		player_status_changed.emit()
		_log("玩家流血增加 %d 点污染，剩余 %d 层流血（污染 %d/%d）。" % [
			pollution_gain, player_bleed, pollution, pollution_max])
		if _check_combat_end():
			return
	if player_weak_turns > 0:
		player_weak_turns -= 1
		player_status_changed.emit()
	_log("结算阶段结束。")
	_enter_phase(Phase.PLAYER_DISCARD)


## 弃牌阶段：规则允许"回合末**可选**丢弃任意数量手牌"，而"可选"意味着不弃牌也是合法选择，
## 所以骨架阶段**不自动弃牌**，也不提供选择（弃牌的**选择交互**还没做，见 `Priority_Backlog.md` 的 `LOOP-4`）。
func _player_discard() -> void:
	_log("弃牌阶段：（弃牌是可选操作，骨架阶段不自动弃牌）")
	_expire_enemy_shields(EnemyCombatAction.ShieldExpiry.AFTER_PLAYER_DISCARD)
	_expire_temporary_energy()
	_enter_phase(Phase.ENEMY_TURN_START)


func _enemy_turn_start() -> void:
	if not _encounter_active:
		_log("敌人回合 · 回合开始：没有配置遭遇敌人。")
	else:
		_log("敌人回合 · 回合开始：执行已预告的行动。")
	_enter_phase(Phase.ENEMY_ACT)


func _enemy_act() -> void:
	if _encounter_active:
		for enemy in enemy_states:
			if not enemy.is_alive():
				continue
			var intent := enemy.behavior.get_intent()
			_log(enemy.behavior.on_enemy_act())
			if intent.is_empty():
				continue
			var action := enemy.definition.action_for(intent)
			if action == null:
				push_error("敌人 %s 的意图 %s 缺少数值配置。" % [
					enemy.definition.enemy_id, intent])
				continue
			if _apply_enemy_action(enemy, action):
				return
	else:
		_log("敌人回合 · 敌人行动：没有配置遭遇敌人。")
	_enter_phase(Phase.ENEMY_TURN_END)


func _enemy_turn_end() -> void:
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if not enemy.is_alive():
			continue
		if enemy.bleed > 0:
			var bleed_damage := enemy.bleed * COMBAT_RULES.enemy_bleed_damage_per_layer
			enemy.bleed -= 1
			_log("%s 流血受到 %d 点伤害，流血剩余 %d 层。" % [
				enemy.behavior.get_display_name(), bleed_damage, enemy.bleed])
			_damage_enemy(index, bleed_damage)
			if phase == Phase.FINISHED:
				return
		if enemy.is_alive():
			enemy.behavior.on_enemy_turn_end(round_number)
	enemy_states_changed.emit()
	_log("敌人回合 · 回合结束。")
	round_number += 1
	_enter_phase(Phase.PLAYER_TURN_START)


## 按顺序结算一张卡的所有效果。**卡牌效果固定在出牌阶段即时结算**（[`01_core_loop.md`]）。
## 同一张卡上多条效果之间的顺序 = 数组顺序（这是卡牌自身的数据，不是"阶段内多效果"的排序规则）。
func _apply_effects(card: CardDefinition, injected: int) -> void:
	if card.effects.is_empty():
		_log("「%s」没有任何效果（只进弃牌堆）。" % card.display_name)
		return
	for effect in card.effects:
		if effect == null:
			continue
		_apply_effect(effect, injected)
		if phase == Phase.FINISHED:
			break


func _apply_effect(effect: CardEffectDefinition, injected: int) -> void:
	match effect.kind:
		CardEffectDefinition.Kind.DAMAGE:
			var amount := _player_damage_after_modifiers(
				_effect_value(effect, injected))
			if _encounter_active and not _is_live_enemy(_active_target_index):
				push_error("伤害效果没有有效的敌人目标，效果未能结算。")
				return
			var hits := maxi(
				effect.hit_count + effect.inject_hits_per_point * injected, 1)
			for _hit in hits:
				last_damage += amount
				total_damage += amount
				if _encounter_active:
					_damage_enemy(_active_target_index, amount)
					if phase == Phase.FINISHED:
						break
			if hits > 1:
				_log("每段造成 %d 点伤害，共 %d 段。" % [amount, hits])
			else:
				_log("造成 %d 点伤害。" % amount)
			if not _encounter_active:
				_log("当前战斗未载入遭遇，伤害仅记录。")
		CardEffectDefinition.Kind.APPLY_BLEED:
			if _encounter_active and not _is_live_enemy(_active_target_index):
				push_error("流血效果没有有效的敌人目标，效果未能结算。")
				return
			var bleed := maxi(_effect_value(effect, injected), 0)
			if _encounter_active:
				var enemy := enemy_state(_active_target_index)
				enemy.bleed += bleed
				enemy_states_changed.emit()
			_log("施加 %d 层流血。" % bleed)
		CardEffectDefinition.Kind.GAIN_ENERGY:
			var gained_energy := maxi(_effect_value(effect, injected), 0)
			energy += gained_energy
			_log("立即获得 %d 点%s，当前 %d 点。" % [
				gained_energy, _energy_name(), energy])
		CardEffectDefinition.Kind.GAIN_TEMPORARY_ENERGY:
			var gained_temporary_energy := maxi(_effect_value(effect, injected), 0)
			energy += gained_temporary_energy
			temporary_energy += gained_temporary_energy
			player_status_changed.emit()
			_log("获得 %d 点临时%s，当前 %d 点。" % [
				gained_temporary_energy, _energy_name(), energy])
		CardEffectDefinition.Kind.GAIN_NEXT_TURN_ENERGY:
			var next_energy := maxi(_effect_value(effect, injected), 0)
			if next_energy <= 0:
				return
			pending_energy += next_energy
			player_status_changed.emit()
			_log("下个玩家回合开始时获得 %d 点%s。" % [
				next_energy, _energy_name()])
		CardEffectDefinition.Kind.REDUCE_POLLUTION:
			var recovered := maxi(_effect_value(effect, injected), 0)
			var old_pollution := pollution
			pollution = maxi(pollution - recovered, 0)
			pollution_changed.emit()
			_log("降低 %d 点污染（%d → %d）。" % [
				old_pollution - pollution, old_pollution, pollution])
		CardEffectDefinition.Kind.GAIN_PLAYER_SHIELD:
			var base_shield_gain := maxi(_effect_value(effect, injected), 0)
			var shield_gain := floori(float(base_shield_gain) \
				* (100.0 + float(player_attribute_buff_percent)) / 100.0)
			player_shield += shield_gain
			player_status_changed.emit()
			_log("获得 %d 点护盾（当前 %d）。" % [shield_gain, player_shield])
		CardEffectDefinition.Kind.APPLY_UNLOAD:
			var unload_gain := maxi(_effect_value(effect, injected), 0)
			player_unload_percent = mini(player_unload_percent + unload_gain, 100)
			player_status_changed.emit()
			_log("卸力增加 %d%%（当前 %d%%），持续至下个玩家回合开始。" % [
				unload_gain, player_unload_percent])
		CardEffectDefinition.Kind.REMOVE_PLAYER_WEAK:
			var removed_weak := mini(player_weak_turns, maxi(
				_effect_value(effect, injected), 0))
			player_weak_turns -= removed_weak
			player_status_changed.emit()
			_log("移除 %d 回合虚弱。" % removed_weak)
		CardEffectDefinition.Kind.APPLY_PLAYER_ATTRIBUTE_BUFF:
			var buff_gain := maxi(_effect_value(effect, injected), 0)
			player_attribute_buff_percent += buff_gain
			player_status_changed.emit()
			_log("万炁归元：伤害与护盾提升 %d%%（当前 %d%%），持续至下个玩家回合开始。" % [
				buff_gain, player_attribute_buff_percent])
		CardEffectDefinition.Kind.REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS:
			var removal_count := maxi(_effect_value(effect, injected), 0)
			var removed_count := _remove_random_player_negative_statuses(removal_count)
			player_status_changed.emit()
			_log("随机移除 %d 层负面状态。" % removed_count)
		_:
			_log("遇到未知效果种类（%d），已跳过。" % effect.kind)


func _player_damage_after_modifiers(base_damage: int) -> int:
	var damage := base_damage
	if player_weak_turns > 0:
		damage = roundi(damage * COMBAT_RULES.player_damage_multiplier_while_weak)
	if player_attribute_buff_percent > 0:
		damage = floori(float(damage) \
			* (100.0 + float(player_attribute_buff_percent)) / 100.0)
	return damage


func _remove_random_player_negative_statuses(amount: int) -> int:
	var removed_count := 0
	for _layer in amount:
		var candidates: Array[String] = []
		for status_id in COMBAT_RULES.negative_player_status_ids:
			if _player_negative_status_count(status_id) > 0:
				candidates.append(status_id)
		if candidates.is_empty():
			break
		var selected_id := candidates[randi_range(0, candidates.size() - 1)]
		match selected_id:
			"labor":
				player_labor -= 1
			"weak":
				player_weak_turns -= 1
			"bleed":
				player_bleed -= 1
			_:
				push_error("静炁凝神配置了不支持的玩家负面状态：%s。" % selected_id)
				break
		removed_count += 1
	return removed_count


func _player_negative_status_count(status_id: String) -> int:
	match status_id:
		"labor":
			return player_labor
		"weak":
			return player_weak_turns
		"bleed":
			return player_bleed
		_:
			push_error("战斗规则配置了不支持的玩家负面状态：%s。" % status_id)
			return 0


func _apply_enemy_action(enemy: BattleEnemyState, action: EnemyCombatAction) -> bool:
	if action.skip_action:
		_log("%s 本回合被眩晕，跳过行动。" % enemy.behavior.get_display_name())
		return false
	if player_labor < action.required_labor:
		_log("%s 劳役不足，取消「%s」。" % [
			enemy.behavior.get_display_name(), action.intent_name])
		enemy.behavior.on_enemy_action_cancelled(action.intent_name)
		return false

	var damage_per_hit := _enemy_damage_per_hit(action)
	var caused_pollution := false
	for _hit in maxi(action.hit_count, 1):
		if damage_per_hit > 0:
			var absorbed := mini(player_shield, damage_per_hit)
			player_shield -= absorbed
			var pollution_damage := damage_per_hit - absorbed
			caused_pollution = caused_pollution or pollution_damage > 0
			if absorbed > 0:
				player_status_changed.emit()
			pollution += pollution_damage
			pollution_changed.emit()
			_log("%s 对玩家造成 %d 点伤害，护盾抵消 %d 点（污染 %d/%d）。" % [
				enemy.behavior.get_display_name(), pollution_damage, absorbed,
				pollution, pollution_max])
			if _check_combat_end():
				return true

	if action.clear_labor_after_attack:
		player_labor = 0
		player_status_changed.emit()
	if action.player_bleed_gain > 0 and (
			not action.player_bleed_requires_pollution or caused_pollution):
		_gain_player_bleed(action.player_bleed_gain)
	if action.self_bleed_reduction > 0:
		var removed_enemy_bleed := mini(enemy.bleed, action.self_bleed_reduction)
		enemy.bleed -= removed_enemy_bleed
		if removed_enemy_bleed > 0:
			enemy_states_changed.emit()
			_log("%s 清除自身 %d 层流血。" % [
				enemy.behavior.get_display_name(), removed_enemy_bleed])
	if action.shield_gain > 0:
		enemy.shield += action.shield_gain
		enemy.shield_expiry = action.shield_expiry
		_log("%s 获得 %d 点护盾。" % [
			enemy.behavior.get_display_name(), action.shield_gain])
	if action.labor_gain > 0:
		_gain_labor(action.labor_gain)
	if action.weak_turns > 0:
		player_weak_turns = maxi(player_weak_turns, action.weak_turns)
		player_status_changed.emit()
		_log("玩家获得 %d 回合虚弱。" % action.weak_turns)
	if action.heal_per_player_bleed > 0:
		var healed := player_bleed * action.heal_per_player_bleed
		var old_health := enemy.health
		enemy.health = mini(enemy.definition.max_health, enemy.health + healed)
		_log("%s 按玩家当前 %d 层流血恢复 %d 点生命（%d → %d）。" % [
			enemy.behavior.get_display_name(), player_bleed,
			enemy.health - old_health, old_health, enemy.health])
	if action.clear_player_bleed and player_bleed > 0:
		var cleared_bleed := player_bleed
		player_bleed = 0
		player_status_changed.emit()
		_log("%s 清空玩家 %d 层流血。" % [
			enemy.behavior.get_display_name(), cleared_bleed])
	enemy_states_changed.emit()
	return _check_combat_end()


func _gain_player_bleed(amount: int) -> void:
	if amount <= 0:
		return
	player_bleed += amount
	player_status_changed.emit()
	_log("玩家获得 %d 层流血（当前 %d）。" % [amount, player_bleed])
	for enemy in enemy_states:
		if not enemy.is_alive():
			continue
		for action in enemy.definition.actions:
			if action == null or action.required_player_bleed <= 0 \
					or player_bleed < action.required_player_bleed:
				continue
			if not enemy.behavior.queue_conditional_intent(action.intent_name):
				continue
			enemy_states_changed.emit()
			_log("%s 的流血达到 %d 层，锁定下次行动为「%s」。" % [
				enemy.behavior.get_display_name(), action.required_player_bleed,
				action.display_name if not action.display_name.is_empty() else action.intent_name])
			break


func _enemy_damage_per_hit(action: EnemyCombatAction) -> int:
	var damage_per_hit := action.damage_per_hit
	if action.bonus_damage_per_labor > 0:
		damage_per_hit += player_labor * action.bonus_damage_per_labor
	if player_unload_percent > 0:
		damage_per_hit = floori(
			damage_per_hit * (100.0 - clampi(player_unload_percent, 0, 100)) / 100.0)
	return damage_per_hit


func _effect_value(effect: CardEffectDefinition, injected: int) -> int:
	if effect.inject_threshold > 0:
		return effect.amount + floori(
			float(injected) / effect.inject_threshold) * effect.inject_bonus
	return effect.amount + effect.inject_bonus * injected


func _clear_extracted_energy() -> void:
	_extracted_points = 0
	_extracted_temporary_points = 0
	_extracted_energy_temporary_flags.clear()


func _gain_labor(amount: int) -> void:
	var old_labor := player_labor
	player_labor += amount
	_log("玩家获得 %d 层劳役（当前 %d）。" % [amount, player_labor])
	var threshold := COMBAT_RULES.player_labor_weakness_threshold
	if old_labor < threshold and player_labor >= threshold:
		player_weak_turns = maxi(player_weak_turns, COMBAT_RULES.labor_weakness_duration)
		_log("劳役达到 %d 层，玩家获得 %d 回合虚弱。" % [
			threshold, COMBAT_RULES.labor_weakness_duration])
	player_status_changed.emit()


func _damage_enemy(index: int, amount: int) -> void:
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive():
		return
	var had_shield := enemy.shield > 0
	var absorbed := mini(enemy.shield, amount)
	enemy.shield -= absorbed
	enemy.health = maxi(enemy.health - (amount - absorbed), 0)
	if had_shield and enemy.shield == 0:
		enemy.behavior.on_enemy_shield_broken()
	enemy_states_changed.emit()
	_log("%s 受到 %d 点伤害（生命 %d/%d，护盾 %d）。" % [
		enemy.behavior.get_display_name(), amount, enemy.health,
		enemy.definition.max_health, enemy.shield])
	_check_combat_end()


func _expire_enemy_shields(expiry: int) -> void:
	for enemy in enemy_states:
		if enemy.shield > 0 and enemy.shield_expiry == expiry:
			enemy.shield = 0
			enemy.shield_expiry = EnemyCombatAction.ShieldExpiry.NONE
			_log("%s 的护盾消失。" % enemy.behavior.get_display_name())
	enemy_states_changed.emit()


func _is_live_enemy(index: int) -> bool:
	var enemy := enemy_state(index)
	return enemy != null and enemy.is_alive()


func _check_combat_end() -> bool:
	if not _encounter_active or _combat_result != CombatResult.NONE:
		return _combat_result != CombatResult.NONE
	if pollution_max > 0 and pollution >= pollution_max:
		_finish_combat(CombatResult.DEFEAT)
		return true
	for enemy in enemy_states:
		if enemy.is_alive():
			return false
	_finish_combat(CombatResult.VICTORY)
	return true


func _finish_combat(result: CombatResult) -> void:
	if _combat_result != CombatResult.NONE:
		return
	_combat_result = result
	_aimed_card = null
	_extracted_points = 0
	_extracted_temporary_points = 0
	_extracted_energy_temporary_flags.clear()
	energy = maxi(energy - temporary_energy, 0)
	temporary_energy = 0
	player_shield = 0
	player_unload_percent = 0
	player_attribute_buff_percent = 0
	pending_energy = 0
	piles.end_battle()
	phase = Phase.FINISHED
	phase_changed.emit(phase)
	hand_changed.emit()
	enemy_states_changed.emit()
	player_status_changed.emit()
	var victory := result == CombatResult.VICTORY
	_log("战斗结束：%s。" % ("胜利" if victory else "失败"))
	combat_ended.emit(victory)


## 释放目标的名字（战斗日志）。
func _target_label(target: Node) -> String:
	if target == null:
		return "目标"
	return "「%s」" % target.name


## 能量的叫法随角色（云岚 = 「炁」，见 [`14_roles.md`]）；没配时用中性说法。
func _energy_name() -> String:
	if role != null and not role.energy_name.is_empty():
		return role.energy_name
	return "能量"


func _expire_temporary_energy() -> void:
	if temporary_energy <= 0:
		return
	var expired_energy := temporary_energy
	energy = maxi(energy - expired_energy, 0)
	temporary_energy = 0
	_log("玩家回合结束：%d 点临时%s消失。" % [expired_energy, _energy_name()])


func _log(message: String) -> void:
	print("[战斗] " + message)
	logged.emit(message)
