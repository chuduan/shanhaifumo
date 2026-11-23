extends SceneTree

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const MAP_SETTINGS := "res://data/map_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")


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
	var definition := load("res://data/enemies/zhulong.tres") as EnemyCombatDefinition
	assert(definition != null and definition.enemy_id == "zhulong")
	assert(definition.tier == EnemyCombatDefinition.Tier.BOSS)
	assert(definition.max_health == 320)
	assert(definition.day_summer_player_burn == 2)
	assert(definition.day_winter_player_fragile == 1)
	assert(definition.night_summer_self_shield == 10)
	assert(definition.night_winter_self_strength == 2)
	assert(definition.actions.size() == 4)
	assert(definition.action_for(ZhulongBehavior.SUMMER_BREATH_INTENT).damage_per_hit == 26)
	assert(definition.action_for(ZhulongBehavior.WINTER_BREATH_INTENT).hit_count == 3)
	assert(definition.action_for(ZhulongBehavior.WINTER_BREATH_INTENT).damage_per_hit == 8)
	assert(definition.action_for(ZhulongBehavior.NIGHT_EYES_INTENT).self_strength_gain == 2)
	assert(definition.action_for(ZhulongBehavior.DAY_EYES_INTENT).shield_gain == 20)

	var map_settings := load(MAP_SETTINGS) as MapSettings
	assert(map_settings != null)
	var level := map_settings.maps[1].level_buttons[0]
	assert(level.encounters.size() == 4)
	assert(level.encounters[3].stage_number == 5)
	assert(level.encounters[3].enemy_ids == PackedStringArray(["zhulong"]))
	var intent_probe := EnemyBehavior.load_enemy("zhulong") as ZhulongBehavior
	assert(intent_probe != null)
	intent_probe.on_combat_start(definition)
	intent_probe.prepare_enemy_intent(1)
	intent_probe.prepare_enemy_intent(1)
	assert(intent_probe.environment_key() == "day_winter",
		"预选意图或重复刷新预告不能提前切换环境")

	var battle := _new_battle()
	var boss := battle.enemy_state(0)
	var behavior := boss.behavior as ZhulongBehavior
	assert(boss.health == 320)
	assert(behavior.environment_key() == "day_winter", "烛龙初始环境必须为昼 + 冬")
	assert(behavior.get_intent() == ZhulongBehavior.SUMMER_BREATH_INTENT)
	_run_enemy_round(battle)
	assert(battle.player_fragile == 1, "昼 + 冬每个烛龙回合只施加 1 层脆弱")
	assert(battle.pollution == 26, "龙息·夏造成 26 点伤害")
	assert(behavior.environment_key() == "day_summer", "龙息·夏完成后才切至夏")
	assert(behavior.get_intent() == ZhulongBehavior.NIGHT_EYES_INTENT)

	_run_enemy_round(battle)
	assert(battle.player_burn == 2, "昼 + 夏每个烛龙回合只施加 2 层灼烧")
	assert(boss.strength == 2, "瞑目·夜获得 2 层力量")
	assert(behavior.environment_key() == "night_summer", "瞑目·夜完成后才切至夜")
	assert(behavior.get_intent() == ZhulongBehavior.WINTER_BREATH_INTENT)

	var pollution_before_winter_breath := battle.pollution
	_run_enemy_round(battle)
	assert(boss.shield == 10, "夜 + 夏每回合获得 10 点护盾")
	assert(battle.pollution - pollution_before_winter_breath == 32,
		"该玩家回合先结算 2 点灼烧，再承受 3 段、每段 10 点伤害")
	assert(behavior.environment_key() == "night_winter", "龙息·冬完成后才切至冬")
	assert(behavior.get_intent() == ZhulongBehavior.DAY_EYES_INTENT)

	_run_enemy_round(battle)
	assert(boss.strength == 4, "夜 + 冬被动额外获得 2 层力量")
	assert(boss.shield == 20, "睁目·昼获得 20 点护盾")
	assert(behavior.environment_key() == "day_winter", "睁目·昼完成后才切至昼")
	assert(behavior.get_intent() == ZhulongBehavior.SUMMER_BREATH_INTENT)

	_run_enemy_round(battle)
	assert(battle.player_fragile == 1, "循环回到昼 + 冬时被动仅触发一次")
	assert(behavior.environment_key() == "day_summer")

	var defeated_battle := _new_battle()
	var defeated_behavior := defeated_battle.enemy_state(0).behavior as ZhulongBehavior
	defeated_battle._damage_enemy(0, 999)
	assert(defeated_battle.phase == Battle.Phase.FINISHED, "烛龙死亡后战斗立即结束")
	assert(defeated_behavior.environment_key() == "day_winter")
	assert(defeated_behavior.get_intent() == ZhulongBehavior.SUMMER_BREATH_INTENT,
		"死亡后不能继续执行或推进技能循环")
	assert(defeated_battle.player_fragile == 0 and defeated_battle.player_burn == 0,
		"死亡后不能继续触发环境被动")

	print("Zhulong smoke test passed.")
	quit()


func _new_battle() -> Battle:
	var battle := Battle.new()
	assert(battle.start(_yunlan(), PackedStringArray(["zhulong"]), -1,
		TEST_DECK.thunder_deck(10)))
	return battle


func _run_enemy_round(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())
	assert(battle.phase == Battle.Phase.PLAYER_PLAY,
		"敌人行动后应正常进入下一玩家回合")
