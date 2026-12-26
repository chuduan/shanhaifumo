extends RefCounted
class_name BattleEnemyState

## 敌人状态栏（决策 #162/#164）：可增删的状态条目从这里管理。
var status_bag: StatusBag = StatusBag.new()
const STATUS_CATALOG: StatusCatalog = preload("res://data/status_catalog.tres")
## 敏捷层数上限（鼓 / 钦䲹「兵戈号令」）。
const AGILITY_CAP := 6
var behavior: EnemyBehavior
var definition: EnemyCombatDefinition
var health: int = 0
var shield: int = 0
var shield_expiry: int = EnemyCombatAction.ShieldExpiry.NONE
## 获得当前护盾时的回合数（决策 C6）：护盾在持有者自己的回合边界（敌人回合开始）清除。
var shield_granted_round: int = -1
var bleed: int:
	get: return status_bag.value_of("bleed")
	set(value): _set_status_value("bleed", value)
## 惊雷启蛰：0 = 无；>0 = 每次触发按最大生命值这个百分比掉血（不可叠加）。
var thunder_percent: int:
	get: return status_bag.value_of("thunder_dormancy")
	set(value): _set_status_value("thunder_dormancy", value)
## 潜龙·攻：回合结束时受到这么多伤害然后清零。
var hidden_dragon_attack: int:
	get: return status_bag.value_of("hidden_dragon_attack")
	set(value): _set_status_value("hidden_dragon_attack", value)
## 「力量」层数（犨「啼声伪弱」）：每层使该敌人的攻击每段基础伤害 +1。
## 只在当前战斗内有效，不跨战斗保留。
var temporary_strength: int:
	get: return status_bag.value_of("temp_strength")
	set(value): _set_status_value("temp_strength", value)
var morale: int:
	get: return status_bag.value_of("douzhi")
	set(value): _set_status_value("douzhi", value)
var strength: int:
	get: return status_bag.value_of("strength")
	set(value): _set_status_value("strength", value)
## 灼烧层数：持有者回合结束受到「层数 × `event_burn_damage_per_layer`」点伤害，
## 再按 `event_burn_decay_per_turn` 递减（决策 #114 接入，#129 与分支合并后沿用配置口径）。
var burn: int:
	get: return status_bag.value_of("burn")
	set(value): _set_status_value("burn", value)
## 「数值降低」：该敌人**造成伤害**与**获得护盾**各 -X%（决策 #112），到期回合结束清除。
var stat_reduction_percent: int:
	get: return status_bag.value_of("stat_reduction")
	set(value): _set_status_value("stat_reduction", value)
var stat_reduction_turns: int:
	get: return status_bag.turns_of("stat_reduction")
	set(value): status_bag.set_turns("stat_reduction", value)
## 「闭阙」类效果：该敌人造成的伤害 -X%，持续 `damage_reduction_turns` 个敌人回合。
var damage_reduction_percent: int:
	get: return status_bag.value_of("damage_reduction")
	set(value): _set_status_value("damage_reduction", value)
var damage_reduction_turns: int:
	get: return status_bag.turns_of("damage_reduction")
	set(value): status_bag.set_turns("damage_reduction", value)
## 「雷鸣」类效果：该敌人下 `shield_reduction_turns` 个回合获得的护盾 -X%。
var shield_reduction_percent: int:
	get: return status_bag.value_of("shield_break")
	set(value): _set_status_value("shield_break", value)
var shield_reduction_turns: int:
	get: return status_bag.turns_of("shield_break")
	set(value): status_bag.set_turns("shield_break", value)
## 「荆棘」层数（孟槐「赤豪竖」）：玩家攻击该敌人时按层数反伤，
## 持续到该敌人的下一个回合开始（由战斗在敌人回合开始时统一清除）。
var thorns: int:
	get: return status_bag.value_of("thorns")
	set(value): _set_status_value("thorns", value)
## 「生机断绝」层数：每个敌人回合开始时直接失去等量生命值；不衰减、可叠加。
var shengji_jueduan: int:
	get: return status_bag.value_of("shengji_jueduan")
	set(value): _set_status_value("shengji_jueduan", value)
