extends SceneTree

## 三选一卡（来生预取 / 往生函归）：选中的牌要真的「到手」，没选的牌回原牌堆。
## 决策 #257：此前 `_start_play_choice()` 把 3 张从牌堆取出后，只处理选中那张，
## 另外两张既不回牌堆也不进弃牌堆，直接从卡组消失。
## 决策 #305：选中的卡按其真实效果完整结算——往生溯回把自己选出来打要再次进入三选一，
## 不能落回基础现世本我「抽2选1弃」，外层未选中的牌也不能在嵌套选择时丢失。
## Run: powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -Only choice_cards

const ROLE_SELECT_SETTINGS := preload("res://data/role_select_settings.tres")
const LAISHENG := "res://data/cards/yinian_laisheng.tres"
const WANGSHENG := "res://data/cards/yinian_wangsheng.tres"
const ENEMY := "changyou"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role := _role_by_id("yinian")
	assert(role != null, "一念应注册在角色选择列表")
	_test_choice_to_hand(role)
	_test_choice_play_conserves(role)
	_test_wangsheng_self_pick(role)
	print("choice_cards_smoke: test passed")
	quit()


func _role_by_id(role_id: String) -> RoleDefinition:
	for role in ROLE_SELECT_SETTINGS.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


## 拼一份「只剩足够填充牌」的测试牌组：开局抽牌后还必须留下至少 3 张，
## 否则三选一只能从抽牌堆取到 1 张（这不是选卡逻辑失败，而是夹具算错了）。
## 三选一卡开局后直接加进手牌，不再放进牌堆，避免同一张牌同时出现在手牌与牌堆。
func _battle_for(role: RoleDefinition, choice_path: String) -> Array:
	var choice_card: CardDefinition = load(choice_path)
	assert(choice_card != null, "找不到卡牌：%s" % choice_path)
	var deck := DeckDefinition.new()
	deck.deck_id = "choice_smoke"
	for index in maxi(role.draw_count, 0) + 4:
		var filler := CardDefinition.new()
		filler.card_id = "smoke_filler_%d" % index
		filler.role_id = role.role_id
		filler.display_name = "填充牌%d" % index
		filler.description = "无效果。"
		var filler_entry := DeckEntryDefinition.new()
		filler_entry.card = filler
		filler_entry.count = 1
		deck.entries.append(filler_entry)
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray([ENEMY]), -1, deck))
	assert(battle.piles.draw_pile.size() >= 3,
		"夹具应在开局抽牌后至少留下 3 张牌（实际 %d）" % battle.piles.draw_pile.size())
	battle.piles.hand.add_card(choice_card)
	# 往生溯回从弃牌堆取 3 张：先放 2 张种子牌；打出的卡本身会进弃牌堆凑足第 3 张。
	if String(choice_card.get("choice_pile")) == "discard":
		for index in 2:
			var seed_card := CardDefinition.new()
			seed_card.card_id = "smoke_discard_seed_%d" % index
			seed_card.role_id = role.role_id
			seed_card.display_name = "弃牌种子%d" % index
			seed_card.description = "无效果。"
			battle.piles.discard_pile.add_card(seed_card)
	return [battle, choice_card]


func _pile_total(battle: Battle) -> int:
	var total := 0
	for pile in battle.piles.all_piles():
		total += pile.size()
	return total


func _test_choice_to_hand(role: RoleDefinition) -> void:
	var bundle := _battle_for(role, LAISHENG)
	var battle: Battle = bundle[0]
	var choice_card: CardDefinition = bundle[1]
	var total_before := _pile_total(battle)

	assert(battle.begin_aim(choice_card), "来生预取应能拿起")
	assert(battle.release_aim(null, 0), "来生预取应能释放")
	assert(battle.awaiting_play_choice, "来生预取应进入三选一")
	var offered: Array = battle.get("_play_choice_cards").duplicate()
	assert(offered.size() == 3, "应从抽牌堆取 3 张（实际 %d）" % offered.size())

	assert(battle.resolve_play_choice(1), "应能选择第 2 张")
	var chosen = offered[1]
	assert(battle.piles.hand.has_card(chosen),
		"选中的「%s」应加入手牌" % chosen.card_id)
	assert(battle.piles.draw_pile.has_card(offered[0])
		and battle.piles.draw_pile.has_card(offered[2]),
		"没选中的两张应回到抽牌堆")
	assert(not battle.awaiting_play_choice, "选择后应退出等待")
	assert(battle.aimed_card() == null, "选入手的牌不该进入瞄准态")
	assert(_pile_total(battle) == total_before,
		"三选一不该让卡组变少（期望 %d，实际 %d）" % [total_before, _pile_total(battle)])


