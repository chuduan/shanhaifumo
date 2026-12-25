extends EnemyBehavior

## 孟槐：泑泽水渊 · 小怪（设计见 `docs/bible/10_enemy.md`）。
## 「赤豪竖」的荆棘层数与到期清除由 Battle 结算（`self_thorns`），
## 行为脚本本身只负责意图循环。

func _init() -> void:
	idle_profile = "beast"
	texture_path = "res://assets/textures/enemies/menghuai/texture.png"
	display_name = "孟槐"
	intent_names = ["boar_charge", "red_bristle", "crouch", "bristle_roll"]