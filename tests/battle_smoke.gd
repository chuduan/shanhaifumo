extends SceneTree

## 战斗模块冒烟测试：把 `Battle` 的行为钉在 [`01_core_loop.md`] 定死的规则上。
## 运行：godot --headless --script res://tests/battle_smoke.gd
##
## 覆盖：未配置遭遇时的卡组 / 阶段 / 牌堆行为；敌人结算由 enemy_combat_smoke.gd 覆盖。

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const DECK := "res://data/decks/yunlan.tres"
const CARD := "res://data/cards/hand_thunder.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _yunlan() -> RoleDefinition:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应有 data/role_select_settings.tres")
	for role in settings.roles:
		if role.role_id == "yunlan":
			return role
	assert(false, "角色列表里应有云岚")
	return null


func _run_test() -> void:
	# ---- 卡组数据：云岚的**默认**卡组现在是空的（决策 #95），组卡由卡组编辑完成 ----
	var deck := load(DECK) as DeckDefinition
	assert(deck != null, "应有 data/decks/yunlan.tres")
	assert(deck.deck_id == "yunlan", "卡组标识应与角色一致")
	assert(deck.total_count() == 0, "云岚的默认卡组应为空（实际 %d 张）" % deck.total_count())
	assert(deck.passive_card == null, "默认卡组不该带被动卡")
	assert(deck.expand().is_empty(), "空卡组展开后仍是空的")
	# 本测试需要"有牌可打"，用夹具现造一份掌心雷 × 10
	var test_deck := TEST_DECK.thunder_deck(10)
	assert(test_deck.total_count() == 10)
	var card := load(CARD) as CardDefinition
	for one in test_deck.expand():
		assert(one == card, "夹具卡组里 10 张都应是掌心雷")

	# ---- 卡牌效果：伤害 4，注能加成按注入点数结算 ----
	assert(card.effects.size() == 1, "掌心雷应有 1 条效果")
	var effect: CardEffectDefinition = card.effects[0]
	assert(effect.kind == CardEffectDefinition.Kind.DAMAGE, "效果种类应是伤害")
	assert(effect.amount == 4, "基础伤害应是 4")
	assert(effect.inject_bonus == 3, "每注入 1 点炁 +3")

	var role := _yunlan()
	assert(role != null)
	assert(role.deck == deck, "云岚应引用这份卡组")

	# ---- 战斗开始：卡组全部进抽牌堆，其余三堆清空 ----
	var battle := Battle.new()
	var phases: Array[int] = []
	battle.phase_changed.connect(func(next_phase: int) -> void: phases.append(next_phase))
	battle.start(role, PackedStringArray(), -1, test_deck)

	assert(battle.round_number == 1, "开局是第 1 轮")
	assert(battle.total_damage == 0, "开局没有累计伤害")
	var sizes := battle.pile_sizes()
	assert(sizes["draw"] == 6, "10 张卡、抽牌数 4，抽牌堆应剩 6（实际 %d）" % sizes["draw"])
	assert(sizes["hand"] == 4, "抽牌阶段应补到抽牌数 4（实际 %d）" % sizes["hand"])
	assert(sizes["discard"] == 0, "开局弃牌堆应为空")
	assert(sizes["exhaust"] == 0, "开局消耗牌堆应为空")
	assert(battle.hand_size() == 4, "手牌应有 4 张")

	# ---- 阶段顺序：回合开始 → 抽牌 → 出牌（停下等玩家） ----
	assert(phases == [Battle.Phase.PLAYER_TURN_START, Battle.Phase.PLAYER_DRAW,
		Battle.Phase.PLAYER_PLAY], "开局阶段顺序不对：%s" % [phases])
	assert(battle.phase == Battle.Phase.PLAYER_PLAY, "抽完牌应停在出牌阶段")
	assert(battle.is_playable(), "出牌阶段应可出牌")

	# ---- 能量：开局 3 点，**第 1 轮不回复**，第 2 轮起每轮 +1 ----
	assert(role.starting_energy == 3 and role.energy_per_turn == 1)
	assert(battle.energy == 3, "第 1 轮只有开局的 3 点（实际 %d）" % battle.energy)

	# ---- 奥义：每个玩家回合一次，临时炁在玩家回合结束时消失 ----
	assert(role.ultimate_name == "无尽炁海")
	assert(role.ultimate_temporary_energy_multiplier == 1)
	assert(role.ultimate_cooldown_rounds == 0)
	var ultimate_battle := Battle.new()
	ultimate_battle.start(role, PackedStringArray(), -1, test_deck)
	assert(ultimate_battle.can_use_ultimate(), "有非临时炁时应能使用奥义")
	assert(ultimate_battle.activate_ultimate(), "奥义应成功生效")
	assert(ultimate_battle.energy == 6 and ultimate_battle.temporary_energy == 3,
		"3 点常规炁应产生 3 点临时炁")
	assert(not ultimate_battle.can_use_ultimate()
		and not ultimate_battle.activate_ultimate(), "同一玩家回合不能重复使用奥义")
	assert(ultimate_battle.extract_point(), "临时炁应能被提取")
	assert(ultimate_battle.energy == 5 and ultimate_battle.temporary_energy == 2,
		"提取临时炁后总炁与临时炁都应减少 1")
	_end_turn(ultimate_battle)
	assert(ultimate_battle.temporary_energy == 0 and ultimate_battle.energy == 4,
		"回合结束应退还待注入临时炁、清除临时炁，再回复下一轮能量")
	assert(ultimate_battle.can_use_ultimate(), "下一玩家回合应重新可用奥义")
	assert(ultimate_battle.activate_ultimate())
	assert(ultimate_battle.energy == 8 and ultimate_battle.temporary_energy == 4,
		"第二次奥义应按当前 4 点非临时炁计算")

	# ---- 出牌：掌心雷有目标，必须先瞄准再释放 ----
	var hand_card: CardDefinition = battle.piles.hand.get_cards()[0]
	assert(card.needs_target(), "掌心雷需要指定目标")
	assert(not battle.play_card(hand_card), "有目标的卡不能直接 play_card")

	phases.clear()
	assert(battle.extract_point() and battle.extract_point(), "应能在点卡前提取两点炁")
	assert(battle.energy == 1 and battle.extracted_points() == 2,
		"提取两点后应扣除当前能量并累计待注入点数")
	assert(battle.cancel_extraction(), "点卡前应能返还 1 点提取的炁")
	assert(battle.energy == 2 and battle.extracted_points() == 1,
		"单次取消提取只应返还 1 点炁")
	assert(battle.cancel_extraction(), "重复取消提取应逐点返还")
	assert(battle.energy == 3 and battle.extracted_points() == 0,
		"两次取消提取后应逐点返还全部能量")
	assert(battle.extract_point() and battle.extract_point(), "应能重新提取两点炁")
	assert(battle.begin_aim(hand_card), "出牌阶段应能拿起手牌里的牌")
	assert(battle.aimed_card() == hand_card, "正在瞄准这张卡")
	assert(battle.pile_sizes()["hand"] == 4, "瞄准中的卡**仍在手牌里**（四堆守恒）")
	assert(battle.extracted_points() == 2,
		"点卡后提取的炁仍应保持待注入状态")
	assert(not battle.extract_point(), "瞄准中不能再提取炁")
	assert(battle.energy == 1, "瞄准时提取应失败且不扣能量")
	assert(battle.aimed_damage() == 10, "使用卡牌时注入两点应预计 10 点伤害")

	# 取消使用：提取的炁不退回，仍可围绕鼠标等待下一张卡
	battle.cancel_aim()
	assert(battle.aimed_card() == null and battle.energy == 1 and battle.extracted_points() == 2,
		"取消瞄准应保留已提取的炁且不退还")
	assert(battle.pile_sizes()["hand"] == 4, "取消后手牌张数不变")

	# 使用卡牌时才注入并消耗所有提取点数。
	assert(battle.begin_aim(hand_card))
	battle.release_aim()
	assert(battle.aimed_card() == null, "释放后不再瞄准")
	assert(battle.extracted_points() == 0, "使用卡牌后已提取的炁应全部消耗")
	assert(battle.pile_sizes()["hand"] == 3, "释放后手牌应少一张")
	assert(battle.pile_sizes()["discard"] == 1, "释放的牌应进弃牌堆")
	assert(battle.last_damage == 10, "注入 2 点时造成 10 点（实际 %d）" % battle.last_damage)
	assert(battle.total_damage == 10, "累计伤害应为 10")
	assert(phases.is_empty(), "出牌不改变阶段（效果在出牌阶段即时结算）")

	# 不在手牌里的牌不能出 / 不能瞄准
	var stranger := CardDefinition.new()
	stranger.card_id = "not_in_hand"
	assert(not battle.begin_aim(stranger), "不在手牌里的牌不能瞄准")
	assert(battle.total_damage == 10, "出牌失败不该产生伤害")
	assert(battle.pile_sizes()["hand"] == 3, "出牌失败不该改变手牌")

	# ---- 牌堆守恒：任何时刻四堆总数 = 卡组张数 ----
	var total := 0
	for key in ["draw", "discard", "hand", "exhaust"]:
		total += battle.pile_sizes()[key]
	assert(total == 10, "四堆总数应恒为 10（实际 %d）" % total)

	# ---- 结束回合：走完玩家回合剩余阶段 + 敌人回合 3 阶段 → 下一轮 ----
	assert(battle.extract_point(), "结束回合前可以存在待注入炁")
	phases.clear()
	_end_turn(battle)
	assert(battle.extracted_points() == 0, "结束回合应退回未注入的炁")
	assert(phases == [
		Battle.Phase.PLAYER_RESOLVE, Battle.Phase.PLAYER_DISCARD,
		Battle.Phase.ENEMY_TURN_START, Battle.Phase.ENEMY_ACT, Battle.Phase.ENEMY_TURN_END,
		Battle.Phase.PLAYER_TURN_START, Battle.Phase.PLAYER_DRAW, Battle.Phase.PLAYER_PLAY,
	], "结束回合后的阶段顺序不对：%s" % [phases])
	assert(battle.round_number == 2, "敌人回合结束应进入第 2 轮")
	assert(battle.phase == Battle.Phase.PLAYER_PLAY, "第 2 轮应停在出牌阶段")
	assert(battle.energy == 2, "结束回合退还 1 点后，第 2 轮回复 1 点（实际 %d）" % battle.energy)
	assert(battle.hand_size() == 4, "第 2 轮抽牌阶段应把手牌补回 4（实际 %d）" % battle.hand_size())
	total = 0
	for key in ["draw", "discard", "hand", "exhaust"]:
		total += battle.pile_sizes()[key]
	assert(total == 10, "跨轮之后四堆总数仍应是 10（实际 %d）" % total)

	# ---- 消耗：进消耗牌堆的牌不再回来（规则 4） ----
	# 同名卡是同一个资源实例，所以这里**按张数**核对，不比对引用（见上面那条注释）。
	var hand_before := battle.hand_size()
	var exhaust_before: int = battle.pile_sizes()["exhaust"]
	var discard_before: int = battle.pile_sizes()["discard"]
	var to_exhaust: CardDefinition = battle.piles.hand.get_cards()[0]
	assert(battle.piles.exhaust_card(to_exhaust), "应能把一张手牌消耗掉")
	assert(battle.pile_sizes()["exhaust"] == exhaust_before + 1, "消耗的牌应进消耗牌堆")
	assert(battle.hand_size() == hand_before - 1, "消耗后手牌应少一张")
	assert(battle.pile_sizes()["discard"] == discard_before, "消耗的牌不该进弃牌堆")
	var after_exhaust := 0
	for key in ["draw", "discard", "hand", "exhaust"]:
		after_exhaust += battle.pile_sizes()[key]
	assert(after_exhaust == 10, "消耗之后四堆总数仍应是 10（实际 %d）" % after_exhaust)

	# ---- 未载入遭遇时不应误判胜负 ----
	assert(not battle.is_victory(), "没有载入遭遇时不能判胜")
	assert(not battle.is_defeat(), "没有载入遭遇时不能判负")

	# ---- 非出牌阶段不能出牌 / 结束回合 ----
	var fresh := Battle.new()
	assert(not fresh.is_playable(), "未开始时不是出牌阶段")
	assert(not fresh.begin_aim(card), "未开始不能瞄准")
	_end_turn(fresh)
	assert(fresh.phase == Battle.Phase.NOT_STARTED, "未开始时结束回合不该推进阶段")
	fresh.cancel_aim()
	assert(fresh.energy == 0, "没有在瞄准时取消不改变能量")

	# ---- 空卡组：不崩、抽不到牌 ----
	var empty_role := RoleDefinition.new()
	var empty_battle := Battle.new()
	empty_battle.start(empty_role)
	assert(empty_battle.phase == Battle.Phase.PLAYER_PLAY, "空卡组也应走到出牌阶段")
	assert(empty_battle.hand_size() == 0, "空卡组抽不到手牌")
	assert(empty_battle.energy == 0, "没有角色数值时能量为 0")

	print("Battle smoke test passed.")
	quit()


## 结束出牌阶段；弃牌阶段是可选操作，测试里一律「一张都不弃」直接确认。
func _end_turn(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())
