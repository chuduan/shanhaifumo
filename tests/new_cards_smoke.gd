extends SceneTree

## 新增卡牌冒烟：聚炁蓄势（蓄势结算）与网瘾三卡（包浆 / 缓存 / 弹幕）。
## 运行：godot --headless --path . --script res://tests/new_cards_smoke.gd

const TEST_DECK := preload("res://tests/test_deck.gd")
const ROLE_SELECT_SETTINGS := preload("res://data/role_select_settings.tres")
const DECK_EDITOR_SETTINGS := preload("res://data/deck_editor_settings.tres")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var catalog := load("res://data/status_catalog.tres") as StatusCatalog
	assert(catalog != null)
	var yunlan := _role_by_id("yunlan")
	var wangyin := _role_by_id("wangyinshaonian")
	assert(yunlan != null and wangyin != null)
	_test_gather_qi_charge(yunlan, catalog)
	_test_wangyin_cards(wangyin, catalog)
	print("new_cards_smoke: test passed")
	quit()


func _test_gather_qi_charge(role: RoleDefinition, catalog: StatusCatalog) -> void:
	var card := _card_by_id("gather_qi_charge")
	assert(card != null, "卡池应包含聚炁蓄势")
	assert(card.description.contains("蓄势"), "聚炁蓄势的说明应写明蓄势")
	assert(role.required_active_card_count == 10, "聚炁蓄势只进卡池，默认十张不变")
	assert(role.deck != null and not _deck_has_card(role.deck, "gather_qi_charge"),
		"默认牌组不应加入聚炁蓄势")
	var xushi_definition := catalog.find("xushi")
	assert(xushi_definition != null, "状态表应有蓄势")

	var battle := _battle_for(role)
	battle.piles.hand.add_card(card)
	assert(battle.play_card(card), "聚炁蓄势应可直接打出并获得 2 层蓄势")
	assert(battle.stored_charge() == 2, "第一张聚炁蓄势应获得 2 层蓄势")

	# 同一张再打一次：旧 2 层先被这张牌消耗，新获得的 2 层必须保留。
	battle.piles.hand.add_card(card)
	assert(battle.play_card(card))
	assert(battle.stored_charge() == 2,
		"旧蓄势应先结算清空，新获得的蓄势不应被同一张牌再次消耗")

	# 每注入 1 点炁额外获得 2 层蓄势。
	var injected_battle := _battle_for(role)
	injected_battle.energy = 10
	injected_battle.piles.hand.add_card(card)
	assert(injected_battle.extract_point(0))
	assert(injected_battle.play_card(card))
	assert(injected_battle.stored_charge() == 4,
		"注入 1 点炁后聚炁蓄势应获得 4 层蓄势（实际 %d）" % injected_battle.stored_charge())

	# 当前蓄势应各加一次到伤害与护盾效果上。
	var amp_battle := _battle_for(role)
	amp_battle.player_status_bag.set_value("xushi", 2, 0, xushi_definition)
	var amp_card := _make_card("new_cards_amp", [
		_effect(CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES, 4),
		_effect(CardEffectDefinition.Kind.GAIN_PLAYER_SHIELD, 3),
	])
	var enemy := amp_battle.enemy_state(0)
	var enemy_health := enemy.health
	amp_battle.piles.hand.add_card(amp_card)
	assert(amp_battle.play_card(amp_card))
	assert(enemy.health == enemy_health - 6,
		"蓄势 2 应给范围伤害 4 加 2（实际损失 %d）" % (enemy_health - enemy.health))
	assert(amp_battle.player_shield == 5,
		"蓄势 2 应给护盾 3 加 2（实际 %d）" % amp_battle.player_shield)
	assert(amp_battle.stored_charge() == 0, "出牌结算后旧蓄势应清空")

	# 多段伤害应每段各加一次。
	var multi_battle := _battle_for(role)
	multi_battle.player_status_bag.set_value("xushi", 2, 0, xushi_definition)
	var multi_effect := _effect(CardEffectDefinition.Kind.DAMAGE, 1)
	multi_effect.hit_count = 2
	var multi_card := _make_card("new_cards_multi", [multi_effect], CardDefinition.Target.ENEMY)
	var multi_enemy := multi_battle.enemy_state(0)
	var multi_health := multi_enemy.health
	multi_battle.piles.hand.add_card(multi_card)
	assert(multi_battle.begin_aim(multi_card))
	assert(multi_battle.release_aim(null, 0))
	assert(multi_enemy.health == multi_health - 6,
		"两段各 1 点伤害应各加 2，合计造成 6 点（实际 %d）" % (multi_health - multi_enemy.health))
	assert(multi_battle.stored_charge() == 0)

	# 非伤害 / 护盾效果不享受蓄势，但旧蓄势仍会在出牌时清空。
	var utility_battle := _battle_for(role)
	utility_battle.energy = 10
	utility_battle.player_status_bag.set_value("xushi", 2, 0, xushi_definition)
	var energy_card := _make_card("new_cards_gain_energy", [
		_effect(CardEffectDefinition.Kind.GAIN_ENERGY, 1),
	])
	utility_battle.piles.hand.add_card(energy_card)
	assert(utility_battle.play_card(energy_card))
	assert(utility_battle.energy == 11, "蓄势不应增加到非伤害 / 护盾的获得能量效果")
	assert(utility_battle.stored_charge() == 0, "非伤害 / 护盾牌也应消耗并清空蓄势")


