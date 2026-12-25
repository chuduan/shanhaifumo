extends EnemyBehavior

## 诸怀：泑泽水渊 · 领主（设计见 `docs/bible/10_enemy.md`）。
## 本体开局带「无实体」层数（取自 `passive_value`），三个器官全部清空时由 Battle 解除；
## 解除后眩晕一回合，眩晕期间保持意图、游标不推进。

func _init() -> void:
	idle_profile = "heavy"
	display_name = "诸怀"
	intent_names = ["bull_ram", "goose_call", "bull_stomp"]


func starting_statuses() -> Dictionary:
	return {"intangible": combat_definition.passive_value if combat_definition != null else 0}


func hold_intent_when_stunned() -> bool:
	return true