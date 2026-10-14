extends SceneTree

## 牌堆冒烟测试：把 `09_cards.md` 的四条规则钉成断言。
## 运行：godot --headless --script res://tests/card_piles_smoke.gd


func _initialize() -> void:
	call_deferred("_run_test")


func _make_card(card_id: String) -> CardDefinition:
	var card := CardDefinition.new()
	card.card_id = card_id
	card.display_name = card_id
	return card


func _make_deck(count: int) -> Array[CardDefinition]:
	var deck: Array[CardDefinition] = []
	for index in count:
		deck.append(_make_card("card_%d" % index))
	return deck


func _run_test() -> void:
	# ---- 规则 1：卡牌只存在于四个牌堆里，且四堆各自独立 ----
	var piles := CardPiles.new()
	var all := piles.all_piles()
	assert(all.size() == 4, "应该恰好四个牌堆")
	assert(all[0] == piles.draw_pile and all[1] == piles.discard_pile,
		"前两堆应是抽牌堆与弃牌堆")
	assert(all[2] == piles.hand and all[3] == piles.exhaust_pile,
		"后两堆应是手牌与消耗牌堆")
	for pile in all:
		assert(pile.is_empty() and pile.size() == 0, "开局四个牌堆都应是空的")

	# ---- 规则 2：战斗开始时卡组全进抽牌堆；打出/弃掉的进弃牌堆 ----
	var deck := _make_deck(5)
	piles.start_battle(deck)
	assert(piles.draw_pile.size() == deck.size(), "卡组里的卡应全部进抽牌堆")
	assert(piles.discard_pile.is_empty(), "开局弃牌堆应为空")
	assert(piles.hand.is_empty(), "开局手牌应为空")
	assert(piles.exhaust_pile.is_empty(), "开局消耗牌堆应为空")
	for card in deck:
		assert(piles.draw_pile.has_card(card), "%s 应在抽牌堆里" % card.card_id)

	var drawn := piles.draw(2)
	assert(drawn.size() == 2, "抽牌堆里有牌时应抽到 requested 张数")
	assert(piles.hand.size() == 2, "抽到的牌应进手牌")
	assert(piles.draw_pile.size() == 3, "抽走的牌应从抽牌堆移除")
	for card in drawn:
		assert(piles.hand.has_card(card), "抽到的牌必须在手牌里")
		assert(not piles.draw_pile.has_card(card), "抽到的牌不该还在抽牌堆里")

	assert(piles.play_card(drawn[0]), "打出手牌里的牌应成功")
	assert(piles.discard_card(drawn[1]), "弃掉手牌里的牌应成功")
	assert(piles.hand.is_empty(), "打出一张、弃掉一张后手牌应为空")
	assert(piles.discard_pile.size() == 2, "打出的与弃掉的都该进弃牌堆")
	assert(piles.discard_pile.has_card(drawn[0]) and piles.discard_pile.has_card(drawn[1]))
	assert(not piles.play_card(drawn[0]), "不在手牌里的牌不该能打出")
	assert(not piles.discard_card(drawn[0]), "不在手牌里的牌不该能弃掉")

	# ---- 规则 3：抽牌堆空了，就把整个弃牌堆加回抽牌堆 ----
	var rest := piles.draw(3)
	assert(rest.size() == 3 and piles.draw_pile.is_empty(), "应能抽光剩下的抽牌堆")
	assert(piles.hand.size() == 3 and piles.discard_pile.size() == 2)
	var cycled := piles.draw(1)
	assert(cycled.size() == 1, "弃牌堆应被搬回抽牌堆，供继续抽")
	assert(piles.discard_pile.is_empty(), "搬运后弃牌堆应清空")
	assert(piles.draw_pile.size() == 1, "搬回 2 张、抽走 1 张，抽牌堆应剩 1 张")
	# 两堆都空之后再抽：抽不到，不该报错
	piles.draw(10)
	assert(piles.draw_pile.is_empty() and piles.discard_pile.is_empty())
	assert(piles.draw(1).is_empty(), "抽牌堆与弃牌堆都空时抽不到牌")
	assert(piles.hand.size() == 5, "此时全部卡都应在手牌里")

	# 抽牌是**随机**的：同一个牌堆反复抽，第一张不该总是同一张
	var first_seen := {}
	for _trial in 200:
		var trial_piles := CardPiles.new()
		trial_piles.start_battle(_make_deck(5))
		var first := trial_piles.draw(1)
		first_seen[first[0].card_id] = true
	assert(first_seen.size() > 1, "抽牌应是随机抽取（200 次里第一张不该总是同一张）")

	# ---- 抽牌阶段：补到手牌数量等于「抽牌数」 ----
	var phase := CardPiles.new()
	phase.start_battle(_make_deck(6))
	assert(phase.draw_up_to(4).size() == 4, "抽牌阶段应补到抽牌数")
	assert(phase.hand.size() == 4)
	assert(phase.draw_up_to(4).is_empty(), "手牌已达抽牌数时不该再抽")
	assert(phase.hand.size() == 4, "不该多抽也不该弃牌")
	assert(phase.draw_up_to(3).is_empty(), "手牌超过抽牌数时更不该抽")

	# ---- 规则 4：消耗牌堆不与抽牌堆/弃牌堆交互 ----
	var spent := CardPiles.new()
	var spent_deck := _make_deck(3)
	spent.start_battle(spent_deck)
	var hand_cards := spent.draw(3)
	assert(hand_cards.size() == 3)
	assert(spent.exhaust_card(hand_cards[0]), "消耗手牌里的牌应成功")
	assert(spent.exhaust_pile.size() == 1, "消耗的牌应进消耗牌堆")
	assert(spent.hand.size() == 2, "消耗后手牌应少一张")
	assert(not spent.discard_pile.has_card(hand_cards[0]), "消耗的牌不该进弃牌堆")
	assert(not spent.draw_pile.has_card(hand_cards[0]), "消耗的牌不该留在抽牌堆")

	# 把剩下的牌循环一整圈：被消耗的牌**永远不该**回到抽牌堆/弃牌堆
	spent.discard_hand()
	assert(spent.hand.is_empty() and spent.discard_pile.size() == 2)
	var cycled_cards := spent.draw(10)
	assert(cycled_cards.size() == 2, "只有没被消耗的 2 张能循环回来")
	for card in cycled_cards:
		assert(card != hand_cards[0], "被消耗的牌不该被抽到")
	assert(spent.exhaust_pile.size() == 1 and spent.exhaust_pile.has_card(hand_cards[0]))
	assert(not spent.exhaust_card(hand_cards[0]), "不在手牌里的牌不该能消耗")

	# 四堆总数守恒：每一张卡始终恰好在一个牌堆里
	var sizes := spent.get_sizes()
	var total: int = sizes["draw"] + sizes["discard"] + sizes["hand"] + sizes["exhaust"]
	assert(total == spent_deck.size(),
		"每一张卡都该恰好在一个牌堆里（实际 %d / %d）" % [total, spent_deck.size()])

	# ---- 规则 4 的长期口径：战斗结束后，被消耗的牌回到卡组 ----
	var deck_back := spent.end_battle()
	assert(deck_back.size() == spent_deck.size(),
		"战斗结束后全部卡（含被消耗的）应回到卡组（实际 %d / %d）" % [deck_back.size(), spent_deck.size()])
	assert(hand_cards[0] in deck_back, "被消耗的牌必须回到卡组")
	for pile in spent.all_piles():
		assert(pile.is_empty(), "战斗结束后四个牌堆都该清空")

	# 下一场战斗：回到卡组的牌重新洗入抽牌堆，上一场被消耗的牌可以再抽到
	var next_battle := CardPiles.new()
	next_battle.start_battle(deck_back)
	var redrawn := next_battle.draw(deck_back.size())
	assert(redrawn.size() == spent_deck.size(), "回到卡组的牌下一场应全部能抽到")
	assert(hand_cards[0] in redrawn, "上一场被消耗的牌下一场应能再抽到")

	print("Card piles smoke test passed.")
	quit()
