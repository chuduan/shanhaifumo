extends Resource
class_name DeckDefinition

## 一个角色的**卡组**（战斗开始时进抽牌堆的牌，以及单独保存的被动卡）。
##
## 一个角色一份，放 `data/decks/<role_id>.tres`，由角色的 `RoleDefinition.deck` 引用。
## **entries 是进入战斗牌堆的卡牌与张数；passive_card 不进入牌堆**；
## 战斗中的牌在哪由 `CardPiles` 管
## （抽牌堆 / 弃牌堆 / 手牌 / 消耗牌堆）——两者不要混。

## 卡组标识，通常与角色 `role_id` 一致（见 [`08_naming.md`]）。
@export var deck_id: String = ""
@export var display_name: String = ""

## 卡组内容。顺序不影响开局（开局全部进抽牌堆，抽牌是随机的）。
@export var entries: Array[DeckEntryDefinition]

## 可选的一张被动卡，单独保存且不进入战斗牌堆。
@export var passive_card: CardDefinition


## 展开成**扁平的卡牌列表**（同一张卡按 `count` 重复），交给 `CardPiles.start_battle()`。
##
## 张数非正、或没配卡牌的条目会被跳过（不报错，卡组允许留空条目）。
func expand() -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	for entry in entries:
		if entry == null or entry.card == null or entry.card.is_passive or entry.count <= 0:
			continue
		for _index in entry.count:
			cards.append(entry.card)
	return cards


## 卡组总张数（展开后的张数，不含空条目）。
func total_count() -> int:
	var total := 0
	for entry in entries:
		if entry != null and entry.card != null and not entry.card.is_passive \
				and entry.count > 0:
			total += entry.count
	return total


## 这套卡组是否满足**选牌要求**：被动卡正好 `required_passive` 张、
## 非被动卡正好 `required_active` 种（每种 1 张、不重复）。
## 要求数量来自 `DeckEditorSettings`，由 `GameSession` 传进来。
func matches_requirement(required_passive: int, required_active: int) -> bool:
	var passive_count := 1 if passive_card != null else 0
	if passive_count != required_passive:
		return false
	if total_count() != required_active:
		return false
	var seen := {}
	for entry in entries:
		if entry == null or entry.card == null or entry.card.is_passive or entry.count <= 0:
			continue
		if seen.has(entry.card.card_id):
			return false
		seen[entry.card.card_id] = true
	return seen.size() == required_active
