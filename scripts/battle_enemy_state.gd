extends RefCounted
class_name BattleEnemyState

var behavior: EnemyBehavior
var definition: EnemyCombatDefinition
var health: int = 0
var shield: int = 0
var shield_expiry: int = EnemyCombatAction.ShieldExpiry.NONE
var bleed: int = 0
## 灼烧层数：持有者回合结束受到「层数 × `event_burn_damage_per_layer`」点伤害，
## 再按 `event_burn_decay_per_turn` 递减（决策 #114 接入，#129 与分支合并后沿用配置口径）。
var burn: int = 0
## 「数值降低」：该敌人**造成伤害**与**获得护盾**各 -X%（决策 #112），到期回合结束清除。
var stat_reduction_percent: int = 0
var stat_reduction_turns: int = 0
## 「闭阙」类效果：该敌人造成的伤害 -X%，持续 `damage_reduction_turns` 个敌人回合。
var damage_reduction_percent: int = 0
var damage_reduction_turns: int = 0
## 「雷鸣」类效果：该敌人下 `shield_reduction_turns` 个回合获得的护盾 -X%。
var shield_reduction_percent: int = 0
var shield_reduction_turns: int = 0
## 「荆棘」层数（孟槐「赤豪竖」）：玩家攻击该敌人时按层数反伤，
## 持续到该敌人的下一个回合开始（由战斗在敌人回合开始时统一清除）。
var thorns: int = 0
## 眩晕剩余回合数（艮·闭阙按分级施加）；>0 时它在敌人行动阶段跳过行动。
var stunned_turns: int = 0
## 「玄渊陷寂」：每回合结束额外流失的数值降低百分比，以及持续回合数。
var stat_decay_percent: int = 0
var stat_decay_turns: int = 0


func _init(new_behavior: EnemyBehavior, new_definition: EnemyCombatDefinition) -> void:
	behavior = new_behavior
	definition = new_definition
	health = definition.max_health


func is_alive() -> bool:
	return health > 0
