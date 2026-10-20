extends Resource
class_name DeckEntryDefinition

## 卡组里的一条：**一张卡 + 张数**。
##
## 用「卡 + 数量」而不是把同一张卡重复列 N 次——改数量只改一个数字，
## 也不会因为漏复制一张而让卡组悄悄少牌。

## 卡牌资源（`data/cards/<card_id>.tres`）。
@export var card: CardDefinition

## 张数。**必须是正数**；0 或负数会被 `DeckDefinition.expand()` 忽略。
@export var count: int = 1
