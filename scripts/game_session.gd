extends Node
class_name GameSession

const COMBAT_RULES: CombatRules = preload("res://data/combat_rules.tres")
## 卡组的**选牌要求**（被动卡张数与非被动卡种数）与卡组编辑界面共用同一份配置。
const DECK_RULES: DeckEditorSettings = preload("res://data/deck_editor_settings.tres")

var selected_map_id: String = ""
var selected_level: LevelButtonDefinition
var selected_role: RoleDefinition
var encounter_index: int = 0
var carried_energy: int = 0
## 跨战斗保留的**污染值**（与炁一样，同一关的战斗之间不清零）。
var carried_pollution: int = 0
## 奇遇提供的力量，跨战斗保留至本关结束。
var carried_event_strength: int = 0
var completed_event_stages: Array[int] = []
var pending_battle_option: EventOptionDefinition
var run_burn_per_hit: int = 0
var _edited_decks: Dictionary = {}


func select_level(map_id: String, level: LevelButtonDefinition) -> void:
	selected_map_id = map_id
	selected_level = level
	selected_role = null
	encounter_index = 0
	carried_energy = 0
	carried_pollution = 0
	carried_event_strength = 0
	completed_event_stages.clear()
	pending_battle_option = null
	run_burn_per_hit = 0
	_edited_decks.clear()


func select_role(role: RoleDefinition) -> void:
	selected_role = role


func deck_for_role(role: RoleDefinition) -> DeckDefinition:
	if role == null:
		return null
	var edited_deck := _edited_decks.get(role.role_id) as DeckDefinition
	return edited_deck if edited_deck != null else role.deck


func save_deck_for_role(role: RoleDefinition, deck: DeckDefinition) -> bool:
	if role == null or deck == null:
		push_error("保存卡组需要有效角色与卡组资源。")
		return false
	_edited_decks[role.role_id] = deck
	return true


## 这个角色本次运行是否已经**编辑好一套符合要求的卡组**（被动卡与非被动卡数量都达标）。
## 角色选择界面的「开始战斗」以此为准：没编辑完就不让开打。
func is_deck_ready(role: RoleDefinition) -> bool:
	var deck := _edited_decks.get(role.role_id) as DeckDefinition if role != null else null
	if deck == null:
		return false
	return deck.matches_requirement(
		DECK_RULES.required_passive_count, required_active_card_count(role))


## 这个角色的卡组里**必须携带几种非被动卡**：角色自己配了就用它，否则用全局默认（10）。
func required_active_card_count(role: RoleDefinition) -> int:
	if role != null and role.required_active_card_count > 0:
		return role.required_active_card_count
	return DECK_RULES.target_active_card_count


func has_selected_level() -> bool:
	return selected_level != null


func has_current_encounter() -> bool:
	return selected_level != null \
		and encounter_index >= 0 \
		and encounter_index < selected_level.encounters.size() \
		and selected_level.encounters[encounter_index] != null \
		and not selected_level.encounters[encounter_index].enemy_ids.is_empty()


func current_enemy_ids() -> PackedStringArray:
	if not has_current_encounter():
		return PackedStringArray()
	return selected_level.encounters[encounter_index].enemy_ids


func current_stage_number() -> int:
	if not has_current_encounter():
		return 0
	return selected_level.encounters[encounter_index].stage_number


func event_for_stage(stage_number: int) -> EventDefinition:
	if selected_level == null or stage_number < 1:
		return null
	for event_stage in selected_level.events:
		if event_stage != null and event_stage.stage_number == stage_number \
				and event_stage.event != null \
				and not completed_event_stages.has(stage_number):
			return event_stage.event
	return null


func complete_event_stage(stage_number: int, event_id: String,
		branch_id: String, option_id: String) -> bool:
	var event := event_for_stage(stage_number)
	if event == null or event.event_id != event_id:
		push_error("无法完成未配置或已完成的奇遇阶段：%d" % stage_number)
		return false
	var selected_option: EventOptionDefinition
	for branch in event.branches:
		if branch == null or branch.branch_id != branch_id:
			continue
		for option in branch.options:
			if option != null and option.option_id == option_id:
				selected_option = option
				break
		break
	if selected_option == null:
		push_error("奇遇阶段 %d 中找不到选项 %s/%s。" % [stage_number, branch_id, option_id])
		return false
	if selected_role == null:
		push_error("结算奇遇效果需要已选择的角色。")
		return false
	var pollution_after_cost := carried_pollution + selected_option.pollution_cost
	if selected_option.pollution_cost > 0 and (
			selected_role.pollution_max <= 0
			or pollution_after_cost >= selected_role.pollution_max):
		push_warning("污染代价会达到角色上限，拒绝结算奇遇选项：%s。" % option_id)
		return false
	carried_pollution = maxi(
		pollution_after_cost - selected_option.immediate_pollution_recovery, 0)
	pending_battle_option = selected_option \
		if selected_option.has_next_battle_effect() else null
	run_burn_per_hit = selected_option.run_burn_per_hit
	completed_event_stages.append(stage_number)
	return true


## 奇遇的「下一场战斗」效果在开局时已被读走，这里只负责清掉待触发项。
## 力量只保留到战斗结束（决策 #136），不再跨战斗累积。
func consume_pending_battle_option() -> void:
	pending_battle_option = null


## 本场战斗开局应获得的奇遇力量：只取「待触发的下一场战斗效果」，不累计历史战斗。
func starting_event_strength_for_current_encounter() -> int:
	if pending_battle_option != null:
		return maxi(pending_battle_option.next_battle_strength, 0)
	return 0


func starting_energy_for_current_encounter(default_starting_energy: int) -> int:
	if encounter_index == 0:
		return default_starting_energy
	return carried_energy + COMBAT_RULES.energy_per_encounter


## 本场战斗开局应带的**污染值**：每关第一场从 0 开始，之后的战斗沿用上一场结束时的污染值
## （与炁一样跨战斗保留，不清零也不额外增加）。
func starting_pollution_for_current_encounter() -> int:
	if encounter_index == 0:
		return 0
	return carried_pollution


func record_combat_result(victory: bool, remaining_energy: int,
		remaining_pollution: int = 0) -> void:
	if not victory or not has_current_encounter():
		return
	carried_energy = remaining_energy
	carried_pollution = remaining_pollution
	encounter_index += 1


func clear_level() -> void:
	selected_map_id = ""
	selected_level = null
	selected_role = null
	encounter_index = 0
	carried_energy = 0
	carried_pollution = 0
	carried_event_strength = 0
	completed_event_stages.clear()
	pending_battle_option = null
	run_burn_per_hit = 0
	_edited_decks.clear()
