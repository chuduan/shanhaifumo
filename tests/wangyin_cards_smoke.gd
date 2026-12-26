extends SceneTree

## 网瘾少年：把三套固定卡组的每一张卡都打一遍，检查出牌流程不会留下"卡死"状态。
## 覆盖的是 `battle.gd` 的出牌防护：拿不起的牌不举到中场、失败不打出去就退回手牌、
## 结算后能量不为负、瞄准态必须清空。
## Run: powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -Only wangyin_cards

const ROLE_SELECT_SETTINGS := preload("res://data/role_select_settings.tres")
const WANGYIN_CARD_SCRIPT := preload("res://scripts/wangyin_card_definition.gd")
## 单局最多推进多少步（出牌 / 结束回合各算一步），防止测试自身死循环。
const MAX_STEPS := 400


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role := _role_by_id("wangyinshaonian")
	assert(role != null, "网瘾少年应注册在角色选择列表")
	assert(role.deck_options.size() == 3, "网瘾少年应有三套绑定被动的固定卡组")
	for deck_index in role.deck_options.size():
		_run_deck(role, role.deck_options[deck_index], deck_index)
	_test_cache_passive(role)
	_test_temporary_energy_priority(role)
	print("wangyin_cards_smoke: test passed")
	quit()


func _role_by_id(role_id: String) -> RoleDefinition:
	for role in ROLE_SELECT_SETTINGS.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


## 打完一套卡组：每张牌都尝试「拿起 → 释放」，打不出去就结束回合换电量。
func _run_deck(role: RoleDefinition, deck: DeckDefinition, deck_index: int) -> void:
	assert(deck != null and deck.total_count() > 0, "卡组 %d 应有牌" % deck_index)
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1, deck),
		"卡组 %d 应能开战" % deck_index)
	var initial_total := deck.total_count()
	var steps := 0
	while steps < MAX_STEPS and battle.phase != Battle.Phase.FINISHED:
		steps += 1
		# 结算后自净：能量与出牌层数不允许为负（负数会让界面卡在"打不出去"）。
		assert(battle.energy >= 0 and battle.secondary_energy >= 0,
			"卡组 %d 第 %d 步：能量不应为负（%d / %d）" % [
				deck_index, steps, battle.energy, battle.secondary_energy])
		assert(battle.player_energy_depletion >= 0,
			"卡组 %d 第 %d 步：能量枯竭层数不应为负" % [deck_index, steps])
		var hand := battle.piles.hand.get_cards()
		if hand.is_empty():
			if battle.piles.draw(role.draw_count).is_empty():
				break
			continue
		if battle.phase == Battle.Phase.PLAYER_DISCARD:
			battle.confirm_discard([])
			continue
		var card: CardDefinition = hand[0]
		if not battle.begin_aim(card):
			# 电量不足 / 冷却中：结束回合把电量拿回来，下一轮再打这张。
			battle.end_turn()
			if battle.phase == Battle.Phase.PLAYER_DISCARD:
				battle.confirm_discard([])
			continue
		if not battle.release_aim(null, 0):
			battle.cancel_aim()
		# 关键断言：出牌（成功与否）之后都不能残留瞄准态——那正是"界面卡死"的形态。
		assert(battle.aimed_card() == null,
			"卡组 %d：「%s」处理后不应残留瞄准态" % [deck_index, card.card_id])
		assert(not battle.piles.hand.has_card(card) or battle.phase == Battle.Phase.FINISHED,
			"卡组 %d：打出的「%s」不应还留在手牌" % [deck_index, card.card_id])
		# 卡牌只会多不会少（有复制类效果会造新牌），所以用下界检查。
		assert(_pile_total(battle) >= initial_total,
			"卡组 %d：四堆总数不应变少（期望 >= %d，实际 %d）" % [
				deck_index, initial_total, _pile_total(battle)])


func _pile_total(battle: Battle) -> int:
	var total := 0
	for pile in battle.piles.all_piles():
		total += pile.size()
	return total


