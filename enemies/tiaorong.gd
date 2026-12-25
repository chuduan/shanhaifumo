extends EnemyBehavior

## 䖺䗤：被动「见则大旱」——每个玩家回合开始时给玩家 +1 层旱兆；它倒下后旱兆消散。


func _init() -> void:
	idle_profile = "serpent"
	texture_path = "res://assets/textures/enemies/tiaorong/texture.png"
	display_name = "䖺䗤"
	intent_names = PackedStringArray([
		"wing_glimmer", "yellow_serpent_bite", "submerged_current", "drought_glare"])


func on_player_turn_start() -> int:
	return 1