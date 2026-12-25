extends EnemyBehavior

## 鼓：风岩石林 · 领主（与钦䲹双神共战，设计见 `docs/bible/10_enemy.md`）。
## 死后化为战场减益「大旱」由 Battle 在死亡结算时挂上，行为脚本只负责意图循环。

func _init() -> void:
	display_name = "鼓"
	idle_profile = "heavy"
	intent_names = ["dragon_ram", "drought_breath", "dragon_scale", "human_face_press"]