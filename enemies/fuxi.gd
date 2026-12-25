extends EnemyBehavior

## 凫徯：被动「见则有兵」——每个敌人回合开始时，按当前「斗志」层数获得等量力量。
## 「战意昂」只在第一轮出现一次：拿到过斗志之后，再轮到它时改为「啄击」。

const BATTLE_SPIRIT_INTENT := "battle_spirit"
const PECK_INTENT := "peck"


func _init() -> void:
	idle_profile = "bird"
	texture_path = "res://assets/textures/enemies/fuxi/texture.png"
	display_name = "凫徯"
	intent_names = PackedStringArray([
		"rooster_crow", "peck", "battle_spirit", "wing_slam"])


## 开局获得「斗志」层数（数值在 `data/enemies/fuxi.tres` 的 `passive_value`）。
func starting_statuses() -> Dictionary:
	if combat_definition == null:
		return {}
	return {"douzhi": maxi(combat_definition.passive_value, 0)}


func on_enemy_turn_start(enemy_state: BattleEnemyState) -> void:
	if enemy_state.morale > 0:
		enemy_state.strength += enemy_state.morale


func adjust_intent(intent_name: String, enemy_state: BattleEnemyState,
		_allies: Array = []) -> String:
	if intent_name == BATTLE_SPIRIT_INTENT and enemy_state.morale > 0:
		return PECK_INTENT
	return intent_name