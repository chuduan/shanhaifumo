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
	var level_one := map_settings.maps[0].level_buttons[0]
	assert(level_one.encounters.size() == 4, "青丘密林配置了阶段 1–3 与阶段 5 的九尾狐")
	assert(level_one.encounters[0].enemy_ids == PackedStringArray(["changyou", "changyou"]))
	assert(level_one.encounters[1].enemy_ids == PackedStringArray(["changyou", "huaihuai"]))
	assert(level_one.encounters[2].stage_number == 3)
	assert(level_one.encounters[2].enemy_ids == PackedStringArray(["gudiao"]))
	assert(level_one.encounters[3].stage_number == 5)
	assert(level_one.encounters[3].enemy_ids == PackedStringArray(["jiuweihu"]))

	var level_two := map_settings.maps[0].level_buttons[1]
	assert(level_two.display_name == "龙隐竹林")
	assert(level_two.encounters.size() == 4, "龙隐竹林配置了阶段 1–3 与阶段 5 的蜚")
	assert(level_two.encounters[0].enemy_ids == PackedStringArray(["xieju", "xieju"]))
	assert(level_two.encounters[1].enemy_ids == PackedStringArray(["xieju", "tiaorong"]))
	assert(level_two.encounters[2].stage_number == 3)
	assert(level_two.encounters[2].enemy_ids == PackedStringArray(["zhuru"]))
	assert(level_two.encounters[3].stage_number == 5)
	assert(level_two.encounters[3].enemy_ids == PackedStringArray(["fei"]))

	var level_three := map_settings.maps[0].level_buttons[2]
	assert(level_three.display_name == "枯山荒谷")
	assert(level_three.encounters.size() == 4, "枯山荒谷配置了阶段 1–3 与阶段 5 的马腹")
	assert(level_three.encounters[0].enemy_ids == PackedStringArray(["sanzubie", "sanzubie"]))
	assert(level_three.encounters[1].enemy_ids == PackedStringArray(["sanzubie", "feiyu"]))
	assert(level_three.encounters[2].stage_number == 3)
	assert(level_three.encounters[2].enemy_ids == PackedStringArray(["xiqu"]))
	assert(level_three.encounters[3].stage_number == 5)
	assert(level_three.encounters[3].enemy_ids == PackedStringArray(["mafu"]))

	var level_four := map_settings.maps[0].level_buttons[3]
	assert(level_four.display_name == "风岩石林")
	assert(level_four.encounters.size() == 4, "风岩石林配置了阶段 1–3 与阶段 5 的鼓与钦䲹")
	assert(level_four.encounters[0].enemy_ids == PackedStringArray(["danghu", "danghu"]))
	assert(level_four.encounters[1].enemy_ids == PackedStringArray(["danghu", "fuxi"]))
	assert(level_four.encounters[2].enemy_ids == PackedStringArray(["zheng"]))
	assert(level_four.encounters[3].stage_number == 5)
	assert(level_four.encounters[3].enemy_ids == PackedStringArray(["gu", "qinpei"]))

	var level_five := map_settings.maps[0].level_buttons[4]
	assert(level_five.display_name == "泑泽水渊")
	assert(level_five.encounters.size() == 4, "泑泽水渊配置了阶段 1–3 与阶段 5 的诸怀")
	assert(level_five.encounters[0].enemy_ids == PackedStringArray(["ershu", "ershu"]))
	assert(level_five.encounters[1].enemy_ids == PackedStringArray(["ershu", "menghuai"]))
	assert(level_five.encounters[2].stage_number == 3)
	assert(level_five.encounters[2].enemy_ids == PackedStringArray(["shanhui"]))
	assert(level_five.encounters[3].stage_number == 5)
	assert(level_five.encounters[3].enemy_ids == PackedStringArray([
		"zhuhuai", "zhuhuai_horn", "zhuhuai_eye", "zhuhuai_ear",
	]))

	# 钟山极境属于海经（海经第一关），编号仍是 5，所以背景贴图继续用 level5_*。
	var level_six := map_settings.maps[1].level_buttons[0]
	assert(map_settings.maps[0].level_buttons.size() == 5, "山经只有 0–4 五关")
	assert(level_six.display_name == "钟山极境")
	assert(level_six.encounters.size() == 4, "钟山极境配置了前三个阶段与终章烛龙")
	assert(level_six.encounters[0].enemy_ids == PackedStringArray(["tianquan", "tianquan"]))
	assert(level_six.encounters[1].enemy_ids == PackedStringArray(["tianquan", "xuanshe"]))
	assert(level_six.encounters[2].stage_number == 3)
	assert(level_six.encounters[2].enemy_ids == PackedStringArray(["xiangyao"]))
	assert(level_six.encounters[3].stage_number == 5)
	assert(level_six.encounters[3].enemy_ids == PackedStringArray(["zhulong"]))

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
	assert(session.current_stage_number() == 5,
		"第三场胜利后跳过阶段 4 的奇遇，直接排到阶段 5 的九尾狐")
	assert(session.current_enemy_ids() == PackedStringArray(["jiuweihu"]))
	session.record_combat_result(true, 0)
	assert(not session.has_current_encounter(),
		"阶段 5 胜利后已耗尽配置条目，整关结束")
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
	assert(chou_battle.enemy_state(0).status_bag.value_of("tisheng_weiruo") == 12,
		"啼声伪弱：本回合累计 12 点实际伤害")
	_end_turn(chou_battle)
	assert(chou_battle.enemy_state(0).strength == 2,
		"玩家回合结束时按 [12/10]*2 获得 2 层力量")
	assert(chou_battle.enemy_state(0).status_bag.value_of("tisheng_weiruo") == 0,
		"结算后啼声伪弱清空")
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
	assert(feiyu_battle.enemy_state(0).temporary_strength == 6,
		"蓄雷：两张牌共为飞鱼积 6 点临时力量")
	assert(feiyu_battle.enemy_state(0).status_bag.value_of("xulei") == 3,
		"蓄雷状态本身为 3（每张牌获得的临时力量）")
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

	var shanhui_battle := Battle.new()
	assert(shanhui_battle.start(role, PackedStringArray(["shanhui"]), -1, TEST_DECK.thunder_deck()))
	assert(shanhui_battle.enemy_state(0).definition.max_health == 50)
	assert(shanhui_battle.wind_pressure == 0, "开局为微风")
	assert(shanhui_battle.enemy_state(0).behavior.get_intent() == "wind_gather")
	_end_turn(shanhui_battle)
	assert(shanhui_battle.pollution == 0, "扬风蓄势不造成伤害")
	assert(shanhui_battle.wind_pressure == 1, "扬风蓄势切到劲风")
	assert(shanhui_battle.enemy_state(0).strength == 2, "扬风蓄势获得 2 层力量")
	assert(shanhui_battle._player_damage_after_modifiers(10) == 8, "劲风下玩家伤害降低 20%")
	var shield_before := shanhui_battle.player_shield
	shanhui_battle._gain_player_shield(10)
	assert(shanhui_battle.player_shield - shield_before == 12, "劲风下玩家护盾提高 20%")
	shanhui_battle.player_shield = 0
	assert(shanhui_battle.enemy_state(0).behavior.get_intent() == "stone_volley")
	_end_turn(shanhui_battle)
	assert(shanhui_battle.pollution == 24, "善投连掷 3 段，每段 6 + 2 层力量")
	assert(shanhui_battle.wind_pressure == 1, "善投连掷维持劲风")
	assert(shanhui_battle.enemy_state(0).behavior.get_intent() == "grin_hurl")
	_end_turn(shanhui_battle)
	assert(shanhui_battle.pollution == 44, "笑面重投 18 + 2 层力量")
	assert(shanhui_battle.wind_pressure == 2, "笑面重投切到狂风")
	assert(shanhui_battle._player_damage_after_modifiers(10) == 7, "狂风下玩家伤害降低 35%")
	assert(shanhui_battle.enemy_state(0).behavior.get_intent() == "wind_lull")
	_end_turn(shanhui_battle)
	assert(shanhui_battle.wind_pressure == 0, "风歇切回微风")
	assert(shanhui_battle.enemy_state(0).health == 50, "满血时风歇不溢出")
	assert(shanhui_battle.enemy_state(0).behavior.get_intent() == "wind_gather")

	var shanhui_death := Battle.new()
	assert(shanhui_death.start(role, PackedStringArray(["shanhui"]), -1, TEST_DECK.thunder_deck()))
	_end_turn(shanhui_death)
	assert(shanhui_death.wind_pressure == 1)
	shanhui_death._damage_enemy(0, 999)
	assert(not shanhui_death.enemy_state(0).is_alive())
	assert(shanhui_death.wind_pressure == 0, "山挥死亡后风压消散")

	# 猲狙：豚鸣蓄势攒力量，玩家实际受伤时被动再 +1
	var xieju_battle := Battle.new()
	assert(xieju_battle.start(role, PackedStringArray(["xieju"]), -1, TEST_DECK.thunder_deck()))
	assert(xieju_battle.enemy_state(0).definition.max_health == 28)
	assert(xieju_battle.enemy_state(0).behavior.get_intent() == "pig_bellow")
	_end_turn(xieju_battle)
	assert(xieju_battle.pollution == 0, "豚鸣蓄势不造成伤害")
	assert(xieju_battle.enemy_state(0).strength == 4, "豚鸣蓄势获得 4 层力量")
	assert(xieju_battle.enemy_state(0).behavior.get_intent() == "wolf_pounce")
	_end_turn(xieju_battle)
	assert(xieju_battle.pollution == 13, "狼扑 9 + 4 层力量")
	assert(xieju_battle.enemy_state(0).strength == 5, "玩家受到实际伤害后嗜血追腥 +1 力量")
	assert(xieju_battle.enemy_state(0).behavior.get_intent() == "red_head_bite")
	_end_turn(xieju_battle)
	assert(xieju_battle.pollution == 32, "赤首撕咬 14 + 5 层力量")
	assert(xieju_battle.enemy_state(0).strength == 6)
	_end_turn(xieju_battle)
	assert(xieju_battle.enemy_state(0).shield == 12, "鼠目潜伺获得 12 点护盾")
	assert(xieju_battle.enemy_state(0).strength == 6, "没有受伤就不加力量")

	# 䖺䗤：见则大旱每玩家回合开始 +1 层旱兆，旱兆优先抵消降污
	var tiaorong_battle := Battle.new()
	assert(tiaorong_battle.start(role, PackedStringArray(["tiaorong"]), -1, TEST_DECK.thunder_deck()))
	assert(tiaorong_battle.enemy_state(0).definition.max_health == 36)
	assert(tiaorong_battle.player_drought == 1, "第一回合开始就被施加 1 层旱兆")
	assert(tiaorong_battle.enemy_state(0).behavior.get_intent() == "wing_glimmer")
	_end_turn(tiaorong_battle)
	assert(tiaorong_battle.pollution == 0, "振翼洒光不造成伤害")
	assert(tiaorong_battle.enemy_state(0).shield == 14)
	assert(tiaorong_battle.player_drought == 2, "下个玩家回合开始再 +1 层旱兆")
	assert(tiaorong_battle.enemy_state(0).behavior.get_intent() == "yellow_serpent_bite")
	_end_turn(tiaorong_battle)
	assert(tiaorong_battle.pollution == 11, "黄蛇啮噬 11 点伤害")
	assert(tiaorong_battle.player_drought == 4, "啮噬 +1 层，下回合开始再 +1 层")
	tiaorong_battle.pollution = 10
	tiaorong_battle.player_drought = 4
	var reduced := tiaorong_battle._reduce_pollution(6)
	assert(reduced == 2, "旱兆先吃掉 4 点降污，实际降污 2 点")
	assert(tiaorong_battle.player_drought == 0)
	assert(tiaorong_battle.pollution == 8)
	tiaorong_battle.player_drought = 3
	tiaorong_battle._damage_enemy(0, 999)
	assert(tiaorong_battle.player_drought == 0, "䖺䗤倒下后旱兆消散")

	# 朱獳：自詨按玩家上回合是否被恐惧二选一，恐鸣施加恐惧
	var zhuru_battle := Battle.new()
	assert(zhuru_battle.start(role, PackedStringArray(["zhuru"]), -1, TEST_DECK.thunder_deck()))
	assert(zhuru_battle.enemy_state(0).definition.max_health == 46)
	assert(zhuru_battle.enemy_state(0).behavior.get_intent() == "self_call")
	_end_turn(zhuru_battle)
	assert(zhuru_battle.pollution == 0, "自詨呼名不造成伤害")
	assert(zhuru_battle.enemy_state(0).strength == 2,
		"自詨被动 +1 层力量，呼名本身再 +1 层")
	assert(zhuru_battle.enemy_state(0).behavior.get_intent() == "fox_pounce")
	_end_turn(zhuru_battle)
	assert(zhuru_battle.pollution == 15, "狐扑 12 + 3 层力量（每次行动开始被动都 +1）")
	assert(zhuru_battle.enemy_state(0).behavior.get_intent() == "fish_wing_guard")
	_end_turn(zhuru_battle)
	assert(zhuru_battle.enemy_state(0).shield == 16, "鱼翼蔽身获得 16 点护盾")
	assert(zhuru_battle.enemy_state(0).strength == 4)
	assert(zhuru_battle.enemy_state(0).behavior.get_intent() == "fear_screech")
	_end_turn(zhuru_battle)
	assert(zhuru_battle.pollution == 35, "恐鸣 15 + 5 层力量")
	assert(zhuru_battle.player_fear, "恐鸣让玩家陷入恐惧")
	var fear_card: CardDefinition = zhuru_battle.piles.hand.get_cards()[0]
	assert(not zhuru_battle.begin_aim(fear_card), "恐惧期间不能打出造成伤害的牌")
	zhuru_battle._damage_enemy(0, 10)
	assert(zhuru_battle.enemy_state(0).health == 36)
	_end_turn(zhuru_battle)
	assert(not zhuru_battle.player_fear, "恐惧在回合结束时消失")
	assert(zhuru_battle.enemy_state(0).health == 42, "上回合被恐惧则自詨回 6 点生命")
	assert(zhuru_battle.enemy_state(0).strength == 6, "被恐惧时被动不加力量，呼名本身 +1（恐鸣回合已是 5 层）")

	# 三足鳖：连踏多段、枝尾扫挂中毒、蛊疫喷叠 4 层中毒
	var sanzubie_battle := Battle.new()
	assert(sanzubie_battle.start(role, PackedStringArray(["sanzubie"]), -1, TEST_DECK.thunder_deck()))
	assert(sanzubie_battle.enemy_state(0).definition.max_health == 31)
	assert(sanzubie_battle.enemy_state(0).behavior.get_intent() == "triple_stomp")
	_end_turn(sanzubie_battle)
	assert(sanzubie_battle.pollution == 9, "三足连踏 9 段，每段 1 点")
	assert(sanzubie_battle.enemy_state(0).behavior.get_intent() == "tail_sweep")
	_end_turn(sanzubie_battle)
	assert(sanzubie_battle.pollution == 19, "枝尾扫 9 点 + 中毒 1 层在下回合开始结算")
	assert(sanzubie_battle.player_poison == 0, "中毒结算后层数 -1")
	assert(sanzubie_battle.enemy_state(0).behavior.get_intent() == "submerge")
	_end_turn(sanzubie_battle)
	assert(sanzubie_battle.enemy_state(0).shield == 13, "潜鳖伏获得 13 点护盾")
	assert(sanzubie_battle.enemy_state(0).behavior.get_intent() == "plague_spray")
	_end_turn(sanzubie_battle)
	assert(sanzubie_battle.pollution == 23, "蛊疫喷 4 层中毒，下回合开始结算 4 点")
	assert(sanzubie_battle.player_poison == 3)

	# 凫徯：斗志在敌人回合开始转成力量，战意昂只出现一次
	var fuxi_battle := Battle.new()
	assert(fuxi_battle.start(role, PackedStringArray(["fuxi"]), -1, TEST_DECK.thunder_deck()))
	assert(fuxi_battle.enemy_state(0).definition.max_health == 29)
	assert(fuxi_battle.enemy_state(0).behavior.get_intent() == "rooster_crow")
	_end_turn(fuxi_battle)
	assert(fuxi_battle.pollution == 9, "雄鸡啼 9 点")
	assert(fuxi_battle.enemy_state(0).behavior.get_intent() == "peck")
	_end_turn(fuxi_battle)
	assert(fuxi_battle.pollution == 20, "啄击 11 点")
	assert(fuxi_battle.enemy_state(0).behavior.get_intent() == "battle_spirit")
	_end_turn(fuxi_battle)
	assert(fuxi_battle.enemy_state(0).morale == 3, "战意昂获得 3 层斗志")
	assert(fuxi_battle.pollution == 20, "战意昂不造成伤害")
	assert(fuxi_battle.enemy_state(0).behavior.get_intent() == "wing_slam")
	_end_turn(fuxi_battle)
	assert(fuxi_battle.enemy_state(0).strength == 3, "敌人回合开始时斗志转成等量力量")
	assert(fuxi_battle.pollution == 37, "双翼扑 14 + 3 层力量")
	assert(fuxi_battle.enemy_state(0).behavior.get_intent() == "rooster_crow")
	_end_turn(fuxi_battle)
	assert(fuxi_battle.enemy_state(0).behavior.get_intent() == "peck",
		"第二循环起战意昂被跳过")

	# 狰：五尾连扫固定 5 段
	var zheng_battle := Battle.new()
	assert(zheng_battle.start(role, PackedStringArray(["zheng"]), -1, TEST_DECK.thunder_deck()))
	assert(zheng_battle.enemy_state(0).definition.max_health == 50)
	assert(zheng_battle.enemy_state(0).behavior.get_intent() == "five_tail_sweep")
	_end_turn(zheng_battle)
	assert(zheng_battle.pollution == 20, "五尾连扫 5 段，每段 4 点")
	assert(zheng_battle.enemy_state(0).behavior.get_intent() == "horn_uppercut")
	_end_turn(zheng_battle)
	assert(zheng_battle.pollution == 40, "独角挑 20 点")
	assert(zheng_battle.enemy_state(0).behavior.get_intent() == "stone_chime")
	_end_turn(zheng_battle)
	assert(zheng_battle.enemy_state(0).strength == 2, "击石鸣获得 2 层力量")
	assert(zheng_battle.pollution == 40)
	assert(zheng_battle.enemy_state(0).behavior.get_intent() == "tail_guard")
	_end_turn(zheng_battle)
	assert(zheng_battle.enemy_state(0).shield == 18, "五尾蔽身获得 18 点护盾")

	# 天犬：天降召唤兵犬，自己的兵犬在场时改为兵戈起
	var tianquan_battle := Battle.new()
	assert(tianquan_battle.start(role, PackedStringArray(["tianquan"]), -1, TEST_DECK.thunder_deck()))
	assert(tianquan_battle.enemy_state(0).definition.max_health == 29)
	assert(tianquan_battle.enemy_state(0).behavior.get_intent() == "red_dog_pounce")
	_end_turn(tianquan_battle)
	assert(tianquan_battle.pollution == 9, "赤犬扑 9 点")
	assert(tianquan_battle.enemy_state(0).behavior.get_intent() == "skyfall")
	_end_turn(tianquan_battle)
	assert(tianquan_battle.enemy_states.size() == 2, "天降召唤 1 只兵犬")
	assert(tianquan_battle.enemy_state(1).definition.enemy_id == "bingquan")
	assert(tianquan_battle.enemy_state(1).definition.max_health == 13)
	assert(tianquan_battle.enemy_state(0).behavior.get_intent() == "weapons_rise",
		"自己的兵犬在场时跳过天降，改为兵戈起")
	_end_turn(tianquan_battle)
	assert(tianquan_battle.enemy_state(0).strength == 2, "兵戈起获得 2 层力量")
	assert(tianquan_battle.pollution == 16, "兵犬扑咬 7 点")
	assert(tianquan_battle.enemy_state(0).behavior.get_intent() == "bark_shadow")
	_end_turn(tianquan_battle)
	assert(tianquan_battle.pollution == 38, "吠影 13 + 2 层力量，再加兵犬 7 点")

	# 玄蛇：缠身在玩家回合结束按污染值结算，且不衰减
	var xuanshe_battle := Battle.new()
	assert(xuanshe_battle.start(role, PackedStringArray(["xuanshe"]), -1, TEST_DECK.thunder_deck()))
	assert(xuanshe_battle.enemy_state(0).definition.max_health == 28)
	assert(xuanshe_battle.enemy_state(0).behavior.get_intent() == "scale_dive")
	_end_turn(xuanshe_battle)
	assert(xuanshe_battle.enemy_state(0).shield == 11, "玄鳞潜获得 11 点护盾")
	assert(xuanshe_battle.enemy_state(0).behavior.get_intent() == "black_water_bite")
	_end_turn(xuanshe_battle)
	assert(xuanshe_battle.pollution == 10, "黑水噬 10 点")
	assert(xuanshe_battle.enemy_state(0).behavior.get_intent() == "coil_bind")
	_end_turn(xuanshe_battle)
	assert(xuanshe_battle.player_tangle == 4, "缠身施加 4 层缠绞")
	assert(xuanshe_battle.pollution == 10, "施加缠绞本身不造成伤害")
	_end_turn(xuanshe_battle)
	assert(xuanshe_battle.pollution == 28, "缠绞结算 4 点，随后麈口咬 14 点")
	assert(xuanshe_battle.player_tangle == 4, "缠绞不衰减")

	# 相繇：九首不承担生命，按阈值砍头；苦泽每敌人回合开始 +1 层中毒
	var xiangyao_battle := Battle.new()
	assert(xiangyao_battle.start(role, PackedStringArray(["xiangyao"]), -1, TEST_DECK.thunder_deck()))
	assert(xiangyao_battle.enemy_state(0).definition.max_health == 95)
	assert(xiangyao_battle.enemy_state(0).heads == 9, "开局 9 头")
	assert(xiangyao_battle.enemy_state(0).behavior.get_intent() == "nine_head_siege")
	_end_turn(xiangyao_battle)
	assert(xiangyao_battle.pollution == 28, "九首齐出 9 段×3，另加苦泽 1 层中毒")
	assert(xiangyao_battle.enemy_state(0).heads == 9, "伤害没到阈值不砍头")
	xiangyao_battle._damage_enemy(0, 5)
	assert(xiangyao_battle.enemy_state(0).heads == 8, "累计 4 点砍下第一头，余 1 点带走")
	assert(xiangyao_battle.enemy_state(0).health == 90)
	assert(xiangyao_battle.enemy_state(0).behavior.damage_bonus(
		"nine_head_fury", xiangyao_battle.enemy_state(0)) == 2, "每砍一头暴怒 +2 点")
	assert(xiangyao_battle.enemy_state(0).behavior.hit_count_bonus(
		"nine_head_siege", xiangyao_battle.enemy_state(0)) == -1, "每砍一头齐出少 1 段")

	# 九尾狐：三阶段独立血条 + 倒地一回合 + 重生清空状态
	var jiuweihu_battle := Battle.new()
	assert(jiuweihu_battle.start(role, PackedStringArray(["jiuweihu"]), -1,
		TEST_DECK.thunder_deck()))
	var jiuweihu := jiuweihu_battle.enemy_state(0)
	assert(jiuweihu.stage_count() == 3, "九尾狐三个阶段")
	assert(jiuweihu.current_max_health() == 60, "第一阶段 60 点")
	assert(jiuweihu.behavior.get_intent() == "infant_cry")
	_end_turn(jiuweihu_battle)
	assert(jiuweihu_battle.pollution == 0, "婴啼不造成伤害")
	assert(jiuweihu_battle.player_weak_turns == 1, "婴啼施加 1 层虚弱")
	assert(jiuweihu.behavior.get_intent() == "tail_sweep")
	_end_turn(jiuweihu_battle)
	assert(jiuweihu_battle.pollution == 9, "尾扫 9 点")
	assert(jiuweihu.behavior.get_intent() == "fox_step")
	_end_turn(jiuweihu_battle)
	assert(jiuweihu.shield == 14, "狐步 14 点护盾")
	assert(jiuweihu.behavior.get_intent() == "three_tail_sweep")
	# 第一阶段打空：倒地，不算击败，且玩家只能进行非攻击行动
	jiuweihu.strength = 2
	jiuweihu_battle._damage_enemy(0, 100)
	assert(jiuweihu.is_downed(), "第一阶段血量归零进入倒地")
	assert(not jiuweihu_battle.is_victory(), "倒地不算击败")
	assert(not jiuweihu_battle.begin_aim(card), "倒地期间只能进行非攻击行动")
	_end_turn(jiuweihu_battle)
	assert(jiuweihu_battle.pollution == 9, "倒地那一轮不行动")
	assert(jiuweihu.stage == 1, "下回合重生进入第二阶段")
	assert(jiuweihu.health == 80, "第二阶段满血 80 点")
	assert(jiuweihu.strength == 0 and jiuweihu.shield == 0, "重生清空力量与护盾")
	assert(jiuweihu.behavior.get_intent() == "six_tail_sweep")
	_end_turn(jiuweihu_battle)
	assert(jiuweihu_battle.pollution == 33, "六尾连扫 6 段×4")
	assert(jiuweihu.behavior.get_intent() == "strangle")
	_end_turn(jiuweihu_battle)
	assert(jiuweihu_battle.pollution == 51, "绞杀 18 点并施加 1 层虚弱")
	assert(jiuweihu_battle.player_weak_turns == 1)
	# 第二阶段打空 → 第三阶段
	jiuweihu_battle._damage_enemy(0, 200)
	assert(jiuweihu.is_downed() and jiuweihu.stage == 1)
	_end_turn(jiuweihu_battle)
	assert(jiuweihu.stage == 2, "重生进入第三阶段")
	assert(jiuweihu.health == 100, "第三阶段满血 100 点")
	assert(jiuweihu.behavior.get_intent() == "nine_tail_sweep")
	# 第三阶段打空即战斗结束
	jiuweihu_battle._damage_enemy(0, 500)
	assert(jiuweihu_battle.is_victory(), "第三阶段血量归零即胜利")

	# 蜚：开局无场地；独眼换域只施加切换层数，非换场回合每敌人回合开始 +1 层
	var fei_battle := Battle.new()
	assert(fei_battle.start(role, PackedStringArray(["fei"]), -1, TEST_DECK.thunder_deck()))
	var fei := fei_battle.enemy_state(0)
	assert(fei.current_max_health() == 220)
	assert(fei_battle.fei_field == 0, "开局没有场地")
	assert(fei.behavior.get_intent() == "white_head_charge")
	_end_turn(fei_battle)
	assert(fei_battle.pollution == 14, "白首冲撞 14 点")
	assert(fei.behavior.get_intent() == "eye_shift")
	_end_turn(fei_battle)
	assert(fei_battle.fei_field == 1, "切换到竭水之域")
	assert(fei_battle.player_drought == 3, "换场只施加 3 层旱兆")
	_end_turn(fei_battle)
	assert(fei_battle.pollution == 38, "旱地践踏 24 点，换场当回合不额外叠层")
	assert(fei_battle.player_drought == 3)
	assert(fei.behavior.get_intent() == "snake_tail_coil")
	_end_turn(fei_battle)
	assert(fei.shield == 20, "蛇尾盘绕 20 点护盾")
	assert(fei_battle.pollution == 39, "蛇尾盘绕额外施加 1 层中毒，下回合开始结算 1 点")
	assert(fei_battle.player_drought == 4, "非换场回合开始叠加 1 层旱兆")
	fei_battle._shift_fei_field()
	assert(fei_battle.fei_field == 2, "切换到死草之域")
	assert(fei_battle.player_drought == 0, "离开竭水之域清空旱兆")
	assert(fei_battle.player_fragile == 2, "死草之域换场施加 2 层脆弱")
	fei_battle.player_poison = 3
	fei_battle._shift_fei_field()
	assert(fei_battle.fei_field == 3, "切换到大疫之域")
	assert(fei_battle.player_fragile == 0, "离开死草之域清空脆弱")
	assert(fei_battle.player_poison == 6, "大疫之域换场施加 3 层中毒，旧中毒保留")

	# 马腹：每执行 2 个意图后下一回合开始切换形态，力量与护盾保留
	var mafu_battle := Battle.new()
	assert(mafu_battle.start(role, PackedStringArray(["mafu"]), -1, TEST_DECK.thunder_deck()))
	var mafu := mafu_battle.enemy_state(0)
	assert(mafu.current_max_health() == 200)
	assert(mafu.behavior.get_intent() == "infant_cry")
	_end_turn(mafu_battle)
	assert(mafu_battle.pollution == 0, "婴啼不造成伤害")
	assert(mafu_battle.player_weak_turns == 2, "婴啼施加 2 层虚弱")
	_end_turn(mafu_battle)
	assert(mafu.strength == 3, "聚面蓄势 +3 力量")
	assert(mafu.behavior.get_intent() == "tiger_pounce", "切换虎身后从虎身第一个意图开始")
	_end_turn(mafu_battle)
	assert(mafu_battle.pollution == 23, "虎身扑击 20 点 + 3 层力量")
	assert(mafu.strength == 3, "切换形态保留力量")
	assert(mafu.behavior.get_intent() == "tiger_roar")

	# 鼓与钦䲹：敏捷每层 +2 护盾，帝乃戮之在双方都低于 30% 生命时触发
	var twin_battle := Battle.new()
	assert(twin_battle.start(role, PackedStringArray(["gu", "qinpei"]), -1,
		TEST_DECK.thunder_deck()))
	var gu := twin_battle.enemy_state(0)
	var qinpei := twin_battle.enemy_state(1)
	assert(gu.current_max_health() == 110 and qinpei.current_max_health() == 90)
	_end_turn(twin_battle)
	assert(twin_battle.pollution == 20, "虬龙冲撞 20 点")
	assert(gu.agility == 2 and qinpei.agility == 2, "兵戈号令给双方各 +2 敏捷")
	_end_turn(twin_battle)
	assert(twin_battle.player_burn == 3, "赤旱吐息施加 3 层灼烧")
	_end_turn(twin_battle)
	assert(gu.shield == 20, "龙鳞加护 16 点 + 敏捷 2 层 4 点")
	gu.health = 30
	qinpei.health = 20
	twin_battle._damage_enemy(0, 1)
	assert(twin_battle.is_victory(), "帝乃戮之：双方皆低于 30% 生命即胜利")

	# 诸怀：无实体让每段伤害变 1；器官清空后解除无实体并眩晕一回合
	var zhuhuai_battle := Battle.new()
	assert(zhuhuai_battle.start(role, PackedStringArray([
		"zhuhuai", "zhuhuai_horn", "zhuhuai_eye", "zhuhuai_ear",
	]), -1, TEST_DECK.thunder_deck()))
	var body := zhuhuai_battle.enemy_state(0)
	var eye := zhuhuai_battle.enemy_state(2)
	assert(body.intangible == 99, "开局 99 层无实体")
	assert(eye.behavior.get_intent().is_empty(), "未生效的器官不显示意图")
	zhuhuai_battle._damage_enemy(0, 50)
	assert(body.health == 99, "无实体状态下每段伤害只扣 1 点")
	zhuhuai_battle._damage_enemy(1, 999)
	zhuhuai_battle._damage_enemy(2, 999)
	zhuhuai_battle._damage_enemy(3, 999)
	assert(body.intangible == 0, "器官全部清空后解除无实体")
	assert(body.behavior.stun_pending, "解除后进入眩晕（意图显示为眩晕）")
	assert(body.behavior.get_intent() == "bull_ram", "眩晕期间意图游标不推进")
	zhuhuai_battle._damage_enemy(0, 1)
	assert(body.health == 98, "解除无实体后按正常伤害结算")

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
