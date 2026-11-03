extends SceneTree

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const MAP_SETTINGS := "res://data/map_settings.tres"
const CARD := "res://data/cards/hand_thunder.tres"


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

	var map_settings := load(MAP_SETTINGS) as MapSettings
	assert(map_settings != null)
	var level_one := map_settings.maps[0].level_buttons[1]
	assert(level_one.encounters.size() == 3, "已配置的前三个阶段")
	assert(level_one.encounters[0].enemy_ids == PackedStringArray(["changyou", "changyou"]))
	assert(level_one.encounters[1].enemy_ids == PackedStringArray(["changyou", "huaihuai"]))
	assert(level_one.encounters[2].stage_number == 3)
	assert(level_one.encounters[2].enemy_ids == PackedStringArray(["gudiao"]))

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

	print("Enemy combat smoke test passed.")
	quit()


## 结束出牌阶段；弃牌阶段是可选操作，测试里一律「一张都不弃」直接确认。
func _end_turn(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())
