extends EnemyBehavior

## 玄蛇：靠「缠绞」持续加压——缠绞的伤害按污染值结算，层数不会自行减少。


func _init() -> void:
	texture_path = "res://assets/textures/enemies/xuanshe/texture.png"
	display_name = "玄蛇"
	idle_profile = "serpent"
	intent_names = PackedStringArray([
		"scale_dive", "black_water_bite", "coil_bind", "deer_mouth_bite"])