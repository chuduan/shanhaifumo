extends EnemyBehavior

## 飞鱼（`feiyu`，枯山荒谷·小怪）：蓄势反击型小怪。
##
## 被动「赤文蓄雷」：玩家每成功打出一张牌，飞鱼本回合的攻击伤害就增加
## `passive_value` 点；无上限，只作用于攻击意图。飞鱼本次行动结算完毕后清零。

var _charge: int = 0


func _init() -> void:
	display_name = "飞鱼"
	intent_names = ["fin_surge", "boar_charge", "dive_beneath", "red_pattern_discharge"]


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_charge = 0


func on_player_card_played() -> void:
	if combat_definition == null:
		return
	_charge += maxi(combat_definition.passive_value, 0)


func attack_bonus() -> int:
	return _charge


func on_enemy_action_resolved() -> void:
	_charge = 0