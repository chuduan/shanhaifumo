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
}


## 效果种类。
@export var kind: Kind = Kind.DAMAGE

## 效果的主要数值。`DAMAGE` 时是基础伤害。
@export var amount: int = 0

## **每注入 1 点能量的额外加成**（云岚的「注能」机制，见 [`09_cards.md`]）。
##
## **目前只记录数值、不参与计算**：注入是否消耗能量、一次能注几点、判定挂在哪个阶段都还没定
## （`Priority_Backlog.md` 的 `CARD-7`）。写在这里是为了不把已经定下的数字弄丢；
## 注入规则定下来后，由 `Battle` 在出牌阶段读取它。
@export var inject_bonus: int = 0
