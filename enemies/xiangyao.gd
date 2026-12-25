extends EnemyBehavior

## 相繇：被动「九首」——9 层不承担生命，每累计够阈值就砍下一头；
## 段数与伤害只由剩余头数决定，砍完 9 头（共 88 点伤害）即倒下。
## 被动「九首苦泽」——每个敌人回合开始时给玩家 +1 层中毒（数值在 `.tres` 的 `passive_player_poison`）。

const SIEGE_INTENT := "nine_head_siege"
const FURY_INTENT := "nine_head_fury"
## 每砍下一头，「九首暴怒」多 2 点伤害；最多计入 8 头（归零时为 10 + 16 = 26）。
const FURY_PER_HEAD := 2
const FURY_MAX_CUT_HEADS := 8


func _init() -> void:
	idle_profile = "serpent"
	texture_path = "res://assets/textures/enemies/xiangyao/texture.png"
	display_name = "相繇"
	intent_names = PackedStringArray([
		"nine_head_siege", "bitter_marsh_spit", "nine_head_fury", "coil_charge"])


func starting_statuses() -> Dictionary:
	if combat_definition == null:
		return {}
	return {
		"jiu_shou": combat_definition.passive_value,
		"jiu_shou_kusawa": combat_definition.passive_player_poison,
	}


func damage_bonus(intent_name: String, enemy_state: BattleEnemyState) -> int:
	if intent_name != FURY_INTENT or combat_definition == null:
		return 0
	var cut := combat_definition.passive_value - enemy_state.heads
	return mini(cut, FURY_MAX_CUT_HEADS) * FURY_PER_HEAD


func hit_count_bonus(intent_name: String,
		enemy_state: BattleEnemyState = null) -> int:
	if intent_name != SIEGE_INTENT or enemy_state == null or combat_definition == null:
		return 0
	return enemy_state.heads - combat_definition.passive_value