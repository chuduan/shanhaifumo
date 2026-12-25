extends EnemyBehavior

## 猲狙：被动「嗜血追腥」——玩家每次**实际受到伤害**，自身获得 1 层力量。


func _init() -> void:
	idle_profile = "beast"
	texture_path = "res://assets/textures/enemies/xieju/texture.png"
	display_name = "猲狙"
	intent_names = PackedStringArray([
		"pig_bellow", "wolf_pounce", "red_head_bite", "mouse_watch"])


func on_player_damaged(_amount: int) -> int:
	return 1