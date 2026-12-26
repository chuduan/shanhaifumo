extends SceneTree

## 云岚秘技「云流绝炁」冒烟测试：数据、状态、图标、实际伤害、层数叠加、条件充能与敌方回合开始结算。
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
	assert(ultimate.release_conditions.size() == 1, "云流绝炁应有一条解封条件")
	var condition := ultimate.release_conditions[0]
	assert(condition != null, "云流绝炁的解封条件应可读取")
	assert(condition.condition_kind
		== UltimateConditionDefinition.Kind.YUNLAN_HIGH_INJECTION_PLAYS,
		"云流绝炁的解封条件应是高注入出牌张数")
	assert(condition.required_value == 3, "云流绝炁需要 3 张高注入牌")
	assert(condition.injection_threshold == 5, "高注入口径为注入 5 点及以上")
	assert(ultimate.ultimate_cooldown_rounds == 0,
		"云流绝炁冷却应为 0 回合（改为条件充能）")
	assert(ultimate.unlock_description.contains("三张注入5点及以上"),
		"解封说明应写明三张注入 5 点及以上的卡牌")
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

	# ---- 秘技效果数值（条件计数另有下方独立战斗验证） ----
	var battle := Battle.new()
	assert(battle.start(yunlan, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(10)))
	var enemy := battle.enemy_state(0)
	assert(enemy.current_max_health() == 25)
	assert(not battle.can_use_ultimate(), "云流绝炁初始未解封：需要先打出 3 张高注入牌")
	battle.set("_yunlan_high_injection_plays", 3)
	assert(battle.can_use_ultimate(), "满足三张高注入牌后云流绝炁应可用")
	assert(battle.activate_ultimate(), "云流绝炁应能由战斗结算")
	assert(battle._yunlan_high_injection_plays == 0, "释放后高注入计数应清零")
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
	assert(not battle.can_use_ultimate(),
		"释放后计数清零、未重新累计前不可再次使用")

	# ---- 条件充能：只统计玩家实际打出的主动卡，且本次注入 5 点及以上 ----
	var breath := load("res://data/cards/breathing_technique.tres") as CardDefinition
	assert(breath != null)
	var charge_deck := TEST_DECK.single_card_deck(breath, 8)
	charge_deck.deck_id = "yunlan"
	var charge_battle := Battle.new()
	assert(charge_battle.start(yunlan, PackedStringArray(["changyou"]), -1, charge_deck))
	charge_battle.energy = 60
	assert(not charge_battle.can_use_ultimate(), "战斗开始时云流绝炁仍未解封")
	for _point in 4:
		assert(charge_battle.extract_point())
	assert(charge_battle.play_card(breath), "吐纳术应能打出")
	assert(charge_battle._yunlan_high_injection_plays == 0,
		"注入不足 5 点的出牌不应计数")
	assert(not charge_battle.can_use_ultimate(), "计数不足 3 张时仍应封印")
	_end_turn(charge_battle)
	for _index in 3:
		for _point in 5:
			assert(charge_battle.extract_point())
		var high_card := charge_battle.piles.hand.get_cards()[0]
		assert(charge_battle.play_card(high_card), "高注入吐纳术应能打出")
	assert(charge_battle._yunlan_high_injection_plays == 3,
		"三张注入 5 点的主动牌应累计 3 张（实际 %d）"
		% charge_battle._yunlan_high_injection_plays)
	var rows := charge_battle.ultimate_condition_rows(ultimate)
	assert(rows.size() == 1, "条件行应只有一条")
	assert(int(rows[0].get("current", 0)) == 3 and int(rows[0].get("required", 0)) == 3
		and bool(rows[0].get("met", false)), "条件行应显示 3/3 已满足")
	assert(str(rows[0].get("detail", "")).contains("注入 5 点及以上"),
		"条件说明应写明注入 5 点及以上的口径")
	assert(charge_battle.can_use_ultimate(), "打出三张高注入牌后云流绝炁应解封")
	assert(charge_battle.activate_ultimate(), "解封后云流绝炁应可使用")
	assert(charge_battle._yunlan_high_injection_plays == 0, "使用后计数应清零重新累计")
	assert(not charge_battle.can_use_ultimate(), "使用后未重新累计前不应再次可用")
	_end_turn(charge_battle)
	for _index in 3:
		for _point in 5:
			assert(charge_battle.extract_point())
		var recharge_card := charge_battle.piles.hand.get_cards()[0]
		assert(charge_battle.play_card(recharge_card), "充能用的高注入牌应能打出")
	assert(charge_battle._yunlan_high_injection_plays == 3, "再打三张高注入牌应重新累计到 3")
	assert(charge_battle.can_use_ultimate(), "重新累计满 3 张后云流绝炁应再次解封")
	assert(charge_battle.activate_ultimate(), "再次解封后应可再次使用")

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
