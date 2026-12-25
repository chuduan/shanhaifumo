extends EnemyBehavior

func _init() -> void:
	idle_profile = "heavy"
	texture_path = "res://assets/textures/enemies/huaihuai/texture.png"
	display_name = "猾褢"
	intent_names = PackedStringArray([
		"chop_heavy",
		"chop_combo",
		"burrow",
		"emerge",
		"omen",
	])


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)


func prepare_enemy_intent(turn_index: int) -> void:
	super.prepare_enemy_intent(turn_index)


func on_enemy_shield_broken() -> void:
	if _current_intent == "emerge":
		_current_intent = "stunned"


func on_enemy_action_cancelled(intent_name: String) -> void:
	if intent_name == "omen":
		_intent_cursor = 0


func required_action_names() -> PackedStringArray:
	var names := super.required_action_names()
	names.append("stunned")
	return names
