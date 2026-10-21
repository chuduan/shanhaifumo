extends RefCounted
class_name Battle

## **战斗模块**：回合阶段机 + 四个牌堆 + 能量。驱动 [`01_core_loop.md`] 定死的 8 个阶段。
##
## ## 本轮只做骨架（见 [`Priority_Backlog.md`] 的 `LOOP-1`）
## - **敌人不参与**：敌人回合的 3 个阶段照常走、但只记日志，没有敌人本体、没有敌人数值。
## - **胜负不判定**：`is_victory()` / `is_defeat()` 是占位，恒为 `false`。
## - **伤害只记日志**：出牌会算出伤害并累计到 `total_damage`，但不施加给任何目标。
## - **没有费用**：卡牌费用体系未定，所以**出牌不扣任何资源**。
## - **注能不参与计算**：`CardEffectDefinition.inject_bonus` 只记录数值（`CARD-7` 未定）。
##
## ## 不决定的事
## 这个类**只按已定规则办事**，规则没定的地方一律留空并记日志，不自己发明：
## 同一阶段内多效果的结算顺序、手牌上限、状态层数、胜负条件——都还没有。
##
## ## 用法
## ```gdscript
## var battle := Battle.new()
## battle.logged.connect(_on_log)
## battle.start(role)          # 战斗开始：卡组全部进抽牌堆
## battle.play_card(card)      # 出牌阶段
## battle.end_turn()           # 结束出牌阶段 → 结算 → 弃牌 → 敌人回合 → 下一轮
## ```
## 逻辑与界面完全分离：它不碰任何节点，界面靠信号与只读状态取值。

## 阶段改变时发出（参数是 `Phase`）。
signal phase_changed(next_phase: int)
## 一条战斗日志（骨架阶段主要靠它观察发生了什么）。
signal logged(message: String)
## 手牌变化（界面据此刷新手牌与牌堆数字）。
signal hand_changed()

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
	## 已结束（本骨架阶段没有判定，正常战斗不会进入）
	FINISHED,
}

## 四个牌堆（规则见 [`09_cards.md`]）。
var piles := CardPiles.new()

## 当前角色（取自它的抽牌数、能量、卡组）。
var role: RoleDefinition

## 当前能量。开局 = `RoleDefinition.starting_energy`，此后每个玩家回合开始时 +`energy_per_turn`
## （规则见 [`03_rules.md`]；**怎么花还没定**，所以出牌不扣它）。
var energy: int = 0

## 当前轮数，从 1 开始。
var round_number: int = 1

## 当前阶段。
var phase: Phase = Phase.NOT_STARTED

## 本次战斗累计算出的伤害（骨架阶段：只累计，不施加给任何目标）。
var total_damage: int = 0

## 最近一次出牌算出的伤害。
var last_damage: int = 0

## 正在瞄准的卡（`begin_aim()` 之后、`release_aim()` / `cancel_aim()` 之前）。
## 它**仍然属于手牌**，所以四个牌堆的张数守恒不会被破坏。
var _aimed_card: CardDefinition
## 已提取、尚未因卡牌使用而消耗的炁。
var _extracted_points: int = 0


## **战斗开始**（[`04_combat.md`] 生命周期第 1 步）：
## 卡组里的卡全部进抽牌堆、其余三堆清空 → 取开局能量 → 进入第一轮玩家回合。
func start(new_role: RoleDefinition) -> void:
	role = new_role
	round_number = 1
	total_damage = 0
	last_damage = 0
	_aimed_card = null
	_extracted_points = 0
	var deck: Array[CardDefinition] = []
	if role != null and role.deck != null:
		deck = role.deck.expand()
	piles.start_battle(deck)
	energy = role.starting_energy if role != null else 0
	_log("战斗开始：卡组 %d 张全部进抽牌堆，开局%s %d 点。" % [
		deck.size(), _energy_name(), energy])
	hand_changed.emit()
	_enter_phase(Phase.PLAYER_TURN_START)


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
	last_damage = 0
	_log("打出「%s」。" % card.display_name)
	_apply_effects(card, 0)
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
	_log("提取 1 点%s（待注入 %d 点）。" % [_energy_name(), _extracted_points])
	return true


