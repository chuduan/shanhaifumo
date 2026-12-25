extends EnemyBehavior

## 钦䲹：风岩石林 · 领主（与鼓双神共战，设计见 `docs/bible/10_enemy.md`）。
## 「兵戈号令」给自己与鼓各 2 层敏捷（各自上限 6 层）；自身敏捷已满时跳过该意图，
## 直接推进到下一个意图（不占一个回合）。

const WAR_ORDER_INTENT := "war_order"
const AGILITY_CAP := 6


func _init() -> void:
	idle_profile = "bird"
	display_name = "钦䲹"
	intent_names = ["war_order", "osprey_sweep", "war_omen", "osprey_guard"]


## 敏捷已满时把「兵戈号令」换成下一个意图，并把游标一并推进，避免下一回合重复执行。
func adjust_intent(intent_name: String, enemy_state: BattleEnemyState,
		_allies: Array = []) -> String:
	if intent_name != WAR_ORDER_INTENT or enemy_state.agility < AGILITY_CAP:
		return intent_name
	var index := intent_names.find(WAR_ORDER_INTENT)
	if index < 0:
		return intent_name
	var next_name := intent_names[(index + 1) % intent_names.size()]
	_intent_cursor += 1
	return next_name