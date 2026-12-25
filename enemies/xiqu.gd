extends EnemyBehavior

## 犀渠：覆甲为 0 时「犀甲崩」不能使用，改为「覆甲重整」。

const ARMOR_BREAK_INTENT := "armor_break"
const ARMOR_REGROUP_INTENT := "armor_regroup"


func _init() -> void:
	idle_profile = "heavy"
	texture_path = "res://assets/textures/enemies/xiqu/texture.png"
	display_name = "犀渠"
	intent_names = PackedStringArray([
		"baby_cry_combo", "horn_charge", "armor_break", "armor_regroup"])


## 战斗开始时获得的覆甲层数（数值在 `data/enemies/xiqu.tres` 的 `passive_value`）。
func starting_statuses() -> Dictionary:
	return {"armor": combat_definition.passive_value if combat_definition != null else 0}


func adjust_intent(intent_name: String, enemy_state: BattleEnemyState,
		_allies: Array = []) -> String:
	if intent_name == ARMOR_BREAK_INTENT and enemy_state.armor <= 0:
		return ARMOR_REGROUP_INTENT
	return intent_name