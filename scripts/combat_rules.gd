extends Resource
class_name CombatRules

@export var energy_per_encounter: int = 1
@export var player_labor_weakness_threshold: int = 3
@export var labor_weakness_duration: int = 1
@export_range(0.0, 1.0, 0.01) var player_damage_multiplier_while_weak: float = 0.75
@export var player_bleed_pollution_per_layer: int = 2
@export var enemy_bleed_damage_per_layer: int = 2
@export var negative_player_status_ids: PackedStringArray = PackedStringArray([
	"labor",
	"weak",
	"bleed",
])
