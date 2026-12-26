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
	assert(cards.size() == 72, "编辑器卡池应包含四个角色的全部卡牌")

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
	_end_turn(bleed_battle)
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
	_end_turn(dantian_battle)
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
	assert(breathing_battle.pollution == 4, "吐纳术应按注入值降低污染")

	var unload := _card("neutralizing_force_unloading_power")
	var unload_battle := Battle.new()
	assert(unload_battle.start(role, PackedStringArray(), -1, _deck_for(unload)))
	assert(unload_battle.extract_point())
	assert(unload_battle.play_card(unload))
	assert(unload_battle.player_damage_reduction_percent == 18)
	var incoming_attack := EnemyCombatAction.new()
	incoming_attack.damage_per_hit = 10
	assert(unload_battle._enemy_damage_per_hit(incoming_attack) == 8,
		"伤害减免 18% 应将 10 点伤害向下取整为 8 点")
	var unload_effect := unload.effects[0]
	unload_battle._apply_effect(unload_effect, 1)
	assert(unload_battle.player_damage_reduction_percent == 36,
		"重复施加伤害减免应按百分比相加")
	assert(unload_battle._enemy_damage_per_hit(incoming_attack) == 6,
		"伤害减免 36% 应将 10 点伤害向下取整为 6 点")
	unload_battle.player_damage_reduction_percent = 95
	unload_battle._apply_effect(unload_effect, 1)
	assert(unload_battle.player_damage_reduction_percent == 100,
		"伤害减免叠加上限应为 100%")
	_end_turn(unload_battle)
	assert(unload_battle.player_damage_reduction_percent == 0, "玩家回合开始时伤害减免应消失")

	var protection := _card("origin_flow_protection")
	var shield_battle := Battle.new()
	assert(shield_battle.start(
		role, PackedStringArray(["changyou"]), -1, _deck_for(protection)))
	assert(shield_battle.extract_point())
	assert(shield_battle.play_card(protection))
	assert(shield_battle.player_shield == 5)
	incoming_attack = EnemyCombatAction.new()
	incoming_attack.damage_per_hit = 10
	assert(not shield_battle._apply_enemy_action(shield_battle.enemy_state(0), incoming_attack))
	assert(shield_battle.player_shield == 0 and shield_battle.pollution == 5,
		"护盾应先抵挡伤害，再扣除污染")

	var calming := _card("calming_qi_focusing_spirit")
	var calming_battle := Battle.new()
	assert(calming_battle.start(role, PackedStringArray(), -1, _deck_for(calming)))
	calming_battle.player_labor = 1
	calming_battle.player_weak_turns = 2
	assert(calming_battle.extract_point())
	assert(calming_battle.play_card(calming))
	assert(calming_battle.player_labor + calming_battle.player_weak_turns == 2,
		"注入 1 点炁应从玩家负面状态中随机移除 1 层")

	var cloud_dew := _card("cloud_dew_condense_qi")
	var temporary_energy_battle := Battle.new()
	assert(temporary_energy_battle.start(
		role, PackedStringArray(), -1, _deck_for(cloud_dew)))
	for _point in 2:
		assert(temporary_energy_battle.extract_point())
	assert(temporary_energy_battle.play_card(cloud_dew))
	assert(temporary_energy_battle.energy == 5
		and temporary_energy_battle.temporary_energy == 4,
		"云露凝炁应获得基础 1 点及每注入 2 点炁额外 3 点临时炁")
	_end_turn(temporary_energy_battle)
	assert(temporary_energy_battle.temporary_energy == 0,
		"云露凝炁获得的临时炁应在玩家回合结束时消失")

	var attribute_buff := _card("myriad_qi_return_to_origin")
	var buff_battle := Battle.new()
	assert(buff_battle.start(role, PackedStringArray(), -1, _deck_for(attribute_buff)))
	for _point in 2:
		assert(buff_battle.extract_point())
	assert(buff_battle.play_card(attribute_buff))
	assert(buff_battle.player_attribute_buff_percent == 40,
		"万炁归元应按 20% 基础值及每注入 1 炁增加 10%")
	assert(buff_battle.damage_of(_card("hand_thunder"), 1) == 9,
		"伤害增幅应向下取整")
	buff_battle._apply_effect(_card("origin_flow_protection").effects[0], 1)
	assert(buff_battle.player_shield == 7, "护盾增幅应向下取整")
	_end_turn(buff_battle)
	assert(buff_battle.player_attribute_buff_percent == 0,
		"万炁归元应在下个玩家回合开始时消失")

	# ---- 非被动卡也要"拿起 → 再单击释放"（决策 #93） ----
	var breathing_card := _card("breathing_technique")
	assert(not breathing_card.needs_target(), "吐纳术不需要指定目标")
	var lift_battle := Battle.new()
	assert(lift_battle.start(role, PackedStringArray(), -1, _deck_for(breathing_card)))
	var pollution_before := lift_battle.pollution
	lift_battle.pollution = 10
	pollution_before = lift_battle.pollution
	assert(lift_battle.piles.hand.has_card(breathing_card))
	assert(lift_battle.begin_aim(breathing_card), "不需要目标的卡也应能被拿起")
	assert(lift_battle.aimed_card() == breathing_card)
	assert(not lift_battle.aimed_card_needs_target(), "拿起后应知道它不需要目标")
	assert(lift_battle.piles.hand.has_card(breathing_card), "拿起时牌仍在手牌里（四堆守恒）")
	assert(lift_battle.pollution == pollution_before, "只是拿起，不该结算效果")
	assert(lift_battle.release_aim(), "不需要目标的卡应在再单击时释放")
	assert(lift_battle.aimed_card() == null)
	assert(not lift_battle.piles.hand.has_card(breathing_card), "释放后应离开手牌")
	assert(lift_battle.pollution < pollution_before, "释放后才结算吐纳术的降污染")

	# 有目标的卡仍然必须给存活敌人
	var target_card := _card("hand_thunder")
	var target_battle := Battle.new()
	assert(target_battle.start(role, PackedStringArray(["changyou"]), -1, _deck_for(target_card)))
	assert(target_battle.begin_aim(target_card))
	assert(target_battle.aimed_card_needs_target())
	assert(not target_battle.release_aim(null, -1), "有目标的卡不指定敌人时不该能释放")
	assert(target_battle.aimed_card() == target_card, "释放失败应保持拿起状态")

	# ---- 被动卡「炁体源流」（决策 #94） ----
	var origin_flow := _card("qi_body_origin_flow")
	var origin_flow_deck := _deck_for(_card("hand_thunder"))
	origin_flow_deck.passive_card = origin_flow
	var flow_battle := Battle.new()
	assert(flow_battle.start(role, PackedStringArray(["changyou"]), -1, origin_flow_deck))
	assert(flow_battle.has_passive_card(Battle.PASSIVE_QI_BODY_ORIGIN_FLOW),
		"装配了炁体源流就应生效")
	assert(flow_battle.energy == 3, "云岚开局 3 点炁")
	# 开局回合开始就拿过炁，所以已经按 3 点算好并锁定：都还不够门槛
	assert(flow_battle.passive_damage_reduction() == 0, "3 点炁不够 4 点，不减伤")
	assert(flow_battle.passive_damage_bonus() == 0, "3 点炁不够 5 点，不加伤")

	# **回合内改炁不重算**（决策 #96）：值在玩家回合开始时锁定
	flow_battle.energy = 8
	assert(flow_battle.passive_damage_reduction() == 0,
		"回合内改炁不该重算减伤（应在回合开始时锁定）")
	assert(flow_battle.passive_damage_bonus() == 0, "同理，增伤也不该回合内重算")
	assert(flow_battle.damage_of(target_card, 0) == 4, "锁定后仍是掌心雷基础 4 点")

	# 按回合开始时的炁重算（测试里直接调用这个内部入口，模拟"下一个回合开始"）
	flow_battle._refresh_passive_qi_snapshot()
	assert(flow_battle.passive_damage_reduction() == 1, "8 点炁应减伤 1 点（每 5 点 1 点）")
	assert(flow_battle.passive_damage_bonus() == 1, "8 点炁应加伤 1 点（每 6 点 1 点）")
	assert(flow_battle.damage_of(target_card, 0) == 5, "掌心雷 4 点 + 炁体源流 1 点")

	# 锁定后即使把炁花掉，本回合的加成仍然保留
	flow_battle.energy = 0
	assert(flow_battle.passive_damage_bonus() == 1,
		"本回合已锁定的增伤不该因为花掉炁而消失")
	assert(flow_battle.passive_damage_reduction() == 1, "减伤同理")
	flow_battle.energy = 8
	# 减伤作用在敌人每一段伤害上
	var changyou_state := flow_battle.enemy_state(0)
	changyou_state.behavior.prepare_enemy_intent(1)
	var lament := changyou_state.definition.action_for("lament")
	assert(lament != null)
	var base_hit := flow_battle._enemy_damage_per_hit(lament)
	var pollution_before_hit := flow_battle.pollution
	flow_battle._apply_enemy_action(changyou_state, lament)
	assert(flow_battle.pollution - pollution_before_hit
		== maxi(base_hit - flow_battle.passive_damage_reduction(), 0),
		"炁体源流的减伤应在敌人每段伤害上生效")

	# 真实回合流转：第 2 轮回合开始时按"当时拿到的炁"重算一次
	var turn_battle := Battle.new()
	assert(turn_battle.start(role, PackedStringArray(["changyou"]), -1, origin_flow_deck))
	assert(turn_battle.energy == 3 and turn_battle.passive_damage_reduction() == 0)
	turn_battle.energy = 5
	_end_turn(turn_battle)
	assert(turn_battle.round_number == 2, "结束回合应进入第 2 轮")
	assert(turn_battle.energy == 6, "第 2 轮回复 1 点炁（实际 %d）" % turn_battle.energy)
	assert(turn_battle.passive_damage_reduction() == 1,
		"第 2 轮拿到 6 点炁后应在回合开始重算为减伤 1 点（实际 %d）"
		% turn_battle.passive_damage_reduction())
	assert(turn_battle.passive_damage_bonus() == 1, "6 点炁达到门槛，加伤 1 点")

	# ---- 被动卡「煞炁五劫」（决策 #94） ----
	var calamities := _card("five_calamities_of_malignant_qi")
	var calamity_deck := DeckDefinition.new()
	calamity_deck.deck_id = "yunlan"
	calamity_deck.entries = []
	var thunder_entry := DeckEntryDefinition.new()
	thunder_entry.card = _card("hand_thunder")
	thunder_entry.count = 2
	calamity_deck.entries.append(thunder_entry)
	calamity_deck.passive_card = calamities
	var calamity_battle := Battle.new()
	# 用血厚的蛊雕当靶子，免得触发额外伤害前就被打死、血量被夹到 0
	assert(calamity_battle.start(role, PackedStringArray(["gudiao"]), -1, calamity_deck))
	assert(calamity_battle.has_passive_card(Battle.PASSIVE_FIVE_CALAMITIES))
	assert(calamity_battle.passive_calamity_progress() == 0, "开局还没有积累")
	var calamity_target := calamity_battle.enemy_state(0)
	var thunder := _card("hand_thunder")
	calamity_battle.energy = 6

	# 先只注入 3 点：进度 3，不触发打击
	var health_before := calamity_target.health
	for _point in 4:
		assert(calamity_battle.extract_point())
	assert(calamity_battle.begin_aim(thunder))
	assert(calamity_battle.release_aim(null, 0))
	assert(calamity_battle.passive_calamity_progress() == 4, "用掉 4 点炁应积累 4 层进度")
	assert(health_before - calamity_target.health == calamity_battle.damage_of(thunder, 4),
		"未满 6 点炁时不该触发煞炁五劫")

	# 再注入 2 点：累计 6 点，触发一次 4 点打击并清空进度
	var second_thunder := calamity_battle.piles.hand.get_cards()[0]
	health_before = calamity_target.health
	for _point in 2:
		assert(calamity_battle.extract_point())
	assert(calamity_battle.begin_aim(second_thunder))
	assert(calamity_battle.release_aim(null, 0))
	assert(calamity_battle.passive_calamity_progress() == 0,
		"累计用满 6 点炁后进度应清空")
	assert(health_before - calamity_target.health
		== calamity_battle.damage_of(second_thunder, 2) + 4,
		"煞炁五劫应额外造成 4 点伤害（实际掉 %d）" % (
			health_before - calamity_target.health))

	print("Card effects smoke test passed.")
	quit()


## 结束出牌阶段；弃牌阶段是可选操作，测试里一律「一张都不弃」直接确认。
func _end_turn(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())
