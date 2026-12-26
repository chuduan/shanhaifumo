extends RefCounted
class_name CardPiles

## 局内的一整套**牌堆**：抽牌堆 / 弃牌堆 / 手牌 / 消耗牌堆。
##
## [`09_cards.md`] 的四条规则就落在这里：
## 1. 卡牌只存在于这四个牌堆里；
## 2. **战斗开始时卡组里的卡全部进抽牌堆**；打出的、弃掉的进弃牌堆；
## 3. 抽牌从抽牌堆**随机**取；抽牌堆空了就把**整个弃牌堆**加回抽牌堆；
## 4. **消耗牌堆不与抽牌堆/弃牌堆交互**——进去的卡不会回到这两堆。
##
## 这里**只管牌在哪**，不管出牌效果、费用与结算（都尚未定，见 [`09_cards.md`]）。
##
## 牌堆是**战斗期**的结构：战斗结束后由 `end_battle()` 把四个牌堆里的卡全部交回**卡组**——
## **被消耗的牌也不例外**（消耗只影响**本场战斗**，见规则 4）。

var draw_pile := CardPile.new()
var discard_pile := CardPile.new()
var hand := CardPile.new()
var exhaust_pile := CardPile.new()

## **有序抽牌**开关：为 `true` 时从抽牌堆**按顺序**取（卡组顺序即牌序），
## 用于新手教程关——前几阶段要去掉随机性、固定牌序（见 [`09_cards.md`]「有序抽牌」）。
## 默认 `false`：正式战斗仍是随机抽牌（规则 3）。
var draw_in_order: bool = false


## 四个牌堆，顺序固定：**抽牌堆 / 弃牌堆 / 手牌 / 消耗牌堆**。
func all_piles() -> Array[CardPile]:
	var piles: Array[CardPile] = [draw_pile, discard_pile, hand, exhaust_pile]
	return piles


## 战斗开始：清空四个牌堆，再把**卡组**里的卡全部放进抽牌堆（规则 2）。
## 卡组见 [`14_roles.md`]。`in_order` 为 `true` 时本场改走**有序抽牌**（教程关用）。
func start_battle(deck: Array[CardDefinition], in_order: bool = false) -> void:
	for pile in all_piles():
		pile.clear()
	draw_in_order = in_order
	draw_pile.add_cards(deck)


## 抽 `count` 张牌（规则 3）：从抽牌堆**随机**取；抽牌堆空时先把**整个弃牌堆**加回抽牌堆。
## **有序抽牌**（`draw_in_order`）时改为按顺序取最前一张，牌序 = 卡组顺序。
## 两堆都空时抽不到牌，不做别的——返回**实际抽到**的牌（可能少于 count）。
func draw(count: int) -> Array[CardDefinition]:
	var drawn: Array[CardDefinition] = []
	for _index in count:
		if draw_pile.is_empty():
			_refill_draw_from_discard()
		var card := draw_pile.take_next() if draw_in_order else draw_pile.take_random()
		if card == null:
			break
		hand.add_card(card)
		drawn.append(card)
	return drawn


## **抽牌阶段**的入口（见 [`01_core_loop.md`]）：一直抽，直到手牌数量等于 `target_hand_size`。
## 手牌已经达到或超过它时**不抽牌**，也不会因此弃牌。
func draw_up_to(target_hand_size: int) -> Array[CardDefinition]:
	var missing := target_hand_size - hand.size()
	if missing <= 0:
		return []
	return draw(missing)


## 打出一张手牌 → 弃牌堆（规则 2）。这张牌不在手牌里时返回 false。
func play_card(card: CardDefinition) -> bool:
	return _move_to_discard(card, "打出")


## 弃掉一张手牌 → 弃牌堆（规则 2）。这张牌不在手牌里时返回 false。
func discard_card(card: CardDefinition) -> bool:
	return _move_to_discard(card, "弃掉")


## **消耗**一张手牌 → 消耗牌堆（规则 4）：进去之后不再回到抽牌堆/弃牌堆。
func exhaust_card(card: CardDefinition) -> bool:
	if hand.take_card(card) == null:
		push_warning("消耗失败：这张牌不在手牌里。")
		return false
	exhaust_pile.add_card(card)
	return true


## **消耗**一张已在弃牌堆里的牌 → 消耗牌堆（规则 4）：进去之后不再回到抽牌堆/弃牌堆。
## 用于打出后「消失」的卡（道化菩提 / 道化阎罗）：出牌时卡已先进弃牌堆，
## 结算时再从这里搬进消耗堆，本场不再出现。
func exhaust_from_discard(card: CardDefinition) -> bool:
	if discard_pile.take_card(card) == null:
		push_warning("消耗失败：这张牌不在弃牌堆里。")
		return false
	exhaust_pile.add_card(card)
	return true


## 把整手牌弃掉（回合末等场合）→ 全部进弃牌堆。
func discard_hand() -> Array[CardDefinition]:
	var discarded := hand.take_all()
	discard_pile.add_cards(discarded)
	return discarded


## **战斗结束**：清空四个牌堆，把这一场的**全部**卡交回给调用方（由调用方放回卡组）。
## **被消耗的牌也会回来**——消耗只影响**本场战斗**（规则 4）：下一场战斗重新 `start_battle(卡组)`
## 时，上一场被消耗的牌会和其他牌一样洗入抽牌堆。
func end_battle() -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	for pile in all_piles():
		cards.append_array(pile.take_all())
	return cards


## 每个牌堆各有几张（调试/测试用）。
func get_sizes() -> Dictionary:
	return {
		"draw": draw_pile.size(),
		"discard": discard_pile.size(),
		"hand": hand.size(),
		"exhaust": exhaust_pile.size(),
	}


## 把整个弃牌堆搬回抽牌堆（规则 3 的重洗）。
## 随机抽牌时不需要真的打乱顺序；**有序抽牌**时也不打乱——弃牌按原顺序接到抽牌堆尾部，
## 所以牌序在整个教程关里都是确定的。
## 消耗牌堆**不参与**搬运（规则 4）。
func _refill_draw_from_discard() -> void:
	draw_pile.add_cards(discard_pile.take_all())


func _move_to_discard(card: CardDefinition, action: String) -> bool:
	if hand.take_card(card) == null:
		push_warning("%s失败：这张牌不在手牌里。" % action)
		return false
	discard_pile.add_card(card)
	return true

## 全卡组进化：抽牌堆 / 弃牌堆 / 手牌 / 消耗堆逐张替换。
func evolve_all(mapper: Callable) -> void:
	for pile in all_piles():
		pile.replace_all(mapper)
