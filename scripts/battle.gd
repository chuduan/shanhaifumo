extends RefCounted
class_name Battle

## 战斗阶段机、牌堆、敌人状态与数值结算；所有可调战斗数值存于 data 资源。

const COMBAT_RULES: CombatRules = preload("res://data/combat_rules.tres")

## 被动卡 id（见 [`09_cards.md`] 的云岚卡池）。被动卡不进牌堆，只按 id 挂效果。
const PASSIVE_QI_BODY_ORIGIN_FLOW := "qi_body_origin_flow"
const PASSIVE_FIVE_CALAMITIES := "five_calamities_of_malignant_qi"
const PASSIVE_YINYANG_WUJI := "yinyangwuji"
const PASSIVE_DAOHE_WUXING := "daohewuxing"

## 风压档位名（下标即 `wind_pressure`）。
const WIND_PRESSURE_NAMES: Array[String] = ["微风", "劲风", "狂风"]
## 风压的来源敌人（山挥）：它死亡后风压消散。
const SHANHUI_ENEMY_ID := "shanhui"
## 䖺䗤（旱兆的来源）：它倒下后清空玩家的旱兆层数。
const TIAORONG_ENEMY_ID := "tiaorong"
## 蜚的绝境场地名（下标即 `fei_field`）。
const FEI_FIELD_NAMES: Array[String] = ["无场地", "竭水之域", "死草之域", "大疫之域"]
## 场地的来源敌人（蜚）：它倒下后场地与场地状态一并清除。
const FEI_ENEMY_ID := "fei"
## 诸怀本体与三个器官的敌人 id（器官全部清空时解除本体的「无实体」）。
const ZHUHUAI_ENEMY_ID := "zhuhuai"
const ZHUHUAI_ORGAN_IDS: Array[String] = [
	"zhuhuai_horn", "zhuhuai_eye", "zhuhuai_ear"]
## 鼓 / 钦䲹（双神共战）：死亡后战场留下减益，两者都存活时才判定「帝乃戮之」。
const GU_ENEMY_ID := "gu"
const QINPEI_ENEMY_ID := "qinpei"

## 阶段改变时发出（参数是 `Phase`）。
signal phase_changed(next_phase: int)
## 一条战斗日志。
signal logged(message: String)
## 手牌变化（界面据此刷新手牌与牌堆数字）。
signal hand_changed()
signal enemy_states_changed()
signal pollution_changed()
signal player_status_changed()
## 「进度」变化（造成 / 受到伤害累积、或攒够阈值换能量）时发出，界面据此刷新 HUD。
signal progress_changed()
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
## **第二种能量**（无极 = 「阳」）。与 `energy` **分开计数**：开局 =
## `RoleDefinition.secondary_starting_energy`，此后每回合 +`secondary_energy_per_turn`。
## 角色只有一种能量时它恒为 0（见 `has_secondary_energy()`）。
var secondary_energy: int = 0

## 本回合已经打出的**非被动卡**张数；由「能量枯竭」的剩余层数反推，玩家回合开始时清零。
var cards_played_this_turn: int = 0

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
## 玩家状态栏（决策 #162）：状态从这里增删；下面的 `player_*` 是兼容旧代码的别名属性。
var player_status_bag: StatusBag = StatusBag.new()
const STATUS_CATALOG: StatusCatalog = preload("res://data/status_catalog.tres")

var player_labor: int:
	get: return player_status_bag.value_of("labor")
	set(value): _set_player_status("labor", value)
## 玩家虚弱剩余的玩家回合数。
var player_weak_turns: int:
	get: return player_status_bag.value_of("weak")
	set(value): _set_player_status("weak", value)
## 玩家流血层数，在玩家回合结算阶段按层数增加污染。
var player_bleed: int:
	get: return player_status_bag.value_of("bleed")
	set(value): _set_player_status("bleed", value)
## 待生效的眴目：敌人行动施加，下一个玩家回合开始时把「能量枯竭」压到该值。
var player_action_limit_pending: int:
	get: return player_status_bag.value_of("dazzle")
	set(value): _set_player_status("dazzle", value)
## 「中毒」层数（三足鳖、相繇、玄蛇等）：玩家回合开始受到「层数」点伤害（按污染值结算），
## 然后层数 -1；不触发「玩家实际受伤」类效果。
var player_poison: int:
	get: return player_status_bag.value_of("poison")
	set(value): _set_player_status("poison", value)
## 「缠绞」层数（玄蛇）：玩家回合结束受到「层数」点伤害（按污染值结算），层数不自动减少。
var player_tangle: int:
	get: return player_status_bag.value_of("tangle")
	set(value): _set_player_status("tangle", value)
## 「旱兆」层数（䖺䗤）：玩家降低污染值时先被层数抵消，抵消多少消耗多少。
var player_drought: int:
	get: return player_status_bag.value_of("drought")
	set(value): _set_player_status("drought", value)
## 「恐惧」（朱獳「恐鸣」）：持有期间无法打出能造成伤害的牌；玩家回合结束消失。
var player_fear: bool:
	get: return player_status_bag.has("fear")
	set(value): _set_player_status("fear", 1 if value else 0)
## 「脆弱」层数（蜚「死草之域」、钦䲹死后的大兵）：玩家获得的护盾量 -50%，每回合结束 -1 层。
var player_fragile: int:
	get: return player_status_bag.value_of("fragile")
	set(value): _set_player_status("fragile", value)
## 「灼烧」层数（鼓「旱魃吐息」、鼓死后的大旱）：玩家回合结束受到「层数」点伤害（按污染值结算），
## 然后层数 -1。
var player_burn: int:
	get: return player_status_bag.value_of("burn")
	set(value): _set_player_status("burn", value)
## 蜚的绝境场地：0 无 / 1 竭水之域 / 2 死草之域 / 3 大疫之域（由「独眼换域」切换）。
var fei_field: int = 0
## 蜚本回合刚换过场地：换场回合不再额外施加每回合的 1 层。
var fei_just_shifted: bool = false

## 上一个玩家回合是否处于恐惧（朱獳「自詨」在敌人行动时判定）。
var player_feared_last_turn: bool = false
## 玩家护盾值，在下一玩家回合开始时清除。
var player_shield: int:
	get: return player_status_bag.value_of("shield")
	set(value): _set_player_status("shield", value)
## 战场风压档位：0 微风 / 1 劲风 / 2 狂风（山挥专属，山挥死亡后清除）。
var wind_pressure: int = 0
## 玩家伤害减免比例，在下一玩家回合开始时清除。
var player_damage_reduction_percent: int:
	get: return player_status_bag.value_of("damage_reduction")
	set(value): _set_player_status("damage_reduction", value)
## 玩家造成伤害与获得护盾的增幅，在下一玩家回合开始时清除。
var player_attribute_buff_percent: int:
	get: return player_status_bag.value_of("attribute_buff")
	set(value): _set_player_status("attribute_buff", value)

# ---- 无极专属（决策 #112 / #114）----
## 「阴阳」标记：0 = 阳（每关开局），1 = 阴。打出注入阴 / 阳能量的卡后改变。
var yin_yang_state: int:
	get: return player_status_bag.value_of("yin_yang")
	set(value): _set_player_status("yin_yang", value)
## 「五行」标记：`CardDefinition.Element` 的值（0 = 无）。打出一张卡后改成该卡的五行。
var element_state: int:
	get: return player_status_bag.value_of("five_elements")
	set(value): _set_player_status("five_elements", value)
## 力量：每点使攻击牌的每段**基础伤害** +1（兑·幻泽「夺取」可获得）。
var player_temporary_strength: int:
	get: return player_status_bag.value_of("temp_strength")
	set(value): _set_player_status("temp_strength", value)
var player_strength: int:
	get: return player_status_bag.value_of("strength")
	set(value): _set_player_status("strength", value)
## 敏捷：每点使生成的护盾 +1，**先于百分比增减**（决策 #112）。
var player_agility: int:
	get: return player_status_bag.value_of("agility")
	set(value): _set_player_status("agility", value)
## 「土生金」剩余回合数：>0 时造成的伤害 +5%（**每层不叠加**，层数 = 持续回合数，决策 #137）。
var earth_metal_turns: int = 0
## 「金生水」剩余回合数：>0 时受到的伤害 -5%（同上，层数 = 持续回合数）。
var metal_water_turns: int = 0
## 存血：坤·黄裳记录的本回合损失的生命值。
var stored_blood: int:
	get: return player_status_bag.value_of("stored_blood")
	set(value): _set_player_status("stored_blood", value)
var _storing_blood: bool = false
## 跨回合保留的那部分护盾：玩家回合开始清盾时它会留下（决策 #112）。
var retained_shield: int:
	get: return player_status_bag.value_of("eternal_shield")
	set(value): _set_player_status("eternal_shield", value)
## 「伤害减免」剩余回合数；>0 时不在玩家回合开始清除。
var player_damage_reduction_turns: int:
	get: return player_status_bag.turns_of("damage_reduction")
	set(value): player_status_bag.set_turns("damage_reduction", value)
## 巽·申命：下一张卡额外打出一次；额外那一次会「附带」这么多点阴。
var extra_cast_pending: bool = false
var extra_cast_yin_bonus: int = 0
## 风像残影：生命值与复制效能（0 = 没有残影）。
var clone_health: int = 0
var clone_efficiency_percent: int = 0
## 本轮已经打出的伤害总量（乾·潜龙在敌人回合结束时按比例回响）。
var damage_dealt_this_round: int = 0
## 「惊雷启蛰·计数」剩余回合；归零时移除所有敌人的惊雷启蛰。
var thunder_count_turns: int:
	get: return player_status_bag.value_of("thunder_count")
	set(value): _set_player_status("thunder_count", value)
## 黄裳：剩余回合内「受到的污染值」转为存血。
var yellow_robe_turns: int:
	get: return player_status_bag.value_of("huangshang")
	set(value): _set_player_status("huangshang", value)
## 水镜：剩余回合内损失护盾时反击来源。
var water_mirror_turns: int:
	get: return player_status_bag.value_of("water_mirror")
	set(value): _set_player_status("water_mirror", value)
## 申命：还能让几张打出的卡额外打一次。
var shenming_layers: int:
	get: return player_status_bag.value_of("shenming")
	set(value): _set_player_status("shenming", value)
## 潜龙·守：本轮受伤的 X% 转化为所有敌人的潜龙·攻。
var hidden_dragon_guard_percent: int:
	get: return player_status_bag.value_of("hidden_dragon_guard")
	set(value): _set_player_status("hidden_dragon_guard", value)

## 内部：防止「惊雷启蛰」在它自己造成的伤害里无限递归。
var _triggering_enemy_change: bool = false
## 内部：当前这条效果是否强制作用于全体敌人（`CardEffectDefinition.apply_to_all`）。
var _effect_force_all: bool = false
## 「阴阳无极·相合」给**本张卡**的临时增强百分比，结算完这张卡后清零。
var _cast_bonus_percent: int = 0
## 上一张带五行标记的卡的五行（「道合五行」用）；0 = 还没有。
var last_card_element: int = 0
## 玩家属性增幅的剩余回合数；>0 时不在玩家回合开始清除（「生金」用，万炁归元仍是 0）。
var player_attribute_buff_turns: int:
	get: return player_status_bag.turns_of("attribute_buff")
	set(value): player_status_bag.set_turns("attribute_buff", value)
## 下个玩家回合开始时获得的炁。
var pending_energy: int = 0
## 鹿蜀奇遇带来的力量（跨战斗保留至本关结束）与荆棘（本场战斗）。
var event_strength: int = 0
var event_thorns: int = 0
## 赤尾引火：本局内每段命中施加的灼烧层数。
var run_burn_per_hit: int = 0
## 白首夺髓的一次性污染保护。
var event_pollution_protection_value: int = 0
var event_double_opening_attacks: bool = false
var _skip_first_player_turn: bool = false

## **能量枯竭**的层数 = 本回合**还剩几张非被动卡可以打出**（见 [`02_entities.md`] 的状态约定）。
## 开局与每个玩家回合开始时重置为角色的**出牌数**（`RoleDefinition.max_cards_per_turn`），
## 每成功打出一张非被动卡减 1，减到 0 就不能再出牌。角色没有出牌数时它为 0 且**不构成限制**。
## **不可移除**：它不在 `CombatRules.negative_player_status_ids` 里，所以「静炁凝神」不会选中它。
var player_energy_depletion: int:
	get: return player_status_bag.value_of("energy_depletion")
	set(value): _set_player_status("energy_depletion", value)

## **进度**：造成或受到 1 点**实际伤害**累积 `role.progress_per_damage` 点，攒够
## `role.progress_per_energy` 点自动换 1 点能量（余数保留，见 [`03_rules.md`]）。
## **每场战斗从 0 开始**（`start()` / `_finish_combat()` 都清零）；阈值为 0 的角色不启用。
var progress: int:
	get: return player_status_bag.value_of("progress")
	set(value): _set_player_status("progress", value)

## 本场战斗装配的**被动卡**（来自卡组的 `passive_card`，不进入牌堆）。
var passive_card: CardDefinition
## 「煞炁五劫」的进度：已使用炁对 `calamities_qi_per_strike` 的余数（0 到 阈值-1）。
var passive_qi_progress: int = 0
## 「炁体源流」本回合锁定的增伤 / 减伤值：**玩家回合开始、拿到本回合的炁之后计算一次**，
## 之后整个玩家回合都不再变（出炁、提取、注入都不影响）。见 `_refresh_passive_qi_snapshot()`。
var passive_damage_bonus_value: int = 0
var passive_damage_reduction_value: int = 0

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
## 每个已提取点来自哪一池能量（0 = 主能量，1 = 第二种能量），与提取顺序一一对应。
var _extracted_energy_kinds: Array[int] = []
var _ultimate_used_round: int = -1


## **战斗开始**（[`04_combat.md`] 生命周期第 1 步）：
## 卡组里的卡全部进抽牌堆、其余三堆清空 → 取开局能量 → 进入第一轮玩家回合。
## `starting_energy_override` 非负时覆盖角色的开局能量；
## `starting_pollution_override` 非负时覆盖开局污染值（污染值像炁一样跨战斗保留）。
func start(new_role: RoleDefinition,
		enemy_ids: PackedStringArray = PackedStringArray(),
		starting_energy_override: int = -1,
		deck_override: DeckDefinition = null,
		starting_pollution_override: int = -1,
		event_option: EventOptionDefinition = null,
		new_run_burn_per_hit: int = 0,
		starting_event_strength_override: int = -1) -> bool:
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
	if starting_pollution_override >= 0:
		pollution = starting_pollution_override
	player_status_bag.clear()
	player_labor = 0
	player_weak_turns = 0
	player_bleed = 0
	player_action_limit_pending = 0
	player_poison = 0
	player_tangle = 0
	player_drought = 0
	player_fear = false
	player_feared_last_turn = false
	player_fragile = 0
	player_burn = 0
	fei_field = 0
	fei_just_shifted = false
	player_shield = 0
	wind_pressure = 0
	player_damage_reduction_percent = 0
	player_attribute_buff_percent = 0
	player_attribute_buff_turns = 0
	last_card_element = 0
	_cast_bonus_percent = 0
	yin_yang_state = 0
	element_state = 0
	player_strength = 0
	player_agility = 0
	stored_blood = 0
	_storing_blood = false
	retained_shield = 0
	player_damage_reduction_turns = 0
	extra_cast_pending = false
	clone_health = 0
	clone_efficiency_percent = 0
	damage_dealt_this_round = 0
	thunder_count_turns = 0
	yellow_robe_turns = 0
	water_mirror_turns = 0
	shenming_layers = 0
	hidden_dragon_guard_percent = 0
	pending_energy = 0
	event_strength = starting_event_strength_override \
		if starting_event_strength_override >= 0 \
		else (event_option.next_battle_strength if event_option != null else 0)
	event_thorns = event_option.next_battle_thorns if event_option != null else 0
	run_burn_per_hit = maxi(new_run_burn_per_hit, 0)
	_skip_first_player_turn = event_option != null \
		and event_option.next_battle_skip_player_turn
	event_double_opening_attacks = event_option != null \
		and event_option.next_battle_double_opening_attacks
	event_pollution_protection_value = event_option.next_battle_pollution_protection_value \
		if event_option != null else 0
	round_number = 1
	total_damage = 0
	last_damage = 0
	_aimed_card = null
	_extracted_points = 0
	_extracted_temporary_points = 0
	_extracted_energy_temporary_flags.clear()
	_extracted_energy_kinds.clear()
	temporary_energy = 0
	secondary_energy = role.secondary_starting_energy if role != null else 0
	cards_played_this_turn = 0
	player_energy_depletion = _cards_per_turn()
	_ultimate_used_round = -1
	_active_target_index = -1
	passive_card = starting_deck.passive_card if starting_deck != null else null
	passive_qi_progress = 0
	progress = 0
	passive_damage_bonus_value = 0
	passive_damage_reduction_value = 0
	var deck: Array[CardDefinition] = []
	if starting_deck != null:
		deck = starting_deck.expand()
	piles.start_battle(deck)
	energy = role.starting_energy if role != null else 0
	if starting_energy_override >= 0:
		energy = starting_energy_override
	for enemy_state in enemy_states:
		enemy_state.behavior.on_combat_start(enemy_state.definition)
		_apply_starting_statuses(enemy_state)
		if enemy_state.definition.starting_labor_gain > 0:
			_gain_labor(enemy_state.definition.starting_labor_gain)
	enemy_states_changed.emit()
	pollution_changed.emit()
	player_status_changed.emit()
	_log("战斗开始：卡组 %d 张全部进抽牌堆，开局%s %d 点、污染 %d/%d，敌人 %d 名。" % [
		deck.size(), _energy_name(), energy, pollution, pollution_max, enemy_states.size()])
	if has_secondary_energy():
		_log("战斗开始：开局%s %d 点。" % [
			secondary_energy_name(), secondary_energy])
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
	if not can_play_more_cards():
		_log("本回合已经打出 %d 张，不能再出牌了。" % cards_played_this_turn)
		return false
	if card == null or not piles.hand.has_card(card):
		_log("这张牌不在手牌里，不能出牌。")
		return false
	if player_fear and _card_can_damage(card):
		_log("恐惧：本回合无法打出能造成伤害的牌。")
		return false
	if _has_downed_enemy() and _card_can_damage(card):
		_log("%s 正在倒地，本回合只能进行非攻击行动。" % _downed_enemy_name())
		return false
	if card.needs_target_for_mode(_mode_name_for(card)):
		_log("「%s」需要指定目标，不能直接打出。" % card.display_name)
		return false
	if not piles.play_card(card):
		return false
	var injected := _extracted_points
	_consume_energy_depletion()
	last_damage = 0
	_log("打出「%s」（注入 %d 点%s）。" % [
		card.display_name, injected, _energy_name()])
	_apply_effects(card, injected)
	_spend_qi_for_passive(injected)
	_clear_extracted_energy()
	_clamp_energy_to_max()
	hand_changed.emit()
	return true


