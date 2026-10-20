extends Resource
class_name DeckDefinition

## 一个角色的**卡组**（战斗开始时进抽牌堆的那一副牌，见 [`09_cards.md`] 的规则 2）。
##
## 一个角色一份，放 `data/decks/<role_id>.tres`，由角色的 `RoleDefinition.deck` 引用。
## **卡组是「这副牌有哪些卡、各几张」的静态定义**；战斗中的牌在哪由 `CardPiles` 管
## （抽牌堆 / 弃牌堆 / 手牌 / 消耗牌堆）——两者不要混。

## 卡组标识，通常与角色 `role_id` 一致（见 [`08_naming.md`]）。
@export var deck_id: String = ""

## 卡组内容。顺序不影响开局（开局全部进抽牌堆，抽牌是随机的）。
@export var entries: Array[DeckEntryDefinition]


## 展开成**扁平的卡牌列表**（同一张卡按 `count` 重复），交给 `CardPiles.start_battle()`。
##
## 张数非正、或没配卡牌的条目会被跳过（不报错，卡组允许留空条目）。
func expand() -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	for entry in entries:
		if entry == null or entry.card == null or entry.count <= 0:
			continue
		for _index in entry.count:
			cards.append(entry.card)
	return cards


## 卡组总张数（展开后的张数，不含空条目）。
func total_count() -> int:
	var total := 0
	for entry in entries:
		if entry != null and entry.card != null and entry.count > 0:
			total += entry.count
	return total
