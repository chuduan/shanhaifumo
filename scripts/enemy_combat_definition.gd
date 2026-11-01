extends Resource
class_name EnemyCombatDefinition

@export var enemy_id: String = ""
@export var max_health: int = 0
@export var starting_labor_gain: int = 0
@export var actions: Array[EnemyCombatAction] = []


func action_for(intent_name: String) -> EnemyCombatAction:
	for action in actions:
		if action != null and action.intent_name == intent_name:
			return action
	return null