## **拿起**一张手牌：它**留在手牌里**（四堆守恒不破），只是界面把它浮到屏幕中央。
## 带目标的卡要在瞄准后 `release_aim(目标)`；不需要目标的卡也是拿起后再单击释放（`release_aim()`）。
## 已提取的能量保留为待注入状态；使用卡牌时注入，取消后仍可继续携带。
func begin_aim(card: CardDefinition) -> bool:
	if phase != Phase.PLAYER_PLAY:
		_log("现在不是出牌阶段，不能出牌。")
		return false
	if card == null or not piles.hand.has_card(card):
		_log("这张牌不在手牌里，不能出牌。")
		return false
	if player_fear and _card_can_damage(card):
		_log("恐惧：本回合无法打出能造成伤害的牌。")
		return false
	if _has_downed_enemy() and _card_can_damage(card):
		_log("%s 正在倒地，本回合只能进行非攻击行动。" % _downed_enemy_name())
		return false
	if not card.needs_target_for_mode(_mode_name_for(card)):
		_log("拿起「%s」（待注入 %d 点%s）：再次单击释放。" % [
			card.display_name, _extracted_points, _energy_name()])
	else:
		_log("拿起「%s」（待注入 %d 点%s，预计伤害 %d）：移动到目标上释放。" % [
			card.display_name, _extracted_points, _energy_name(), aimed_damage()])
	_aimed_card = card
	return true


## 从当前能量中提取 1 点，等待注入下一张瞄准的卡。
## `kind` 0 = 主能量（云岚的炁 / 无极的阴），1 = 第二种能量（无极的阳）——两池**分开计数**。
func extract_point(kind: int = 0) -> bool:
	if phase != Phase.PLAYER_PLAY or _aimed_card != null:
		return false
	# 没有「阴阳无极」被动卡时，阴 / 阳**不能同时提取**：切换种类会先退回另一种已提取的点数（决策 #137）。
	if not has_passive_card(PASSIVE_YINYANG_WUJI):
		var other_kind := 1 - kind
		if _extracted_energy_kinds.has(other_kind):
			while cancel_extraction(other_kind):
				pass
			_log("没有「阴阳无极」：已退回全部%s，改为提取%s。" % [
				energy_name_of_kind(other_kind), energy_name_of_kind(kind)])
	if kind == 1:
		if secondary_energy <= 0:
			_log("没有%s可提取了。" % secondary_energy_name())
			return false
		secondary_energy -= 1
		_extracted_points += 1
		_extracted_energy_temporary_flags.append(false)
		_extracted_energy_kinds.append(1)
		_log("提取 1 点%s（待注入 %d 点）。" % [secondary_energy_name(), _extracted_points])
		return true
	if energy <= 0:
		_log("没有%s可提取了。" % _energy_name())
		return false
	energy -= 1
	_extracted_points += 1
	var extracted_temporary := temporary_energy > 0
	_extracted_energy_temporary_flags.append(extracted_temporary)
	_extracted_energy_kinds.append(0)
	if extracted_temporary:
		temporary_energy -= 1
		_extracted_temporary_points += 1
	_log("提取 1 点%s（待注入 %d 点）。" % [_energy_name(), _extracted_points])
	return true


## 退还 1 点已提取、尚未注入卡牌的能量。
## `kind` 指定要退还给哪一池；**必须与当初提取的那一点同池**，否则会凭空造能量。
func cancel_extraction(kind: int = 0) -> bool:
	if _aimed_card != null or _extracted_points <= 0:
		return false
	if not _extracted_energy_kinds.has(kind):
		return false
	var restore_index := _extracted_energy_kinds.rfind(kind)
	_extracted_energy_kinds.remove_at(restore_index)
	var restored_temporary: bool = _extracted_energy_temporary_flags[restore_index]
	_extracted_energy_temporary_flags.remove_at(restore_index)
	_extracted_points -= 1
	if kind == 1:
		secondary_energy += 1
		_log("取消提取，退回 1 点%s（剩余待注入 %d 点）。" % [
			secondary_energy_name(), _extracted_points])
		return true
	energy += 1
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


## **使用拿起的卡**：进弃牌堆、注入全部已提取的炁并结算效果。
## 带目标的卡必须给一个存活敌人；不需要目标的卡传 `null` 即可。
func release_aim(target: Node = null, target_index: int = -1) -> bool:
	if _aimed_card == null:
		return false
	if not can_play_more_cards():
		_log("本回合已经打出 %d 张，不能再出牌了。" % cards_played_this_turn)
		return false
	var needs_target := _aimed_card.needs_target_for_mode(_mode_name_for(_aimed_card))
	if needs_target and _encounter_active and not _is_live_enemy(target_index):
		_log("释放失败：必须指定一名仍在战斗中的敌人。")
		return false
	var card := _aimed_card
	if not piles.play_card(card):
		return false
	var injected := _extracted_points
	_aimed_card = null
	_consume_energy_depletion()
	_active_target_index = target_index
	last_damage = 0
	_log("对%s释放「%s」（注入 %d 点）。" % [
		_target_label(target), card.display_name, injected])
	_apply_effects(card, injected)
	_active_target_index = -1
	_spend_qi_for_passive(injected)
	_clear_extracted_energy()
	hand_changed.emit()
	return true


## 正在瞄准的卡；没有在瞄准时为 null。
func aimed_card() -> CardDefinition:
	return _aimed_card


## 拿起的这张卡是否需要玩家指定敌人目标（不需要的卡单击一次拿起、再单击即释放）。
func aimed_card_needs_target() -> bool:
	return _aimed_card != null \
		and _aimed_card.needs_target_for_mode(_mode_name_for(_aimed_card))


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


## 恐惧期间能否打出：只要这张卡带有能造成伤害的效果就不行。
func _card_can_damage(card: CardDefinition) -> bool:
	if card == null:
		return false
	for effect in card.effects:
		if effect == null:
			continue
		match effect.kind:
			CardEffectDefinition.Kind.DAMAGE, \
			CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES, \
			CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL, \
			CardEffectDefinition.Kind.DAMAGE_DIRECT:
				return true
	return false


## 结束出牌阶段（界面的「回合结束」按钮）。
## 之后自动推进；**弃牌阶段有手牌时会停下来等选择**（见 `is_discard_selectable()`）。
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


## 是否正在等玩家选择要丢弃的手牌（界面据此显示弃牌界面并收下选择）。
func is_discard_selectable() -> bool:
	return phase == Phase.PLAYER_DISCARD


## 确认弃牌：把 `indices`（手牌下标）指定的牌丢进弃牌堆，然后结束弃牌阶段。
## **可以一张都不选**——弃牌是可选操作（[`01_core_loop.md`] 不变量 1）。
func confirm_discard(indices: Array = []) -> bool:
	if phase != Phase.PLAYER_DISCARD:
		_log("当前阶段不能弃牌。")
		return false
	var hand := piles.hand.get_cards()
	var sorted_indices := indices.duplicate()
	sorted_indices.sort()
	sorted_indices.reverse()
	var discarded := 0
	for raw_index in sorted_indices:
		var index := int(raw_index)
		if index < 0 or index >= hand.size():
			continue
		if piles.discard_card(hand[index]):
			discarded += 1
	_log("弃牌阶段：丢弃 %d 张手牌，剩余 %d 张。" % [discarded, piles.hand.size()])
	hand_changed.emit()
	_end_discard_phase()
	return true


## 弃牌阶段的收尾：到期护盾、剩余临时炁，然后进入敌人回合。
func _end_discard_phase() -> void:
	_expire_temporary_energy()
	_enter_phase(Phase.ENEMY_TURN_START)


## 是否正在等玩家出牌（界面据此决定「回合结束」按钮能不能点）。
func is_playable() -> bool:
	return phase == Phase.PLAYER_PLAY


## 角色是否还有**第二种能量**（无极的「阳」）。没有时第二种能量恒为 0，界面也不显示它。
func has_secondary_energy() -> bool:
	return role != null and not role.secondary_energy_name.is_empty()


## 第二种能量的叫法；角色没有第二种能量时返回「能量」。
func secondary_energy_name() -> String:
	if role != null and not role.secondary_energy_name.is_empty():
		return role.secondary_energy_name
	return "能量"


## 进度的叫法（角色可自定义，例如「妖力」）；角色没配时叫「进度」。
func progress_name() -> String:
	if role != null and not role.progress_name.is_empty():
		return role.progress_name
	return "进度"


## 多少点进度换 1 点能量；`0` = 这个角色不启用进度。
func progress_threshold() -> int:
	if role == null:
		return 0
	return maxi(role.progress_per_energy, 0)


## HUD 用的进度文本（例如「3/10」）；角色不启用进度时返回空串。
func progress_ratio_text() -> String:
	var threshold := progress_threshold()
	if threshold <= 0:
		return ""
	return "%d/%d" % [progress, threshold]


## 某一池能量当前的点数：`kind` 0 = 主能量（云岚的炁 / 无极的阴），1 = 第二种能量（无极的阳）。
func energy_of_kind(kind: int) -> int:
	return secondary_energy if kind == 1 else energy


## 某一池能量里**已提取、尚未注入**的点数。
func extracted_points_of_kind(kind: int) -> int:
	return _extracted_energy_kinds.count(kind)


## 某种能量的叫法：`kind` 0 = 主能量，1 = 第二种能量。
func energy_name_of_kind(kind: int) -> String:
	return secondary_energy_name() if kind == 1 else _energy_name()


## 第 `index` 个已提取的点数属于哪一池（0 = 主能量，1 = 第二种能量）。
func extracted_kind_at(index: int) -> int:
	if index < 0 or index >= _extracted_energy_kinds.size():
		return 0
	return _extracted_energy_kinds[index]


## 手牌卡面该显示**哪一路描述**（决策 #137）：有已提取的点数就按提取的种类（阴 / 阳 / 阴阳），
## 一点都没提取就按玩家当前的阴阳状态。云岚的卡（没有阴阳标记）返回 `default`。
func card_display_mode(definition: CardDefinition) -> String:
	if definition == null or definition.polarity == CardDefinition.Polarity.NONE:
		return "default"
	var yin_points := extracted_points_of_kind(0)
	var yang_points := extracted_points_of_kind(1)
	if yin_points > 0 and yang_points > 0:
		return "both"
	if yin_points > 0:
		return "yin"
	if yang_points > 0:
		return "yang"
	return "yin" if yin_yang_state == 1 else "yang"


## 本回合还能不能再打出一张非被动卡（「能量枯竭」还有层数才行）。
func can_play_more_cards() -> bool:
	if _cards_per_turn() <= 0:
		return true
	return player_energy_depletion > 0


## 本回合已经打出的非被动卡张数（玩家回合开始时清零）。
func played_cards_this_turn() -> int:
	return cards_played_this_turn


## 角色的**出牌数**（每回合能打出的非被动卡张数）；0 表示不限制。
func cards_per_turn() -> int:
	return _cards_per_turn()


## 角色是否带「能量枯竭」这个状态——只有配了**出牌数**的角色才有（云岚、无极都有）。
func has_energy_depletion() -> bool:
	return _cards_per_turn() > 0


## 角色的出牌数（`RoleDefinition.max_cards_per_turn`，0 = 不限制）。
func _cards_per_turn() -> int:
	return maxi(role.max_cards_per_turn, 0) if role != null else 0