func _test_wangyin_cards(role: RoleDefinition, catalog: StatusCatalog) -> void:
	var cards := [
		load("res://data/cards/wangyin_lvxin_huitian.tres") as CardDefinition,
		load("res://data/cards/wangyin_huancun_qingdao.tres") as CardDefinition,
		load("res://data/cards/wangyin_danmu_chuwu.tres") as CardDefinition,
	]
	var expected_ids := [
		"wangyin_lvxin_huitian", "wangyin_huancun_qingdao", "wangyin_danmu_chuwu",
	]
	assert(role.deck_options.size() == 3)
	for index in cards.size():
		var card := cards[index] as CardDefinition
		assert(card != null and card.card_id == expected_ids[index])
		assert(card.get("requires_pollution") == true,
			"%s 应要求污染值大于 0 才能使用" % card.card_id)
		assert(role.deck_options[index].total_count() == 13,
			"网瘾第 %d 套牌组应为 13 张" % (index + 1))
		assert(_deck_has_card(role.deck_options[index], card.card_id),
			"网瘾第 %d 套牌组应包含 %s" % [index + 1, card.card_id])
		var blocked := _wangyin_battle(role, index)
		blocked.pollution = 0
		blocked.piles.hand.add_card(card)
		assert(not blocked.can_play_card(card), "污染值为 0 时 %s 不能使用" % card.card_id)

	# 滤芯回田：污染 7 → 清空，溢出 5 使种子本回合 +1，获得 1 层包浆。
	var lvxin_battle := _wangyin_battle(role, 0)
	lvxin_battle.pollution = 7
	lvxin_battle.piles.hand.add_card(cards[0])
	var baojang_before := int(lvxin_battle.get("_wy_baojang"))
	assert(lvxin_battle.play_card(cards[0]))
	assert(lvxin_battle.pollution == 0)
	assert(lvxin_battle.energy == 90, "滤芯回田支付 10 电后应剩 90")
	assert(int(lvxin_battle.get("_wy_seed_bonus_this_turn")) == 1)
	assert(int(lvxin_battle.get("_wy_baojang")) == baojang_before + 1)
	assert(lvxin_battle.player_status_bag.value_of("baojang") == baojang_before + 1,
		"包浆状态应与内部层数同步")

	# 溢出 11 点：每 3 点 +1，上限 +2。
	var overflow_battle := _wangyin_battle(role, 0)
	overflow_battle.pollution = 1
	overflow_battle.piles.hand.add_card(cards[0])
	assert(overflow_battle.play_card(cards[0]))
	assert(int(overflow_battle.get("_wy_seed_bonus_this_turn")) == 2,
		"污染 1 时清空溢出 11 点，种子伤害加成应封顶 +2")

	# 每回合通过此卡最多获得 1 层包浆。
	var lvxin_cap_battle := _wangyin_battle(role, 0)
	lvxin_cap_battle.set("_wy_lvxin_baojang_this_turn", true)
	var cap_before := int(lvxin_cap_battle.get("_wy_baojang"))
	lvxin_cap_battle.piles.hand.add_card(cards[0])
	assert(lvxin_cap_battle.play_card(cards[0]))
	assert(int(lvxin_cap_battle.get("_wy_baojang")) == cap_before,
		"同一回合第二次通过滤芯回田不应再获得包浆")

	# 息壤种：没有灼烧也应在敌方回合结束造成基础 1 + 本回合种子的加成。
	lvxin_battle.enemy_state(0).burn = 0
	lvxin_battle.enemy_state(0).status_bag.set_value("xirang", 1, 0, catalog.find("xirang"))
	var seed_enemy := lvxin_battle.enemy_state(0)
	var seed_health := seed_enemy.health
	lvxin_battle._enemy_turn_end()
	assert(seed_enemy.health == seed_health - 2,
		"无灼烧的息壤种应造成 1 + 加成 1 = 2 点伤害（实际 %d）" %
			(seed_health - seed_enemy.health))

	# 缓存清道：支付 20 电（25 电才换 1 层缓存）；清空污染返还 9 电并抽 1。
	var cache_battle := _wangyin_battle(role, 1)
	cache_battle.piles.hand.add_card(cards[1])
	var draw_before := cache_battle.piles.draw_pile.size()
	assert(cache_battle.play_card(cards[1]))
	assert(cache_battle.pollution == 0)
	assert(cache_battle.energy == 89, "支付 20 电后返还 9，应剩 89（实际 %d）" % cache_battle.energy)
	assert(int(cache_battle.get("_wy_cache")) == 0, "20 电不足 25 电，不应触发缓存")
	assert(cache_battle.wangyin_cache_progress() == 20, "应累计到 20/25 电")
	assert(cache_battle.piles.draw_pile.size() == draw_before - 1,
		"清空污染后应抽 1 张")

	var cache_cap_battle := _wangyin_battle(role, 1)
	cache_cap_battle.set("_wy_spent_accum", 5)
	cache_cap_battle.set("_wy_cache_gained_this_turn", 2)
	cache_cap_battle.set("_wy_cache", 0)
	cache_cap_battle.piles.hand.add_card(cards[1])
	assert(cache_cap_battle.play_card(cards[1]))
	assert(int(cache_cap_battle.get("_wy_cache")) == 0,
		"单回合已获得 2 层缓存后，再支付不应增加缓存")

	# 弹幕除污：清空时先获得 3 护盾；已有 3 弹幕再加 1，满 4 清空并回 20 电 + 5 护盾。
	var barrage_battle := _wangyin_battle(role, 2)
	barrage_battle.set("_wy_barrage", 3)
	barrage_battle.piles.hand.add_card(cards[2])
	assert(barrage_battle.play_card(cards[2]))
	assert(barrage_battle.pollution == 0)
	assert(int(barrage_battle.get("_wy_barrage")) == 0, "满 4 点弹幕应清空")
	assert(barrage_battle.energy == 100,
		"支付 15 电后满弹幕回 20 电，应封顶到 100（实际 %d）" % barrage_battle.energy)
	assert(barrage_battle.player_shield == 8,
		"弹幕除污 3 护盾 + 满弹幕 5 护盾应共 8（实际 %d）" % barrage_battle.player_shield)