## 退还 1 点已提取、尚未注入卡牌的能量。
func cancel_extraction() -> bool:
	if _aimed_card != null or _extracted_points <= 0:
		return false
	energy += 1
	_extracted_points -= 1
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
## `target` 目前只用于日志——敌人这一轮不参与，不掉血、不行动。
func release_aim(target: Node = null) -> bool:
	if _aimed_card == null:
		return false
	var card := _aimed_card
	if not piles.play_card(card):
		return false
	var injected := _extracted_points
	_aimed_card = null
	last_damage = 0
	_log("对%s释放「%s」（注入 %d 点）。" % [
		_target_label(target), card.display_name, injected])
	_apply_effects(card, injected)
	_extracted_points = 0
	hand_changed.emit()
	return true


## 正在瞄准的卡；没有在瞄准时为 null。
func aimed_card() -> CardDefinition:
	return _aimed_card


## 已提取、尚未注入卡牌的点数。
func extracted_points() -> int:
	return _extracted_points


## 如果现在释放，会打出多少伤害（准星上显示的就是这个数）。
## 只统计 `DAMAGE` 类效果：`amount + inject_bonus × 待注入点数`。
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
			total += effect.amount + effect.inject_bonus * injected
	return total


## 结束出牌阶段（界面的「回合结束」按钮）。之后自动走完：
## 结算 → 弃牌 → 敌人回合（3 个阶段，占位）→ 下一轮玩家回合开始。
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


## 手牌张数。
func hand_size() -> int:
	return piles.hand.size()


## 三个牌堆的当前张数，键与 `CardPiles.get_sizes()` 一致（`draw` / `discard` / `hand` / `exhaust`）。
func pile_sizes() -> Dictionary:
	return piles.get_sizes()


## 胜负判定——**占位**：敌人不参与、污染值也还没实现，所以恒为 `false`。
## 规则定下来后（`LOOP-7`）在这里实现，调用点留在 `InGame`。
func is_victory() -> bool:
	return false


## 同上，恒为 `false`。
func is_defeat() -> bool:
	return false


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


## 结算阶段：目前没有任何持续效果 / 状态，所以什么都不做。
func _player_resolve() -> void:
	_log("结算阶段：（还没有任何持续效果或状态，跳过）")
	_enter_phase(Phase.PLAYER_DISCARD)


## 弃牌阶段：规则允许"回合末**可选**丢弃任意数量手牌"，而"可选"意味着不弃牌也是合法选择，
## 所以骨架阶段**不自动弃牌**，也不提供选择（弃牌的**选择交互**还没做，见 `Priority_Backlog.md` 的 `LOOP-4`）。
func _player_discard() -> void:
	_log("弃牌阶段：（弃牌是可选操作，骨架阶段不自动弃牌）")
	_enter_phase(Phase.ENEMY_TURN_START)


## 敌人回合的 3 个阶段：**占位**——照常经过，但不驱动任何敌人（这轮敌人不参与）。
func _enemy_turn_start() -> void:
	_log("敌人回合 · 回合开始：（占位：敌人本轮不参与）")
	_enter_phase(Phase.ENEMY_ACT)


func _enemy_act() -> void:
	_log("敌人回合 · 敌人行动：（占位：敌人本轮不参与）")
	_enter_phase(Phase.ENEMY_TURN_END)


func _enemy_turn_end() -> void:
	_log("敌人回合 · 回合结束：（占位）")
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


func _apply_effect(effect: CardEffectDefinition, injected: int) -> void:
	match effect.kind:
		CardEffectDefinition.Kind.DAMAGE:
			var bonus := effect.inject_bonus * injected
			var amount := effect.amount + bonus
			last_damage += amount
			total_damage += amount
			if bonus != 0:
				_log("造成 %d 点伤害（%d + 注入 %d 点 × %d）。" % [
					amount, effect.amount, injected, effect.inject_bonus])
			else:
				_log("造成 %d 点伤害。" % amount)
			_log("（占位：敌人这一轮不参与，伤害只记录、不掉血。）")
		_:
			_log("遇到未知效果种类（%d），已跳过。" % effect.kind)


## 释放目标的名字（只用于日志；敌人这一轮不掉血、不行动）。
func _target_label(target: Node) -> String:
	if target == null:
		return "目标"
	return "「%s」" % target.name


## 能量的叫法随角色（云岚 = 「炁」，见 [`14_roles.md`]）；没配时用中性说法。
func _energy_name() -> String:
	if role != null and not role.energy_name.is_empty():
		return role.energy_name
	return "能量"


func _log(message: String) -> void:
	print("[战斗] " + message)
	logged.emit(message)
