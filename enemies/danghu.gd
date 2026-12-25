extends EnemyBehavior

## 当扈：风岩石林 · 小怪（设计见 `docs/bible/10_enemy.md`）。
## 「不眴目」的目眩限制由「振髯眩目」的 `player_action_limit` 字段交给 Battle 结算，
## 行为脚本本身只负责意图循环。

func _init() -> void:
	idle_profile = "bird"
	texture_path = "res://assets/textures/enemies/danghu/texture.png"
	display_name = "当扈"
	intent_names = ["pheasant_peck", "beard_dazzle", "low_swoop_attack", "beard_lift"]