## 「覆甲」层数（犀渠「苍身厚甲」）：每个敌人回合结束按当前层数获得等量护盾，
## 然后减少 1 层；为 0 时不再因此获得护盾或减少层数。层数不设上限。
var armor: int:
	get: return status_bag.value_of("armor")
	set(value): _set_status_value("armor", value)
## 上一次由覆甲获得、将于本次敌人回合结束时清除的护盾量。
var armor_shield: int = 0
## 眩晕剩余回合数（艮·闭阙按分级施加）；>0 时它在敌人行动阶段跳过行动。
var xuanyuan: int:
	get: return status_bag.value_of("xuanyuan")
	set(value): _set_status_value("xuanyuan", value)
var xianji: int:
	get: return status_bag.value_of("xianji")
	set(value): _set_status_value("xianji", value)
## 「斗志」层数（凫徯「见则有兵」）：回合开始时转化为等量「力量」。
## 「九首」层数（相繇「九首」）：不承担生命功能，砍掉一头 -1；同时决定多段意图的段数。
var heads: int:
	get: return status_bag.value_of("jiu_shou")
	set(value): _set_status_value("jiu_shou", value)
## 当前这一头已经累计承受的实际伤害，砍掉一头后归零。
var head_damage: int:
	get: return status_bag.value_of("duan_shou")
	set(value): _set_status_value("duan_shou", value)
## 召唤者的下标（-1 表示不是召唤物）：用于「每只天犬最多拥有 1 只兵犬」这类按召唤者计数。
var summon_owner: int = -1
## 「敏捷」层数（鼓 / 钦䲹「兵戈号令」）：每层使该敌人生成护盾时直接 +2，优先于百分比增减，上限 6 层。
## 走统一状态栏（决策 C7），写入时统一夹到 `AGILITY_CAP`。
var agility: int:
	get: return status_bag.value_of("agility")
	set(value): _set_status_value("agility", clampi(value, 0, AGILITY_CAP))
## 「无实体」层数（诸怀「三障护体」）：受到的任何伤害每段都变为 1 点；器官全部清空时整体移除。
var intangible: int:
	get: return status_bag.value_of("intangible")
	set(value): _set_status_value("intangible", value)
## 多阶段 BOSS 的当前阶段下标（0 = 第一阶段）；单阶段敌人恒为 0。
var stage: int = 0
## 各阶段独立生命上限（九尾狐 60 / 80 / 100）；为空表示单阶段，用 `definition.max_health`。
var stage_healths: PackedInt32Array = PackedInt32Array()
## 当前阶段血量归零、等待重生的「倒地」状态：
## 倒地期间不行动、不可被选为目标、也不能被施加任何状态。
var stage_down: bool = false
## 难度提供的生命倍率（开战时由 Battle 传入；1.0 = 普通）。
var health_multiplier: float = 1.0


func _init(new_behavior: EnemyBehavior, new_definition: EnemyCombatDefinition,
		new_health_multiplier: float = 1.0) -> void:
	behavior = new_behavior
	definition = new_definition
	health_multiplier = new_health_multiplier
	stage_healths = new_definition.stage_healths
	health = current_max_health()


func is_alive() -> bool:
	return health > 0


## 本阶段的生命上限；单阶段敌人就是 `max_health`。
## 难度倍率在这里统一生效：生命条、按最大生命结算的伤害 / 回血都读这个函数。
func current_max_health() -> int:
	var base := definition.max_health
	if stage >= 0 and stage < stage_healths.size():
		base = stage_healths[stage]
	if base <= 0:
		return base
	return maxi(roundi(float(base) * health_multiplier), 1)


## 阶段总数；没有配置阶段生命时为 1。
func stage_count() -> int:
	return maxi(stage_healths.size(), 1)


## 倒地等待重生。
func is_downed() -> bool:
	return stage_down


## 是否仍算「在战斗中」：倒地但未进入最后阶段的敌人还没被击败。
func is_in_combat() -> bool:
	return is_alive() or stage_down

## 旧字段别名写入：按词条 id 设值（<=0 即移除；保留已有回合数）。
func _set_status_value(status_id: String, value: int) -> void:
	status_bag.set_value(status_id, value, status_bag.turns_of(status_id),
		STATUS_CATALOG.find(status_id))


