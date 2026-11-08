extends Resource
class_name EventOptionDefinition

@export var option_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var pollution_cost: int = 0
@export var immediate_pollution_recovery: int = 0
@export var next_battle_strength: int = 0
@export var next_battle_thorns: int = 0
@export var next_battle_skip_player_turn: bool = false
@export var next_battle_double_opening_attacks: bool = false
@export var next_battle_pollution_protection_value: int = 0
@export var run_burn_per_hit: int = 0


func has_next_battle_effect() -> bool:
	return next_battle_strength > 0 or next_battle_thorns > 0 \
		or next_battle_skip_player_turn or next_battle_double_opening_attacks \
		or next_battle_pollution_protection_value > 0
