extends SceneTree

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const MAP_SETTINGS := "res://data/map_settings.tres"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var map_settings := load(MAP_SETTINGS) as MapSettings
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(map_settings != null and role_settings != null)
	var level := map_settings.maps[0].level_buttons[1]
	var role: RoleDefinition = role_settings.roles[0]
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	session.select_level("mountain", level)
	session.select_role(role)
	# 默认卡组是空的（决策 #95）：走界面的测试要先把一份完整卡组存进 RunSession
	assert(session.save_deck_for_role(role, TEST_DECK.thunder_deck(10)),
		"应能把一份掌心雷卡组存进本次运行（断言的是掌心雷的具体数值）")

	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	assert(screen != null)
	root.add_child(screen)
	await process_frame

	var battle := screen.call("battle") as Battle
	assert(battle.role == role, "角色选择结果应传入战斗")
	assert(battle.has_encounter(), "关卡选择结果应启动遭遇")
	assert(battle.energy == 3, "每关第一场战斗应获得 3 点炁")
	assert(screen.call("enemy_count") == 2, "第一阶段应生成两只长右")
	assert(battle.enemy_state(0).definition.enemy_id == "changyou")
	assert(battle.enemy_state(1).definition.enemy_id == "changyou")
	var enemies := screen.get_node("Battlefield/Enemies")
	var first_enemy := enemies.get_child(0) as Control
	var card: CardDefinition = battle.piles.hand.get_cards()[0]
	assert(battle.extract_point(), "首战应可提取炁")
	assert(battle.begin_aim(card))
	assert(screen.call("release_aim_on", first_enemy), "瞄准目标后应能释放卡牌")
	assert(battle.energy == 2, "出牌注入后剩余炁应为 2 点")
	assert(battle.enemy_state(0).health == 18, "局内目标索引应扣减对应敌人的生命")
	assert(battle.enemy_state(1).health == 25, "攻击不应影响其他敌人")
	assert(battle.activate_ultimate(), "剩余常规炁应可转为临时炁")
	assert(battle.energy == 4 and battle.temporary_energy == 2,
		"首战结束前应同时有 2 点常规炁和 2 点临时炁")

	# 污染值应与炁一样跨战斗保留（决策 #97）：先把它推到 12 再结束本场
	battle.pollution = 12
	var end_turn_button := screen.get_node("HUD/HandArea/EndTurnButton") as TextureButton
	battle._finish_combat(Battle.CombatResult.VICTORY)
	assert(session.current_stage_number() == 2, "第一阶段胜利应推进到第二阶段")
	assert(session.carried_energy == 2, "首战结束后应保留剩余常规炁")
	assert(session.carried_pollution == 12, "首战结束后应保留污染值（实际 %d）"
		% session.carried_pollution)
	assert(battle.temporary_energy == 0,
		"临时炁不应跨战斗保留")
	await process_frame
	battle = screen.call("battle") as Battle
	assert(battle.energy == 3, "后续战斗应在保留的 2 点炁上增加 1 点")
	assert(battle.pollution == 12, "后续战斗应沿用上一场的污染值（实际 %d）"
		% battle.pollution)
	assert(battle.enemy_state(0).definition.enemy_id == "changyou")
	assert(battle.enemy_state(1).definition.enemy_id == "huaihuai",
		"第二阶段应在同一局内场景中启动")

	battle._finish_combat(Battle.CombatResult.VICTORY)
	assert(session.has_selected_level(), "阶段列表耗尽不应提前结束整关")
	assert(session.current_stage_number() == 3, "第二阶段胜利应推进到已配置的第三阶段")
	await process_frame
	battle = screen.call("battle") as Battle
	assert(battle.enemy_state(0).definition.enemy_id == "gudiao",
		"第二阶段胜利后应自动在同一局内场景启动蛊雕")
	assert(battle.enemy_state(0).health == 50)

	battle._finish_combat(Battle.CombatResult.VICTORY)
	await process_frame
	var event_popup := screen.get_node_or_null("EventPopup") as EventPopup
	assert(event_popup != null, "第三阶段胜利后应显示鹿蜀奇遇弹窗")
	assert(event_popup.current_step() == EventPopup.Step.BRANCH)
	var event_content := event_popup.get_node(
		"DialogCenter/EventPanel/ContentMargin/EventContent") as VBoxContainer
	var branch_buttons := event_content.get_child(3) as HBoxContainer
	(branch_buttons.get_child(1) as Button).pressed.emit()
	assert(event_popup.current_step() == EventPopup.Step.OPTION)
	event_content = event_popup.get_node(
		"DialogCenter/EventPanel/ContentMargin/EventContent") as VBoxContainer
	(event_content.get_child(4) as Button).pressed.emit()
	assert(event_popup.current_step() == EventPopup.Step.RESULT)
	(event_popup.get_node(
		"DialogCenter/EventPanel/ContentMargin/EventContent").get_child(5) as Button
		).pressed.emit()
	await process_frame
	assert(session.completed_event_stages.has(4), "确认结果后应完成奇遇阶段")
	assert(session.carried_pollution == 2 and battle.pollution == 2,
		"确认白首夺髓后应立即降低污染并同步战斗 HUD")
	assert(session.pending_battle_option != null
		and session.pending_battle_option.option_id == "white_head_marrow",
		"阶段 5 未配置时应保留下一战奇遇效果")
	assert(end_turn_button.disabled, "阶段 5 未配置时应阻止推进")
	assert((end_turn_button.get_node("Label") as Label).text
		== screen.in_game_settings.unconfigured_stage_text_template % 5)
	# 灰按钮必须有「为什么点不了」的两层提示（决策 #101）：
	# 立刻能看到的压暗 + 悬浮时主文字下方的小字。
	assert(end_turn_button.modulate == screen.in_game_settings.disabled_modulate,
		"禁用的「回合结束」应变暗（实际 %s）" % str(end_turn_button.modulate))
	var end_turn_hint := end_turn_button.get_node(ButtonHint.HINT_NODE_NAME) as Label
	assert(end_turn_hint != null, "「回合结束」应挂悬浮提示")
	assert(not end_turn_hint.visible, "没悬浮时不该显示提示")
	assert(end_turn_hint.text == screen.in_game_settings.end_turn_disabled_hint_text,
		"禁用时应写明缺的是什么")
	end_turn_button.mouse_entered.emit()
	assert(end_turn_hint.visible, "悬浮灰按钮应显示小字提示")
	assert(end_turn_hint.position.y > (end_turn_button.size.y * 0.5),
		"提示应落在按钮主文字下方（实际 y=%.1f）" % end_turn_hint.position.y)
	end_turn_button.mouse_exited.emit()
	assert(not end_turn_hint.visible, "移出后提示应消失")
	assert(screen.get_parent() == root, "阶段间推进不应离开局内场景")

	var final_encounter := LevelEncounterDefinition.new()
	final_encounter.stage_number = 5
	final_encounter.enemy_ids = PackedStringArray(["changyou"])
	level.encounters.append(final_encounter)
	screen.call("start_battle", role, final_encounter.enemy_ids)
	battle = screen.call("battle") as Battle
	assert(battle.event_pollution_protection_value == 75
		and battle.event_double_opening_attacks,
		"阶段 5 遭遇启动后应接收白首夺髓效果")
	assert(session.pending_battle_option == null,
		"成功启动下一场战斗后应消费待触发奇遇效果")

	session.clear_level()
	session.select_level("mountain", level)
	session.select_role(role)
	assert(session.save_deck_for_role(role, TEST_DECK.thunder_deck(10)))
	assert(session.complete_event_stage(4, "lushu", "release", "tiger_pattern"))
	session.encounter_index = level.encounters.size() - 1
	screen.call("start_battle", role, final_encounter.enemy_ids)
	battle = screen.call("battle") as Battle
	assert(battle.event_strength == 1, "鹿蜀力量应从下一场战斗开始生效")
	assert(session.carried_event_strength == 0,
		"力量只保留到战斗结束，不跨战斗累积（决策 #136）")
	session.record_combat_result(true, battle.energy, battle.pollution)
	assert(session.carried_event_strength == 0,
		"战斗结束后力量不应累积到下一场")

	screen.queue_free()
	session.clear_level()
	assert(session.carried_energy == 0, "清除关卡时应清空跨战斗保留的炁")
	assert(session.carried_pollution == 0, "清除关卡时应清空跨战斗保留的污染值")
	assert(session.carried_event_strength == 0, "清除关卡时应清空跨战斗保留的力量")
	assert(session.pending_battle_option == null and session.run_burn_per_hit == 0,
		"清除关卡时应清空奇遇待触发效果与本局灼烧")
	assert(session.starting_pollution_for_current_encounter() == 0,
		"每关第一场战斗的污染值应从 0 开始")

	var burn_session := GameSession.new()
	burn_session.select_level("mountain", level)
	burn_session.select_role(role)
	burn_session.carried_pollution = 20
	assert(burn_session.complete_event_stage(4, "lushu", "consume", "red_tail_fire"))
	assert(burn_session.carried_pollution == 35 and burn_session.run_burn_per_hit == 1
		and burn_session.pending_battle_option == null,
		"赤尾引火应立即增加污染，并保存持续本局的灼烧效果")
	burn_session.free()

	var capped_session := GameSession.new()
	capped_session.select_level("mountain", level)
	capped_session.select_role(role)
	capped_session.carried_pollution = 85
	assert(not capped_session.complete_event_stage(4, "lushu", "consume", "red_tail_fire"))
	assert(not capped_session.completed_event_stages.has(4)
		and capped_session.carried_pollution == 85,
		"污染代价达到上限时应拒绝结算并保留奇遇")
	capped_session.free()
	print("Encounter integration smoke test passed.")
	quit()