func _role_by_id(role_id: String) -> RoleDefinition:
	for role in ROLE_SELECT_SETTINGS.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _card_by_id(card_id: String) -> CardDefinition:
	for card in DECK_EDITOR_SETTINGS.cards:
		if card != null and card.card_id == card_id:
			return card
	return null


func _deck_has_card(deck: DeckDefinition, card_id: String) -> bool:
	if deck == null:
		return false
	for entry in deck.entries:
		if entry != null and entry.card != null and entry.card.card_id == card_id:
			return true
	return deck.passive_card != null and deck.passive_card.card_id == card_id


func _battle_for(role: RoleDefinition) -> Battle:
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1, TEST_DECK.thunder_deck(1)))
	return battle


func _wangyin_battle(role: RoleDefinition, deck_index: int) -> Battle:
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1,
		role.deck_options[deck_index]))
	battle.energy = 100
	battle.secondary_energy = 0
	battle.pollution = 5
	return battle


func _make_card(card_id: String, effects: Array,
		target: CardDefinition.Target = CardDefinition.Target.NONE) -> CardDefinition:
	var card := CardDefinition.new()
	card.card_id = card_id
	card.role_id = "yunlan"
	card.display_name = card_id
	card.target = target
	card.effects.assign(effects)
	return card


func _effect(kind: CardEffectDefinition.Kind, amount: int) -> CardEffectDefinition:
	var effect := CardEffectDefinition.new()
	effect.kind = kind
	effect.amount = amount
	return effect
