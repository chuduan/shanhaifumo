extends Node
class_name GameSession

const COMBAT_RULES: CombatRules = preload("res://data/combat_rules.tres")

var selected_map_id: String = ""
var selected_level: LevelButtonDefinition
var selected_role: RoleDefinition
var encounter_index: int = 0
var carried_energy: int = 0
var _edited_decks: Dictionary = {}


func select_level(map_id: String, level: LevelButtonDefinition) -> void:
	selected_map_id = map_id
	selected_level = level
	selected_role = null
	encounter_index = 0
	carried_energy = 0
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


func starting_energy_for_current_encounter(default_starting_energy: int) -> int:
	if encounter_index == 0:
		return default_starting_energy
	return carried_energy + COMBAT_RULES.energy_per_encounter


func record_combat_result(victory: bool, remaining_energy: int) -> void:
	if not victory or not has_current_encounter():
		return
	carried_energy = remaining_energy
	encounter_index += 1


func clear_level() -> void:
	selected_map_id = ""
	selected_level = null
	selected_role = null
	encounter_index = 0
	carried_energy = 0
	_edited_decks.clear()
