extends EnemyBehavior


func _init() -> void:
	idle_profile = "humanoid"
	texture_path = "res://assets/textures/enemies/changyou/texture.png"
	display_name = "长右"
	intent_names = PackedStringArray([
		"lament",
		"four_ear_surge",
		"submerge",
		"lament",
	])
