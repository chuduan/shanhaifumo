extends EnemyBehavior

## 天犬：被动「其所下者有兵」——每只天犬最多召唤 1 只兵犬；
## 自己的兵犬还在场时，把「天降」换成「兵戈起」。

const SKYFALL_INTENT := "skyfall"
const WEAPONS_RISE_INTENT := "weapons_rise"
const BINGQUAN_ID := "bingquan"


func _init() -> void:
	idle_profile = "beast"
	texture_path = "res://assets/textures/enemies/tianquan/texture.png"
	display_name = "天犬"
	intent_names = PackedStringArray([
		"red_dog_pounce", "skyfall", "weapons_rise", "bark_shadow"])


func adjust_intent(intent_name: String, enemy_state: BattleEnemyState,
		allies: Array = []) -> String:
	if intent_name != SKYFALL_INTENT:
		return intent_name
	var self_index := allies.find(enemy_state)
	for ally in allies:
		if ally == null or not ally.is_alive():
			continue
		if ally.behavior.get_enemy_id() != BINGQUAN_ID:
			continue
		if self_index < 0 or ally.summon_owner == self_index:
			return WEAPONS_RISE_INTENT
	return intent_name