extends EnemyBehavior

## 诸怀的彘耳：独立敌人，固定循环「行动 - 空 - 行动」；空回合不显示意图、也不行动。

const CYCLE := ["hog_ear_listen", "", "hog_ear_listen"]

var _cycle_index: int = 0


func _init() -> void:
	idle_profile = "heavy"
	display_name = "彘耳"
	intent_names = ["hog_ear_listen"]


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_cycle_index = 0


func prepare_enemy_intent(_turn_index: int) -> void:
	_current_intent = CYCLE[_cycle_index % CYCLE.size()]
	_cycle_index += 1