func _test_choice_play_conserves(role: RoleDefinition) -> void:
	var bundle := _battle_for(role, WANGSHENG)
	var battle: Battle = bundle[0]
	var choice_card: CardDefinition = bundle[1]
	var total_before := _pile_total(battle)

	assert(battle.begin_aim(choice_card) and battle.release_aim(null, 0))
	assert(battle.awaiting_play_choice, "往生函归应进入三选一")
	var offered: Array = battle.get("_play_choice_cards").duplicate()
	assert(battle.resolve_play_choice(0), "应能选择第 1 张")
	var chosen = offered[0]
	assert(battle.aimed_card() == chosen, "选择后应进入该牌的瞄准态")
	assert(battle.release_aim(null, 0), "选中的牌应能打出")
	assert(battle.piles.discard_pile.has_card(chosen), "打出的牌应进弃牌堆")
	assert(battle.piles.discard_pile.has_card(offered[1])
		and battle.piles.discard_pile.has_card(offered[2]),
		"没选中的两张应回到弃牌堆（来源牌堆）")
	assert(_pile_total(battle) == total_before,
		"打出式三选一也不该让卡组变少（期望 %d，实际 %d）" % [
			total_before, _pile_total(battle)])


## 往生溯回把自己选出来打（决策 #305）：选中卡必须按其真实效果结算——
## 再次进入三选一（awaiting_play_choice），而不是落回基础现世本我「抽2选1弃」。
func _test_wangsheng_self_pick(role: RoleDefinition) -> void:
	var bundle := _battle_for(role, WANGSHENG)
	var battle: Battle = bundle[0]
	var choice_card: CardDefinition = bundle[1]
	var total_before := _pile_total(battle)

	assert(battle.begin_aim(choice_card) and battle.release_aim(null, 0))
	assert(battle.awaiting_play_choice, "往生溯回应进入三选一")
	var offered: Array = battle.get("_play_choice_cards").duplicate()
	var self_index := -1
	for index in offered.size():
		if offered[index] == choice_card:
			self_index = index
			break
	assert(self_index >= 0, "弃牌堆只有 3 张时候选应包含往生溯回自己")

	assert(battle.resolve_play_choice(self_index), "应能选中往生溯回自己")
	assert(battle.release_aim(null, 0), "选中的往生溯回应能打出")
	assert(battle.awaiting_play_choice and not battle.awaiting_xianshi,
		"选中的往生溯回应按其真实效果再次进入三选一（而非基础抽2选1弃）")
	# 第二轮改选一张普通候选打出，收尾后应退出所有选卡等待且牌堆守恒。
	var offered_again: Array = battle.get("_play_choice_cards").duplicate()
	var seed_index := -1
	for index in offered_again.size():
		if (offered_again[index] as CardDefinition).card_id != "wangsheng":
			seed_index = index
			break
	assert(seed_index >= 0, "第二轮候选里应有普通牌可打")
	assert(battle.resolve_play_choice(seed_index) and battle.release_aim(null, 0),
		"第二轮候选应能打出")
	assert(not battle.awaiting_play_choice and not battle.awaiting_xianshi,
		"第二轮打出后应退出所有选卡等待")
	assert(_pile_total(battle) == total_before,
		"自选循环也不该让卡组变少（期望 %d，实际 %d）" % [
			total_before, _pile_total(battle)])