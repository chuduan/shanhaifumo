extends SceneTree

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const MAP_SETTINGS := "res://data/map_settings.tres"
const CARD := "res://data/cards/hand_thunder.tres"
const LUSHU_EVENT := "res://data/events/lushu.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _yunlan() -> RoleDefinition:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(settings != null)
	for role in settings.roles:
		if role.role_id == "yunlan":
			return role
	assert(false, "角色列表里应有云岚")
	return null


func _run_test() -> void:
	var role := _yunlan()
	var card := load(CARD) as CardDefinition
	assert(role.pollution_max == 100)
	var lushu_event := load(LUSHU_EVENT) as EventDefinition
	assert(lushu_event != null)
	var option_strength := _event_option(lushu_event, "tiger_pattern")
	var option_thorns := _event_option(lushu_event, "auspicious_guard")
	var option_skip := _event_option(lushu_event, "tiger_pattern_devour")
	var option_protection := _event_option(lushu_event, "white_head_marrow")
	var option_burn := _event_option(lushu_event, "red_tail_fire")
	assert(_event_option(lushu_event, "white_head_sign").immediate_pollution_recovery == 20)
	assert(option_strength.next_battle_strength == 1)
	assert(option_thorns.next_battle_thorns == 2)
	assert(option_skip.next_battle_strength == 3 and option_skip.next_battle_skip_player_turn)
	assert(option_protection.immediate_pollution_recovery == 10
		and option_protection.next_battle_pollution_protection_value == 75
		and option_protection.next_battle_double_opening_attacks)
	assert(option_burn.pollution_cost == 15 and option_burn.run_burn_per_hit == 1)

	var map_settings := load(MAP_SETTINGS) as MapSettings
	assert(map_settings != null)
	var level_one := map_settings.maps[0].level_buttons[1]
	assert(level_one.encounters.size() == 3, "已配置的前三个阶段")
	assert(level_one.encounters[0].enemy_ids == PackedStringArray(["changyou", "changyou"]))
	assert(level_one.encounters[1].enemy_ids == PackedStringArray(["changyou", "huaihuai"]))
	assert(level_one.encounters[2].stage_number == 3)
	assert(level_one.encounters[2].enemy_ids == PackedStringArray(["gudiao"]))

	var level_two := map_settings.maps[0].level_buttons[2]
	assert(level_two.display_name == "风岩石林")
	assert(level_two.encounters.size() == 2, "风岩石林只配置了前两个阶段")
	assert(level_two.encounters[0].enemy_ids == PackedStringArray(["danghu", "danghu"]))
	assert(level_two.encounters[1].enemy_ids == PackedStringArray(["danghu", "tuofei"]))

	var level_three := map_settings.maps[0].level_buttons[3]
	assert(level_three.display_name == "泑泽水渊")
	assert(level_three.encounters.size() == 2, "泑泽水渊只配置了前两个阶段")
	assert(level_three.encounters[0].enemy_ids == PackedStringArray(["ershu", "ershu"]))
	assert(level_three.encounters[1].enemy_ids == PackedStringArray(["ershu", "menghuai"]))

	var level_four := map_settings.maps[0].level_buttons[4]
	assert(level_four.display_name == "枯山荒谷")
	assert(level_four.encounters.size() == 3, "枯山荒谷配置了前三个阶段")
	assert(level_four.encounters[0].enemy_ids == PackedStringArray(["chou", "chou"]))
	assert(level_four.encounters[1].enemy_ids == PackedStringArray(["chou", "feiyu"]))
	assert(level_four.encounters[2].enemy_ids == PackedStringArray(["xiqu"]))

	var session := GameSession.new()
	session.select_level("mountain", level_one)
	assert(session.current_stage_number() == 1)
	assert(session.current_enemy_ids() == level_one.encounters[0].enemy_ids)
	assert(session.starting_energy_for_current_encounter(role.starting_energy) == 3,
		"每关首场战斗应使用 3 点开局炁")
	session.record_combat_result(true, 2)
	assert(session.current_stage_number() == 2, "胜利后应选择下一场已配置遭遇")
	assert(session.starting_energy_for_current_encounter(role.starting_energy) == 3,
		"后续战斗应保留 2 点并增加 1 点")
	session.record_combat_result(false, 0)
	assert(session.current_stage_number() == 2, "失败不推进遭遇")
	assert(session.carried_energy == 2, "失败不应覆盖已保留的炁")
	session.record_combat_result(true, 0)
	assert(session.current_stage_number() == 3)
	assert(session.current_enemy_ids() == PackedStringArray(["gudiao"]))
	session.record_combat_result(true, 0)
	assert(not session.has_current_encounter(),
		"第三场胜利后已耗尽配置条目，但未完成整关")
	session.clear_level()
	session.select_level("mountain", level_one)
	assert(session.starting_energy_for_current_encounter(role.starting_energy) == 3,
		"新关卡首场战斗应重新使用 3 点开局炁")
	session.free()

	var changyou_battle := Battle.new()
	assert(changyou_battle.start(role, PackedStringArray(["changyou"]), -1, TEST_DECK.thunder_deck()))
	assert(changyou_battle.enemy_state(0).health == 25)
	assert(changyou_battle.begin_aim(card))
	assert(changyou_battle.release_aim(null, 0))
	assert(changyou_battle.enemy_state(0).health == 21, "掌心雷应扣除敌人生命")
	_end_turn(changyou_battle)
	assert(changyou_battle.pollution == 8, "长右首回合应造成 8 点污染")
	_end_turn(changyou_battle)
	assert(changyou_battle.pollution == 17, "长右九段攻击应造成 9 点污染")
	assert(changyou_battle.player_weak_turns == 1, "四耳兴浪应施加虚弱")
	assert(changyou_battle.damage_of(card, 0) == 3, "虚弱应将 4 点伤害降低至 3")
	var weak_card: CardDefinition = changyou_battle.piles.hand.get_cards()[0]
	assert(changyou_battle.begin_aim(weak_card))
	assert(changyou_battle.release_aim(null, 0))
	assert(changyou_battle.enemy_state(0).health == 18, "虚弱期间出牌应造成 3 点伤害")
	_end_turn(changyou_battle)
	assert(changyou_battle.enemy_state(0).shield == 16, "蛰水应获得 16 点护盾")
	var shielded_card: CardDefinition = changyou_battle.piles.hand.get_cards()[0]
	assert(changyou_battle.begin_aim(shielded_card))
	assert(changyou_battle.release_aim(null, 0))
	assert(changyou_battle.enemy_state(0).health == 18)
	assert(changyou_battle.enemy_state(0).shield == 12, "伤害应扣除长右护盾")

	var huaihuai_battle := Battle.new()
	assert(huaihuai_battle.start(role, PackedStringArray(["huaihuai"]), -1, TEST_DECK.thunder_deck()))
	assert(huaihuai_battle.enemy_state(0).health == 30)
	assert(huaihuai_battle.player_labor == 1, "见则兴役应在战斗开始时施加 1 层劳役")
	_end_turn(huaihuai_battle)
	assert(huaihuai_battle.pollution == 16)
	assert(huaihuai_battle.player_labor == 2)
	_end_turn(huaihuai_battle)
	assert(huaihuai_battle.player_labor == 3)
	assert(huaihuai_battle.player_weak_turns == 1)
	_end_turn(huaihuai_battle)
	assert(huaihuai_battle.enemy_state(0).shield == 20)
	assert(huaihuai_battle.player_labor == 4)
	for _point in 6:
		assert(huaihuai_battle.extract_point())
	var huaihuai_card: CardDefinition = huaihuai_battle.piles.hand.get_cards()[0]
	assert(huaihuai_battle.begin_aim(huaihuai_card))
	assert(huaihuai_battle.release_aim(null, 0))
	assert(huaihuai_battle.enemy_state(0).shield == 0, "注能伤害应打破护盾")
	assert(huaihuai_battle.enemy_state(0).health == 28, "破盾后的溢出伤害应扣生命")
	_end_turn(huaihuai_battle)
	assert(huaihuai_battle.pollution == 32, "猾褢破盾后下一行动应眩晕")
	_end_turn(huaihuai_battle)
	assert(huaihuai_battle.pollution == 50, "眩晕后应使用繇兆并按劳役层数计算伤害")
	assert(huaihuai_battle.player_labor == 0, "繇兆结算后应清空全部劳役")

	var gudiao_shield_battle := Battle.new()
	assert(gudiao_shield_battle.start(role, PackedStringArray(["gudiao"]), -1, TEST_DECK.thunder_deck()))
	assert(gudiao_shield_battle.enemy_state(0).health == 50)
	assert(gudiao_shield_battle.enemy_intent_display_value(0) == "16")
	gudiao_shield_battle.player_shield = 16
	_end_turn(gudiao_shield_battle)
	assert(gudiao_shield_battle.pollution == 0)
	assert(gudiao_shield_battle.player_bleed == 0,
		"泣音完全被护盾抵挡时不施加流血")

	var gudiao_eagle_shield_battle := Battle.new()
	assert(gudiao_eagle_shield_battle.start(role, PackedStringArray(["gudiao"]), -1, TEST_DECK.thunder_deck()))
	_end_turn(gudiao_eagle_shield_battle)
	gudiao_eagle_shield_battle.player_shield = 24
	_end_turn(gudiao_eagle_shield_battle)
	assert(gudiao_eagle_shield_battle.pollution == 20,
		"玩家护盾完全抵挡雕袭后不增加污染")
	assert(gudiao_eagle_shield_battle.player_bleed == 3,
		"雕袭即使被护盾完全抵挡也固定施加 2 层流血")
	assert(gudiao_eagle_shield_battle.enemy_state(0).behavior.get_intent() == "blood_feast")

	var gudiao_battle := Battle.new()
	assert(gudiao_battle.start(role, PackedStringArray(["gudiao"]), -1, TEST_DECK.thunder_deck()))
	_end_turn(gudiao_battle)
	assert(gudiao_battle.pollution == 16)
	assert(gudiao_battle.player_bleed == 2, "泣音造成污染后施加 2 层流血")
	assert(gudiao_battle.enemy_state(0).behavior.get_intent() == "eagle_assault")
	_end_turn(gudiao_battle)
	assert(gudiao_battle.player_bleed == 3,
		"玩家回合结算减少 1 层后，雕袭固定再施加 2 层流血")
	assert(gudiao_battle.enemy_state(0).behavior.get_intent() == "blood_feast",
		"达到 3 层后立即锁定下一次行动为血食")
	gudiao_battle.enemy_state(0).health = 20
	_end_turn(gudiao_battle)
	assert(gudiao_battle.pollution == 74,
		"血食行动前玩家流血在结算阶段增加污染并减少 1 层")
	assert(gudiao_battle.player_bleed == 0, "血食结算后清空玩家流血")
	assert(gudiao_battle.enemy_state(0).health == 28,
		"血食按执行时剩余 2 层流血恢复 8 点生命")
	assert(gudiao_battle.enemy_state(0).behavior.get_intent() == "circle",
		"血食后常规循环从被打断的下一招继续")

	var gudiao_cap_battle := Battle.new()
	assert(gudiao_cap_battle.start(role, PackedStringArray(["gudiao"]), -1, TEST_DECK.thunder_deck()))
	_end_turn(gudiao_cap_battle)
	_end_turn(gudiao_cap_battle)
	gudiao_cap_battle.enemy_state(0).health = 49
	_end_turn(gudiao_cap_battle)
	assert(gudiao_cap_battle.enemy_state(0).health == 50,
		"血食恢复生命不能超过 50")

	var gudiao_circle_battle := Battle.new()
	assert(gudiao_circle_battle.start(role, PackedStringArray(["gudiao"]), -1, TEST_DECK.thunder_deck()))
	gudiao_circle_battle.player_shield = 16
	_end_turn(gudiao_circle_battle)
	_end_turn(gudiao_circle_battle)
	gudiao_circle_battle.enemy_state(0).bleed = 2
	_end_turn(gudiao_circle_battle)
	assert(gudiao_circle_battle.enemy_state(0).bleed == 0,
		"盘旋先清除 1 层流血，剩余 1 层在敌人回合结束结算")
	assert(gudiao_circle_battle.enemy_state(0).health == 48,
		"盘旋后的剩余流血按敌人回合结束规则造成 2 点伤害")
	assert(gudiao_circle_battle.enemy_state(0).behavior.get_intent() == "cry_strike",
		"盘旋后继续常规循环")

	var player_bleed_battle := Battle.new()
	assert(player_bleed_battle.start(role, PackedStringArray(["changyou"]), -1, TEST_DECK.thunder_deck()))
	player_bleed_battle.player_bleed = 4
	player_bleed_battle.pollution = 92
	_end_turn(player_bleed_battle)
	assert(player_bleed_battle.pollution == 100,
		"玩家流血按 4 层增加 8 点污染并触发失败")
	assert(player_bleed_battle.player_bleed == 3,
		"流血结算后减少 1 层，即使因此判负")
	assert(player_bleed_battle.is_defeat())

	var cleansing_battle := Battle.new()
	assert(cleansing_battle.start(role, PackedStringArray(["changyou"]), -1, TEST_DECK.thunder_deck()))
	cleansing_battle.player_bleed = 2
	var combat_rules := load("res://data/combat_rules.tres") as CombatRules
	assert(combat_rules.negative_player_status_ids.has("bleed"))
	assert(combat_rules.player_bleed_pollution_per_layer == 2)
	assert(combat_rules.enemy_bleed_damage_per_layer == 2)
	assert(cleansing_battle._remove_random_player_negative_statuses(1) == 1)
	assert(cleansing_battle.player_bleed == 1,
		"静炁凝神的随机负面状态清除池应包含玩家流血")

	var strength_battle := Battle.new()
	assert(strength_battle.start(role, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(), -1, option_strength))
	assert(strength_battle.damage_of(card, 0) == 5,
		"虎纹加身应在其他伤害修正前为每段基础伤害增加 1")
	var strength_card: CardDefinition = strength_battle.piles.hand.get_cards()[0]
	assert(strength_battle.begin_aim(strength_card))
	assert(strength_battle.release_aim(null, 0))
	assert(strength_battle.enemy_state(0).health == 20,
		"力量增益应作用于实际攻击")

	var thorns_battle := Battle.new()
	assert(thorns_battle.start(role, PackedStringArray(["changyou", "huaihuai"]), -1,
		TEST_DECK.thunder_deck(), -1, option_thorns))
	thorns_battle.enemy_state(0).health = 1
	thorns_battle.player_shield = 3
	var multi_hit_action := EnemyCombatAction.new()
	multi_hit_action.intent_name = "test_multi_hit"
	multi_hit_action.damage_per_hit = 1
	multi_hit_action.hit_count = 3
	assert(not thorns_battle._apply_enemy_action(
		thorns_battle.enemy_state(0), multi_hit_action))
	assert(thorns_battle.enemy_state(0).health == 0,
		"荆棘反伤应无视敌人护盾并击杀攻击者")
	assert(thorns_battle.player_shield == 2 and thorns_battle.pollution == 0,
		"荆棘在玩家护盾抵挡攻击段后仍反伤，且击杀后停止剩余攻击段")

	var burn_card := load("res://data/cards/qi_blade_formless.tres") as CardDefinition
	var burn_battle := Battle.new()
	assert(burn_battle.start(role, PackedStringArray(["changyou"]), -1,
		TEST_DECK.single_card_deck(burn_card), -1, null, option_burn.run_burn_per_hit))
	assert(burn_battle.extract_point())
	assert(burn_battle.begin_aim(burn_card))
	assert(burn_battle.release_aim(null, 0))
	assert(burn_battle.enemy_state(0).burn == 2,
		"赤尾引火应对多段攻击的每次命中分别施加灼烧")
	var burn_logs: Array[String] = []
	burn_battle.logged.connect(func(message: String) -> void:
		burn_logs.append(message))
	burn_battle.enemy_state(0).health = 25
	burn_battle.enemy_state(0).bleed = 1
	burn_battle.enemy_state(0).burn = 2
	burn_battle._enemy_turn_end()
	assert(burn_battle.enemy_state(0).health == 21
		and burn_battle.enemy_state(0).burn == 1,
		"敌人回合结束应先结算流血、再结算灼烧并减少 1 层")
	var bleed_log_index := -1
	var burn_log_index := -1
	for index in burn_logs.size():
		if burn_logs[index].contains("流血受到"):
			bleed_log_index = index
		if burn_logs[index].contains("灼烧受到"):
			burn_log_index = index
	assert(bleed_log_index >= 0 and burn_log_index > bleed_log_index,
		"敌人回合结束的流血结算应先于灼烧")

	var skipped_turn_battle := Battle.new()
	assert(skipped_turn_battle.start(role, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(), -1, option_skip))
	assert(skipped_turn_battle.round_number == 2
		and skipped_turn_battle.energy == role.starting_energy + role.energy_per_turn,
		"虎纹噬力应跳过第一个玩家回合后进入下一轮")
	assert(skipped_turn_battle.piles.hand.size() == role.draw_count
		and skipped_turn_battle.pollution == 8,
		"跳过回合不抽牌出牌，敌人仍应照常行动")

	var protected_battle := Battle.new()
	assert(protected_battle.start(role, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(), -1, option_protection))
	protected_battle.pollution = 92
	var opening_attack := EnemyCombatAction.new()
	opening_attack.intent_name = "test_opening_attack"
	opening_attack.damage_per_hit = 10
	assert(protected_battle._enemy_damage_after_modifiers(opening_attack) == 20,
		"白首夺髓应使下一战敌人首轮攻击段伤害翻倍")
	protected_battle._apply_enemy_action(protected_battle.enemy_state(0), opening_attack)
	assert(protected_battle.pollution == 75
		and protected_battle.event_pollution_protection_value == 0,
		"污染首次达到上限时应将污染设为 75 并消耗护佑")
	protected_battle._apply_enemy_action(protected_battle.enemy_state(0), opening_attack)
	assert(protected_battle.pollution == 95,
		"首轮攻击翻倍继续生效，但已消耗的护佑不应再次触发")
	protected_battle._apply_enemy_action(protected_battle.enemy_state(0), opening_attack)
	assert(protected_battle.is_defeat(),
		"污染护佑消耗后仍达到上限时应正常判负")

	var victory_battle := Battle.new()
	assert(victory_battle.start(role, PackedStringArray(["changyou"]), -1, TEST_DECK.thunder_deck()))
	# 掌心雷 4 点伤害，敌人残血 4 点即可被一击击杀
	victory_battle.enemy_state(0).health = 4
	assert(victory_battle.begin_aim(card))
	assert(victory_battle.release_aim(null, 0))
	assert(victory_battle.is_victory())
	assert(victory_battle.phase == Battle.Phase.FINISHED)

	var defeat_battle := Battle.new()
	assert(defeat_battle.start(role, PackedStringArray(["changyou"]), -1, TEST_DECK.thunder_deck()))
	defeat_battle.pollution = 92
	_end_turn(defeat_battle)
	assert(defeat_battle.is_defeat(), "污染达到上限应判负")

	var danghu_battle := Battle.new()
	assert(danghu_battle.start(role, PackedStringArray(["danghu"]), -1, TEST_DECK.thunder_deck()))
	assert(danghu_battle.enemy_state(0).definition.max_health == 27)
	assert(danghu_battle.enemy_state(0).behavior.get_intent() == "pheasant_peck")
	_end_turn(danghu_battle)
	assert(danghu_battle.pollution == 8, "雉啄应造成 8 点污染")
	assert(danghu_battle.enemy_state(0).behavior.get_intent() == "beard_dazzle")
	_end_turn(danghu_battle)
	assert(danghu_battle.pollution == 8, "振髯眩目不造成伤害")
	assert(danghu_battle.player_energy_depletion == 1, "眴目应在下一个玩家回合把能量枯竭压到 1")
	assert(danghu_battle.can_play_more_cards())
	assert(danghu_battle.begin_aim(card))
	assert(danghu_battle.release_aim(null, 0))
	assert(not danghu_battle.can_play_more_cards(), "眴目生效时打出 1 张牌后不能再出牌")
	_end_turn(danghu_battle)
	assert(danghu_battle.player_energy_depletion == danghu_battle.cards_per_turn(),
		"眴目只影响受影响的玩家回合")

	var tuofei_battle := Battle.new()
	assert(tuofei_battle.start(role, PackedStringArray(["tuofei"]), -1, TEST_DECK.thunder_deck()))
	assert(tuofei_battle.enemy_state(0).definition.max_health == 30)
	assert(tuofei_battle.enemy_state(0).behavior.get_intent() == "owl_shadow")
	_end_turn(tuofei_battle)
	assert(tuofei_battle.pollution == 9, "枭影掠应造成 9 点污染")
	assert(tuofei_battle.enemy_state(0).behavior.get_intent() == "human_face_cry")
	_end_turn(tuofei_battle)
	assert(tuofei_battle.pollution == 9, "人面诡鸣不造成伤害")
	assert(tuofei_battle.player_weak_turns == 2, "人面诡鸣应施加 2 回合虚弱")
	assert(tuofei_battle.enemy_state(0).behavior.get_intent() == "dormancy")
	tuofei_battle.enemy_state(0).health = 20
	_end_turn(tuofei_battle)
	assert(tuofei_battle.enemy_state(0).health == 25, "蛰伏应恢复 5 点生命")
	assert(tuofei_battle.enemy_state(0).shield == 12, "蛰伏应获得 12 点护盾")
	assert(tuofei_battle.enemy_state(0).behavior.get_intent() == "one_foot_crush",
		"蛰伏不推进意图循环")

	var ershu_battle := Battle.new()
	assert(ershu_battle.start(role, PackedStringArray(["ershu"]), -1, TEST_DECK.thunder_deck()))
	assert(ershu_battle.enemy_state(0).definition.max_health == 24)
	assert(ershu_battle.enemy_state(0).behavior.get_intent() == "tail_glide")
	_end_turn(ershu_battle)
	assert(ershu_battle.pollution == 8, "尾飞掠应造成 8 点污染")
	assert(ershu_battle.enemy_state(0).behavior.get_intent() == "dog_bark")
	_end_turn(ershu_battle)
	assert(ershu_battle.pollution == 8, "獆犬吠不造成伤害")
	assert(ershu_battle.player_weak_turns == 1, "獆犬吠应施加 1 回合虚弱")
	assert(ershu_battle.enemy_state(0).behavior.get_intent() == "tail_summon")
	_end_turn(ershu_battle)
	assert(ershu_battle.enemy_states.size() == 2, "尾召同类应召唤 1 只同类")
	assert(ershu_battle.enemy_state(1).health == 24, "召唤物与本体生命值相同")
	assert(ershu_battle.enemy_state(1).behavior.get_intent() == "tail_glide",
		"召唤物从尾飞掠重新开始自己的循环")
	assert(ershu_battle.pollution == 8, "召唤当回合召唤物不行动")
	_end_turn(ershu_battle)
	assert(ershu_battle.pollution == 28,
		"下一个敌人回合：本体尾扫 12 + 召唤物尾飞掠 8")

	var cap_battle := Battle.new()
	assert(cap_battle.start(role, PackedStringArray(["ershu"]), -1, TEST_DECK.thunder_deck()))
	assert(cap_battle.summon_enemy("ershu"))
	assert(cap_battle.summon_enemy("ershu"))
	assert(cap_battle.summon_enemy("ershu"))
	assert(cap_battle.enemy_states.size() == 4)
	assert(not cap_battle.summon_enemy("ershu"), "场上 4 只时不能再召唤")

	var menghuai_battle := Battle.new()
	assert(menghuai_battle.start(role, PackedStringArray(["menghuai"]), -1, TEST_DECK.thunder_deck()))
	assert(menghuai_battle.enemy_state(0).definition.max_health == 29)
	assert(menghuai_battle.enemy_state(0).behavior.get_intent() == "boar_charge")
	_end_turn(menghuai_battle)
	assert(menghuai_battle.pollution == 10, "貆身撞应造成 10 点污染")
	assert(menghuai_battle.enemy_state(0).behavior.get_intent() == "red_bristle")
	_end_turn(menghuai_battle)
	assert(menghuai_battle.enemy_state(0).thorns == 4, "赤豪竖应获得 4 层荆棘")
	assert(menghuai_battle.pollution == 10, "赤豪竖不造成伤害")
	assert(menghuai_battle.begin_aim(card))
	assert(menghuai_battle.release_aim(null, 0))
	assert(menghuai_battle.pollution == 14, "攻击带荆棘的孟槐应受到 4 点反伤")
	assert(menghuai_battle.enemy_state(0).health == 25, "掌心雷仍造成 4 点伤害")
	_end_turn(menghuai_battle)
	assert(menghuai_battle.enemy_state(0).thorns == 0,
		"荆棘持续到孟槐的下一个回合开始")

	var chou_battle := Battle.new()
	assert(chou_battle.start(role, PackedStringArray(["chou"]), -1, TEST_DECK.thunder_deck()))
	assert(chou_battle.enemy_state(0).definition.max_health == 32)
	assert(chou_battle.enemy_state(0).behavior.get_intent() == "baby_cry_bait")
	for i in 3:
		assert(chou_battle.begin_aim(chou_battle.piles.hand.get_cards()[0]))
		assert(chou_battle.release_aim(null, 0))
	assert(chou_battle.enemy_state(0).health == 20, "三张掌心雷共 12 点伤害")
	assert(chou_battle.enemy_state(0).strength == 2, "婴啼诱敌回合累计 10 点伤害应触发啼声伪弱")
	_end_turn(chou_battle)
	assert(chou_battle.pollution == 0, "婴啼诱敌不造成伤害")
	assert(chou_battle.enemy_state(0).behavior.get_intent() == "bull_charge")
	_end_turn(chou_battle)
	assert(chou_battle.pollution == 14, "蛮牛冲撞 12 + 啼声伪弱 2 层力量")
	assert(chou_battle.enemy_state(0).behavior.get_intent() == "gray_body_stomp")
	_end_turn(chou_battle)
	assert(chou_battle.pollution == 32, "苍身践踏 16 + 2 层力量")
	assert(chou_battle.enemy_state(0).behavior.get_intent() == "crouch_breathe")
	assert(chou_battle.begin_aim(chou_battle.piles.hand.get_cards()[0]))
	assert(chou_battle.release_aim(null, 0))
	assert(chou_battle.enemy_state(0).strength == 2, "非婴啼诱敌回合不触发啼声伪弱")

	var feiyu_battle := Battle.new()
	assert(feiyu_battle.start(role, PackedStringArray(["feiyu"]), -1, TEST_DECK.thunder_deck()))
	assert(feiyu_battle.enemy_state(0).definition.max_health == 26)
	assert(feiyu_battle.enemy_state(0).behavior.get_intent() == "fin_surge")
	for i in 2:
		assert(feiyu_battle.begin_aim(feiyu_battle.piles.hand.get_cards()[0]))
		assert(feiyu_battle.release_aim(null, 0))
	assert(feiyu_battle.enemy_state(0).behavior.attack_bonus() == 6, "每张牌为飞鱼积 3 点增伤")
	_end_turn(feiyu_battle)
	assert(feiyu_battle.pollution == 0, "振鳍出水不造成伤害")
	assert(feiyu_battle.enemy_state(0).behavior.attack_bonus() == 0,
		"非攻击行动结算后也清零赤文蓄雷")
	assert(feiyu_battle.enemy_state(0).behavior.get_intent() == "boar_charge")
	for i in 2:
		assert(feiyu_battle.begin_aim(feiyu_battle.piles.hand.get_cards()[0]))
		assert(feiyu_battle.release_aim(null, 0))
	_end_turn(feiyu_battle)
	assert(feiyu_battle.pollution == 14, "豚突 8 + 赤文蓄雷 6")
	assert(feiyu_battle.enemy_state(0).behavior.get_intent() == "dive_beneath")
	assert(feiyu_battle.begin_aim(feiyu_battle.piles.hand.get_cards()[0]))
	assert(feiyu_battle.release_aim(null, 0))
	_end_turn(feiyu_battle)
	assert(feiyu_battle.pollution == 14, "潜回水底不造成伤害")
	assert(feiyu_battle.enemy_state(0).shield == 10, "潜回水底应获得 10 点护盾")
	assert(feiyu_battle.enemy_state(0).behavior.get_intent() == "red_pattern_discharge")
	assert(feiyu_battle.begin_aim(feiyu_battle.piles.hand.get_cards()[0]))
	assert(feiyu_battle.release_aim(null, 0))
	_end_turn(feiyu_battle)
	assert(feiyu_battle.pollution == 29, "赤文放电 12 + 赤文蓄雷 3")

	var xiqu_battle := Battle.new()
	assert(xiqu_battle.start(role, PackedStringArray(["xiqu"]), -1, TEST_DECK.thunder_deck()))
	assert(xiqu_battle.enemy_state(0).definition.max_health == 54)
	assert(xiqu_battle.enemy_state(0).armor == 5, "苍身厚甲开局 5 层覆甲")
	assert(xiqu_battle.enemy_state(0).behavior.get_intent() == "baby_cry_combo")
	_end_turn(xiqu_battle)
	assert(xiqu_battle.pollution == 10, "婴啼连撞 2 段各 5 点")
	assert(xiqu_battle.enemy_state(0).shield == 5, "回合结束按覆甲层数获得 5 点护盾")
	assert(xiqu_battle.enemy_state(0).armor == 4, "获得护盾后覆甲减 1 层")
	_end_turn(xiqu_battle)
	assert(xiqu_battle.pollution == 24, "犀角冲撞 14")
	assert(xiqu_battle.enemy_state(0).shield == 4, "上次覆甲护盾到期后按 4 层覆甲重获")
	assert(xiqu_battle.enemy_state(0).armor == 3)
	_end_turn(xiqu_battle)
	assert(xiqu_battle.pollution == 42, "犀甲崩 18")
	assert(xiqu_battle.enemy_state(0).armor == 1, "犀甲崩消耗 1 层、回合结束再减 1 层")
	assert(xiqu_battle.enemy_state(0).shield == 2)
	_end_turn(xiqu_battle)
	assert(xiqu_battle.pollution == 42, "覆甲重整不造成伤害")
	assert(xiqu_battle.enemy_state(0).armor == 1, "覆甲重整恢复 1 层后回合结束再减 1 层")
	assert(xiqu_battle.enemy_state(0).behavior.get_intent() == "baby_cry_combo")
	xiqu_battle.enemy_state(0).armor = 0
	_end_turn(xiqu_battle)
	_end_turn(xiqu_battle)
	assert(xiqu_battle.enemy_state(0).behavior.get_intent() == "armor_regroup",
		"覆甲为 0 时犀甲崩改为覆甲重整")
	_end_turn(xiqu_battle)
	assert(xiqu_battle.enemy_state(0).armor == 0)

	print("Enemy combat smoke test passed.")
	quit()


## 结束出牌阶段；弃牌阶段是可选操作，测试里一律「一张都不弃」直接确认。
func _end_turn(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())


func _event_option(event: EventDefinition, option_id: String) -> EventOptionDefinition:
	for branch in event.branches:
		if branch == null:
			continue
		for option in branch.options:
			if option != null and option.option_id == option_id:
				return option
	assert(false, "鹿蜀奇遇缺少选项：%s" % option_id)
	return null
