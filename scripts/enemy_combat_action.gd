extends Resource
class_name EnemyCombatAction

enum ShieldExpiry {
	NONE,
	AFTER_PLAYER_RESOLVE,
	AFTER_PLAYER_DISCARD,
}

enum IntentType {
	ATTACK,
	DEFENSE,
	BUFF,
	DEBUFF,
	## 眩晕：敌人被眩晕、跳过行动时显示的意图（决策 #122 恢复为独立意图）。
	STUN,
	## 待定：还没有归类的意图。
	TBD,
}

@export var intent_name: String = ""
@export var display_name: String = ""
@export_multiline var description: String = " "
@export_enum("攻击", "防御", "施加 buff", "施加 debuff", "眩晕", "待定")
var intent_type: int = IntentType.ATTACK
@export var intent_value: int = 0
@export var damage_per_hit: int = 0
@export var hit_count: int = 1
@export var labor_gain: int = 0
@export var weak_turns: int = 0
@export var shield_gain: int = 0
@export_enum("None", "After Player Resolve", "After Player Discard")
var shield_expiry: int = ShieldExpiry.NONE
@export var required_labor: int = 0
@export var bonus_damage_per_labor: int = 0
@export var clear_labor_after_attack: bool = false
@export var player_bleed_gain: int = 0
@export var player_bleed_requires_pollution: bool = false
@export var required_player_bleed: int = 0
@export var heal_per_player_bleed: int = 0
@export var clear_player_bleed: bool = false
@export var self_bleed_reduction: int = 0
@export var skip_action: bool = false
## 行动时恢复自身生命值（不超过生命上限）。
@export var self_heal: int = 0
## 行动时对玩家施加「眴目」：下一个玩家回合最多执行的行动次数。
@export var player_action_limit: int = 0
## 行动时给自身叠加的荆棘层数；持续到该敌人的下一个回合开始。
@export var self_thorns: int = 0
## 施放后自身获得的「覆甲」层数（犀渠「覆甲重整」）。
@export var armor_gain: int = 0
## 施放时消耗的「覆甲」层数（犀渠「犀甲崩」）。
@export var armor_cost: int = 0
## 行动时召唤的敌人 id（如 `ershu`）；留空表示不召唤。
@export var summon_enemy_id: String = ""
## 召唤上限：场上同名敌人存活数达到该值时跳过召唤（<= 0 表示不限）。
@export var summon_limit: int = 0
