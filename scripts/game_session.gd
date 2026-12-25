extends Node
class_name GameSession

const COMBAT_RULES: CombatRules = preload("res://data/combat_rules.tres")
## 卡组的**选牌要求**（被动卡张数与非被动卡种数）与卡组编辑界面共用同一份配置。
const DECK_RULES: DeckEditorSettings = preload("res://data/deck_editor_settings.tres")
const TUTORIAL_SETTINGS_PATH := "res://data/tutorial_settings.tres"
const WUJI_TRIGRAM_CARD_IDS := ["qian", "kun", "xun", "zhen", "kan", "li", "gen", "dui"]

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
## 网瘾：选中的卡组序号；一念：选中的路线被动卡。
var _selected_deck_index: Dictionary = {}
var _selected_passive_card: Dictionary = {}
var _edited_decks: Dictionary = {}
var _selected_ultimates_by_role: Dictionary = {}
## 无极「八卦归道」的形态解封进度：每个卦用 bit 0 记录阴、bit 1 记录阳。
var _wuji_secret_technique_forms: Dictionary = {}

## **教程模式**：山经第 0 关且玩家还没看过教程时为 `true`（由 `InGame`/`RoleSelect` 依据
## `TutorialSettings.tutorial_level_number` 与 `SaveManager.is_tutorial_seen()` 设置）。
## 开启后：卡组用**教程专用卡组**、不再要求先编辑卡组、战斗里播提示并可复活。
var tutorial_mode: bool = false
var _tutorial_settings: TutorialSettings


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
	_wuji_secret_technique_forms.clear()
	refresh_tutorial_mode()


## 重新判定**是否走教程模式**：关卡编号 == 教程关，且玩家**还没看过**教程。
## `select_level()` 会自动调用；测试与调试也可以手动调。
func refresh_tutorial_mode() -> bool:
	tutorial_mode = false
	if not is_tutorial_level():
		return false
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and saves.has_method("is_tutorial_seen") and saves.is_tutorial_seen():
		return false
	tutorial_mode = true
	return true


func select_role(role: RoleDefinition) -> void:
	selected_role = role


## 按角色保存选中的秘技；拒绝未解锁、跨路线或角色配置中不存在的 ID。
func select_ultimate(role: RoleDefinition, ultimate_id: String) -> bool:
	if role == null or role.role_id.is_empty():
		return false
	var ultimate := role.ultimate_for(ultimate_id)
	if ultimate == null or not can_select_ultimate(role):
		return false
	if not ultimate.matches_route(_route_for_role(role)):
		return false
	_selected_ultimates_by_role[role.role_id] = ultimate_id
	return true


## 读取角色已选秘技；没有保存选择或选择已不适用于当前路线时，默认取当前路线第一项。
func selected_ultimate_for(role: RoleDefinition) -> UltimateDefinition:
	if role == null or role.ultimates.is_empty():
		return null
	var ultimate_id := str(_selected_ultimates_by_role.get(role.role_id, ""))
	var selected := role.ultimate_for(ultimate_id) if not ultimate_id.is_empty() else null
	if selected != null and selected.matches_route(_route_for_role(role)):
		return selected
	var choices := ultimate_choices_for(role)
	return choices[0] if not choices.is_empty() else null


## 当前生效卡组允许的秘技列表（按角色 `ultimates` 顺序）。
func ultimate_choices_for(role: RoleDefinition) -> Array[UltimateDefinition]:
	var choices: Array[UltimateDefinition] = []
	if role == null:
		return choices
	var route := _route_for_role(role)
	for ultimate in role.ultimates:
		if ultimate != null and ultimate.matches_route(route):
			choices.append(ultimate)
	return choices


## 角色有路线限制的秘技时，必须先明确选好被动卡：卡组编辑确认，或教程固定卡组自带被动卡。
func can_select_ultimate(role: RoleDefinition) -> bool:
	if role == null:
		return false
	if not _has_route_restricted_ultimates(role):
		return true
	if selected_passive_card(role) != null:
		return true
	if tutorial_mode:
		var settings := tutorial_settings()
		var tutorial_deck := settings.deck_for_role(role.role_id) if settings != null else null
		return tutorial_deck != null and tutorial_deck.passive_card != null
	return false


func _has_route_restricted_ultimates(role: RoleDefinition) -> bool:
	for ultimate in role.ultimates:
		if ultimate != null and not ultimate.route_id.is_empty():
			return true
	return false