## 用掉一层「能量枯竭」：打出一张非被动卡后调用。层数归零后本回合就不能再出牌。
func _consume_energy_depletion() -> void:
	cards_played_this_turn += 1
	if _cards_per_turn() <= 0:
		return
	player_energy_depletion = maxi(player_energy_depletion - 1, 0)
	player_status_changed.emit()
	if player_energy_depletion == 0:
		_log("能量枯竭：本回合已打出 %d 张牌，不能再出牌。" % cards_played_this_turn)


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
	var state := enemy_state(index)
	if state != null and state.behavior != null and state.behavior.stun_pending:
		return state.definition.action_for("stunned")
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
	return _enemy_damage_after_modifiers(action, enemy_state(index))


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
	# 朱獳的「自詨」状态只在上一玩家回合结束后保留，回合开始清除。
	for enemy in enemy_states:
		if enemy != null:
			enemy.status_bag.remove("zhuru_huming", 1 << 20)
			enemy.status_bag.remove("zhuru_kongming", 1 << 20)
	var status_changed := false
	# 多阶段 BOSS：上个回合倒地的敌人在此重生，进入下一阶段（九尾狐「九尾与阶段」）。
	if _encounter_active:
		for enemy in enemy_states:
			if enemy.is_downed():
				_revive_next_stage(enemy)
	# 跨回合保留的护盾留下，其余在回合开始清除（决策 #112 的「护盾保留」）
	var kept_shield := mini(retained_shield, player_shield)
	if player_shield != kept_shield:
		player_shield = kept_shield
		status_changed = true
	retained_shield = kept_shield
	if player_damage_reduction_percent > 0:
		if player_damage_reduction_turns > 0:
			player_damage_reduction_turns -= 1
			if player_damage_reduction_turns == 0:
				player_damage_reduction_percent = 0
				status_changed = true
		else:
			player_damage_reduction_percent = 0
			status_changed = true
	if yellow_robe_turns > 0:
		yellow_robe_turns -= 1
		player_status_changed.emit()
	if water_mirror_turns > 0:
		water_mirror_turns -= 1
		player_status_changed.emit()
	damage_dealt_this_round = 0
	if player_attribute_buff_percent > 0:
		if player_attribute_buff_turns > 0:
			player_attribute_buff_turns -= 1
			if player_attribute_buff_turns == 0:
				player_attribute_buff_percent = 0
				status_changed = true
		else:
			player_attribute_buff_percent = 0
			status_changed = true
	if pending_energy > 0:
		energy += pending_energy
		_log("回合开始：炁行丹田获得 %d 点%s，当前 %d 点。" % [
			pending_energy, _energy_name(), energy])
		pending_energy = 0
		status_changed = true
	# 回合开始：能量枯竭重置为角色的出牌数（不可移除，但每回合会恢复）
	cards_played_this_turn = 0
	if _cards_per_turn() > 0 and player_energy_depletion != _cards_per_turn():
		player_energy_depletion = _cards_per_turn()
		status_changed = true
	# 眴目：敌人行动时施加的限制在这个玩家回合生效，把能量枯竭压到上限
	if player_action_limit_pending > 0:
		player_energy_depletion = mini(player_energy_depletion, player_action_limit_pending)
		_log("眴目：本回合最多打出 %d 张牌（能量枯竭 %d）。" % [
			player_action_limit_pending, player_energy_depletion])
		player_action_limit_pending = 0
		status_changed = true
	# 中毒：回合开始受到「层数」点伤害（按污染值结算），然后层数 -1。
	if player_poison > 0:
		var poison_damage := player_poison
		player_poison -= 1
		pollution += poison_damage
		pollution_changed.emit()
		player_status_changed.emit()
		_log("中毒：受到 %d 点伤害（污染 %d/%d），中毒剩余 %d 层。" % [
			poison_damage, pollution, pollution_max, player_poison])
		if _check_combat_end():
			return
	# 旱兆：由在场的敌人被动在玩家回合开始时施加（䖺䗤「见则大旱」）。
	if _encounter_active:
		var drought_changed := false
		for enemy in enemy_states:
			if not enemy.is_alive():
				continue
			var drought_gain := enemy.behavior.on_player_turn_start()
			if drought_gain <= 0:
				continue
			player_drought += drought_gain
			drought_changed = true
			_log("%s 使旱兆增加 %d 层（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), drought_gain, player_drought])
		if drought_changed:
			player_status_changed.emit()
	if status_changed:
		player_status_changed.emit()
	if _encounter_active:
		for enemy in enemy_states:
			if enemy.is_alive():
				# 诸怀本体这类敌人被眩晕时保持原意图，游标不推进，眩晕结束后从原进度继续。
				if enemy.behavior.stun_pending and enemy.behavior.hold_intent_when_stunned():
					continue
				enemy.behavior.prepare_enemy_intent(round_number)
				var adjusted_intent := enemy.behavior.adjust_intent(
					enemy.behavior.get_intent(), enemy, enemy_states)
				if adjusted_intent != enemy.behavior.get_intent():
					enemy.behavior.override_intent(adjusted_intent)

					_log("%s 的意图调整为「%s」。" % [
						enemy.behavior.get_display_name(),
						_intent_display_name(enemy, adjusted_intent)])
				_log("%s 的意图：%s。" % [
					enemy.behavior.get_display_name(),
					_intent_display_name(enemy, enemy.behavior.get_intent())])
		enemy_states_changed.emit()
	if round_number > 1 and role != null and role.energy_per_turn > 0:
		energy += role.energy_per_turn
		_log("回合开始：回复 %d 点%s，当前 %d 点。" % [
			role.energy_per_turn, _energy_name(), energy])
	if round_number > 1 and role != null and role.secondary_energy_per_turn > 0:
		secondary_energy += role.secondary_energy_per_turn
		_log("回合开始：回复 %d 点%s，当前 %d 点。" % [
			role.secondary_energy_per_turn, secondary_energy_name(), secondary_energy])
	_refresh_passive_qi_snapshot()
	if _skip_first_player_turn and round_number == 1:
		_skip_first_player_turn = false
		_log("奇遇代价：跳过第一个玩家回合，敌人照常行动。")
		_enter_phase(Phase.ENEMY_TURN_START)
		return
	_enter_phase(Phase.PLAYER_DRAW)


## 意图的显示名（找不到对应动作时退回意图 id）。
func _intent_display_name(enemy: BattleEnemyState, intent_name: String) -> String:
	var action := enemy.definition.action_for(intent_name)
	if action != null and not action.display_name.is_empty():
		return action.display_name
	return intent_name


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
## 朱獳「自詨」：玩家回合结束判定阶段，按本回合是否被恐惧给予对应状态并结算。
func _settle_zhuru_statuses() -> void:
	for enemy in enemy_states:
		if enemy == null or not enemy.is_alive() or enemy.behavior == null:
			continue
		if enemy.behavior.get_enemy_id() != "zhuru":
			continue
		if not enemy.behavior.has_method("self_status_effects"):
			continue
		var effects: Dictionary = enemy.behavior.self_status_effects(player_feared_last_turn)
		var status_id: String = effects.get("status_id", "")
		if status_id == "":
			continue
		var value := int(effects.get("value", 0))
		enemy.status_bag.set_value(status_id, value, 0, STATUS_CATALOG.find(status_id))
		if effects.has("heal"):
			var heal := int(effects["heal"])
			enemy.health = mini(enemy.health + heal, enemy.current_max_health())
			_log("朱獳「自詨·恐鸣」：回复 %d 点生命。" % heal)
		if effects.has("strength"):
			var strength := int(effects["strength"])
			enemy.strength += strength
			_log("朱獳「自詨·呼名」：获得 %d 层力量。" % strength)
		enemy_states_changed.emit()


func _player_resolve() -> void:
	if not _player_resolve_judgement():
		return
	_player_resolve_cleanup()
	_log("结算阶段结束。")
	_enter_phase(Phase.PLAYER_DISCARD)


## 判定阶段：执行所有「回合结束时」的**状态效果**（伤害/治疗/给力量等），不改层数。
## 返回 false 表示战斗已结束、应提前退出。
func _player_resolve_judgement() -> bool:
	if player_bleed > 0:
		# 决策 C5：流血属于伤害——先扣护盾，不足的部分才转为污染值。
		var bleed_damage := player_bleed * COMBAT_RULES.player_bleed_pollution_per_layer
		var bleed_absorbed := mini(player_shield, bleed_damage)
		player_shield -= bleed_absorbed
		retained_shield = maxi(retained_shield - bleed_absorbed, 0)
		if bleed_absorbed > 0:
			player_status_changed.emit()
		var pollution_gain := bleed_damage - bleed_absorbed
		_player_take_damage(pollution_gain, bleed_absorbed)
		pollution_changed.emit()
		_log("玩家流血造成 %d 点伤害，护盾抵消 %d 点（污染 %d/%d）。" % [
			pollution_gain, bleed_absorbed, pollution, pollution_max])
		if _check_combat_end():
			# 即使因此判负，流血仍按「回合结束时」减少 1 层（消除阶段照常执行这一项）。
			player_bleed -= 1
			player_status_changed.emit()
			return false
	# 缠绞：受到「层数」点伤害（按污染值结算），层数不自动减少。
	if player_tangle > 0:
		pollution += player_tangle
		pollution_changed.emit()
		_log("缠绞：受到 %d 点伤害（污染 %d/%d），缠绞仍有 %d 层。" % [
			player_tangle, pollution, pollution_max, player_tangle])
		if _check_combat_end():
			return false
	# 灼烧：受到「层数」点伤害（按污染值结算），层数在消除阶段 -1。
	if player_burn > 0:
		var burn_damage := player_burn
		pollution += burn_damage
		pollution_changed.emit()
		_log("灼烧：受到 %d 点伤害（污染 %d/%d）。" % [
			burn_damage, pollution, pollution_max])
		if _check_combat_end():
			player_burn -= 1
			player_status_changed.emit()
			return false
	_tick_thunder_dormancy()
	# 恐惧：记录本回合是否恐惧（供朱獳「自詨」判定）。
	player_feared_last_turn = player_fear
	_settle_zhuru_statuses()
	# 犨「啼声伪弱」：按累计伤害给力量（清零在消除阶段）。
	for enemy in enemy_states:
		if not enemy.is_alive():
			continue
		var turn_end_status := enemy.behavior.player_turn_end_status()
		if turn_end_status == "":
			continue
		var accumulated := enemy.status_bag.value_of(turn_end_status)
		if accumulated > 0:
			var gained := int(accumulated / 10) * 2
			if gained > 0:
				enemy.strength += gained
				_log("%s 的「啼声伪弱」结算：累计 %d 点伤害，获得 %d 层力量。" % [
					enemy.behavior.get_display_name(), accumulated, gained])
	# 「大旱 / 大兵」：回合结束时获得对应层数（下一回合结算伤害）。
	var dahan := player_status_bag.value_of("dahan")
	if dahan > 0:
		player_burn += dahan
		_log("大旱：获得 %d 层灼烧（当前 %d 层）。" % [dahan, player_burn])
	var dabing := player_status_bag.value_of("dabing")
	if dabing > 0:
		player_fragile += dabing
		_log("大兵：获得 %d 层脆弱（当前 %d 层）。" % [dabing, player_fragile])
	player_status_changed.emit()
	return true


## 消除阶段：只处理带「回合结束时」钩子的状态的**数值变化**。
func _player_resolve_cleanup() -> void:
	if player_bleed > 0:
		player_bleed -= 1
		player_status_changed.emit()
	if player_burn > 0:
		player_burn -= 1
		player_status_changed.emit()
	if player_weak_turns > 0:
		player_weak_turns -= 1
		player_status_changed.emit()
	if player_fragile > 0:
		player_fragile -= 1
		player_status_changed.emit()
	if player_temporary_strength > 0:
		player_temporary_strength = 0
		player_status_changed.emit()
	# 「土生金」「金生水」：持有者（玩家）回合结束时各减 1 层（决策 #137）。
	if earth_metal_turns > 0:
		earth_metal_turns -= 1
		player_status_changed.emit()
	if metal_water_turns > 0:
		metal_water_turns -= 1
		player_status_changed.emit()
	# 恐惧随回合结束消失。
	if player_fear:
		player_fear = false
		player_status_changed.emit()
		_log("恐惧随回合结束消失。")
	# 敌人侧：只在本玩家回合内有效的累计值清零。
	for enemy in enemy_states:
		if not enemy.is_alive():
			continue
		var turn_end_status := enemy.behavior.player_turn_end_status()
		if turn_end_status != "":
			enemy.status_bag.set_value(turn_end_status, 0)
		enemy.behavior.on_player_turn_end()

## 弃牌阶段：**手牌为空时直接跳过**；否则停下来等界面选择要丢弃的牌
## （`is_discard_selectable()` 为真，界面调用 `confirm_discard()` 结束本阶段）。
## "可选"意味着不弃牌也是合法选择，所以确认 0 张同样能结束阶段。
func _player_discard() -> void:
	if role != null and role.skip_discard_phase:
		_log("弃牌阶段：%s 跳过弃牌，直接进入敌人回合。" % role.display_name)
		_end_discard_phase()
		return
	if piles.hand.is_empty():
		_log("弃牌阶段：没有手牌，跳过这一阶段。")
		_end_discard_phase()
		return
	_log("弃牌阶段：请选择要丢弃的手牌（可一张都不选）。")


func _enemy_turn_start() -> void:
	if not _encounter_active:
		_log("敌人回合 · 回合开始：没有配置遭遇敌人。")
	else:
		_log("敌人回合 · 回合开始：执行已预告的行动。")
		var thorns_cleared := false
		for enemy in enemy_states:
			if enemy.is_alive() and enemy.thorns > 0:
				_log("%s 的荆棘消退（%d 层）。" % [
					enemy.behavior.get_display_name(), enemy.thorns])
				enemy.thorns = 0
				thorns_cleared = true
		if thorns_cleared:
			enemy_states_changed.emit()
		# 决策 C6：敌方的护盾在**持有者自己的回合开始**清除——
		# 上一回合拿到的护盾到此为止，不依赖它这一回合是否执行行动。
		var shields_cleared := false
		for enemy in enemy_states:
			if enemy.shield <= 0 or enemy.shield_granted_round < 0:
				continue
			if enemy.shield_granted_round >= round_number:
				continue
			_log("%s 的护盾在回合开始时消失（%d 点）。" % [
				enemy.behavior.get_display_name(), enemy.shield])
			enemy.shield = 0
			enemy.shield_expiry = EnemyCombatAction.ShieldExpiry.NONE
			enemy.armor_shield = 0
			shields_cleared = true
		if shields_cleared:
			enemy_states_changed.emit()
		for enemy in enemy_states:
			if enemy.is_alive():
				var strength_before := enemy.strength
				enemy.behavior.on_enemy_turn_start(enemy)
				if enemy.strength != strength_before:
					enemy_states_changed.emit()
					_log("%s 获得 %d 层力量（当前 %d 层）。" % [
						enemy.behavior.get_display_name(),
						enemy.strength - strength_before, enemy.strength])
				var bitter_layers := enemy.status_bag.value_of("jiu_shou_kusawa")
				if bitter_layers > 0:
					player_poison += bitter_layers
					player_status_changed.emit()
					_log("%s 使玩家获得 %d 层中毒（当前 %d 层）。" % [
						enemy.behavior.get_display_name(),
						bitter_layers, player_poison])
		# 大旱 / 大兵：鼓、钦䲹死后留下的战场减益，每个敌人回合开始时施加。

		# 蜚：非换场回合，在每个敌人回合开始时施加 1 层当前场地的状态。
		_tick_fei_field()
	_enter_phase(Phase.ENEMY_ACT)


func _enemy_act() -> void:
	if _encounter_active:
		# 先快照：召唤会在行动过程中往 enemy_states 里追加新敌人，
		# 新召唤物从下一个敌人行动阶段才开始行动。
		var acting_enemies: Array[BattleEnemyState] = []
		acting_enemies.assign(enemy_states)
		for enemy in acting_enemies:
			if not enemy.is_alive():
				continue
			var strength_before := enemy.strength
			var health_before := enemy.health
			enemy.behavior.on_enemy_action_start(enemy, player_feared_last_turn)
			if enemy.strength != strength_before:
				_log("%s 获得 %d 层力量（当前 %d 层）。" % [
					enemy.behavior.get_display_name(), enemy.strength - strength_before,
					enemy.strength])
			if enemy.health != health_before:
				_log("%s 恢复 %d 点生命（%d → %d）。" % [
					enemy.behavior.get_display_name(), enemy.health - health_before,
					health_before, enemy.health])
			var intent := enemy.behavior.get_intent()
			if enemy.behavior.stun_pending:
				enemy.behavior.stun_pending = false
				enemy_states_changed.emit()
				_log("%s 被眩晕，跳过行动。" % enemy.behavior.get_display_name())
				continue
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
		if enemy.is_alive() and enemy.burn > 0:
			var burn_damage := enemy.burn * COMBAT_RULES.event_burn_damage_per_layer
			enemy.burn = maxi(enemy.burn - COMBAT_RULES.event_burn_decay_per_turn, 0)
			enemy_states_changed.emit()
			_log("%s 灼烧受到 %d 点伤害，灼烧剩余 %d 层。" % [
				enemy.behavior.get_display_name(), burn_damage, enemy.burn])
			_damage_enemy(index, burn_damage)
			if phase == Phase.FINISHED:
				return
		if enemy.xuanyuan > 0:
			enemy.xianji += 5
			enemy.xuanyuan -= 1
			enemy_states_changed.emit()
			_log("%s 的「玄渊」结算：获得 5 层陷寂（当前 %d%%）。" % [
				enemy.behavior.get_display_name(), enemy.xianji])
		if enemy.stat_reduction_turns > 0:
			enemy.stat_reduction_turns -= 1
			if enemy.stat_reduction_turns == 0:
				enemy.stat_reduction_percent = 0
		if enemy.damage_reduction_turns > 0:
			enemy.damage_reduction_turns -= 1
			if enemy.damage_reduction_turns == 0:
				enemy.damage_reduction_percent = 0
		if enemy.shield_reduction_turns > 0:
			enemy.shield_reduction_turns -= 1
			if enemy.shield_reduction_turns == 0:
				enemy.shield_reduction_percent = 0
		if enemy.armor_shield > 0:
			var expired_armor_shield := mini(enemy.shield, enemy.armor_shield)
			enemy.shield -= expired_armor_shield
			enemy.armor_shield = 0
			if expired_armor_shield > 0:
				_log("%s 的覆甲护盾到期，清除 %d 点（剩余 %d）。" % [
					enemy.behavior.get_display_name(), expired_armor_shield, enemy.shield])
		if enemy.armor > 0:
			var armor_shield := _enemy_shield_after_modifiers(enemy, enemy.armor)
			enemy.shield += armor_shield
			enemy.armor_shield = armor_shield
			enemy.armor -= 1
			_log("%s 按覆甲获得 %d 点护盾（覆甲剩余 %d 层）。" % [
				enemy.behavior.get_display_name(), armor_shield, enemy.armor])
		# 无实体（诸怀）：按 states.md 口径，持有者回合结束时 -1 层。
		if enemy.intangible > 0:
			enemy.intangible -= 1
			_log("%s 的「无实体」减少 1 层（剩余 %d 层）。" % [
				enemy.behavior.get_display_name(), enemy.intangible])
		if enemy.is_alive():
			_tick_omen_status(enemy)
			enemy.behavior.on_enemy_turn_end(round_number)
	enemy_states_changed.emit()
	_tick_hidden_dragon_attack()
	_log("敌人回合 · 回合结束。")
	round_number += 1
	_enter_phase(Phase.PLAYER_TURN_START)


## 按顺序结算一张卡的所有效果。**卡牌效果固定在出牌阶段即时结算**（[`01_core_loop.md`]）。
## 同一张卡上多条效果之间的顺序 = 数组顺序（这是卡牌自身的数据，不是"阶段内多效果"的排序规则）。
##
## **无极的阴阳分路**（决策 #112 / #114）：按这张卡注入的阴 / 阳点数选一路——
## 只注阳走「阳」、只注阴走「阴」、两种都注走「阴阳」（前 1 阴 + 1 阳是门槛），
## 一点没注则按玩家当前的阴阳状态走。`CardEffectDefinition.mode` 不是这一路的效果会被跳过。
func _apply_effects(card: CardDefinition, injected: int) -> void:
	var previous_element := last_card_element
	var cast_mode := _cast_mode_for(card, injected)
	var mode_injected := _mode_injected(injected, cast_mode)
	_apply_card_state_markers(card)
	_apply_yinyang_wuji(card, cast_mode, mode_injected)
	if card.effects.is_empty():
		_log("「%s」没有任何效果（只进弃牌堆）。" % card.display_name)
	else:
		# 巽·申命：这张卡额外打出一次
		var casts := 2 if extra_cast_pending else 1
		var extra_injected := extra_cast_yin_bonus
		if extra_cast_pending:
			extra_cast_pending = false
			extra_cast_yin_bonus = 0
			_log("申命：这张卡额外打出一次。")
		# 三接口：申命状态（APPLY_STATUS "shenming"）也提供一次额外打出，并把注入的阴作为附带
		if shenming_layers > 0:
			casts += 1
			shenming_layers -= 1
			extra_injected += extracted_points_of_kind(0)
			_log("申命：这张卡额外打出一次（剩余 %d 张）。" % shenming_layers)
		for cast_index in casts:
			var cast_injected := mode_injected
			if cast_index > 0 and extra_injected > 0:
				cast_injected += extra_injected
				_log("申命：额外打出时附带 %d 点阴。" % extra_injected)
			for effect in card.effects:
				if effect == null:
					continue
				if effect.mode != CardEffectDefinition.Mode.ANY and effect.mode != cast_mode:
					continue
				_apply_effect(effect, cast_injected)
				if phase == Phase.FINISHED:
					break
			if phase == Phase.FINISHED:
				break
		_apply_clone_copy(card, mode_injected, cast_mode)
	_apply_daohe_wuxing(previous_element, card)
	_clamp_energy_to_max()
	_cast_bonus_percent = 0
	# 成功打出一张牌：通知每个存活敌人（飞鱼「赤文蓄雷」按张数蓄增伤）。
	for enemy in enemy_states:
		if enemy.is_alive():
			enemy.behavior.on_player_card_played()
			var xulei := enemy.status_bag.value_of("xulei")
			if xulei > 0:
				enemy.temporary_strength += xulei


## 被动「阴阳无极」（决策 #115）：注入的能量与这张卡的八卦属性**相合**时，本张卡效果 +25%；
## **相反**时返还一半注入量到另一种能量。**阴阳同时注入不触发**这两条。
func _apply_yinyang_wuji(card: CardDefinition, cast_mode: CardEffectDefinition.Mode,
		injected: int) -> void:
	_cast_bonus_percent = 0
	if not has_passive_card(PASSIVE_YINYANG_WUJI):
		return
	if card == null or card.polarity == CardDefinition.Polarity.NONE:
		return
	if cast_mode == CardEffectDefinition.Mode.BOTH:
		return
	var card_mode := CardEffectDefinition.Mode.YANG \
		if card.polarity == CardDefinition.Polarity.YANG \
		else CardEffectDefinition.Mode.YIN
	if cast_mode == card_mode:
		_cast_bonus_percent = maxi(COMBAT_RULES.yinyang_match_bonus_percent, 0)
		_log("阴阳无极：能量与「%s」相合，本张卡效果 +%d%%。" % [
			card.display_name, _cast_bonus_percent])
		return
	if cast_mode != CardEffectDefinition.Mode.YANG and cast_mode != CardEffectDefinition.Mode.YIN:
		return
	var refund := floori(
		float(injected) * float(maxi(COMBAT_RULES.yinyang_refund_percent, 0)) / 100.0)
	if refund <= 0:
		return
	if cast_mode == CardEffectDefinition.Mode.YANG:
		energy += refund
		_log("阴阳无极：能量与「%s」相反，返还 %d 点%s。" % [
			card.display_name, refund, _energy_name()])
	else:
		secondary_energy += refund
		_log("阴阳无极：能量与「%s」相反，返还 %d 点%s。" % [
			card.display_name, refund, secondary_energy_name()])
	player_status_changed.emit()


## 被动「道合五行」（决策 #115）：上一张卡的五行**生**当前卡的五行时，按当前卡的五行触发一次效果。
func _apply_daohe_wuxing(previous_element: int, card: CardDefinition) -> void:
	if card == null or card.element == CardDefinition.Element.NONE:
		return
	if has_passive_card(PASSIVE_DAOHE_WUXING) and previous_element != 0 \
			and _element_generates(previous_element, card.element):
		_trigger_five_elements(card.element)
	last_card_element = card.element


## 五行相生：木 → 火 → 土 → 金 → 水 → 木。
func _element_generates(previous_element: int, current_element: int) -> bool:
	match previous_element:
		CardDefinition.Element.WOOD:
			return current_element == CardDefinition.Element.FIRE
		CardDefinition.Element.FIRE:
			return current_element == CardDefinition.Element.EARTH
		CardDefinition.Element.EARTH:
			return current_element == CardDefinition.Element.METAL
		CardDefinition.Element.METAL:
			return current_element == CardDefinition.Element.WATER
		CardDefinition.Element.WATER:
			return current_element == CardDefinition.Element.WOOD
		_:
			return false


## 「道合五行」按**当前卡**的五行给出的那一条效果（数值来自 `combat_rules.tres`）。
func _trigger_five_elements(element: int) -> void:
	match element:
		CardDefinition.Element.WOOD:
			var reduction := maxi(COMBAT_RULES.five_elements_wood_pollution, 0)
			var old_pollution := pollution
			_reduce_pollution(reduction)
			_log("道合五行·生木：降低 %d 点污染（%d → %d）。" % [
				old_pollution - pollution, old_pollution, pollution])
		CardDefinition.Element.FIRE:
			_log("道合五行·生火：对随机敌人造成 %d 点伤害。" % [
				COMBAT_RULES.five_elements_fire_damage])
			_strike_random_enemy(COMBAT_RULES.five_elements_fire_damage, "道合五行")
		CardDefinition.Element.EARTH:
			var shield_gain := _gain_player_shield(COMBAT_RULES.five_elements_earth_shield)
			_log("道合五行·生土：获得 %d 点护盾（当前 %d）。" % [shield_gain, player_shield])
		CardDefinition.Element.METAL:
			earth_metal_turns = maxi(earth_metal_turns,
				maxi(COMBAT_RULES.five_elements_buff_turns, 1))
			player_status_changed.emit()
			_log("道合五行·土生金：获得「土生金」%d 层（造成伤害 +%d%%）。" % [
				earth_metal_turns, COMBAT_RULES.five_elements_metal_bonus_percent])
		CardDefinition.Element.WATER:
			metal_water_turns = maxi(metal_water_turns,
				maxi(COMBAT_RULES.five_elements_buff_turns, 1))
			player_status_changed.emit()
			_log("道合五行·金生水：获得「金生水」%d 层（受到伤害 -%d%%）。" % [
				metal_water_turns, COMBAT_RULES.five_elements_water_reduction_percent])
	enemy_states_changed.emit()


## 这张卡走的是哪一路（见 `_apply_effects`）。
func _cast_mode_for(card: CardDefinition, _injected: int) -> CardEffectDefinition.Mode:
	var yin_points := extracted_points_of_kind(0)
	var yang_points := extracted_points_of_kind(1)
	if yin_points > 0 and yang_points > 0:
		return CardEffectDefinition.Mode.BOTH
	if yin_points > 0:
		return CardEffectDefinition.Mode.YIN
	if yang_points > 0:
		return CardEffectDefinition.Mode.YANG
	if card != null and role != null and role.role_id == "wuji":
		return CardEffectDefinition.Mode.YIN if yin_yang_state == 1 else CardEffectDefinition.Mode.YANG
	return CardEffectDefinition.Mode.ANY


## 这一路用来算「每注入 1 点」的点数：单路用该路的点数，阴阳路用「各减 1 后的额外点数」。
## 当前要打出的形态名："yang" / "yin" / "both" / "default"（给每形态参数用）。
func _mode_name_for(card: CardDefinition) -> String:
	var mode := _cast_mode_for(card, _extracted_points)
	match mode:
		CardEffectDefinition.Mode.YANG:
			return "yang"
		CardEffectDefinition.Mode.YIN:
			return "yin"
		CardEffectDefinition.Mode.BOTH:
			return "both"
		_:
			return "default"


## 角色配了能量上限时把两池夹到上限（超出的直接丢弃，决策 #154）。
func _clamp_energy_to_max() -> void:
	if role == null:
		return
	if role.energy_max > 0 and energy > role.energy_max:
		energy = role.energy_max
	if role.secondary_energy_max > 0 and secondary_energy > role.secondary_energy_max:
		secondary_energy = role.secondary_energy_max


func _mode_injected(injected: int, cast_mode: CardEffectDefinition.Mode) -> int:
	match cast_mode:
		CardEffectDefinition.Mode.YIN:
			return extracted_points_of_kind(0)
		CardEffectDefinition.Mode.YANG:
			return extracted_points_of_kind(1)
		CardEffectDefinition.Mode.BOTH:
			return maxi(extracted_points_of_kind(0) - 1, 0) \
				+ maxi(extracted_points_of_kind(1) - 1, 0)
		_:
			return injected


## 打完这张卡后更新「阴阳」「五行」两个标记（见 [`02_entities.md`]）。
func _apply_card_state_markers(card: CardDefinition) -> void:
	if card == null:
		return
	var yin_points := extracted_points_of_kind(0)
	var yang_points := extracted_points_of_kind(1)
	if yin_points > 0 and yin_points > yang_points:
		yin_yang_state = 1
	elif yang_points > 0 and yang_points > yin_points:
		yin_yang_state = 0
	if card.element != CardDefinition.Element.NONE:
		element_state = card.element


## 风像残影：把这张卡的伤害效果按效能再打一次。
func _apply_clone_copy(card: CardDefinition, mode_injected: int, cast_mode: CardEffectDefinition.Mode) -> void:
	if clone_health <= 0 or clone_efficiency_percent <= 0:
		return
	for effect in card.effects:
		if effect == null or effect.kind != CardEffectDefinition.Kind.DAMAGE:
			continue
		if effect.mode != CardEffectDefinition.Mode.ANY and effect.mode != cast_mode:
			continue
		var copy_damage := floori(float(_effect_value(effect, mode_injected)) \
			* float(clone_efficiency_percent) / 100.0)
		if copy_damage <= 0:
			continue
		_log("风像残影复制「%s」：造成 %d 点伤害。" % [card.display_name, copy_damage])
		if _encounter_active and _is_live_enemy(_active_target_index):
			_damage_enemy(_active_target_index, copy_damage, true)


func _apply_effect(effect: CardEffectDefinition, injected: int) -> void:
	_effect_force_all = effect.apply_to_all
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
					_damage_enemy(_active_target_index, amount, true)
					_apply_run_burn(_active_target_index)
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
			match effect.energy_mode:
				CardEffectDefinition.EnergyMode.NORMAL:
					if effect.energy_pool != CardEffectDefinition.EnergyPool.SECONDARY:
						energy += gained_energy
					if effect.energy_pool != CardEffectDefinition.EnergyPool.PRIMARY:
						secondary_energy += gained_energy
				CardEffectDefinition.EnergyMode.TEMPORARY:
					energy += gained_energy
					temporary_energy += gained_energy
				CardEffectDefinition.EnergyMode.NEXT_TURN:
					pending_energy += gained_energy
			player_status_changed.emit()
			_log("获得 %d 点%s（%s）。" % [gained_energy, _energy_name(),
				"下回合" if effect.energy_mode == CardEffectDefinition.EnergyMode.NEXT_TURN
					else ("临时" if effect.energy_mode == CardEffectDefinition.EnergyMode.TEMPORARY
						else "常驻")])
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
			_reduce_pollution(recovered)
			_log("降低 %d 点污染（%d → %d）。" % [
				old_pollution - pollution, old_pollution, pollution])
		CardEffectDefinition.Kind.GAIN_PLAYER_SHIELD:
			var shield_gain := _gain_player_shield(maxi(_effect_value(effect, injected), 0))
			_log("获得 %d 点护盾（当前 %d）。" % [shield_gain, player_shield])
		CardEffectDefinition.Kind.APPLY_DAMAGE_REDUCTION:
			var reduction_gain := maxi(_effect_value(effect, injected), 0)
			player_damage_reduction_percent = mini(player_damage_reduction_percent + reduction_gain, 100)
			player_status_changed.emit()
			_log("伤害减免增加 %d%%（当前 %d%%），持续至下个玩家回合开始。" % [
				reduction_gain, player_damage_reduction_percent])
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
		# ---- 无极卡牌的效果（决策 #114）----
		CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES:
			var all_damage := _player_damage_after_modifiers(_effect_value(effect, injected))
			damage_dealt_this_round += all_damage
			_damage_all_enemies(all_damage)
			_log("对全体敌人造成 %d 点伤害。" % all_damage)
		CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL:
			var all_percent := maxi(_effect_value(effect, injected), 0)
			_damage_all_enemies_percent(all_percent)
			_log("对全体敌人造成各自最大生命值 %d%% 的伤害。" % all_percent)
		CardEffectDefinition.Kind.DAMAGE_DIRECT:
			var direct_damage := maxi(_effect_value(effect, injected), 0)
			damage_dealt_this_round += direct_damage
			_damage_enemy_direct(_active_target_index, direct_damage)
			_log("直接减少目标 %d 点生命值（无视护盾）。" % direct_damage)
		CardEffectDefinition.Kind.GAIN_STRENGTH:
			var strength_gain := maxi(_effect_value(effect, injected), 0)
			player_strength += strength_gain
			player_status_changed.emit()
			_log("获得 %d 点力量（当前 %d）。" % [strength_gain, player_strength])
		CardEffectDefinition.Kind.GAIN_AGILITY:
			var agility_gain := maxi(_effect_value(effect, injected), 0)
			player_agility += agility_gain
			player_status_changed.emit()
			_log("获得 %d 点敏捷（当前 %d）。" % [agility_gain, player_agility])
		CardEffectDefinition.Kind.GAIN_RETAINED_SHIELD:
			var retained_gain := _gain_player_shield(
				maxi(_effect_value(effect, injected), 0), true)
			_log("获得 %d 点护盾（跨回合保留，当前 %d）。" % [retained_gain, player_shield])
		CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_MAX_HEALTH:
			var shield_percent := maxi(_effect_value(effect, injected), 0)
			var percent_shield := floori(float(pollution_max) * float(shield_percent) / 100.0)
			var shield_total := _gain_player_shield(percent_shield, true)
			_log("获得 %d 点护盾（当前生命上限 %d%%，跨回合保留，当前 %d）。" % [
				shield_total, shield_percent, player_shield])
		CardEffectDefinition.Kind.HEAL_PERCENT_LOST:
			var lost_health := maxi(pollution_max - pollution, 0)
			var heal_percent := maxi(_effect_value(effect, injected), 0)
			var healed := mini(floori(float(lost_health) * float(heal_percent) / 100.0), lost_health)
			_reduce_pollution(healed)
			_log("回复 %d 点已损失的生命（当前污染 %d/%d）。" % [healed, pollution, pollution_max])
		CardEffectDefinition.Kind.RECORD_STORED_BLOOD:
			_storing_blood = true
			stored_blood = 0
			player_status_changed.emit()
			_log("开始记录存血：本回合损失的生命值会存下来。")
		CardEffectDefinition.Kind.HEAL_STORED_BLOOD:
			var blood_percent := maxi(_effect_value(effect, injected), 0)
			var blood_heal := mini(floori(float(stored_blood) * float(blood_percent) / 100.0), stored_blood)
			_reduce_pollution(blood_heal)
			var cleared_blood := stored_blood
			stored_blood = 0
			_storing_blood = false
			player_status_changed.emit()
			_log("回复 %d 点存血（%d → 0），当前污染 %d/%d。" % [
				blood_heal, cleared_blood, pollution, pollution_max])
		CardEffectDefinition.Kind.APPLY_ENEMY_STAT_REDUCTION:
			_apply_enemy_stat_reduction(maxi(_effect_value(effect, injected), 0),
				maxi(effect.duration_turns, 1),
				maxi(effect.amount2 + effect.inject_bonus2 * injected, 0),
				maxi(effect.inject_bonus2 * _mode_injected(injected, effect.mode), 0))
		CardEffectDefinition.Kind.APPLY_ENEMY_DAMAGE_REDUCTION:
			_apply_enemy_damage_reduction(maxi(_effect_value(effect, injected), 0),
				maxi(effect.duration_turns, 1))
		CardEffectDefinition.Kind.APPLY_ENEMY_SHIELD_REDUCTION:
			_apply_enemy_shield_reduction(maxi(_effect_value(effect, injected), 0),
				maxi(effect.duration_turns, 1))
		CardEffectDefinition.Kind.APPLY_BURN_ALL:
			var burn_amount := maxi(_effect_value(effect, injected), 0)
			for enemy in enemy_states:
				if enemy.is_alive() and burn_amount > 0:
					enemy.burn += burn_amount
			enemy_states_changed.emit()
			_log("对所有敌人施加 %d 层灼烧。" % burn_amount)
		CardEffectDefinition.Kind.DETONATE_BURN:
			var detonate_bonus := maxi(_effect_value(effect, injected), 0)
			if _encounter_active and not _is_live_enemy(_active_target_index):
				push_error("引爆灼烧没有有效的敌人目标，效果未能结算。")
				return
			if _encounter_active:
				var burn_target := enemy_state(_active_target_index)
				var layers := burn_target.burn
				var detonate_damage := layers + layers * detonate_bonus
				burn_target.burn = 0
				enemy_states_changed.emit()
				damage_dealt_this_round += detonate_damage
				_damage_enemy(_active_target_index, detonate_damage)
				_log("引爆 %d 层灼烧，造成 %d 点伤害。" % [layers, detonate_damage])
		CardEffectDefinition.Kind.APPLY_TIMED_DAMAGE_REDUCTION:
			var timed_reduction := maxi(_effect_value(effect, injected), 0)
			player_damage_reduction_percent = mini(
				player_damage_reduction_percent + timed_reduction, 100)
			player_damage_reduction_turns = maxi(
				player_damage_reduction_turns, maxi(effect.duration_turns, 1))
			player_status_changed.emit()
			_log("伤害减免增加 %d%%（当前 %d%%），持续 %d 个玩家回合。" % [
				timed_reduction, player_damage_reduction_percent, effect.duration_turns])
		CardEffectDefinition.Kind.STUN_BY_TIER:
			_stun_by_tier(maxi(_effect_value(effect, injected), 0))
		CardEffectDefinition.Kind.EXTRA_CAST_NEXT:
			extra_cast_pending = true
			extra_cast_yin_bonus = maxi(injected, 0)
			player_status_changed.emit()
			_log("申命：下一张卡额外打出一次，额外那一次附带 %d 点阴。" % extra_cast_yin_bonus)
		CardEffectDefinition.Kind.SUMMON_CLONE:
			var clone_percent := maxi(_effect_value(effect, injected), 0)
			clone_health = maxi(floori(float(pollution_max) * float(clone_percent) / 100.0), 1)
			clone_efficiency_percent = maxi(effect.amount2 + effect.inject_bonus2 * injected, 0)
			player_status_changed.emit()
			_log("召唤风像残影：生命 %d（最大生命 %d%%），效能 %d%%。" % [
				clone_health, clone_percent, clone_efficiency_percent])
		CardEffectDefinition.Kind.DAMAGE_SELF:
			# 伤害接口的负数形态：正数扣污染、负数回复（决策 #154）
			var signed := _effect_value(effect, injected)
			match effect.damage_source:
				CardEffectDefinition.DamageSource.PERCENT_LOST_HP:
					signed = -floori(float(pollution_max - pollution) * float(absi(signed)) / 100.0)
				CardEffectDefinition.DamageSource.PERCENT_STORED_BLOOD:
					signed = -floori(float(stored_blood) * float(absi(signed)) / 100.0)
			var old_pollution := pollution
			pollution = clampi(pollution + signed, 0, pollution_max)
			pollution_changed.emit()
			if pollution < old_pollution:
				_gain_progress(old_pollution - pollution)
			_log("对自己造成 %d 点伤害（污染 %d → %d）。" % [signed, old_pollution, pollution])
			if effect.damage_source == CardEffectDefinition.DamageSource.PERCENT_STORED_BLOOD:
				stored_blood = 0
		CardEffectDefinition.Kind.APPLY_STATUS:
			_apply_generic_status(effect.status_id, _effect_value(effect, injected),
				effect.duration_turns, effect.amount2)
		CardEffectDefinition.Kind.APPLY_THUNDER_DORMANCY:
			var thunder := maxi(_effect_value(effect, injected), 0)
			for index in enemy_states.size():
				var target := enemy_states[index]
				if target == null or not target.is_alive():
					continue
				# 已有惊雷启蛰：先按旧百分比结一次，再覆盖成新的（不可叠加）
				if target.thunder_percent > 0:
					_thunder_tick_enemy(index)
				target.thunder_percent = maxi(target.thunder_percent, thunder)
				_thunder_tick_enemy(index)
			thunder_count_turns = maxi(thunder_count_turns, maxi(effect.duration_turns, 1))
			player_status_changed.emit()
			_log("惊雷启蛰：所有敌人获得 %d%% 惊雷启蛰，自身计数 %d 回合。" % [
				thunder, thunder_count_turns])
		CardEffectDefinition.Kind.REMOVE_NEGATIVE_AND_HEAL:
			var negative_layers := maxi(_effect_value(effect, injected), 0)
			var cured := _remove_random_player_negative_statuses(negative_layers)
			var heal_per_layer := 5
			var cured_heal := cured * heal_per_layer
			_reduce_pollution(cured_heal)
			player_status_changed.emit()
			_log("消除 %d 层负面状态，回复 %d 点生命（当前污染 %d/%d）。" % [
				cured, cured_heal, pollution, pollution_max])
		CardEffectDefinition.Kind.STEAL_STAT:
			_steal_stat(maxi(_effect_value(effect, injected), 0))
		_:
			_log("遇到未知效果种类（%d），已跳过。" % effect.kind)


func _player_damage_after_modifiers(base_damage: int) -> int:
	var damage := base_damage + player_strength + event_strength * COMBAT_RULES.event_strength_damage_per_layer
	if player_weak_turns > 0:
		damage = roundi(damage * COMBAT_RULES.player_damage_multiplier_while_weak)
	if wind_pressure > 0:
		damage = roundi(float(damage)
			* (100.0 - float(_wind_percent(COMBAT_RULES.wind_pressure_attack_penalty_percent))) / 100.0)
	if player_attribute_buff_percent > 0:
		damage = floori(float(damage) \
			* (100.0 + float(player_attribute_buff_percent)) / 100.0)
	damage += passive_damage_bonus()
	if _cast_bonus_percent > 0:
		damage = floori(float(damage) * (100.0 + float(_cast_bonus_percent)) / 100.0)
	if earth_metal_turns > 0:
		damage = floori(float(damage)
			* (100.0 + float(COMBAT_RULES.five_elements_metal_bonus_percent)) / 100.0)
	return damage


## 本场是否装配了指定 id 的被动卡。
func has_passive_card(card_id: String) -> bool:
	return passive_card != null and passive_card.card_id == card_id


## 「炁体源流」本回合的增伤值（玩家回合开始时按当时的炁算好并锁定）。
func passive_damage_bonus() -> int:
	if not has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		return 0
	return passive_damage_bonus_value


## 「炁体源流」本回合的减伤值（同上，回合内锁定，不随出炁 / 提取变化）。
func passive_damage_reduction() -> int:
	if not has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		return 0
	return passive_damage_reduction_value


## **按当前炁重算并锁定**「炁体源流」本回合的增伤 / 减伤。
## 只在**玩家回合开始、拿到本回合的炁之后**调用一次（见 `_player_turn_start()`）：
## 每持有 `origin_flow_qi_per_damage_bonus` 点炁伤害 +1（可配），
## 每持有 `origin_flow_qi_per_damage_reduction` 点炁受到的每段伤害 -1（可配）。
func _refresh_passive_qi_snapshot() -> void:
	var old_bonus := passive_damage_bonus_value
	var old_reduction := passive_damage_reduction_value
	if has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		var bonus_step := maxi(COMBAT_RULES.origin_flow_qi_per_damage_bonus, 1)
		var reduction_step := maxi(COMBAT_RULES.origin_flow_qi_per_damage_reduction, 1)
		passive_damage_bonus_value = floori(float(energy) / float(bonus_step)) \
			* COMBAT_RULES.origin_flow_damage_bonus_per_step
		passive_damage_reduction_value = floori(float(energy) / float(reduction_step)) \
			* COMBAT_RULES.origin_flow_damage_reduction_per_step
	else:
		passive_damage_bonus_value = 0
		passive_damage_reduction_value = 0
	if old_bonus == passive_damage_bonus_value \
			and old_reduction == passive_damage_reduction_value:
		return
	if has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		_log("炁体源流：本回合持有 %d 点%s，伤害 +%d、受伤 -%d。" % [
			energy, _energy_name(), passive_damage_bonus_value,
			passive_damage_reduction_value])
	player_status_changed.emit()


## 「煞炁五劫」的当前进度（0 到阈值-1），界面按层数显示。
func passive_calamity_progress() -> int:
	if not has_passive_card(PASSIVE_FIVE_CALAMITIES):
		return 0
	return passive_qi_progress


## 「煞炁五劫」：每使用满 `calamities_qi_per_strike` 点炁，对随机敌人造成固定伤害。
## 在**卡牌释放时**按实际注入的点数累加（提取了但没打出的炁不算）。
func _spend_qi_for_passive(amount: int) -> void:
	if amount <= 0 or not has_passive_card(PASSIVE_FIVE_CALAMITIES):
		return
	var step := maxi(COMBAT_RULES.calamities_qi_per_strike, 1)
	passive_qi_progress += amount
	while passive_qi_progress >= step:
		passive_qi_progress -= step
		_strike_random_enemy(COMBAT_RULES.calamities_strike_damage)
		if phase == Phase.FINISHED:
			break
	passive_qi_progress = clampi(passive_qi_progress, 0, step - 1)
	player_status_changed.emit()


## 对随机一名存活敌人造成伤害（「煞炁五劫」「道合五行·生火」用）。
func _strike_random_enemy(amount: int, source: String = "煞炁五劫") -> void:
	var alive: Array[int] = []
	for index in enemy_states.size():
		if enemy_states[index].is_alive():
			alive.append(index)
	if alive.is_empty():
		_log("%s：没有可打击的敌人，伤害未结算。" % source)
		return
	var index := alive[randi_range(0, alive.size() - 1)]
	_log("%s：对 %s 造成 %d 点伤害。" % [
		source, enemy_states[index].behavior.get_display_name(), amount])
	total_damage += amount
	_damage_enemy(index, amount)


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


## 玩家受到伤害时的统一钩子：黄裳转存血、水镜反伤、潜龙·守挂潜龙·攻。
## **进度不在这里加**（伤害路径已经统一结算过，重复加会把进度算两遍）。
func _player_take_damage(amount: int, shield_lost: int = 0) -> void:
	if amount <= 0 and shield_lost <= 0:
		return
	var remaining := maxi(amount, 0)
	# 水镜（states.md）：损失护盾时，对伤害来源造成等量伤害。
	if water_mirror_turns > 0 and shield_lost > 0:
		var target := _random_alive_enemy_index()
		if target >= 0:
			_damage_enemy(target, shield_lost, true)
			_log("水镜：损失 %d 点护盾，对敌人反击 %d 点。" % [shield_lost, shield_lost])
	# 潜龙·守（states.md）：受伤时所有敌人获得「伤害 × X%」点潜龙·攻。
	if hidden_dragon_guard_percent > 0 and remaining > 0:
		var attack := maxi(ceili(float(remaining) * float(hidden_dragon_guard_percent) / 100.0), 1)
		for enemy in enemy_states:
			if enemy != null and enemy.is_alive():
				enemy.hidden_dragon_attack += attack
		_log("潜龙·守：敌人获得 %d 点潜龙·攻。" % attack)
	# 黄裳：记录本回合受到的污染值为存血（伤害照常扣污染）。
	if yellow_robe_turns > 0:
		stored_blood += remaining
		_log("黄裳：记录 %d 点污染为存血（存血 %d）。" % [remaining, stored_blood])
	pollution = clampi(pollution + remaining, 0, pollution_max)
	pollution_changed.emit()


func _random_alive_enemy_index() -> int:
	var alive: Array[int] = []
	for index in enemy_states.size():
		if enemy_states[index] != null and enemy_states[index].is_alive():
			alive.append(index)
	if alive.is_empty():
		return -1
	return alive[randi() % alive.size()]


func _apply_enemy_action(enemy: BattleEnemyState, action: EnemyCombatAction) -> bool:
	if action.skip_action:
		_log("%s 本回合被眩晕，跳过行动。" % enemy.behavior.get_display_name())
		return false
	if player_labor < action.required_labor:
		_log("%s 劳役不足，取消「%s」。" % [
			enemy.behavior.get_display_name(), action.intent_name])
		enemy.behavior.on_enemy_action_cancelled(action.intent_name)
		return false

	var damage_per_hit := _enemy_damage_after_modifiers(action, enemy)
	var effective_reduction := clampi(enemy.stat_reduction_percent + enemy.xianji, 0, 100)
	if effective_reduction > 0:
		damage_per_hit = floori(damage_per_hit * (100.0 - effective_reduction) / 100.0)
	if enemy.damage_reduction_percent > 0:
		damage_per_hit = floori(damage_per_hit * (100.0 - clampi(enemy.damage_reduction_percent, 0, 100)) / 100.0)
	if damage_per_hit > 0 and passive_damage_reduction() > 0:
		_log("炁体源流：每段伤害减免 %d 点（本段 %d 点）。" % [
			passive_damage_reduction(), damage_per_hit])
	var caused_pollution := false
	var hit_total := maxi(action.hit_count + enemy.behavior.hit_count_bonus(
		action.intent_name, enemy), 1)
	for _hit in hit_total:
		if damage_per_hit > 0 and clone_health > 0:
			var clone_absorb := mini(clone_health, damage_per_hit)
			clone_health -= clone_absorb
			damage_per_hit -= clone_absorb
			player_status_changed.emit()
			_log("风像残影替玩家承受 %d 点伤害（残影剩余 %d）。" % [
				clone_absorb, clone_health])
		if damage_per_hit > 0:
			var absorbed := mini(player_shield, damage_per_hit)
			player_shield -= absorbed
			retained_shield = maxi(retained_shield - absorbed, 0)
			var pollution_damage := damage_per_hit - absorbed
			caused_pollution = caused_pollution or pollution_damage > 0
			if absorbed > 0:
				player_status_changed.emit()
			var pollution_after_hit := pollution + pollution_damage
			if event_pollution_protection_value > 0 \
					and pollution_damage > 0 and pollution_after_hit >= pollution_max:
				pollution = event_pollution_protection_value
				event_pollution_protection_value = 0
				_log("白首夺髓护佑生效，污染值改为 %d 并消耗护佑。" % pollution)
			else:
				_player_take_damage(pollution_damage, absorbed)
			pollution_changed.emit()
			_log("%s 对玩家造成 %d 点伤害，护盾抵消 %d 点（污染 %d/%d）。" % [
				enemy.behavior.get_display_name(), pollution_damage, absorbed,
				pollution, pollution_max])
			# 进度按**实际掉血**算：护盾 / 残影吸收掉的部分不算。
			_gain_progress(pollution_damage)
			if _storing_blood and pollution_damage > 0:
				stored_blood += pollution_damage
			if pollution_damage > 0:
				_notify_player_damaged(pollution_damage)
			if _check_combat_end():
				return true
		if event_thorns > 0 and action.intent_type == EnemyCombatAction.IntentType.ATTACK \
				and enemy.is_alive():
			var thorns_damage := event_thorns * COMBAT_RULES.event_thorns_damage_per_layer
			_damage_enemy_direct(enemy_states.find(enemy), thorns_damage)
			if phase == Phase.FINISHED:
				return true
			if not enemy.is_alive():
				return false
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
	if action.armor_cost > 0 and enemy.armor > 0:
		var spent_armor := mini(enemy.armor, action.armor_cost)
		enemy.armor -= spent_armor
		_log("%s 消耗 %d 层覆甲（剩余 %d 层）。" % [
			enemy.behavior.get_display_name(), spent_armor, enemy.armor])
	if action.armor_gain > 0:
		enemy.armor += action.armor_gain
		_log("%s 恢复 %d 层覆甲（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.armor_gain, enemy.armor])
	if action.wind_pressure_to >= 0:
		_set_wind_pressure(action.wind_pressure_to)
	if action.self_strength_gain > 0:
		enemy.strength += action.self_strength_gain
		_log("%s 获得 %d 层力量（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.self_strength_gain, enemy.strength])
	if action.self_morale_gain > 0:
		enemy.morale += action.self_morale_gain
		enemy_states_changed.emit()
		_log("%s 获得 %d 层斗志（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.self_morale_gain, enemy.morale])
	if action.shield_gain > 0:
		var shield_gain := _enemy_shield_after_modifiers(enemy, action.shield_gain)
		enemy.shield += shield_gain
		enemy.shield_expiry = action.shield_expiry
		# 决策 C6：记录获得护盾的回合，到期改由持有者自己的回合开始判定。
		enemy.shield_granted_round = round_number
		_log("%s 获得 %d 点护盾。" % [
			enemy.behavior.get_display_name(), shield_gain])
	if action.labor_gain > 0:
		_gain_labor(action.labor_gain)
	if action.weak_turns > 0:
		player_weak_turns = maxi(player_weak_turns, action.weak_turns)
		player_status_changed.emit()
		_log("玩家获得 %d 回合虚弱。" % action.weak_turns)
	if action.player_action_limit > 0:
		player_action_limit_pending = maxi(player_action_limit_pending, action.player_action_limit)
		player_status_changed.emit()
		_log("玩家被施加眴目：下回合能量枯竭变为 %d。" % action.player_action_limit)
	if action.player_poison_gain > 0:
		player_poison += action.player_poison_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层中毒（当前 %d 层）。" % [
			action.player_poison_gain, player_poison])
	if action.player_tangle_gain > 0:
		player_tangle += action.player_tangle_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层缠绞（当前 %d 层）。" % [
			action.player_tangle_gain, player_tangle])
	if action.player_drought_gain > 0:
		player_drought += action.player_drought_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层旱兆（当前 %d 层）。" % [
			action.player_drought_gain, player_drought])
	if action.player_fragile_gain > 0:
		player_fragile += action.player_fragile_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层脆弱（当前 %d 层）。" % [
			action.player_fragile_gain, player_fragile])
	if action.player_burn_gain > 0:
		player_burn += action.player_burn_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层灼烧（当前 %d 层）。" % [
			action.player_burn_gain, player_burn])
	if action.field_shift:
		_shift_fei_field()
	if action.self_agility_gain > 0:
		enemy.agility = mini(enemy.agility + action.self_agility_gain, 6)
		enemy_states_changed.emit()
		_log("%s 获得 %d 层敏捷（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.self_agility_gain, enemy.agility])
	if action.ally_agility_gain > 0:
		for ally in enemy_states:
			if ally == enemy or not ally.is_alive():
				continue
			ally.agility = mini(ally.agility + action.ally_agility_gain, 6)
			_log("%s 使 %s 获得 %d 层敏捷（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), ally.behavior.get_display_name(),
				action.ally_agility_gain, ally.agility])
		enemy_states_changed.emit()
	if action.ally_strength_gain > 0:
		for ally in enemy_states:
			if ally == enemy or not ally.is_alive():
				continue
			ally.strength += action.ally_strength_gain
			_log("%s 使 %s 获得 %d 层力量（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), ally.behavior.get_display_name(),
				action.ally_strength_gain, ally.strength])
		enemy_states_changed.emit()
	if action.player_fear:
		player_fear = true
		player_status_changed.emit()
		_log("玩家陷入恐惧：本回合无法打出造成伤害的牌。")
	if action.clear_self_negative and enemy.is_alive():
		_clear_one_enemy_negative(enemy)
	if action.self_thorns > 0 and enemy.is_alive():
		enemy.thorns += action.self_thorns
		_log("%s 获得 %d 层荆棘（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.self_thorns, enemy.thorns])
	if action.self_heal > 0:
		var old_health := enemy.health
		enemy.health = mini(enemy.definition.max_health, enemy.health + action.self_heal)
		if enemy.health != old_health:
			_log("%s 恢复 %d 点生命（%d → %d）。" % [
				enemy.behavior.get_display_name(), enemy.health - old_health,
				old_health, enemy.health])
			enemy_states_changed.emit()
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
	if not action.summon_enemy_id.is_empty():
		summon_enemy(action.summon_enemy_id, action.summon_limit,
			enemy_states.find(enemy))
	# 本次行动结算完毕：清理只在本回合内有效的增伤（飞鱼「赤文蓄雷」）。
	if enemy.is_alive():
		enemy.behavior.on_enemy_action_resolved()
		var resets := enemy.behavior.resets_status_after_action()
		for status_id in resets:
			enemy.status_bag.set_value(status_id, int(resets[status_id]), 0,
				STATUS_CATALOG.find(status_id))
		if enemy.status_bag.value_of("xulei") > 0:
			enemy.temporary_strength = 0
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


func _enemy_damage_per_hit(action: EnemyCombatAction, enemy: BattleEnemyState = null) -> int:
	var damage_per_hit := action.damage_per_hit
	if damage_per_hit > 0 and enemy != null:
		# 「力量」与飞鱼「赤文蓄雷」：只加在**攻击意图**的基础伤害上。
		damage_per_hit += enemy.strength + enemy.temporary_strength \
			+ enemy.behavior.attack_bonus() \
			+ enemy.behavior.damage_bonus(action.intent_name, enemy)
	if action.bonus_damage_per_labor > 0:
		damage_per_hit += player_labor * action.bonus_damage_per_labor
	if player_damage_reduction_percent > 0:
		damage_per_hit = floori(
			damage_per_hit * (100.0 - clampi(player_damage_reduction_percent, 0, 100)) / 100.0)
	if metal_water_turns > 0:
		damage_per_hit = floori(damage_per_hit
			* (100.0 - float(COMBAT_RULES.five_elements_water_reduction_percent)) / 100.0)
	return damage_per_hit


func _enemy_damage_after_modifiers(action: EnemyCombatAction,
		enemy: BattleEnemyState = null) -> int:
	var damage_per_hit := _enemy_damage_per_hit(action, enemy)
	if damage_per_hit > 0:
		damage_per_hit = maxi(damage_per_hit - passive_damage_reduction(), 0)
		if event_double_opening_attacks and round_number == 1 \
				and action.intent_type == EnemyCombatAction.IntentType.ATTACK:
			damage_per_hit = roundi(
				damage_per_hit * COMBAT_RULES.event_opening_attack_damage_multiplier)
	return damage_per_hit


func _enemy_shield_after_modifiers(enemy: BattleEnemyState, base: int) -> int:
	# 敏捷：每层护盾 +2，优先于百分比增减（鼓 / 钦䲹「兵戈号令」）。
	var shield_gain := base + enemy.agility * 2
	var total_reduction := clampi(enemy.stat_reduction_percent + enemy.xianji, 0, 100)
	if total_reduction > 0:
		shield_gain = floori(shield_gain \
			* (100.0 - total_reduction) / 100.0)
	if enemy.shield_reduction_percent > 0:
		shield_gain = floori(shield_gain \
			* (100.0 - clampi(enemy.shield_reduction_percent, 0, 100)) / 100.0)
	return maxi(shield_gain, 0)


func _apply_run_burn(enemy_index: int) -> void:
	var enemy := enemy_state(enemy_index)
	if run_burn_per_hit <= 0 or enemy == null or not enemy.is_alive():
		return
	enemy.burn += run_burn_per_hit
	enemy_states_changed.emit()
	_log("%s 获得 %d 层灼烧（当前 %d）。" % [
		enemy.behavior.get_display_name(), run_burn_per_hit, enemy.burn])


## 准心旁要逐条显示的效果文案（决策 #151）：按**实际结算效果**生成，
## 每条行为一行、顺序与结算顺序一致；只算不结算。
func aimed_effect_lines() -> Array[String]:
	var lines: Array[String] = []
	if _aimed_card == null:
		return lines
	var cast_mode := _cast_mode_for(_aimed_card, _extracted_points)
	var mode_injected := _mode_injected(_extracted_points, cast_mode)
	for effect in _aimed_card.effects:
		if effect == null:
			continue
		if effect.mode != CardEffectDefinition.Mode.ANY and effect.mode != cast_mode:
			continue
		lines.append(_effect_preview_line(effect, mode_injected))
	return lines


## 单条效果的预览文案：数值取**实际值**（含注入、力量 / 属性增幅等修正）。
## 状态 id → 中文名（准心文案用）。
func _status_label(status_id: String) -> String:
	if STATUS_CATALOG != null:
		var definition := STATUS_CATALOG.find(status_id)
		if definition != null and not definition.display_name.is_empty():
			return definition.display_name
	return status_id


func _effect_preview_line(effect: CardEffectDefinition, injected: int) -> String:
	var value := _effect_value(effect, injected)
	var turns := effect.duration_turns
	match effect.kind:
		CardEffectDefinition.Kind.DAMAGE:
			var per_hit := _player_damage_after_modifiers(value)
			var hits := maxi(effect.hit_count + effect.inject_hits_per_point * injected, 1)
			if hits > 1:
				return "造成 %d 点伤害 ×%d 段" % [per_hit, hits]
			return "造成 %d 点伤害" % per_hit
		CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES:
			return "对所有敌人造成 %d 点伤害" % _player_damage_after_modifiers(value)
		CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL:
			return "对所有敌人造成 %d%% 最大生命值伤害" % value
		CardEffectDefinition.Kind.DAMAGE_DIRECT:
			return "直接造成 %d 点生命损失" % value
		CardEffectDefinition.Kind.APPLY_BLEED:
			return "施加 %d 层流血" % value
		CardEffectDefinition.Kind.APPLY_BURN_ALL:
			return "施加 %d 层灼烧" % value
		CardEffectDefinition.Kind.DETONATE_BURN:
			return "引爆灼烧，每层额外造成 %d 点伤害" % value
		CardEffectDefinition.Kind.GAIN_PLAYER_SHIELD:
			return "获得 %d 点护盾" % value
		CardEffectDefinition.Kind.GAIN_RETAINED_SHIELD:
			return "获得 %d 点护盾（可跨回合）" % value
		CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_MAX_HEALTH:
			return "获得 %d%% 最大生命值护盾" % value
		CardEffectDefinition.Kind.GAIN_ENERGY:
			return "获得 %d 点能量" % value
		CardEffectDefinition.Kind.GAIN_TEMPORARY_ENERGY:
			return "获得 %d 点临时能量" % value
		CardEffectDefinition.Kind.GAIN_NEXT_TURN_ENERGY:
			return "下回合获得 %d 点能量" % value
		CardEffectDefinition.Kind.REDUCE_POLLUTION:
			return "降低 %d 点污染值" % value
		CardEffectDefinition.Kind.APPLY_DAMAGE_REDUCTION:
			return "获得 %d%% 伤害减免" % value
		CardEffectDefinition.Kind.APPLY_TIMED_DAMAGE_REDUCTION:
			return "获得 %d%% 伤害减免（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.APPLY_PLAYER_ATTRIBUTE_BUFF:
			return "获得 %d%% 属性增幅（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.REMOVE_PLAYER_WEAK:
			return "移除 %d 层虚弱" % value
		CardEffectDefinition.Kind.REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS:
			return "随机移除 %d 层负面状态" % value
		CardEffectDefinition.Kind.GAIN_STRENGTH:
			return "获得 %d 层力量" % value
		CardEffectDefinition.Kind.GAIN_AGILITY:
			return "获得 %d 层敏捷" % value
		CardEffectDefinition.Kind.APPLY_ENEMY_STAT_REDUCTION:
			return "给予 %d%% 属性降低（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.APPLY_ENEMY_DAMAGE_REDUCTION:
			return "给予 %d%% 伤害降低（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.APPLY_ENEMY_SHIELD_REDUCTION:
			return "给予 %d%% 护盾生成降低（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.DAMAGE_SELF:
			if value >= 0:
				return "对自己造成 %d 点伤害" % value
			return "回复 %d 点生命" % absi(value)
		CardEffectDefinition.Kind.APPLY_ENEMY_STATUS:
			var enemy_label: String = _status_label(effect.status_id)
			return "对目标施加 %d 层%s" % [maxi(value, 0), enemy_label]
		CardEffectDefinition.Kind.APPLY_STATUS:
			if effect.status_id == "negative_random":
				return "随机移除 %d 层负面状态" % maxi(value, 0)
			if effect.status_id == "steal_strength":
				return "夺取目标 %d%% 属性（转为力量）" % maxi(value, 0)
			if effect.status_id == "cleanse_and_heal":
				return "移除 %d 层负面并回复生命" % maxi(value, 0)
			if effect.status_id == "burn_detonate":
				return "引爆目标灼烧"
			var label: String = _status_label(effect.status_id)
			if value >= 0:
				return "给予 %d 层%s" % [value, label]
			return "移除 %d 层%s" % [absi(value), label]
		CardEffectDefinition.Kind.STUN_BY_TIER:
			return "眩晕目标"
		CardEffectDefinition.Kind.EXTRA_CAST_NEXT:
			return "下一张卡额外打出一次"
		CardEffectDefinition.Kind.SUMMON_CLONE:
			return "召唤残影（%d%% 生命，%d%% 效能）" % [value, effect.amount2]
		CardEffectDefinition.Kind.ECHO_DAMAGE_AT_ROUND_END:
			return "回合结束时造成 %d%% 伤害（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.TRIGGER_ON_ENEMY_CHANGE:
			return "敌人状态变化时造成 %d%% 伤害（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.REMOVE_NEGATIVE_AND_HEAL:
			return "移除 %d 层负面状态，每层回复 %d 点生命" % [value, effect.amount2]
		CardEffectDefinition.Kind.STEAL_STAT:
			return "夺取 %d%% 攻击转为力量" % value
		CardEffectDefinition.Kind.ENABLE_REFLECT:
			return "获得反弹（%d 回合）" % turns
		CardEffectDefinition.Kind.RECORD_STORED_BLOOD:
			return "记录本回合损失的生命"
		CardEffectDefinition.Kind.HEAL_STORED_BLOOD:
			return "回复 %d%% 存血" % value
		CardEffectDefinition.Kind.HEAL_PERCENT_LOST:
			return "回复 %d%% 已损失生命" % value
		_:
			return "特殊效果"


func _effect_value(effect: CardEffectDefinition, injected: int) -> int:
	if effect.inject_threshold > 0:
		return effect.amount + floori(
			float(injected) / effect.inject_threshold) * effect.inject_bonus
	return effect.amount + effect.inject_bonus * injected


func _clear_extracted_energy() -> void:
	_extracted_points = 0
	_extracted_temporary_points = 0
	_extracted_energy_temporary_flags.clear()
	_extracted_energy_kinds.clear()


## 造成 / 受到伤害后累积进度，并立即结算「攒够阈值换能量」（见 [`03_rules.md`]）。
## 只认**实际伤害**：护盾 / 残影吸收掉的部分调用方已经扣掉，不要重复传入。
## 一次伤害可能跨过多个阈值，所以用 `while` 逐次扣；余数留到下一场伤害继续攒。
## 无极这类有第二种能量的角色：兑换一次**阴 / 阳各 +1**；其余角色只加主能量。
func _gain_progress(actual_damage: int) -> void:
	if actual_damage <= 0 or role == null:
		return
	var per_damage := role.progress_per_damage
	var threshold := progress_threshold()
	if per_damage <= 0 or threshold <= 0:
		return
	progress += actual_damage * per_damage
	var exchanges := 0
	while progress >= threshold:
		progress -= threshold
		exchanges += 1
	if exchanges > 0:
		energy += exchanges
		_clamp_energy_to_max()
		var gained_text := "%d 点%s" % [exchanges, _energy_name()]
		if has_secondary_energy():
			secondary_energy += exchanges
			gained_text += "、%d 点%s" % [exchanges, secondary_energy_name()]
		_log("%s攒够 %d 点，换成 %s（余 %d）。" % [
			progress_name(), threshold, gained_text, progress])
	progress_changed.emit()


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


## 惊雷启蛰的一次结算：按该敌人最大生命值的百分比掉血（无视护盾走生命值）。
func _thunder_tick_enemy(index: int) -> void:
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive() or enemy.thunder_percent <= 0:
		return
	var damage := maxi(ceili(float(enemy.definition.max_health) * float(enemy.thunder_percent) / 100.0), 1)
	_damage_enemy(index, damage, true)


## 回合结束：所有带惊雷启蛰的敌人各结一次；计数减 1，归零时移除并再结一次。
func _tick_thunder_dormancy() -> void:
	if thunder_count_turns <= 0:
		return
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if enemy == null or not enemy.is_alive() or enemy.thunder_percent <= 0:
			continue
		_thunder_tick_enemy(index)
	thunder_count_turns -= 1
	if thunder_count_turns > 0:
		return
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if enemy == null or enemy.thunder_percent <= 0:
			continue
		_thunder_tick_enemy(index)
		enemy.thunder_percent = 0
	_log("惊雷启蛰·计数归零：移除所有敌人身上的惊雷启蛰。")
	enemy_states_changed.emit()


## 通用状态接口：按 id 加 / 减层（负数为移除），层数夹在 0 以上（决策 #154）。
## 旧字段别名写入：按词条 id 设值（<=0 即移除）。
func _set_player_status(status_id: String, value: int) -> void:
	player_status_bag.set_value(status_id, value, 0, STATUS_CATALOG.find(status_id))


func _apply_generic_status(status_id: String, layers: int, turns: int, heal_per_layer: int = 0) -> void:
	if layers == 0:
		return
	match status_id:
		"bleed":
			player_bleed = maxi(player_bleed + layers, 0)
		"burn":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.burn = maxi(enemy.burn + layers, 0)
		"damage_reduction":
			player_damage_reduction_percent = maxi(player_damage_reduction_percent + layers, 0)
			player_damage_reduction_turns = maxi(player_damage_reduction_turns, turns)
		"attribute_buff":
			player_attribute_buff_percent = maxi(player_attribute_buff_percent + layers, 0)
			player_attribute_buff_turns = maxi(player_attribute_buff_turns, turns)
		"strength":
			player_strength = maxi(player_strength + layers, 0)
		"agility":
			player_agility = maxi(player_agility + layers, 0)
		"stat_reduction":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.stat_reduction_percent = maxi(enemy.stat_reduction_percent + layers, 0)
					enemy.stat_reduction_turns = maxi(enemy.stat_reduction_turns, turns)
		"enemy_damage_reduction":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.damage_reduction_percent = maxi(enemy.damage_reduction_percent + layers, 0)
					enemy.damage_reduction_turns = maxi(enemy.damage_reduction_turns, turns)
		"enemy_shield_reduction":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.shield_reduction_percent = maxi(enemy.shield_reduction_percent + layers, 0)
					enemy.shield_reduction_turns = maxi(enemy.shield_reduction_turns, turns)
		"stun":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.behavior.apply_stun_intent()
		"yellow_robe":
			yellow_robe_turns = maxi(yellow_robe_turns, maxi(turns, 1))
		"water_mirror":
			water_mirror_turns = maxi(water_mirror_turns, maxi(turns, 1))
		"shenming":
			shenming_layers = maxi(shenming_layers + maxi(layers, 0), 0)
		"hidden_dragon_guard":
			hidden_dragon_guard_percent = maxi(layers, 0)
		# 兑·阳：按「百分比 × 目标当前意图基础伤害」夺取力量（层数 = 百分比）
		"steal_strength":
			var target_index := _active_target_index
			var intent_damage := 0
			if target_index >= 0 and target_index < enemy_states.size():
				var steal_enemy := enemy_states[target_index]
				var steal_action := steal_enemy.definition.action_for(
					steal_enemy.behavior.get_intent())
				if steal_action != null:
					intent_damage = maxi(steal_action.damage_per_hit, 0)
			var stolen := int(floor(float(layers) * float(intent_damage) / 100.0))
			player_temporary_strength += maxi(stolen, 0)
			# 夺取同时给目标等量的「数值降低」（描述里的 20%+10%/点）
			if target_index >= 0 and target_index < enemy_states.size():
				var steal_target := enemy_states[target_index]
				steal_target.stat_reduction_percent += maxi(layers, 0)
				steal_target.stat_reduction_turns = maxi(steal_target.stat_reduction_turns, 3)
			_log("夺取：按 %d%% × %d 点意图伤害获得 %d 层力量。" % [layers, intent_damage, stolen])
		# 兑·阴阳：随机移除 N 层负面，每层回复 M 点生命
		"cleanse_and_heal":
			var removed_cleanse := _remove_random_player_negative_statuses(maxi(layers, 0))
			var heal := maxi(removed_cleanse, 0) * maxi(heal_per_layer, 0)
			if heal > 0:
				pollution = clampi(pollution - heal, 0, pollution_max)
				pollution_changed.emit()
			_log("净化：移除 %d 层负面，回复 %d 点生命。" % [removed_cleanse, heal])
		# 离·阴：引爆目标灼烧（每层 amount 点），然后清空灼烧
		"burn_detonate":
			var target_i := _active_target_index
			if target_i >= 0 and target_i < enemy_states.size():
				var enemy := enemy_states[target_i]
				if enemy != null and enemy.is_alive() and enemy.burn > 0:
					var burn_damage := enemy.burn * maxi(layers, 0)
					enemy.burn = 0
					_damage_enemy(target_i, burn_damage, true)
					_log("引爆灼烧：造成 %d 点伤害并清空灼烧。" % burn_damage)
		"negative_random":
			_remove_random_player_negative_statuses(maxi(layers, 0))
		_:
			push_error("未知状态 id：%s" % status_id)
	player_status_changed.emit()
	enemy_states_changed.emit()
	_log("状态 %s %+d 层（%d 回合）。" % [status_id, layers, turns])


## 回合结束：潜龙·守（乾·阴）——本轮玩家造成的伤害总额 X% 打全体（cards.md 口径）。
func _tick_hidden_dragon_attack() -> void:
	if hidden_dragon_guard_percent <= 0:
		return
	var echo := floori(float(damage_dealt_this_round) * float(hidden_dragon_guard_percent) / 100.0)
	hidden_dragon_guard_percent = 0
	if echo <= 0:
		return
	_log("潜龙：本轮造成 %d 点伤害，回响 %d 点打全体。" % [damage_dealt_this_round, echo])
	_damage_all_enemies(echo)
	enemy_states_changed.emit()


## 战斗开始时把敌人行为脚本自带的状态写进状态栏。
func _apply_starting_statuses(state: BattleEnemyState) -> void:
	if state == null or state.behavior == null:
		return
	var start := state.behavior.starting_statuses()
	for status_id in start:
		var value := int(start[status_id])
		if value > 0:
			state.status_bag.set_value(status_id, value, 0, STATUS_CATALOG.find(status_id))


## 「征兆类」状态在敌人回合结束时递减；归零时触发行为回调并重置为初始值。
func _tick_omen_status(enemy: BattleEnemyState) -> void:
	if enemy == null or enemy.behavior == null:
		return
	if enemy.behavior.blocks_status_tick():
		return
	var markers := {"mafu_omen": 2, "winter_hide": 2}
	for status_id in markers:
		var value := enemy.status_bag.value_of(status_id)
		if value <= 0:
			continue
		var next_value := value - 1
		enemy.status_bag.set_value(status_id, next_value, 0, STATUS_CATALOG.find(status_id))
		if next_value > 0:
			continue
		enemy.behavior.on_status_reached_zero(status_id)
		if status_id != "winter_hide":
			# 冬见夏蛰在蛰伏期间保持 0（简介切换），由蛰伏行动结束后重置
			enemy.status_bag.set_value(status_id, int(markers[status_id]), 0,
				STATUS_CATALOG.find(status_id))
		_log("%s 的「%s」归零，触发状态回调。" % [
			enemy.behavior.get_display_name(),
			STATUS_CATALOG.find(status_id).display_name if STATUS_CATALOG.find(status_id) else status_id])


func _damage_enemy(index: int, amount: int, from_player_attack: bool = false) -> void:
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive():
		return
	# 无实体（诸怀「三障护体」）：受到的任何伤害每段都变为 1 点。
	if enemy.intangible > 0 and amount > 0:
		amount = 1
	var had_shield := enemy.shield > 0
	var absorbed := mini(enemy.shield, amount)
	enemy.shield -= absorbed
	var health_loss := mini(enemy.health, amount - absorbed)
	enemy.health -= health_loss
	_accumulate_enemy_heads(enemy, health_loss)
	var accumulate_id := enemy.behavior.damage_accumulates_status()
	if accumulate_id != "" and health_loss > 0:
		var current := enemy.status_bag.value_of(accumulate_id)
		enemy.status_bag.set_value(accumulate_id, current + health_loss, 0,
			STATUS_CATALOG.find(accumulate_id))
	if had_shield and enemy.shield == 0:
		enemy.behavior.on_enemy_shield_broken()
	enemy_states_changed.emit()
	_log("%s 受到 %d 点伤害（生命 %d/%d，护盾 %d）。" % [
		enemy.behavior.get_display_name(), amount, enemy.health,
		enemy.current_max_health(), enemy.shield])
	# 进度按**实际掉血**算：护盾吸收的部分已经扣掉（health_loss）。
	_gain_progress(health_loss)
	# 多阶段 BOSS：本阶段归零但还有下一阶段 → 倒地，不算击败。
	if enemy.health <= 0 and enemy.stage < enemy.stage_count() - 1:
		_knock_down_enemy(enemy)
		return
	# 帝乃戮之：每次伤害结算后立即判定（含持续伤害与反伤）。
	if _check_digu_victory():
		return
	_check_combat_end()
	if not enemy.is_alive():
		_clear_wind_pressure_if_no_source()
		_clear_drought_if_no_source()
		_clear_fei_field_if_no_source()
		_on_enemy_defeated(enemy)
	if enemy.is_alive():
		_note_enemy_changed(index)
		var strength_gain := enemy.behavior.on_enemy_damaged(health_loss)
		if strength_gain > 0:
			enemy.strength += strength_gain
			enemy_states_changed.emit()
			_log("%s 因受到实际伤害获得 %d 层力量（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), strength_gain, enemy.strength])
		if from_player_attack and enemy.thorns > 0:
			_apply_enemy_thorns(enemy)


## 多阶段 BOSS 被击倒：当前阶段血量归零但还有下一阶段。
## 倒地期间不行动、不可被选为目标、也不能被施加任何状态；玩家只能进行非攻击行动。
func _knock_down_enemy(enemy: BattleEnemyState) -> void:
	enemy.health = 0
	enemy.stage_down = true
	enemy.bleed = 0
	enemy.burn = 0
	enemy.thorns = 0
	enemy_states_changed.emit()
	_log("%s 倒地（第 %d 阶段结束），本回合不行动，下回合重生。" % [
		enemy.behavior.get_display_name(), enemy.stage + 1])


## 重生进入下一阶段：满血、清空护盾 / 力量 / 负面影响与玩家挂在它身上的持续伤害。
func _revive_next_stage(enemy: BattleEnemyState) -> void:
	enemy.stage += 1
	enemy.stage_down = false
	enemy.health = enemy.current_max_health()
	enemy.shield = 0
	enemy.shield_expiry = EnemyCombatAction.ShieldExpiry.NONE
	enemy.armor_shield = 0
	enemy.bleed = 0
	enemy.burn = 0
	enemy.strength = 0
	enemy.thorns = 0
	enemy.armor = 0
	enemy.morale = 0
	enemy.heads = 0
	enemy.head_damage = 0
	enemy.stat_reduction_percent = 0
	enemy.stat_reduction_turns = 0
	enemy.damage_reduction_percent = 0
	enemy.damage_reduction_turns = 0
	enemy.shield_reduction_percent = 0
	enemy.shield_reduction_turns = 0
	enemy.behavior.stun_pending = false
	enemy.xuanyuan = 0
	enemy.behavior.on_stage_changed(enemy.stage)
	enemy_states_changed.emit()
	_log("%s 重生，进入第 %d 阶段（生命 %d）。" % [
		enemy.behavior.get_display_name(), enemy.stage + 1, enemy.health])


## 场上是否有倒地的多阶段 BOSS（此时玩家只能进行非攻击行动）。
func _has_downed_enemy() -> bool:
	for enemy in enemy_states:
		if enemy.is_downed():
			return true
	return false


func _downed_enemy_name() -> String:
	for enemy in enemy_states:
		if enemy.is_downed():
			return enemy.behavior.get_display_name()
	return "敌人"


## 敌人「荆棘」反伤：玩家攻击该敌人时，按层数对玩家造成伤害（先扣护盾）。
func _apply_enemy_thorns(enemy: BattleEnemyState) -> void:
	if enemy == null or not enemy.is_alive() or enemy.thorns <= 0:
		return
	var thorns_damage := enemy.thorns * COMBAT_RULES.enemy_thorns_damage_per_layer
	if thorns_damage <= 0:
		return
	var absorbed := mini(player_shield, thorns_damage)
	player_shield -= absorbed
	retained_shield = maxi(retained_shield - absorbed, 0)
	var pollution_damage := thorns_damage - absorbed
	pollution += pollution_damage
	_log("%s 的荆棘反伤 %d 点（护盾抵消 %d，污染 %d/%d）。" % [
		enemy.behavior.get_display_name(), pollution_damage, absorbed,
		pollution, pollution_max])
	# 荆棘也是「玩家受到伤害」，按实际掉血累积进度。
	_gain_progress(pollution_damage)
	pollution_changed.emit()
	player_status_changed.emit()
	if pollution_damage > 0:
		_notify_player_damaged(pollution_damage)
	_check_combat_end()


## 召唤一只同类敌人（耳鼠「尾召同类」）。新召唤物从**下一个敌人行动阶段**才开始行动：
## 敌人行动阶段已按快照遍历，追加进来的敌人本阶段不会被结算。
func summon_enemy(enemy_id: String, limit: int = 4, owner_index: int = -1) -> bool:
	if enemy_id.is_empty():
		return false
	var alive_same := 0
	for state in enemy_states:
		if state.is_alive() and state.definition.enemy_id == enemy_id:
			alive_same += 1
	if limit > 0 and alive_same >= limit:
		_log("召唤失败：场上 %s 已达 %d 只上限。" % [enemy_id, limit])
		return false
	var behavior := EnemyBehavior.load_enemy(enemy_id)
	if behavior == null:
		push_error("召唤了不存在的敌人：%s" % enemy_id)
		return false
	var definition := behavior.get_combat_definition()
	if definition == null:
		return false
	behavior.on_combat_start(definition)
	var summoned_state := BattleEnemyState.new(behavior, definition)
	summoned_state.summon_owner = owner_index
	_apply_starting_statuses(summoned_state)
	enemy_states.append(summoned_state)
	enemy_states_changed.emit()
	_log("%s 召唤了 1 只同类（场上 %d 只）。" % [
		behavior.get_display_name(), alive_same + 1])
	return true


## 玩家获得护盾：**先加敏捷**，再乘百分比增减（决策 #112 的「敏捷」口径）。
## `retained` 为真时这部分护盾跨回合保留。
func _gain_player_shield(base: int, retained: bool = false) -> int:
	var amount := maxi(base + player_agility, 0)
	amount = floori(float(amount) * (100.0 + float(player_attribute_buff_percent)) / 100.0)
	if _cast_bonus_percent > 0:
		amount = floori(float(amount) * (100.0 + float(_cast_bonus_percent)) / 100.0)
	if wind_pressure > 0:
		amount = roundi(float(amount)
			* (100.0 + float(_wind_percent(COMBAT_RULES.wind_pressure_shield_bonus_percent))) / 100.0)
	# 脆弱：玩家获得的护盾量 -50%（蜚「死草之域」、钦䲹死后的「大兵」）。
	if player_fragile > 0:
		amount = floori(float(amount) * 0.5)
	player_shield += amount
	if retained:
		retained_shield = mini(retained_shield + amount, player_shield)
	player_status_changed.emit()
	return amount


## 风压档位对应的百分比（数值在 `CombatRules`；下标越界时取最后一档）。
func _wind_percent(values: PackedInt32Array) -> int:
	if values.is_empty():
		return 0
	return values[clampi(wind_pressure, 0, values.size() - 1)]


## 切换风压档位（0 微风 / 1 劲风 / 2 狂风），档位不变时不记日志。
func _set_wind_pressure(value: int) -> void:
	value = clampi(value, 0, 2)
	if value == wind_pressure:
		return
	wind_pressure = value
	_sync_wind_status(value)
	_log("风压切换为「%s」。" % WIND_PRESSURE_NAMES[wind_pressure])
	player_status_changed.emit()
	enemy_states_changed.emit()


## 山挥死亡后，若场上已无山挥则风压消散。
func _clear_wind_pressure_if_no_source() -> void:
	for other in enemy_states:
		if other.is_alive() and other.behavior.get_enemy_id() == SHANHUI_ENEMY_ID:
			return
	if wind_pressure != 0:
		wind_pressure = 0
		_sync_wind_status(0)
		_log("山挥倒下，风压消散。")
		player_status_changed.emit()
		enemy_states_changed.emit()


## 降低污染值：先用「旱兆」层数抵消（䖺䗤「见则大旱」），剩余部分才真正降污染。
## 返回实际降低的污染点数（旱兆抵消掉的部分不算）。
func _reduce_pollution(amount: int) -> int:
	if amount <= 0:
		return 0
	var offset := 0
	if player_drought > 0:
		offset = mini(player_drought, amount)
		player_drought -= offset
		_log("旱兆抵消了 %d 点降污（剩余 %d 层）。" % [offset, player_drought])
		player_status_changed.emit()
	var remaining := amount - offset
	if remaining <= 0:
		return 0
	var before := pollution
	pollution = maxi(pollution - remaining, 0)
	pollution_changed.emit()
	return before - pollution


## 玩家受到**实际**生命损失时通知敌人（猲狙「嗜血追腥」）。
## 中毒、缠绞这类按污染值结算的持续伤害**不**走这里。
func _notify_player_damaged(amount: int) -> void:
	if amount <= 0:
		return
	for enemy in enemy_states:
		if not enemy.is_alive():
			continue
		var strength_gain := enemy.behavior.on_player_damaged(amount)
		if strength_gain > 0:
			enemy.strength += strength_gain
			enemy_states_changed.emit()
			_log("%s 因玩家受到实际伤害获得 %d 层力量（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), strength_gain, enemy.strength])


## 清除敌人身上的一种负面状态（朱獳「自詨呼名」）。
func _clear_one_enemy_negative(enemy: BattleEnemyState) -> void:
	if enemy.bleed > 0:
		var cleared := enemy.bleed
		enemy.bleed = 0
		_log("%s 清除了自身的 %d 层流血。" % [
			enemy.behavior.get_display_name(), cleared])
	elif enemy.burn > 0:
		var cleared_burn := enemy.burn
		enemy.burn = 0
		_log("%s 清除了自身的 %d 层灼烧。" % [
			enemy.behavior.get_display_name(), cleared_burn])
	elif enemy.stat_reduction_percent > 0:
		enemy.stat_reduction_percent = 0
		enemy.stat_reduction_turns = 0
		_log("%s 清除了自身的攻防削弱。" % enemy.behavior.get_display_name())
	elif enemy.damage_reduction_percent > 0:
		enemy.damage_reduction_percent = 0
		enemy.damage_reduction_turns = 0
		_log("%s 清除了自身的伤害减免削弱。" % enemy.behavior.get_display_name())
	else:
		_log("%s 身上没有可清除的负面状态。" % enemy.behavior.get_display_name())
	enemy_states_changed.emit()


## 相繇「九首」：累计对当前头造成的实际伤害，达到阈值就砍下一头（段数与伤害随之下降）。
## 把风压档位同步成山挥状态栏里的三个状态之一（0 = 清除）。
func _sync_wind_status(value: int) -> void:
	var wind_ids := ["wind_breeze", "wind_strong", "wind_gale"]
	for enemy in enemy_states:
		if enemy == null or enemy.behavior == null:
			continue
		if enemy.behavior.get_enemy_id() != "shanhui":
			continue
		for wind_id in wind_ids:
			enemy.status_bag.remove(wind_id, 1 << 20)
		if value > 0:
			var index := clampi(value - 1, 0, wind_ids.size() - 1)
			enemy.status_bag.add(STATUS_CATALOG.find(wind_ids[index]), 1)
		break


func _accumulate_enemy_heads(enemy: BattleEnemyState, health_loss: int) -> void:
	if enemy.heads <= 0 or health_loss <= 0:
		return
	var thresholds := enemy.definition.passive_thresholds
	if thresholds.is_empty():
		return
	enemy.head_damage += health_loss
	while enemy.heads > 0:
		var index := clampi(thresholds.size() - enemy.heads, 0, thresholds.size() - 1)
		var threshold := maxi(thresholds[index], 1)
		if enemy.head_damage < threshold:
			break
		enemy.head_damage = 0
		enemy.heads -= 1
		_log("%s 被砍下一头（剩余 %d 头）。" % [
			enemy.behavior.get_display_name(), enemy.heads])
		enemy_states_changed.emit()


## 䖺䗤死亡后，若场上已无䖺䗤则旱兆消散。
func _clear_drought_if_no_source() -> void:
	for other in enemy_states:
		if other.is_alive() and other.behavior.get_enemy_id() == TIAORONG_ENEMY_ID:
			return
	if player_drought != 0:
		player_drought = 0
		_log("䖺䗤倒下，旱兆消散。")
		player_status_changed.emit()


## 蜚的「独眼换域」：按 竭水 → 死草 → 大疫 循环，离开旧场地时清旱兆与脆弱（中毒保留），
## 再施加新场地的切换层数（竭水 3 / 死草 2 / 大疫 3）。换场回合不再叠加每回合的 1 层。
## 蜚的场地状态：把旧场地状态移除、写入新场地状态（供 HUD 显示与后续结算）。
func _sync_fei_field_status() -> void:
	var field_ids := ["fei_field_drought", "fei_field_deadgrass", "fei_field_plague"]
	for enemy in enemy_states:
		if enemy == null or enemy.behavior == null:
			continue
		if enemy.behavior.get_enemy_id() != "fei":
			continue
		for field_id in field_ids:
			enemy.status_bag.remove(field_id, 1 << 20)
		if fei_field > 0:
			enemy.status_bag.add(STATUS_CATALOG.find(field_ids[clampi(fei_field - 1, 0, 2)]), 1)
		break


func _shift_fei_field() -> void:
	var previous := fei_field
	fei_field = fei_field % 3 + 1
	fei_just_shifted = true
	_sync_fei_field_status()
	if previous == 1:
		player_drought = 0
	elif previous == 2:
		player_fragile = 0
	var switch_layers := _fei_switch_layers(fei_field)
	_log("蜚的独眼切换绝境：%s（施加 %d 层）。" % [
		FEI_FIELD_NAMES[fei_field], switch_layers])
	_apply_fei_field_layers(fei_field, switch_layers)
	player_status_changed.emit()
	enemy_states_changed.emit()


## 蜚的绝境场地每个敌人回合开始时施加 1 层（换场当回合跳过）。
func _tick_fei_field() -> void:
	if fei_field <= 0:
		return
	if fei_just_shifted:
		fei_just_shifted = false
		return
	_apply_fei_field_layers(fei_field, 1)
	_log("%s 使玩家获得 1 层%s（当前 %d 层）。" % [
		FEI_FIELD_NAMES[fei_field], _fei_field_status_name(fei_field),
		_fei_field_status_layers(fei_field)])


## 蜚倒下后：场地与场地状态一并清除。
func _clear_fei_field_if_no_source() -> void:
	for other in enemy_states:
		if other.is_alive() and other.behavior.get_enemy_id() == FEI_ENEMY_ID:
			return
	if fei_field <= 0:
		return
	fei_field = 0
	fei_just_shifted = false
	_sync_fei_field_status()
	player_drought = 0
	player_fragile = 0
	_log("蜚倒下，绝境场地消散。")
	player_status_changed.emit()
	enemy_states_changed.emit()


func _fei_switch_layers(field: int) -> int:
	match field:
		1:
			return 3
		2:
			return 2
		3:
			return 3
	return 0


func _fei_field_status_name(field: int) -> String:
	match field:
		1:
			return "旱兆"
		2:
			return "脆弱"
		3:
			return "中毒"
	return ""


func _fei_field_status_layers(field: int) -> int:
	match field:
		1:
			return player_drought
		2:
			return player_fragile
		3:
			return player_poison
	return 0


func _apply_fei_field_layers(field: int, layers: int) -> void:
	if layers <= 0:
		return
	match field:
		1:
			player_drought += layers
		2:
			player_fragile += layers
		3:
			player_poison += layers


## 敌人在场上的状态查询（按敌人 id 找第一个，找不到返回 null）。
func find_enemy_state(enemy_id: String) -> BattleEnemyState:
	for enemy in enemy_states:
		if enemy.behavior.get_enemy_id() == enemy_id:
			return enemy
	return null


## 鼓 / 钦䲹「帝乃戮之」：两者都存活且各自低于自身生命上限的 30%（鼓 < 33、钦䲹 < 27）
## 时，每次伤害结算后立即判定，满足条件当场战斗胜利。
func _check_digu_victory() -> bool:
	if not _encounter_active or _combat_result != CombatResult.NONE:
		return false
	var gu := find_enemy_state(GU_ENEMY_ID)
	var qinpei := find_enemy_state(QINPEI_ENEMY_ID)
	if gu == null or qinpei == null:
		return false
	if not (gu.is_alive() and qinpei.is_alive()):
		return false
	if gu.health * 100 >= gu.current_max_health() * 30:
		return false
	if qinpei.health * 100 >= qinpei.current_max_health() * 30:
		return false
	_log("帝乃戮之：鼓与钦䲹皆已衰弱，战斗胜利。")
	_finish_combat(CombatResult.VICTORY)
	return true


## 敌人倒下后的结算：鼓 / 钦䲹 留下战场减益，诸怀的器官清空后解除本体「无实体」。
func _on_enemy_defeated(enemy: BattleEnemyState) -> void:
	var enemy_id := enemy.behavior.get_enemy_id()
	if enemy_id == GU_ENEMY_ID:
		_set_player_status("dahan", 3)
		_log("鼓倒下，战场陷入「大旱」：回合结束给玩家 3 层灼烧。")
	elif enemy_id == QINPEI_ENEMY_ID:
		_set_player_status("dabing", 1)
		_log("钦䲹倒下，战场陷入「大兵」：回合结束给玩家 1 层脆弱。")
	elif ZHUHUAI_ORGAN_IDS.has(enemy_id):
		_check_zhuhuai_organs_cleared()


## 诸怀的三个器官全部归零：本体移除「无实体」，眩晕一回合（该回合不行动、意图游标不推进）。
func _check_zhuhuai_organs_cleared() -> void:
	for organ_id in ZHUHUAI_ORGAN_IDS:
		var organ := find_enemy_state(organ_id)
		if organ != null and organ.is_alive():
			return
	var body := find_enemy_state(ZHUHUAI_ENEMY_ID)
	if body == null or not body.is_alive() or body.intangible <= 0:
		return
	body.intangible = 0
	body.behavior.apply_stun_intent()
	enemy_states_changed.emit()
	_log("诸怀的三个器官全部清空，「无实体」解除，本回合眩晕。")


## 对全体存活敌人造成固定伤害。
func _damage_all_enemies(amount: int) -> void:
	for index in enemy_states.size():
		if enemy_states[index].is_alive():
			_damage_enemy(index, amount)
			if phase == Phase.FINISHED:
				return


## 对全体存活敌人造成「各自最大生命值 X%」的伤害。
func _damage_all_enemies_percent(percent: int) -> void:
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if not enemy.is_alive():
			continue
		var amount := floori(float(enemy.current_max_health()) * float(percent) / 100.0)
		if amount <= 0:
			continue
		_damage_enemy(index, amount)
		if phase == Phase.FINISHED:
			return


## 直接扣生命，**无视护盾**（巽·罡风）。
func _damage_enemy_direct(index: int, amount: int) -> void:
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive() or amount <= 0:
		return
	var before_health := enemy.health
	enemy.health = maxi(enemy.health - amount, 0)
	enemy_states_changed.emit()
	_log("%s 直接失去 %d 点生命（生命 %d/%d）。" % [
		enemy.behavior.get_display_name(), amount, enemy.health,
		enemy.current_max_health()])
	# 进度按实际损失的生命算（生命不够扣时 amount 会大于真实损失）。
	_gain_progress(before_health - enemy.health)
	_check_combat_end()
	if enemy.is_alive():
		_note_enemy_changed(index)


## 「数值降低」要落在谁身上：有指定目标就只给它，没有（无目标卡）就给全体存活敌人。
func _effect_target_indices() -> Array[int]:
	var targets: Array[int] = []
	if not _effect_force_all and _is_live_enemy(_active_target_index):
		targets.append(_active_target_index)
		return targets
	for index in enemy_states.size():
		if enemy_states[index].is_alive():
			targets.append(index)
	return targets


## 给敌人施加「数值降低」：它造成的伤害与获得的护盾各 -X%。
func _apply_enemy_stat_reduction(percent: int, turns: int, decay_percent: int = 0,
		extra_rounds: int = 0) -> void:
	if percent <= 0:
		return
	for index in _effect_target_indices():
		var enemy := enemy_states[index]
		enemy.stat_reduction_percent = mini(enemy.stat_reduction_percent + percent, 100)
		enemy.stat_reduction_turns = maxi(enemy.stat_reduction_turns, turns)
		if decay_percent > 0:
			# 玄渊：回合结束时获得 5 层陷寂，X=turns+额外回合
			enemy.xuanyuan = maxi(enemy.xuanyuan, maxi(turns, 1) + extra_rounds)
		_log("%s 数值降低 %d%%（当前 %d%%），持续 %d 回合。" % [
			enemy.behavior.get_display_name(), percent,
			enemy.stat_reduction_percent, enemy.stat_reduction_turns])
	enemy_states_changed.emit()


## 闭阙：该敌人造成的伤害 -X%。
func _apply_enemy_damage_reduction(percent: int, turns: int) -> void:
	if percent <= 0:
		return
	for index in _effect_target_indices():
		var enemy := enemy_states[index]
		enemy.damage_reduction_percent = mini(enemy.damage_reduction_percent + percent, 100)
		enemy.damage_reduction_turns = maxi(enemy.damage_reduction_turns, turns)
		_log("%s 造成的伤害 -%d%%（当前 -%d%%），持续 %d 回合。" % [
			enemy.behavior.get_display_name(), percent,
			enemy.damage_reduction_percent, enemy.damage_reduction_turns])
	enemy_states_changed.emit()


## 雷鸣：该敌人接下来获得的护盾 -X%。
func _apply_enemy_shield_reduction(percent: int, turns: int) -> void:
	if percent <= 0:
		return
	for index in _effect_target_indices():
		var enemy := enemy_states[index]
		enemy.shield_reduction_percent = mini(enemy.shield_reduction_percent + percent, 100)
		enemy.shield_reduction_turns = maxi(enemy.shield_reduction_turns, turns)
		_log("%s 获得的护盾 -%d%%，持续 %d 回合。" % [
			enemy.behavior.get_display_name(), percent, enemy.shield_reduction_turns])
	enemy_states_changed.emit()


## 艮·闭阙：按注入的阴点数眩晕目标，阈值按敌人分级（小怪 1 / 精英 3 / BOSS 4）。
func _stun_by_tier(points: int) -> void:
	var targets := _effect_target_indices()
	if targets.is_empty():
		return
	var index := targets[0]
	var enemy := enemy_states[index]
	var required := match_enemy_tier_threshold(enemy.definition.tier)
	if points < required:
		_log("闭阙：%d 点不足以眩晕 %s（需要 %d 点）。" % [
			points, enemy.behavior.get_display_name(), required])
		return
	enemy.behavior.apply_stun_intent()
	enemy_states_changed.emit()
	_log("闭阙：%s 被眩晕 1 回合。" % enemy.behavior.get_display_name())


## 不同分级需要的眩晕点数：小怪 1、精英 3、BOSS 4。
func match_enemy_tier_threshold(tier: EnemyCombatDefinition.Tier) -> int:
	match tier:
		EnemyCombatDefinition.Tier.ELITE:
			return 3
		EnemyCombatDefinition.Tier.BOSS:
			return 4
		_:
			return 1


## 兑·幻泽「夺取」：**减少的百分比 × 敌人的基础伤害 = 夺取到的力量（向下取整）**（决策 #119）。
## 敌人的基础伤害取它**当前意图那招**的 `damage_per_hit`；同时给目标挂上同数值的「数值降低」。
func _steal_stat(percent: int) -> void:
	var targets := _effect_target_indices()
	if targets.is_empty():
		_log("夺取属性：没有可夺取的目标。")
		return
	var index := targets[0]
	var enemy := enemy_states[index]
	var action := enemy.definition.action_for(enemy.behavior.get_intent())
	var base_damage := action.damage_per_hit if action != null else 0
	var stolen := floori(float(percent) * float(base_damage) / 100.0)
	player_temporary_strength += stolen
	enemy.stat_reduction_percent = mini(enemy.stat_reduction_percent + percent, 100)
	enemy.stat_reduction_turns = maxi(enemy.stat_reduction_turns, 1)
	_log("夺取 %s 的 %d%%：基础伤害 %d → 获得 %d 点力量（当前 %d）。" % [
		enemy.behavior.get_display_name(), percent, base_damage, stolen, player_strength])
	player_status_changed.emit()
	enemy_states_changed.emit()


## 惊雷启蛰：敌人状态 / 生命变化时，对它造成其最大生命值 X% 的伤害。
func _note_enemy_changed(_index: int) -> void:
	pass


## 决策 C6 之后，敌方护盾的到期改在 `_enemy_turn_start()`（持有者自己的回合边界）处理，
## 这里不再保留按行动配置（`ShieldExpiry`）到期的入口。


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
		if enemy.is_in_combat():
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
	player_damage_reduction_percent = 0
	player_attribute_buff_percent = 0
	player_strength = 0
	player_agility = 0
	earth_metal_turns = 0
	metal_water_turns = 0
	retained_shield = 0
	clone_health = 0
	clone_efficiency_percent = 0
	thunder_count_turns = 0
	yellow_robe_turns = 0
	water_mirror_turns = 0
	shenming_layers = 0
	hidden_dragon_guard_percent = 0
	pending_energy = 0
	# 进度每场战斗从 0 开始，不跨战斗保留。
	progress = 0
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
