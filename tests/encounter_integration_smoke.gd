extends SceneTree

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const MAP_SETTINGS := "res://data/map_settings.tres"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"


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

	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	assert(screen != null)
	root.add_child(screen)
	await process_frame

	var battle := screen.call("battle") as Battle
	assert(battle.role == role, "角色选择结果应传入战斗")
	assert(battle.has_encounter(), "关卡选择结果应启动遭遇")
	assert(screen.call("enemy_count") == 2, "第一阶段应生成两只长右")
	assert(battle.enemy_state(0).definition.enemy_id == "changyou")
	assert(battle.enemy_state(1).definition.enemy_id == "changyou")
	var enemies := screen.get_node("Battlefield/Enemies")
	var first_enemy := enemies.get_child(0) as Control
	var card: CardDefinition = battle.piles.hand.get_cards()[0]
	assert(battle.begin_aim(card))
	assert(screen.call("release_aim_on", first_enemy), "瞄准目标后应能释放卡牌")
	assert(battle.enemy_state(0).health == 19, "局内目标索引应扣减对应敌人的生命")
	assert(battle.enemy_state(1).health == 25, "攻击不应影响其他敌人")

	var end_turn_button := screen.get_node("HUD/HandArea/EndTurnButton") as TextureButton
	battle._finish_combat(Battle.CombatResult.VICTORY)
	assert(session.current_stage_number() == 2, "第一阶段胜利应推进到第二阶段")
	assert((end_turn_button.get_node("Label") as Label).text
		== screen.in_game_settings.victory_continue_text)
	screen.call("_on_end_turn_pressed")
	battle = screen.call("battle") as Battle
	assert(battle.enemy_state(0).definition.enemy_id == "changyou")
	assert(battle.enemy_state(1).definition.enemy_id == "huaihuai",
		"第二阶段应在同一局内场景中启动")

	battle._finish_combat(Battle.CombatResult.VICTORY)
	assert(session.has_selected_level(), "阶段列表耗尽不应提前结束整关")
	assert(end_turn_button.disabled, "后续阶段未配置时应阻止推进")
	assert((end_turn_button.get_node("Label") as Label).text
		== screen.in_game_settings.unconfigured_stage_text_template % 3)
	assert(screen.get_parent() == root, "阶段间推进不应离开局内场景")

	screen.queue_free()
	session.clear_level()
	print("Encounter integration smoke test passed.")
	quit()
