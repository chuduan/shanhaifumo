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
	## 召唤：召唤其它敌人。
	SUMMON,
	## 场地切换：切换蜚的绝境场地。
	FIELD,
	## 无所事事：本回合没有可显示的实际效果（靠被动结算）。
	IDLE,
}

@export var intent_name: String = ""
@export var display_name: String = ""
@export_multiline var description: String = " "
@export_enum("攻击", "防御", "施加 buff", "施加 debuff", "眩晕", "待定")
var intent_type: int = IntentType.ATTACK
## 附加意图（一个技能同时显示多种意图时用）；主意图仍看 `intent_type`。
@export var additional_intent_types: PackedInt32Array = PackedInt32Array()
@export var intent_value: int = 0
@export var damage_per_hit: int = 0
## 伤害标签：支持 fire（火焰）、mind（精神）、dream（梦境），供状态判定伤害类型。
@export var damage_tags: PackedStringArray = PackedStringArray()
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
## 行动时给自身叠加的「力量」层数（山挥「扬风蓄势」）。
@export var self_strength_gain: int = 0
## 行动结算后把风压切换到的档位（0 微风 / 1 劲风 / 2 狂风；-1 表示不切换）。
@export var wind_pressure_to: int = -1
## 行动时对玩家施加的「中毒」层数（三足鳖「蛊疫喷」）。
@export var player_poison_gain: int = 0
## 行动时对玩家施加的「缠绞」层数（玄蛇「缠身」）。
@export var player_tangle_gain: int = 0
## 行动时对玩家施加的「旱兆」层数（䖺䗤「黄蛇啮噬」「旱光灼鳞」）。
@export var player_drought_gain: int = 0
## 行动时对玩家施加「恐惧」（朱獳「恐鸣」）：恐惧期间无法打出造成伤害的牌。
@export var player_fear: bool = false
## 行动时清除自身一种负面状态（朱獳「自詨呼名」）。
@export var clear_self_negative: bool = false
## 行动时给自身叠加的「斗志」层数（凫徯「战意昂」）。
@export var self_morale_gain: int = 0
## 行动时对玩家施加的「脆弱」层数（蜚「死草之域」、钦䲹死后的大兵）。
@export var player_fragile_gain: int = 0
## 行动时对玩家施加的「灼烧」层数（鼓「旱魃吐息」、鼓死后的大旱）。
@export var player_burn_gain: int = 0
## 行动时给自身叠加的「敏捷」层数（钦䲹「兵戈号令」）。
@export var self_agility_gain: int = 0
## 行动时给场上其他敌人（不含自己）叠加的「敏捷」层数（钦䲹「兵戈号令」给鼓）。
@export var ally_agility_gain: int = 0
## 行动时给场上其他敌人（不含自己）叠加的「力量」层数（诸怀彘耳「彘耳听声」给本体）。
@export var ally_strength_gain: int = 0
## 行动时切换「绝境场地」（蜚「独眼换域」）：按 竭水 → 死草 → 大疫 循环。
@export var field_shift: bool = false
