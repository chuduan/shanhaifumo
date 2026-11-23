extends Resource
class_name EnemyCombatDefinition

## 敌人分级（决策 #112）：艮·闭阙的眩晕阈值按它判定。
enum Tier {
	## 小怪。
	NORMAL,
	## 精英。
	ELITE,
	## BOSS。
	BOSS,
}

@export var enemy_id: String = ""
## 敌人的分级。默认小怪。
@export var tier: Tier = Tier.NORMAL
@export var max_health: int = 0
@export var starting_labor_gain: int = 0
## 通用被动的**数值**，由具体敌人解释：飞鱼「赤文蓄雷」每张主动卡的增伤、
## 犨「啼声伪弱」每次触发获得的力量层数。没有被动数值的敌人保持 0。
@export var passive_value: int = 0
## 通用被动的**阈值**，由具体敌人解释：犨「啼声伪弱」累计伤害达到多少点触发。
@export var passive_threshold: int = 0
## 分段阈值表，由具体敌人解释：相繇「九首」每砍掉一头所需的伤害量（按已砍头数取下标）。
@export var passive_thresholds: PackedInt32Array = PackedInt32Array()
## 每个**敌人回合开始**时施加给玩家的「中毒」层数（相繇「九首苦泽」）。
@export var passive_player_poison: int = 0
## 烛龙昼夏环境：每个烛龙回合开始施加给玩家的灼烧层数。
@export var day_summer_player_burn: int = 0
## 烛龙昼冬环境：每个烛龙回合开始施加给玩家的脆弱层数。
@export var day_winter_player_fragile: int = 0
## 烛龙夜夏环境：每个烛龙回合开始获得的护盾点数。
@export var night_summer_self_shield: int = 0
## 烛龙夜冬环境：每个烛龙回合开始获得的力量层数。
@export var night_winter_self_strength: int = 0
## 多阶段 BOSS 各阶段独立生命上限（九尾狐 60 / 80 / 100）：
## 非空时 `max_health` 只作为兜底，战斗实际按本表逐阶段切换。
@export var stage_healths: PackedInt32Array = PackedInt32Array()
@export var actions: Array[EnemyCombatAction] = []


var _generic_stunned_action: EnemyCombatAction


## 通用「眩晕」意图：任何敌人都能用，不需要在 .tres 里单独配数据。
func _stunned_action() -> EnemyCombatAction:
	if _generic_stunned_action == null:
		_generic_stunned_action = EnemyCombatAction.new()
		_generic_stunned_action.intent_name = "stunned"
		_generic_stunned_action.display_name = "眩晕"
		_generic_stunned_action.intent_type = EnemyCombatAction.IntentType.STUN
	return _generic_stunned_action


func action_for(intent_name: String) -> EnemyCombatAction:
	for action in actions:
		if action != null and action.intent_name == intent_name:
			return action
	if intent_name == "stunned":
		return _stunned_action()
	return null
