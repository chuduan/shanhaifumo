extends EnemyBehavior

## 朱獳：被动「自詨」——行动开始时判定玩家上个回合有没有被恐惧：
## 没有被恐惧则获得 1 层力量，被恐惧过则回复 6 点生命。

const SELF_HEAL_ON_FEARED := 6


func _init() -> void:
	display_name = "朱獳"
	intent_names = PackedStringArray([
		"self_call", "fox_pounce", "fish_wing_guard", "fear_screech"])


func on_enemy_action_start(enemy_state: BattleEnemyState,
		player_feared_last_turn: bool) -> void:
	if player_feared_last_turn:
		enemy_state.health = mini(enemy_state.health + SELF_HEAL_ON_FEARED,
			enemy_state.definition.max_health)
	else:
		enemy_state.strength += 1