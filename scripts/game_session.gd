extends Node
class_name GameSession

var selected_map_id: String = ""
var selected_level: LevelButtonDefinition
var selected_role: RoleDefinition
var encounter_index: int = 0


func select_level(map_id: String, level: LevelButtonDefinition) -> void:
	selected_map_id = map_id
	selected_level = level
	selected_role = null
	encounter_index = 0


func select_role(role: RoleDefinition) -> void:
	selected_role = role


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


func record_combat_result(victory: bool) -> void:
	if not victory or not has_current_encounter():
		return
	encounter_index += 1


func clear_level() -> void:
	selected_map_id = ""
	selected_level = null
	selected_role = null
	encounter_index = 0
