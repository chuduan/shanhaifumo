extends SceneTree

## 数值调整程序写入探针（P0-C3）：读取被工具改过的 4 个资源并打印数值，证明 Godot 能原样加载。
## 运行：godot --headless --path <工程根> --script res://.plan-mode/value_tuner_probe.gd
## 期望：PROBE amount=6 max_health=26 enemy_bleed_damage_per_layer=3 ultimate_cooldown_rounds=2

func _initialize() -> void:
	var card := load("res://data/cards/qi_spirit_wind_blade.tres") as CardDefinition
	var enemy := load("res://data/enemies/changyou.tres") as EnemyCombatDefinition
	var rules := load("res://data/combat_rules.tres") as CombatRules
	var ultimate := load("res://data/ultimates/yunliu_jueqi.tres") as UltimateDefinition
	assert(card != null and enemy != null and rules != null and ultimate != null,
		"四个被改过的资源都应能加载")
	var amount: int = card.effects[0].amount
	var max_health: int = enemy.max_health
	var bleed: int = rules.enemy_bleed_damage_per_layer
	var cooldown: int = ultimate.ultimate_cooldown_rounds
	print("PROBE amount=%d max_health=%d enemy_bleed_damage_per_layer=%d ultimate_cooldown_rounds=%d"
		% [amount, max_health, bleed, cooldown])
	quit(0)
