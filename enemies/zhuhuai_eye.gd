extends EnemyBehavior

## 诸怀的人目：与彘耳交替生效，偶数敌人回合行动；未生效的回合不显示意图、也不行动。

const ACTIVE_ON_EVEN_ROUND := true

func _init() -> void:
	display_name = "人目"
	intent_names = ["void_gaze"]


func prepare_enemy_intent(turn_index: int) -> void:
	if (turn_index % 2 == 0) == ACTIVE_ON_EVEN_ROUND:
		_current_intent = intent_names[0]
	else:
		_current_intent = ""