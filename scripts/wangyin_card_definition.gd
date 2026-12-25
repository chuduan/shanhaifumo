extends CardDefinition

## 网瘾少年专属的卡牌资源字段；其他角色仍使用没有费用字段的 CardDefinition。
@export var battery_cost: int = 0
@export var cooldown_rounds: int = 0
## 当前污染值为 0 时不能打出（本次新增的三张降污卡）。
@export var requires_pollution: bool = false
