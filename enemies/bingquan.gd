extends EnemyBehavior

## 兵犬：天犬「天降」召唤出来的小怪，每回合只重复「扑咬」。


func _init() -> void:
	idle_profile = "beast"
	texture_path = "res://assets/textures/enemies/bingquan/texture.png"
	display_name = "兵犬"
	intent_names = PackedStringArray(["bite"])