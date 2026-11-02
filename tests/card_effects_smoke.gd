extends SceneTree

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const DECK_EDITOR_SETTINGS := "res://data/deck_editor_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _yunlan() -> RoleDefinition:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(settings != null)
	return settings.roles[0]


func _card(card_id: String) -> CardDefinition:
	var settings := load(DECK_EDITOR_SETTINGS) as DeckEditorSettings
	assert(settings != null)
	for card in settings.cards:
		if card != null and card.card_id == card_id:
			return card
	assert(false, "缺少卡牌资源：%s" % card_id)
	return null


func _deck_for(card: CardDefinition) -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = "yunlan"
	deck.entries = []
	var entry := DeckEntryDefinition.new()
	entry.card = card
	entry.count = 1
	deck.entries.append(entry)
	return deck


func _run_test() -> void:
	var role := _yunlan()
	var cards := (load(DECK_EDITOR_SETTINGS) as DeckEditorSettings).cards
	assert(cards.size() == 12, "编辑器卡池应包含设定中的十二张云岚卡")

	var passive_deck := DeckDefinition.new()
	passive_deck.entries = []
	var passive_entry := DeckEntryDefinition.new()
	passive_entry.card = _card("qi_body_origin_flow")
	passive_entry.count = 1
	passive_deck.entries.append(passive_entry)
	var active_entry := DeckEntryDefinition.new()
	active_entry.card = _card("hand_thunder")
	active_entry.count = 2
	passive_deck.entries.append(active_entry)
	assert(passive_deck.total_count() == 2, "被动卡不能计入战斗牌堆")
	assert(passive_deck.expand() == [_card("hand_thunder"), _card("hand_thunder")])

	var wind_blade := _card("qi_spirit_wind_blade")
	var bleed_battle := Battle.new()
	assert(bleed_battle.start(
		role, PackedStringArray(["changyou"]), -1, _deck_for(wind_blade)))
	for _point in 3:
		assert(bleed_battle.extract_point())
	assert(bleed_battle.begin_aim(wind_blade))
	assert(bleed_battle.aimed_damage() == 11, "风刃注入 3 点炁应造成 11 点伤害")
	assert(bleed_battle.release_aim(null, 0))
	assert(bleed_battle.enemy_state(0).health == 14)
	assert(bleed_battle.enemy_state(0).bleed == 2, "注入 3 点应施加 2 层流血")
	bleed_battle.end_turn()
	assert(bleed_battle.enemy_state(0).health == 10, "回合结束时 2 层流血应造成 4 点伤害")
	assert(bleed_battle.enemy_state(0).bleed == 1)

	var blade := _card("qi_blade_formless")
	var multihit_battle := Battle.new()
	assert(multihit_battle.start(
		role, PackedStringArray(["changyou"]), -1, _deck_for(blade)))
	for _point in 2:
		assert(multihit_battle.extract_point())
	assert(multihit_battle.begin_aim(blade))
	assert(multihit_battle.aimed_damage() == 9, "注入 2 点应打出 3 段、每段 3 点")
	assert(multihit_battle.release_aim(null, 0))
	assert(multihit_battle.enemy_state(0).health == 16)

	var dantian := _card("qi_circulating_through_dantian")
	var dantian_battle := Battle.new()
	assert(dantian_battle.start(role, PackedStringArray(), -1, _deck_for(dantian)))
	for _point in 3:
		assert(dantian_battle.extract_point())
	assert(dantian_battle.play_card(dantian))
	assert(dantian_battle.energy == 0 and dantian_battle.pending_energy == 4,
		"出牌时应消耗 3 点炁并记录下回合获得的 4 点")
	assert(dantian_battle.extracted_points() == 0)
	dantian_battle.end_turn()
	assert(dantian_battle.energy == 5 and dantian_battle.pending_energy == 0,
		"下回合开始时应获得 4 点炁并回复 1 点常规炁")

	var breathing := _card("breathing_technique")
	var breathing_battle := Battle.new()
	assert(breathing_battle.start(role, PackedStringArray(), -1, _deck_for(breathing)))
	breathing_battle.pollution = 10
	for _point in 2:
		assert(breathing_battle.extract_point())
	assert(breathing_battle.play_card(breathing))
	assert(breathing_battle.energy == 2, "吐纳术应获得 1 点炁")
	assert(breathing_battle.pollution == 1, "吐纳术应按注入值降低污染")

	var unload := _card("neutralizing_force_unloading_power")
	var unload_battle := Battle.new()
	assert(unload_battle.start(role, PackedStringArray(), -1, _deck_for(unload)))
	assert(unload_battle.extract_point())
	assert(unload_battle.play_card(unload))
	assert(unload_battle.player_unload_percent == 25)
	var incoming_attack := EnemyCombatAction.new()
	incoming_attack.damage_per_hit = 10
	assert(unload_battle._enemy_damage_per_hit(incoming_attack) == 7,
		"卸力 25% 应将 10 点伤害向下取整为 7 点")
	var unload_effect := unload.effects[0]
	unload_battle._apply_effect(unload_effect, 1)
	assert(unload_battle.player_unload_percent == 50,
		"重复施加卸力应按百分比相加")
	assert(unload_battle._enemy_damage_per_hit(incoming_attack) == 5,
		"卸力 50% 应将 10 点伤害向下取整为 5 点")
	unload_battle.player_unload_percent = 95
	unload_battle._apply_effect(unload_effect, 1)
	assert(unload_battle.player_unload_percent == 100,
		"卸力叠加上限应为 100%")
	unload_battle.end_turn()
	assert(unload_battle.player_unload_percent == 0, "玩家回合开始时卸力应消失")

	var protection := _card("origin_flow_protection")
	var shield_battle := Battle.new()
	assert(shield_battle.start(
		role, PackedStringArray(["changyou"]), -1, _deck_for(protection)))
	assert(shield_battle.extract_point())
	assert(shield_battle.play_card(protection))
	assert(shield_battle.player_shield == 6)
	incoming_attack = EnemyCombatAction.new()
	incoming_attack.damage_per_hit = 10
	assert(not shield_battle._apply_enemy_action(shield_battle.enemy_state(0), incoming_attack))
	assert(shield_battle.player_shield == 0 and shield_battle.pollution == 4,
		"护盾应先抵挡伤害，再扣除污染")

	var calming := _card("calming_qi_focusing_spirit")
	var calming_battle := Battle.new()
	assert(calming_battle.start(role, PackedStringArray(), -1, _deck_for(calming)))
	calming_battle.player_labor = 1
	calming_battle.player_weak_turns = 2
	assert(calming_battle.extract_point())
	assert(calming_battle.play_card(calming))
	assert(calming_battle.player_labor + calming_battle.player_weak_turns == 1,
		"注入 1 点炁应从玩家负面状态中随机移除 2 层")

	var cloud_dew := _card("cloud_dew_condense_qi")
	var temporary_energy_battle := Battle.new()
	assert(temporary_energy_battle.start(
		role, PackedStringArray(), -1, _deck_for(cloud_dew)))
	for _point in 2:
		assert(temporary_energy_battle.extract_point())
	assert(temporary_energy_battle.play_card(cloud_dew))
	assert(temporary_energy_battle.energy == 7
		and temporary_energy_battle.temporary_energy == 6,
		"云露凝炁应获得基础 2 点及每注入 1 炁额外 2 点临时炁")
	temporary_energy_battle.end_turn()
	assert(temporary_energy_battle.temporary_energy == 0,
		"云露凝炁获得的临时炁应在玩家回合结束时消失")

	var attribute_buff := _card("myriad_qi_return_to_origin")
	var buff_battle := Battle.new()
	assert(buff_battle.start(role, PackedStringArray(), -1, _deck_for(attribute_buff)))
	for _point in 2:
		assert(buff_battle.extract_point())
	assert(buff_battle.play_card(attribute_buff))
	assert(buff_battle.player_attribute_buff_percent == 80,
		"万炁归元应按 20% 基础值及每注入 1 炁增加 30%")
	assert(buff_battle.damage_of(_card("hand_thunder"), 1) == 12,
		"伤害增幅应向下取整")
	buff_battle._apply_effect(_card("origin_flow_protection").effects[0], 1)
	assert(buff_battle.player_shield == 10, "护盾增幅应向下取整")
	buff_battle.end_turn()
	assert(buff_battle.player_attribute_buff_percent == 0,
		"万炁归元应在下个玩家回合开始时消失")

	print("Card effects smoke test passed.")
	quit()
