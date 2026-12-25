extends EnemyBehavior

## 耳鼠：泑泽水渊 · 小怪（设计见 `docs/bible/10_enemy.md`）。
## 「以其尾飞」的召唤上限与召唤结算由「尾召同类」的 `summon_enemy_id` / `summon_limit`
## 字段交给 Battle 结算，行为脚本本身只负责意图循环。

func _init() -> void:
	idle_profile = "float"
	texture_path = "res://assets/textures/enemies/ershu/texture.png"
	display_name = "耳鼠"
	intent_names = ["tail_glide", "dog_bark", "tail_summon", "tail_sweep"]