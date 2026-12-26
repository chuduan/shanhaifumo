extends SceneTree

## 网瘾少年秘技「断网重连·全服掉线」冒烟测试。
## 覆盖数据、200 实际支付解锁、均摊伤害、低电减半、麻痹封顶、立即结束回合与跳过敌方。

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const STATUS_CATALOG := "res://data/status_catalog.tres"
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
	assert(wangyin.ultimates.size() == 1, "网瘾少年应有且仅有 1 项秘技")
	var ultimate := wangyin.ultimate_for("wangyin_duanwang")
	assert(ultimate != null, "网瘾秘技应可按 ID 查找")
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
	assert(ultimate.ultimate_effects.size() == 3)
	assert(ultimate.ultimate_effects[0].kind
		== CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES_SPLIT_TOTAL)
	assert(ultimate.ultimate_effects[0].amount == 16
		and ultimate.ultimate_effects[0].amount2 == 8)
	assert(ultimate.ultimate_effects[1].kind
		== CardEffectDefinition.Kind.APPLY_ENEMY_STATUS_CAPPED)
	assert(ultimate.ultimate_effects[1].amount == 1
		and ultimate.ultimate_effects[1].amount2 == 2
		and ultimate.ultimate_effects[1].duration_turns == 2
		and ultimate.ultimate_effects[1].status_id == "paralysis")
	assert(ultimate.ultimate_effects[2].kind == CardEffectDefinition.Kind.SKIP_ENEMY_TURN)

	var card := load(WANGYIN_CARD) as CardDefinition
	assert(card != null and int(card.get("battery_cost")) == 40)
	var deck := TEST_DECK.single_card_deck(card, 10)
	var catalog := load(STATUS_CATALOG) as StatusCatalog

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

	# 2 个敌人：16 均摊为 8/8；不扣电；立即结束当前回合；麻痹 +1。
	paid_battle.energy = 20
	paid_battle.secondary_energy = 0
	assert(paid_battle.activate_ultimate())
	assert(paid_battle.energy == 20, "使用新秘技不应消耗电量")
	assert(paid_battle.phase == Battle.Phase.PLAYER_DISCARD,
		"使用后应立即结束当前回合并进入弃牌阶段")
	assert(not paid_battle.can_use_ultimate(), "当前回合不能再次使用")
	assert(paid_battle.enemy_state(0).health == 17
		and paid_battle.enemy_state(1).health == 17,
		"2 个敌人应各承担 8 点均摊伤害")
	assert(paid_battle.enemy_state(0).status_bag.value_of("paralysis") == 1
		and paid_battle.enemy_state(1).status_bag.value_of("paralysis") == 1)
	assert(paid_battle._skip_enemy_turn_once, "应标记跳过下一次敌方行动")

	# 跳过敌方行动，但敌方回合结束的持续伤害仍结算，玩家污染不增加。
	var first_enemy := paid_battle.enemy_state(0)
	first_enemy.burn = 1
	var health_before_turn := first_enemy.health
	var pollution_before := paid_battle.pollution
	assert(paid_battle.confirm_discard(), "弃牌确认应推进到跳过的敌方回合")
	assert(paid_battle.phase == Battle.Phase.PLAYER_PLAY,
		"跳过敌方行动后应进入新的玩家回合")
	assert(paid_battle.round_number == 2)
	assert(first_enemy.health < health_before_turn, "敌方回合结束仍应结算灼烧伤害")
	assert(paid_battle.pollution == pollution_before,
		"跳过敌方行动不应增加污染值")

	# 低电（19）：总伤害减半为 8，2 个敌人各 4。
	var low_battle := Battle.new()
	assert(low_battle.start(wangyin, PackedStringArray(["changyou", "changyou"]), -1, deck))
	low_battle._wy_total_spent = 200
	low_battle.energy = 19
	low_battle.secondary_energy = 0
	assert(low_battle.activate_ultimate())
	assert(low_battle.enemy_state(0).health == 21
		and low_battle.enemy_state(1).health == 21,
		"低电时总伤害减半为 8，应各 4 点")
	assert(low_battle.energy == 19, "低电时也不消耗电量")

	# 0 电量仍可释放；单个敌人承担全部 8 点低电伤害。
	var zero_battle := Battle.new()
	assert(zero_battle.start(wangyin, PackedStringArray(["changyou"]), -1, deck))
	zero_battle._wy_total_spent = 200
	zero_battle.energy = 0
	zero_battle.secondary_energy = 0
	assert(zero_battle.can_use_ultimate(), "新秘技不要求可用电量")
	assert(zero_battle.activate_ultimate())
	assert(zero_battle.enemy_state(0).health == 17,
		"0 电量单敌人应承受 8 点低电总伤害")

	# 3 个敌人：16 均摊为 6/5/5。
	var three_battle := Battle.new()
	assert(three_battle.start(wangyin,
		PackedStringArray(["changyou", "changyou", "changyou"]), -1, deck))
	three_battle._wy_total_spent = 200
	three_battle.energy = 20
	three_battle.secondary_energy = 0
	assert(three_battle.activate_ultimate())
	assert(three_battle.enemy_state(0).health == 19
		and three_battle.enemy_state(1).health == 20
		and three_battle.enemy_state(2).health == 20,
		"3 个敌人应按 6/5/5 均摊")

	# 已有麻痹：叠至最多 2 层。
	var capped_battle := Battle.new()
	assert(capped_battle.start(wangyin, PackedStringArray(["changyou", "changyou"]), -1, deck))
	capped_battle._wy_total_spent = 200
	capped_battle.energy = 20
	capped_battle.secondary_energy = 0
	capped_battle.enemy_state(0).status_bag.set_value("paralysis", 2, 2,
		catalog.find("paralysis"))
	capped_battle.enemy_state(1).status_bag.set_value("paralysis", 1, 2,
		catalog.find("paralysis"))
	assert(capped_battle.activate_ultimate())
	assert(capped_battle.enemy_state(0).status_bag.value_of("paralysis") == 2)
	assert(capped_battle.enemy_state(1).status_bag.value_of("paralysis") == 2,
		"已有麻痹应最多叠到 2 层")

	print("Wangyin ultimate smoke test passed.")
	quit()
