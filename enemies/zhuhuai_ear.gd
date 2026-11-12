extends EnemyBehavior

## 诸怀的彘耳：与 人目 交替生效，奇数敌人回合行动（第一个敌人回合由它开始，给本体加力量）。

const ACTIVE_ON_EVEN_ROUND := false

func _init() -> void:
	display_name = "彘耳"
	intent_names = ["hog_ear_listen"]


func prepare_enemy_intent(turn_index: int) -> void:
	if (turn_index % 2 == 0) == ACTIVE_ON_EVEN_ROUND:
		_current_intent = intent_names[0]
	else:
		_current_intent = ""