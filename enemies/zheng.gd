extends EnemyBehavior

## 狰：被动「五尾」——多段意图固定 5 段（段数直接写在 `data/enemies/zheng.tres`）。


func _init() -> void:
	idle_profile = "beast"
	texture_path = "res://assets/textures/enemies/zheng/texture.png"
	display_name = "狰"
	intent_names = PackedStringArray([
		"five_tail_sweep", "horn_uppercut", "stone_chime", "tail_guard"])