## 当前生效卡组被动卡决定路线（教程关以教程卡组为准）。
func _route_for_role(role: RoleDefinition) -> String:
	if role == null:
		return ""
	var deck := deck_for_role(role)
	if deck == null or deck.passive_card == null:
		return ""
	return deck.passive_card.route_id


## 记录无极打出的卦卡形态；阴阳同注形态同时记录阴、阳。
func record_wuji_secret_technique_form(role_id: String, card_id: String,
		cast_mode: String) -> void:
	if role_id != "wuji" or not WUJI_TRIGRAM_CARD_IDS.has(card_id):
		return
	var form_mask := int(_wuji_secret_technique_forms.get(card_id, 0))
	match cast_mode:
		"yin":
			form_mask |= 1
		"yang":
			form_mask |= 2
		"both":
			form_mask |= 3
		_:
			return
	_wuji_secret_technique_forms[card_id] = form_mask


## 本关内已完成阴、阳两种形态的卦象数；每个卦算 1 个解封单位。
func wuji_secret_technique_completed_count() -> int:
	var completed := 0
	for card_id in WUJI_TRIGRAM_CARD_IDS:
		if int(_wuji_secret_technique_forms.get(card_id, 0)) == 3:
			completed += 1
	return completed


## 尚未完成阴阳两形态的卦名；用于「还需打出乾、巽、离卦」的悬浮提示。
func wuji_secret_technique_missing_names() -> Array[String]:
	var names: Array[String] = []
	for card_id in WUJI_TRIGRAM_CARD_IDS:
		if int(_wuji_secret_technique_forms.get(card_id, 0)) == 3:
			continue
		var card := load("res://data/cards/%s.tres" % card_id) as CardDefinition
		names.append(card.display_name if card != null else card_id)
	return names


## 已记录的阴 / 阳形态总数（0–16）：每卦的阴、阳各算 1 个。
func wuji_secret_technique_used_form_count() -> int:
	var used := 0
	for card_id in WUJI_TRIGRAM_CARD_IDS:
		var form_mask := int(_wuji_secret_technique_forms.get(card_id, 0))
		if (form_mask & 1) != 0:
			used += 1
		if (form_mask & 2) != 0:
			used += 1
	return used


## 尚未记录的形态，形如「乾（缺阳）」「坤（缺阴、阳）」；供解锁提示区分已用形态。
func wuji_secret_technique_missing_form_labels() -> Array[String]:
	var labels: Array[String] = []
	for card_id in WUJI_TRIGRAM_CARD_IDS:
		var form_mask := int(_wuji_secret_technique_forms.get(card_id, 0))
		if form_mask == 3:
			continue
		var missing: Array[String] = []
		if (form_mask & 1) == 0:
			missing.append("阴")
		if (form_mask & 2) == 0:
			missing.append("阳")
		var card := load("res://data/cards/%s.tres" % card_id) as CardDefinition
		var display: String = card.display_name if card != null else card_id
		labels.append("%s（缺%s）" % [display, "、".join(PackedStringArray(missing))])
	return labels


## 本关的八卦解封进度快照（供秘技计数与测试共用）。
func wuji_secret_technique_progress() -> Dictionary:
	var missing := wuji_secret_technique_missing_names()
	return {
		"completed": wuji_secret_technique_completed_count(),
		"required": WUJI_TRIGRAM_CARD_IDS.size(),
		"missing_names": missing,
	}


## 八卦的阴、阳形态都用过后，八卦归道解封。
func is_wuji_secret_technique_unsealed() -> bool:
	for card_id in WUJI_TRIGRAM_CARD_IDS:
		if int(_wuji_secret_technique_forms.get(card_id, 0)) != 3:
			return false
	return true


## 施放后重新封印，清空本关当前一轮解封进度。
func consume_wuji_secret_technique() -> bool:
	if not is_wuji_secret_technique_unsealed():
		return false
	_wuji_secret_technique_forms.clear()
	return true


## 网瘾：选择三套卡组之一。
func select_deck_option(role: RoleDefinition, index: int) -> void:
	if role == null:
		return
	_selected_deck_index[role.role_id] = clampi(index, 0, maxi(role.deck_options.size() - 1, 0))


func selected_deck_index(role: RoleDefinition) -> int:
	if role == null:
		return 0
	return int(_selected_deck_index.get(role.role_id, 0))


