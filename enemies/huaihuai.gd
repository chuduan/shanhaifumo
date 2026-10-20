extends EnemyBehavior


func _init() -> void:
	display_name = "猾褢"
	intent_names = PackedStringArray([
		"chop_heavy",
		"chop_combo",
		"burrow",
		"emerge",
		"omen",
	])
