extends Resource
class_name CardEffectDefinition

## 卡牌的一条**效果**（`CardDefinition.effects` 数组的一项）。
##
## 效果是**数据**，不是脚本：一张卡可以挂多条，按数组顺序结算。
## **效果只能在某个回合阶段生效**（见 [`01_core_loop.md`]「效果挂点原则」）——
## 卡牌效果固定在**出牌阶段**即时结算（[`01_core_loop.md`] 的「出牌即时生效」）。
##
## 新增效果种类时：先确认它挂在哪个阶段，再往 `Kind` **末尾追加**成员，并在
## `Battle._apply_effect()` 里实现。**枚举值以整数存进 `.tres`，插在中间会静默改坏已有卡牌。**

enum Kind {
	## 对目标造成伤害。`amount` = 基础伤害。
	DAMAGE,
	APPLY_BLEED,
	GAIN_ENERGY,
	GAIN_NEXT_TURN_ENERGY,
	REDUCE_POLLUTION,
	GAIN_PLAYER_SHIELD,
	APPLY_UNLOAD,
	REMOVE_PLAYER_WEAK,
	GAIN_TEMPORARY_ENERGY,
	APPLY_PLAYER_ATTRIBUTE_BUFF,
	REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS,
}


## 效果种类。
@export var kind: Kind = Kind.DAMAGE

## 效果的主要数值。
@export var amount: int = 0

## 每注入 1 点能量的线性加成，或配合 `inject_threshold` 表示每达到一个注入门槛增加的数量。
@export var inject_bonus: int = 0

## 分段加成的注入门槛；0 表示不使用分段计算。
@export var inject_threshold: int = 0

## `DAMAGE` 的基础命中次数。
@export var hit_count: int = 1

## `DAMAGE` 每注入 1 点能量额外增加的命中次数。
@export var inject_hits_per_point: int = 0
