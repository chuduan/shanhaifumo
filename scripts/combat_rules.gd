extends Resource
class_name CombatRules

@export var energy_per_encounter: int = 1
@export var player_labor_weakness_threshold: int = 3
@export var labor_weakness_duration: int = 1
@export_range(0.0, 1.0, 0.01) var player_damage_multiplier_while_weak: float = 0.75
@export var player_bleed_pollution_per_layer: int = 2
@export var enemy_bleed_damage_per_layer: int = 2
@export var event_strength_damage_per_layer: int = 1
@export var event_thorns_damage_per_layer: int = 1
## 敌人「荆棘」每层对玩家造成的伤害（孟槐「赤豪竖」）。
@export var enemy_thorns_damage_per_layer: int = 1
@export var event_burn_damage_per_layer: int = 1
@export var event_burn_decay_per_turn: int = 1
@export var event_opening_attack_damage_multiplier: float = 2.0
## 能量枯竭归零后，每打出一张非被动卡受到的最大污染值百分比伤害。
@export_range(0, 100, 1) var energy_depletion_overplay_damage_percent: int = 5

@export_group("出牌流程防护")
## 瞄准态持续超过这个秒数就会被看门狗强制取消（防止界面卡在"举着一张牌"）。
## 0 = 关闭看门狗。见 04_combat.md「出牌流程防护」。
@export_range(0.0, 60.0, 0.5) var aim_stuck_watchdog_seconds: float = 6.0
## 出牌结算的诊断日志：每次出牌记录卡名、能量前后与阶段，用于排查卡死。
## 平时关闭，复现卡死时打开（见 docs/bug解决.md）。
@export var log_card_resolution: bool = false
## 出牌结算超过这个秒数就强制收尾（清结算闸门），防止界面卡在「正在结算」。
## 0 = 关闭看门狗。
@export_range(0.0, 60.0, 0.5) var card_resolution_watchdog_seconds: float = 3.0

@export_group("风压：山挥")
## 玩家攻击伤害的降低百分比，下标即风压档位（0 微风 / 1 劲风 / 2 狂风）。
@export var wind_pressure_attack_penalty_percent: PackedInt32Array = PackedInt32Array([0, 20, 35])
## 玩家获得护盾的提高百分比，下标即风压档位。
@export var wind_pressure_shield_bonus_percent: PackedInt32Array = PackedInt32Array([0, 20, 35])

@export var negative_player_status_ids: PackedStringArray = PackedStringArray([
	"labor",
	"weak",
	"bleed",
	"poison",
	"tangle",
	"drought",
	"fear",
	"fragile",
	"burn",
	"dazzle",
	"dahan",
	"dabing",
])

@export_group("被动卡：炁体源流")
## 每持有多少点炁，造成的伤害增加 `origin_flow_damage_bonus_per_step` 点。
@export var origin_flow_qi_per_damage_bonus: int = 5
@export var origin_flow_damage_bonus_per_step: int = 1
## 每持有多少点炁，受到的每段伤害减少 `origin_flow_damage_reduction_per_step` 点。
@export var origin_flow_qi_per_damage_reduction: int = 4
@export var origin_flow_damage_reduction_per_step: int = 1

@export_group("被动卡：煞炁五劫")
## 每使用多少点炁，对随机敌人造成一次 `calamities_strike_damage` 点伤害。
@export var calamities_qi_per_strike: int = 5
@export var calamities_strike_damage: int = 5

@export_group("被动卡：阴阳无极 / 道合五行")
## 阴阳无极：注入的能量与这张卡的八卦属性**相合**时，本张卡的效果增强百分之多少。
@export var yinyang_match_bonus_percent: int = 25
## 阴阳无极：**相反**时，按注入量的百分之多少返还另一种能量（50 = 返还一半）。
@export var yinyang_refund_percent: int = 50
## 道合五行：五行相生时，当前卡的五行为「木」→ 降低多少点污染。
@export var five_elements_wood_pollution: int = 3
## 当前卡的五行为「火」→ 对随机敌人造成多少点伤害。
@export var five_elements_fire_damage: int = 5
## 当前卡的五行为「土」→ 获得多少点护盾。
@export var five_elements_earth_shield: int = 5
## 当前卡的五行为「金」→ 伤害增幅百分之多少。
@export var five_elements_metal_bonus_percent: int = 5
## 当前卡的五行为「水」→ 伤害减免百分之多少。
@export var five_elements_water_reduction_percent: int = 5
## 「金」「水」两种增益的持续回合数。
@export var five_elements_buff_turns: int = 2
