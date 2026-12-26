extends SceneTree

## 荧惑秘技「断网重连·全服掉线」冒烟测试。
## 覆盖数据、200 实际支付解锁、不耗电 / 不要求电量、使用后仅获得 1 个正常己方弃牌摸排回合。

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const WANGYIN_CARD := "res://data/cards/wangyin_xie_xiu.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	var wangyin: RoleDefinition
	for entry in role_settings.roles:
		if entry.role_id == "wangyinshaonian":
			wangyin = entry
	assert(wangyin != null)
	assert(wangyin.ultimates.size() == 1, "荧惑应有且仅有 1 项秘技")
	var ultimate := wangyin.ultimate_for("wangyin_duanwang")
	assert(ultimate != null, "荧惑秘技应可按 ID 查找")
	assert(ultimate.ultimate_name == "断网重连·全服掉线")
	assert(ultimate.ultimate_texture != null, "新秘技按钮图标应已接入")
	assert(ultimate.ultimate_texture
		== load("res://assets/textures/roles/wangyin_duanwang.png"),
		"全服掉线应使用新接入的秘技图标")
	assert(ultimate.ultimate_art != null, "新秘技应有释放全屏插画")
	assert(ultimate.requires_energy == false, "新秘技不应要求可用电量")
	assert(ultimate.ends_turn_after_use == true, "新秘技使用后应立即结束当前回合")
	assert(ultimate.ultimate_cooldown_rounds == 0, "新秘技每回合限 1 次")
	assert(ultimate.release_conditions.size() == 1)
	assert(ultimate.release_conditions[0].condition_kind
		== UltimateConditionDefinition.Kind.WANGYIN_PAID_ELECTRICITY)
	assert(ultimate.release_conditions[0].required_value == 200)
	assert(ultimate.ultimate_effects.size() == 1,
		"秘技只保留「跳过敌方、获得额外回合」一条效果")
	assert(ultimate.ultimate_effects[0].kind == CardEffectDefinition.Kind.SKIP_ENEMY_TURN)

	var card := load(WANGYIN_CARD) as CardDefinition
	assert(card != null and int(card.get("battery_cost")) == 40)
	var deck := TEST_DECK.single_card_deck(card, 10)

	# 真实支付：4×40=160 未解锁，第 5 张达到 200 解锁。
	var paid_battle := Battle.new()
	assert(paid_battle.start(wangyin, PackedStringArray(["changyou", "changyou"]), -1, deck))
	paid_battle.energy = 300
	paid_battle.secondary_energy = 0
	for _i in 4:
		paid_battle._pay_wangyin_card_cost(card)
	assert(paid_battle._wy_total_spent == 160,
		"实际支付应累计到 160（实际 %d）" % paid_battle._wy_total_spent)
	assert(not paid_battle.can_use_ultimate(), "160 点时秘技不应解锁")
	paid_battle._pay_wangyin_card_cost(card)
	assert(paid_battle._wy_total_spent == 200,
		"第 5 张后应累计到 200（实际 %d）" % paid_battle._wy_total_spent)
	assert(paid_battle.can_use_ultimate(), "达到 200 后秘技应可释放")
	var condition_rows := paid_battle.ultimate_condition_rows(ultimate)
	assert(condition_rows.size() == 1 and int(condition_rows[0]["current"]) == 200,
		"HUD 条件应显示 200/200")

	# 使用：不扣电、不造成伤害、不施加麻痹；立即进入弃牌阶段，随后跳过敌方行动。
	var enemy0 := paid_battle.enemy_state(0)
	var enemy1 := paid_battle.enemy_state(1)
	var enemy0_health := enemy0.health
	var enemy1_health := enemy1.health
	paid_battle.energy = 20
	paid_battle.secondary_energy = 0
	assert(paid_battle.activate_ultimate())
	assert(paid_battle.energy == 20, "使用新秘技不应消耗电量")
	assert(paid_battle.phase == Battle.Phase.PLAYER_DISCARD,
		"使用后应立即结束当前回合并进入弃牌阶段")
	assert(enemy0.health == enemy0_health and enemy1.health == enemy1_health,
		"新秘技不再造成任何伤害")
	assert(enemy0.status_bag.value_of("paralysis") == 0
		and enemy1.status_bag.value_of("paralysis") == 0,
		"新秘技不再施加麻痹")
	assert(paid_battle._skip_enemy_turn_once, "应标记跳过下一次敌方行动")

	# 跳过敌方行动，但敌方回合结束的持续伤害仍结算，玩家污染不增加。
	enemy0.burn = 1
	var health_before_turn := enemy0.health
	var pollution_before := paid_battle.pollution
	assert(paid_battle.confirm_discard(), "弃牌确认应推进到跳过的敌方回合")
	assert(paid_battle.phase == Battle.Phase.PLAYER_PLAY,
		"跳过敌方行动后应进入新的玩家回合")
	assert(paid_battle.round_number == 2)
	assert(enemy0.health < health_before_turn, "敌方回合结束仍应结算灼烧伤害")
	assert(paid_battle.pollution == pollution_before,
		"跳过敌方行动不应增加污染值")

	# 0 电量仍可释放（不要求电量），并获得正常弃牌摸排回合。
	var zero_battle := Battle.new()
	assert(zero_battle.start(wangyin, PackedStringArray(["changyou", "changyou"]), -1, deck))
	zero_battle._wy_total_spent = 200
	zero_battle.energy = 0
	zero_battle.secondary_energy = 0
	assert(zero_battle.can_use_ultimate(), "新秘技不要求可用电量")
	assert(zero_battle.activate_ultimate())
	assert(zero_battle.phase == Battle.Phase.PLAYER_DISCARD,
		"0 电量也应正常获得弃牌摸排回合")
	var zero_enemy := zero_battle.enemy_state(0)
	assert(zero_enemy.health == zero_enemy.current_max_health(),
		"0 电量释放不应造成伤害")

	print("Wangyin ultimate smoke test passed.")
	quit()
