extends EnemyBehavior

## 诸怀的左角（四角之一，与本体、人目、彘耳分别结算）：每个敌人回合都行动。

func _init() -> void:
	idle_profile = "heavy"
	display_name = "四角"
	intent_names = ["horn_thrust"]