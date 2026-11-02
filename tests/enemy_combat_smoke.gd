extends SceneTree

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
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
	assert(level_one.encounters.size() == 2, "只加载已配置的两个阶段")
	assert(level_one.encounters[0].enemy_ids == PackedStringArray(["changyou", "changyou"]))
	assert(level_one.encounters[1].enemy_ids == PackedStringArray(["changyou", "huaihuai"]))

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
	assert(not session.has_current_encounter(),
		"第二场胜利后已耗尽配置条目，但未完成整关")
	session.clear_level()
	session.select_level("mountain", level_one)
	assert(session.starting_energy_for_current_encounter(role.starting_energy) == 3,
		"新关卡首场战斗应重新使用 3 点开局炁")
	session.free()

	var changyou_battle := Battle.new()
	assert(changyou_battle.start(role, PackedStringArray(["changyou"])))
	assert(changyou_battle.enemy_state(0).health == 25)
	assert(changyou_battle.begin_aim(card))
	assert(changyou_battle.release_aim(null, 0))
	assert(changyou_battle.enemy_state(0).health == 21, "掌心雷应扣除敌人生命")
	changyou_battle.end_turn()
	assert(changyou_battle.pollution == 8, "长右首回合应造成 8 点污染")
	changyou_battle.end_turn()
	assert(changyou_battle.pollution == 17, "长右九段攻击应造成 9 点污染")
	assert(changyou_battle.player_weak_turns == 1, "四耳兴浪应施加虚弱")
	assert(changyou_battle.damage_of(card, 0) == 3, "虚弱应将 4 点伤害降低至 3")
	var weak_card: CardDefinition = changyou_battle.piles.hand.get_cards()[0]
	assert(changyou_battle.begin_aim(weak_card))
	assert(changyou_battle.release_aim(null, 0))
	assert(changyou_battle.enemy_state(0).health == 18, "虚弱期间出牌应造成 3 点伤害")
	changyou_battle.end_turn()
	assert(changyou_battle.enemy_state(0).shield == 16, "蛰水应获得 16 点护盾")
	var shielded_card: CardDefinition = changyou_battle.piles.hand.get_cards()[0]
	assert(changyou_battle.begin_aim(shielded_card))
	assert(changyou_battle.release_aim(null, 0))
	assert(changyou_battle.enemy_state(0).health == 18)
	assert(changyou_battle.enemy_state(0).shield == 12, "伤害应扣除长右护盾")

	var huaihuai_battle := Battle.new()
	assert(huaihuai_battle.start(role, PackedStringArray(["huaihuai"])))
	assert(huaihuai_battle.enemy_state(0).health == 30)
	assert(huaihuai_battle.player_labor == 1, "见则兴役应在战斗开始时施加 1 层劳役")
	huaihuai_battle.end_turn()
	assert(huaihuai_battle.pollution == 16)
	assert(huaihuai_battle.player_labor == 2)
	huaihuai_battle.end_turn()
	assert(huaihuai_battle.player_labor == 3)
	assert(huaihuai_battle.player_weak_turns == 1)
	huaihuai_battle.end_turn()
	assert(huaihuai_battle.enemy_state(0).shield == 20)
	assert(huaihuai_battle.player_labor == 4)
	for _point in 6:
		assert(huaihuai_battle.extract_point())
	var huaihuai_card: CardDefinition = huaihuai_battle.piles.hand.get_cards()[0]
	assert(huaihuai_battle.begin_aim(huaihuai_card))
	assert(huaihuai_battle.release_aim(null, 0))
	assert(huaihuai_battle.enemy_state(0).shield == 0, "注能伤害应打破护盾")
	assert(huaihuai_battle.enemy_state(0).health == 28, "破盾后的溢出伤害应扣生命")
	huaihuai_battle.end_turn()
	assert(huaihuai_battle.pollution == 32, "猾褢破盾后下一行动应眩晕")
	huaihuai_battle.end_turn()
	assert(huaihuai_battle.pollution == 50, "眩晕后应使用繇兆并按劳役层数计算伤害")
	assert(huaihuai_battle.player_labor == 0, "繇兆结算后应清空全部劳役")

	var victory_battle := Battle.new()
	assert(victory_battle.start(role, PackedStringArray(["changyou"])))
	# 掌心雷 4 点伤害，敌人残血 4 点即可被一击击杀
	victory_battle.enemy_state(0).health = 4
	assert(victory_battle.begin_aim(card))
	assert(victory_battle.release_aim(null, 0))
	assert(victory_battle.is_victory())
	assert(victory_battle.phase == Battle.Phase.FINISHED)

	var defeat_battle := Battle.new()
	assert(defeat_battle.start(role, PackedStringArray(["changyou"])))
	defeat_battle.pollution = 92
	defeat_battle.end_turn()
	assert(defeat_battle.is_defeat(), "污染达到上限应判负")

	print("Enemy combat smoke test passed.")
	quit()
