extends Resource
class_name CombatRules

@export var energy_per_encounter: int = 1
@export var player_labor_weakness_threshold: int = 3
@export var labor_weakness_duration: int = 1
@export_range(0.0, 1.0, 0.01) var player_damage_multiplier_while_weak: float = 0.75
@export var player_bleed_pollution_per_layer: int = 2
@export var enemy_bleed_damage_per_layer: int = 2
@export var event_strength_damage_per_layer: int = 1
@export var event_thorns_damage_per_layer: int = 1
@export var event_burn_damage_per_layer: int = 1
@export var event_burn_decay_per_turn: int = 1
@export var event_opening_attack_damage_multiplier: float = 2.0
@export var negative_player_status_ids: PackedStringArray = PackedStringArray([
	"labor",
	"weak",
	"bleed",
])

@export_group("被动卡：炁体源流")
## 每持有多少点炁，造成的伤害增加 `origin_flow_damage_bonus_per_step` 点。
@export var origin_flow_qi_per_damage_bonus: int = 5
@export var origin_flow_damage_bonus_per_step: int = 1
## 每持有多少点炁，受到的每段伤害减少 `origin_flow_damage_reduction_per_step` 点。
@export var origin_flow_qi_per_damage_reduction: int = 4
@export var origin_flow_damage_reduction_per_step: int = 1

@export_group("被动卡：煞炁五劫")
## 每使用多少点炁，对随机敌人造成一次 `calamities_strike_damage` 点伤害。
@export var calamities_qi_per_strike: int = 5
@export var calamities_strike_damage: int = 5
