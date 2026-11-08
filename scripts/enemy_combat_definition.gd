extends Resource
class_name EnemyCombatDefinition

## 敌人分级（决策 #112）：艮·闭阙的眩晕阈值按它判定。
enum Tier {
	## 小怪。
	NORMAL,
	## 精英。
	ELITE,
	## BOSS。
	BOSS,
}

@export var enemy_id: String = ""
## 敌人的分级。默认小怪。
@export var tier: Tier = Tier.NORMAL
@export var max_health: int = 0
@export var starting_labor_gain: int = 0
@export var actions: Array[EnemyCombatAction] = []


func action_for(intent_name: String) -> EnemyCombatAction:
	for action in actions:
		if action != null and action.intent_name == intent_name:
			return action
	return null