## 第二套卡组（断网重连）：每消耗 25 电攒 1 层缓存、层数减伤、进度可读。
func _test_cache_passive(role: RoleDefinition) -> void:
	var passive: CardDefinition = load("res://data/cards/wangyin_passive_duanwang.tres")
	assert(passive != null)
	var first := _make_cost_card("smoke_cache_1", 10)
	var second := _make_cost_card("smoke_cache_2", 10)
	var third := _make_cost_card("smoke_cache_3", 10)
	var deck := DeckDefinition.new()
	deck.deck_id = "wangyin_cache_smoke"
	deck.passive_card = passive
	for card in [first, second, third]:
		var entry := DeckEntryDefinition.new()
		entry.card = card
		entry.count = 1
		deck.entries.append(entry)

	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1, deck))
	assert(battle.has_wangyin_cache_passive(), "应识别出断网重连被动")
	assert(battle.wangyin_cache_layers() == 0)

	battle.piles.hand.add_card(first)
	assert(battle.begin_aim(first) and battle.release_aim(null, 0))
	assert(battle.wangyin_cache_progress() == 10,
		"打完 10 电后应攒到 10/25（实际 %d）" % battle.wangyin_cache_progress())
	assert(battle.wangyin_cache_layers() == 0, "没攒满 25 电不该有缓存")

	battle.piles.hand.add_card(second)
	assert(battle.begin_aim(second) and battle.release_aim(null, 0))
	assert(battle.wangyin_cache_layers() == 0,
		"累计 20 电仍未满 25 电，不该有缓存")
	assert(battle.wangyin_cache_progress() == 20, "应攒到 20/25 电")

	battle.piles.hand.add_card(third)
	assert(battle.begin_aim(third) and battle.release_aim(null, 0))
	assert(battle.wangyin_cache_layers() == 1,
		"攒满 25 电应获得 1 层缓存（实际 %d）" % battle.wangyin_cache_layers())
	assert(battle.wangyin_cache_progress() == 5, "满 25 后进度应为 5")

	# 每层缓存减 1 点受到的伤害：5 点伤害只掉 4 点污染。
	battle.pollution = 0
	battle._player_take_damage(5)
	assert(battle.pollution == 4,
		"缓存应减免 1 点伤害（实际污染 %d，期望 4）" % battle.pollution)


## 主电量池：先扣临时电量，临时电量耗尽后再扣永久电量；回合电量仍优先。
func _test_temporary_energy_priority(role: RoleDefinition) -> void:
	var card := _make_cost_card("smoke_temp_priority", 5)
	var deck := DeckDefinition.new()
	deck.deck_id = "wangyin_temp_priority_smoke"
	var entry := DeckEntryDefinition.new()
	entry.card = card
	entry.count = 1
	deck.entries.append(entry)

	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1, deck))
	battle.secondary_energy = 2
	battle.energy = 10
	battle.temporary_energy = 4
	assert(battle.call("_pay_wangyin_card_cost", card), "测试耗电卡应可支付")
	assert(battle.secondary_energy == 0, "应先扣回合电量")
	assert(battle.energy == 7, "再扣 3 点主电量（实际 %d）" % battle.energy)
	assert(battle.temporary_energy == 1,
		"临时电量应先被消耗 3 点（实际 %d）" % battle.temporary_energy)
	assert(battle.call("_pay_wangyin_card_cost", card), "剩余电量应足够第二次支付")
	assert(battle.energy == 2, "第二次支付后主电量应为 2（实际 %d）" % battle.energy)
	assert(battle.temporary_energy == 0,
		"第二次支付应先用完剩余 1 点临时电量（实际 %d）" % battle.temporary_energy)
	assert(battle.energy >= 0 and battle.temporary_energy >= 0, "支付后电量不应为负")


func _make_cost_card(card_id: String, cost: int) -> CardDefinition:
	var card := WANGYIN_CARD_SCRIPT.new() as CardDefinition
	card.card_id = card_id
	card.role_id = "wangyinshaonian"
	card.display_name = "测试耗电卡"
	card.description = "无效果。"
	card.target = CardDefinition.Target.NONE
	card.set("battery_cost", cost)
	return card