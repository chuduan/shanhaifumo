extends SceneTree

## 云岚秘技「云流绝炁」冒烟测试：数据、状态、图标、实际伤害、层数叠加与敌方回合开始结算。
## 运行：godot --headless --path . --script res://tests/yunliu_jueqi_smoke.gd

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const STATUS_CATALOG_PATH := "res://data/status_catalog.tres"
const IN_GAME_SETTINGS_PATH := "res://data/in_game_settings.tres"
const STATUS_ICON_PATH := "res://assets/textures/state/shengji_jueduan.png"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(role_settings != null)
	var yunlan: RoleDefinition
	for entry in role_settings.roles:
		if entry.role_id == "yunlan":
			yunlan = entry
	assert(yunlan != null, "角色选择配置应包含云岚")
	assert(yunlan.ultimates.size() == 2, "云岚应有「无尽炁海」与「云流绝炁」两项秘技")
	assert(yunlan.ultimates[0].ultimate_id == "yunlan_ultimate",
		"默认秘技仍应是列表第一项「无尽炁海」")
	assert(yunlan.ultimates[0].ultimate_name == "无尽炁海")
	var ultimate := yunlan.ultimate_for("yunliu_jueqi")
	assert(ultimate != null, "云流绝炁应已挂入云岚秘技列表")
	assert(ultimate.ultimate_name == "云流绝炁")
	assert(ultimate.ultimate_texture != null, "云流绝炁应有可显示的秘技图案")
	assert(ultimate.ultimate_description.contains("30%最大生命值"),
		"秘技说明应包含 30% 最大生命值伤害")
	assert(ultimate.ultimate_description.contains("10%最大生命值"),
		"秘技说明应包含 10% 最大生命值状态施加")
	assert(ultimate.ultimate_description.contains("10%"),
		"秘技说明应包含 10% 属性增强")
	assert(ultimate.release_conditions.is_empty(), "云流绝炁不应伪造解封条件")
	assert(ultimate.ultimate_cooldown_rounds == 0, "云流绝炁冷却应为 0 回合")
	assert(ultimate.ultimate_effects.size() == 3, "云流绝炁应由三条效果组成")
	assert(ultimate.ultimate_effects[0].kind
		== CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL)
	assert(ultimate.ultimate_effects[0].amount == 30)
	assert(ultimate.ultimate_effects[1].kind
		== CardEffectDefinition.Kind.APPLY_ENEMY_STATUS_PERCENT_MAX_HEALTH_ALL)
	assert(ultimate.ultimate_effects[1].amount == 10)
	assert(ultimate.ultimate_effects[1].status_id == "shengji_jueduan")
	assert(ultimate.ultimate_effects[2].kind
		== CardEffectDefinition.Kind.APPLY_PLAYER_ATTRIBUTE_BUFF)
	assert(ultimate.ultimate_effects[2].amount == 10)

	var status := (load(STATUS_CATALOG_PATH) as StatusCatalog).find("shengji_jueduan")
	assert(status != null, "状态词条表应包含生机断绝")
	assert(status.display_name == "生机断绝")
	assert(status.stackable, "生机断绝应可叠加")
	assert(not status.is_special, "生机断绝应为普通状态")
	assert(status.metric == "层数")
	assert(status.icon_id == "shengji_jueduan")
	assert(status.description == "怪物回合开始时失去对应层数的生命值",
		"生机断绝简介应保留用户原文")
	var settings := load(IN_GAME_SETTINGS_PATH)
	assert(settings != null)
	var icon_definition_found := false
	for definition in settings.status_icon_definitions:
		if definition != null and definition.indicator_id == "shengji_jueduan":
			icon_definition_found = true
			assert(definition.icon_texture != null)
	assert(icon_definition_found, "局内设置应包含生机断绝图标定义")
	var icon := load(STATUS_ICON_PATH) as Texture2D
	assert(icon != null, "生机断绝图标应可加载")
	assert(icon.get_width() == 64 and icon.get_height() == 64,
		"生机断绝图标应为 64×64")

	var run_session := root.get_node_or_null("RunSession") as GameSession
	if run_session == null:
		run_session = GameSession.new()
		run_session.name = "RunSession"
		root.add_child(run_session)
	assert(run_session.select_ultimate(yunlan, "yunliu_jueqi"),
		"应能选择云流绝炁")
	assert(run_session.selected_ultimate_for(yunlan) == ultimate)

	var battle := Battle.new()
	assert(battle.start(yunlan, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(10)))
	var enemy := battle.enemy_state(0)
	assert(enemy.current_max_health() == 25)
	assert(battle.can_use_ultimate(), "有非临时炁时云流绝炁应可用")
	assert(battle.activate_ultimate(), "云流绝炁应能由战斗结算")
	assert(enemy.health == 18,
		"25 最大生命的敌人应受到向下取整的 7 点伤害（实际 %d）" % enemy.health)
	assert(enemy.shengji_jueduan == 2,
		"应施加 10%% 最大生命的 2 层生机断绝（实际 %d）" % enemy.shengji_jueduan)
	assert(battle.player_attribute_buff_percent == 10,
		"云岚本回合应获得 10% 属性增强")
	assert(battle._player_damage_after_modifiers(10) == 11,
		"10% 属性增强应把 10 点基础伤害提升为 11")

	_end_turn(battle)
	assert(enemy.health == 16,
		"敌方回合开始应先失去 2 点生命（实际 %d）" % enemy.health)
	assert(enemy.shengji_jueduan == 2, "回合开始扣血后层数不应衰减")
	assert(battle.player_attribute_buff_percent == 0,
		"属性增强应持续到下个玩家回合开始后清除")
	assert(battle.activate_ultimate(), "下一玩家回合应可再次使用云流绝炁")
	assert(enemy.health == 9,
		"第二次 30%% 最大生命伤害应使生命 16 → 9（实际 %d）" % enemy.health)
	assert(enemy.shengji_jueduan == 4,
		"重复施加应把 2 层叠加为 4 层（实际 %d）" % enemy.shengji_jueduan)
	assert(battle.player_attribute_buff_percent == 10,
		"第二次释放仍应刷新本回合 10% 属性增强")
	_end_turn(battle)
	assert(enemy.health == 5,
		"第二次敌方回合开始应再失去 4 点生命（实际 %d）" % enemy.health)
	assert(enemy.shengji_jueduan == 4, "叠加后的 4 层仍不衰减")

	# 独立战斗：生命损失不经过护盾，且击杀后不再进入敌人行动阶段。
	var shield_battle := Battle.new()
	assert(shield_battle.start(yunlan, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(10)))
	var shielded := shield_battle.enemy_state(0)
	shielded.shengji_jueduan = 3
	shielded.shield = 20
	var shielded_health := shielded.health
	shield_battle._enemy_turn_start()
	assert(shielded.health == shielded_health - 3,
		"生机断绝应直接失去 3 点生命")
	assert(shielded.shield == 20, "失去生命不应经过护盾")
	assert(shielded.shengji_jueduan == 3, "带护盾结算后层数仍不衰减")

	var kill_battle := Battle.new()
	assert(kill_battle.start(yunlan, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(10)))
	var killing_enemy := kill_battle.enemy_state(0)
	killing_enemy.health = 1
	killing_enemy.shengji_jueduan = 2
	kill_battle._enemy_turn_start()
	assert(kill_battle.phase == Battle.Phase.FINISHED,
		"生机断绝击杀最后一个敌人后应立即结束战斗")
	assert(killing_enemy.shengji_jueduan == 2,
		"击杀后状态层数不应被错误清除")

	print("Yunliu Jueqi smoke test passed.")
	quit()


## 结束出牌阶段；弃牌阶段是可选项，测试里直接确认。
func _end_turn(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())
