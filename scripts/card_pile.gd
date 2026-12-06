extends RefCounted
class_name CardPile

## **一个**牌堆：持有若干张卡。
##
## 四个牌堆（抽牌堆 / 弃牌堆 / 手牌 / 消耗牌堆）都用它；
## **跨牌堆的规则不在这里，在 [`CardPiles`]**（四条规则见 [`09_cards.md`]）。
##
## 牌堆只关心「有哪几张、取走哪一张」，**不关心出牌效果与费用**（都尚未定）。

var _cards: Array[CardDefinition] = []


## 牌堆里有几张卡。
func size() -> int:
	return _cards.size()


## 牌堆是不是空的。
func is_empty() -> bool:
	return _cards.is_empty()


## 牌堆里的卡。返回的是**副本**：改它不会影响牌堆，供界面/测试读取。
func get_cards() -> Array[CardDefinition]:
	var snapshot: Array[CardDefinition] = _cards.duplicate()
	return snapshot


## 这张卡在不在牌堆里（按引用比对，同一张卡的复制品不算）。
func has_card(card: CardDefinition) -> bool:
	return _cards.has(card)


## 放到牌堆末尾；空卡会被忽略并给出警告。
func add_card(card: CardDefinition) -> void:
	if card == null:
		push_warning("CardPile 忽略了一张空卡。")
		return
	_cards.append(card)


## 批量放入，保持传入顺序。
func add_cards(cards: Array[CardDefinition]) -> void:
	for card in cards:
		add_card(card)


## **随机取走**一张并返回；空牌堆返回 null。抽牌堆**默认**用这个方法。
func take_random() -> CardDefinition:
	if _cards.is_empty():
		return null
	return _cards.pop_at(randi() % _cards.size())


## **按顺序**取走最前一张并返回；空牌堆返回 null。
## 教程关要去掉随机性、固定牌序时，抽牌堆改用它（见 [`09_cards.md`] 的「有序抽牌」）。
func take_next() -> CardDefinition:
	if _cards.is_empty():
		return null
	return _cards.pop_front()


## 按**引用**取走指定的一张；不在堆里返回 null。手牌按内容打出/弃掉时用。
func take_card(card: CardDefinition) -> CardDefinition:
	var index := _cards.find(card)
	if index < 0:
		return null
	return _cards.pop_at(index)


## 取走第 index 张；越界返回 null。手牌按下标取用时用。
func take_at(index: int) -> CardDefinition:
	if index < 0 or index >= _cards.size():
		return null
	return _cards.pop_at(index)


## 取走全部并返回（把整个牌堆搬到另一个牌堆时用）。
func take_all() -> Array[CardDefinition]:
	var taken: Array[CardDefinition] = _cards.duplicate()
	_cards.clear()
	return taken


## 清空。开局重置时用。
func clear() -> void:
	_cards.clear()

## 逐张替换（神魔进化用）：保留数量与位置。
func replace_all(mapper: Callable) -> void:
	for i in _cards.size():
		var evolved = mapper.call(_cards[i])
		if evolved is CardDefinition:
			_cards[i] = evolved
