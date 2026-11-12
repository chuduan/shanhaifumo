extends EnemyBehavior

## 蜚：龙隐竹林 · 领主（设计见 `docs/bible/10_enemy.md`）。
## 「三重绝境」的场地切换由各意图的 `field_shift` 字段交给 Battle 结算，
## 每回合 1 层的场地状态也由 Battle 在敌人回合开始时统一施加，行为脚本只负责意图循环。

func _init() -> void:
	display_name = "蜚"
	intent_names = ["white_head_charge", "eye_shift", "drought_stomp", "snake_tail_coil"]