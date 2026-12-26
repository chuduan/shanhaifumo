extends Resource
class_name UltimateConditionDefinition

## 秘技的一项解锁条件。具体数值都来自配置资源，Battle 只负责读取并计数。

enum Kind {
	## 一念当前觉醒值达到指定值。
	AWAKENING,
	## 无极本关内完成的卦象数（每卦需阴、阳形态各至少一次）。
	WUJI_TRIGRAMS,
	## 本场战斗对敌人实际造成的生命损失。
	DAMAGE_DEALT,
	## 本场战斗由己方护盾吸收的伤害。
	DAMAGE_BLOCKED,
	## 一念觉醒达到 50% 后累计施加的梵音层数。
	FANIN_AFTER_AWAKENING,
	## 网瘾少年本场累计实际支付的电量。
	WANGYIN_PAID_ELECTRICITY,
	## 云岚：本场打出「注入点数达到注入阈值」的主动卡张数（高注入出牌）。
	YUNLAN_HIGH_INJECTION_PLAYS,
}

@export var condition_kind: Kind = Kind.AWAKENING
@export var required_value: int = 1
## 可选显示名；留空时由界面按种类使用默认名称。
@export var label_override: String = ""
## 仅 `YUNLAN_HIGH_INJECTION_PLAYS` 使用：单次出牌算作「高注入」的注入点数下限。
@export var injection_threshold: int = 5
