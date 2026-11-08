extends RefCounted
class_name BattleEnemyState

var behavior: EnemyBehavior
var definition: EnemyCombatDefinition
var health: int = 0
var shield: int = 0
var shield_expiry: int = EnemyCombatAction.ShieldExpiry.NONE
var bleed: int = 0
var burn: int = 0


func _init(new_behavior: EnemyBehavior, new_definition: EnemyCombatDefinition) -> void:
	behavior = new_behavior
	definition = new_definition
	health = definition.max_health


func is_alive() -> bool:
	return health > 0
