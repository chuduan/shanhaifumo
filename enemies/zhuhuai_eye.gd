extends EnemyBehavior

## 诸怀的人目：独立敌人，固定循环「空 - 行动 - 空」；空回合不显示意图、也不行动。

const CYCLE := ["", "void_gaze", ""]

var _cycle_index: int = 0


func _init() -> void:
	idle_profile = "heavy"
	display_name = "人目"
	intent_names = ["void_gaze"]


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_cycle_index = 0


func prepare_enemy_intent(_turn_index: int) -> void:
	_current_intent = CYCLE[_cycle_index % CYCLE.size()]
	_cycle_index += 1
