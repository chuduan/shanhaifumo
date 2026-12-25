extends EnemyBehavior


func _init() -> void:
	idle_profile = "bird"
	texture_path = "res://assets/textures/enemies/gudiao/texture.png"
	display_name = "蛊雕"
	intent_names = PackedStringArray([
		"cry_strike",
		"eagle_assault",
		"circle",
		"cry_strike",
	])
	conditional_intent_names = PackedStringArray(["blood_feast"])