## 记录路线被动卡；只有卡组编辑确认或测试/教程的正确路径才写入。
## 路线变化后删除该角色已选的不兼容秘技，使下次读取回退到新路线默认项。
func select_passive_card(role: RoleDefinition, card: CardDefinition) -> void:
	if role == null or card == null or not card.is_passive or card.role_id != role.role_id:
		return
	_selected_passive_card[role.role_id] = card
	var selected_id := str(_selected_ultimates_by_role.get(role.role_id, ""))
	var selected := role.ultimate_for(selected_id) if not selected_id.is_empty() else null
	if selected != null and not selected.matches_route(card.route_id):
		_selected_ultimates_by_role.erase(role.role_id)


func selected_passive_card(role: RoleDefinition) -> CardDefinition:
	if role == null:
		return null
	return _selected_passive_card.get(role.role_id) as CardDefinition


## 一念：按固定卡池临时拼一套卡组（10 主动 + 1 路线被动）。
func _build_fixed_deck(role: RoleDefinition) -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = role.role_id
	deck.display_name = role.display_name
	var entries: Array[DeckEntryDefinition] = []
	var passive := selected_passive_card(role)
	for card in role.card_pool:
		if card == null:
			continue
		if card.is_passive:
			if passive == null:
				passive = card
			continue
		var entry := DeckEntryDefinition.new()
		entry.card = card
		entry.count = 1
		entries.append(entry)
	if passive != null:
		var passive_entry := DeckEntryDefinition.new()
		passive_entry.card = passive
		passive_entry.count = 1
		entries.append(passive_entry)
	deck.entries = entries
	deck.passive_card = passive
	return deck


## 新手教程配置（`data/tutorial_settings.tres`）；首次访问时才加载。
func tutorial_settings() -> TutorialSettings:
	if _tutorial_settings == null:
		_tutorial_settings = load(TUTORIAL_SETTINGS_PATH) as TutorialSettings
	return _tutorial_settings


## 当前选中的关卡是不是**新手教程关**（`TutorialSettings.tutorial_level_number`，即山经第 0 关）。
func is_tutorial_level() -> bool:
	var settings := tutorial_settings()
	if settings == null or selected_level == null:
		return false
	return selected_level.level_number == settings.tutorial_level_number


func deck_for_role(role: RoleDefinition) -> DeckDefinition:
	if role == null:
		return null
	# 教程关优先用**教程专用卡组**：卡组顺序就是固定牌序，且不影响角色的生产默认卡组。
	if tutorial_mode:
		var settings := tutorial_settings()
		if settings != null:
			var tutorial_deck := settings.deck_for_role(role.role_id)
			if tutorial_deck != null:
				return tutorial_deck
	var edited_deck := _edited_decks.get(role.role_id) as DeckDefinition
	if edited_deck != null:
		return edited_deck
	if not role.deck_options.is_empty():
		return role.deck_options[clampi(selected_deck_index(role), 0, role.deck_options.size() - 1)]
	if role.fixed_active_cards and not role.card_pool.is_empty():
		return _build_fixed_deck(role)
	return role.deck


func save_deck_for_role(role: RoleDefinition, deck: DeckDefinition) -> bool:
	if role == null or deck == null:
		push_error("保存卡组需要有效角色与卡组资源。")
		return false
	_edited_decks[role.role_id] = deck
	return true


## 这个角色本次运行是否已经**编辑好一套符合要求的卡组**（被动卡与非被动卡数量都达标）。
## 角色选择界面的「开始战斗」以此为准：没编辑完就不让开打。
func is_deck_ready(role: RoleDefinition) -> bool:
	if role == null:
		return false
	# 教程关用教程专用卡组，「开始战斗」不该因为「还没手动编辑过卡组」而变灰
	# （无极的固定卡组要过一次编辑器，见决策 #140）。
	if tutorial_mode:
		return true
	if role.role_id == "wangyinshaonian" or role.role_id == "yinian":
		return true
	# 运行期编辑过的卡组优先；没有再退回角色自己的默认卡组（云岚的默认十张，见决策 #95 修订）。
	var deck := _edited_decks.get(role.role_id) as DeckDefinition if role != null else null
	if deck == null and role != null:
		deck = role.deck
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


func starting_energy_for_current_encounter(default_starting_energy: int,
		role: RoleDefinition = null) -> int:
	var current_role := role if role != null else selected_role
	if current_role != null and not current_role.uses_energy:
		return 0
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
	_wuji_secret_technique_forms.clear()
