extends SceneTree

## 战斗模块冒烟测试：把 `Battle` 的行为钉在 [`01_core_loop.md`] 定死的规则上。
## 运行：godot --headless --script res://tests/battle_smoke.gd
##
## 覆盖：未配置遭遇时的卡组 / 阶段 / 牌堆行为；敌人结算由 enemy_combat_smoke.gd 覆盖。

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const DECK := "res://data/decks/yunlan.tres"
const CARD := "res://data/cards/hand_thunder.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")


var _shield_events: Array[int] = []
var _hit_events: Array = []


func _initialize() -> void:
	call_deferred("_run_test")


func _on_test_shield_gained(amount: int) -> void:
	_shield_events.append(amount)


func _on_test_player_hit_visual(index: int, amount: int, absorbed: int, health_loss: int,
		hit_index: int, hit_total: int) -> void:
	_hit_events.append({
		"index": index,
		"amount": amount,
		"absorbed": absorbed,
		"health_loss": health_loss,
		"hit_index": hit_index,
		"hit_total": hit_total,
	})


func _yunlan() -> RoleDefinition:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应有 data/role_select_settings.tres")
	for role in settings.roles:
		if role.role_id == "yunlan":
			return role
	assert(false, "角色列表里应有云岚")
	return null


func _run_test() -> void:
	# ---- 卡组数据：云岚的**默认**卡组是 10 张主动卡 + 1 张被动（决策 #95 修订）----
	var deck := load(DECK) as DeckDefinition
	assert(deck != null, "应有 data/decks/yunlan.tres")
	assert(deck.deck_id == "yunlan", "卡组标识应与角色一致")
	assert(deck.total_count() == 10,
		"云岚的默认卡组应有 10 张主动卡（实际 %d 张）" % deck.total_count())
	assert(deck.passive_card != null and deck.passive_card.is_passive,
		"默认卡组应带 1 张被动卡")
	assert(deck.matches_requirement(1, 10), "默认卡组应满足「1 被动 + 10 主动」")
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

	# ---- 秘技：每个玩家回合一次，临时炁在玩家回合结束时消失 ----
	var yunlan_ultimate := role.ultimate_for("yunlan_ultimate")
	assert(yunlan_ultimate != null and yunlan_ultimate.ultimate_name == "无尽炁海")
	assert(yunlan_ultimate.ultimate_temporary_energy_multiplier == 1)
	assert(yunlan_ultimate.ultimate_cooldown_rounds == 3)
	var ultimate_battle := Battle.new()
	ultimate_battle.start(role, PackedStringArray(), -1, test_deck)
	assert(ultimate_battle.can_use_ultimate(), "有非临时炁时应能使用秘技")
	assert(ultimate_battle.activate_ultimate(), "秘技应成功生效")
	assert(ultimate_battle.energy == 6 and ultimate_battle.temporary_energy == 3,
		"3 点常规炁应产生 3 点临时炁")
	assert(not ultimate_battle.can_use_ultimate()
		and not ultimate_battle.activate_ultimate(), "同一玩家回合不能重复使用秘技")
	assert(ultimate_battle.extract_point(), "临时炁应能被提取")
	assert(ultimate_battle.energy == 5 and ultimate_battle.temporary_energy == 2,
		"提取临时炁后总炁与临时炁都应减少 1")
	_end_turn(ultimate_battle)
	assert(ultimate_battle.temporary_energy == 0 and ultimate_battle.energy == 4,
		"回合结束应退还待注入临时炁、清除临时炁，再回复下一轮能量")
	assert(not ultimate_battle.can_use_ultimate(), "新增 3 回合冷却：第 2 轮仍不可用")
	_end_turn(ultimate_battle)
	assert(not ultimate_battle.can_use_ultimate(), "新增 3 回合冷却：第 3 轮仍不可用")
	_end_turn(ultimate_battle)
	assert(ultimate_battle.can_use_ultimate(), "冷却 3 回合后应重新可用秘技")
	assert(ultimate_battle.activate_ultimate())
	assert(ultimate_battle.energy == 12 and ultimate_battle.temporary_energy == 6,
		"第二次秘技应按当前 6 点非临时炁计算")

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
	assert(not empty_battle.has_secondary_energy(), "没有第二种能量的角色不该有第二池")
	assert(empty_battle.energy_of_kind(1) == 0)
	assert(not empty_battle.has_energy_depletion(), "未配置出牌数的角色不拥有能量枯竭")
	assert(empty_battle.can_play_more_cards(), "max_cards_per_turn 为 0 时不限制出牌")

	# ---- 两种能量：阴 / 阳分开计数、各自提取与放回（决策 #103，无极）----
	var wuji := _role("wuji")
	assert(wuji != null, "角色列表里应有无极")
	assert(wuji.max_cards_per_turn == 3, "无极每回合最多打 3 张")
	assert(wuji.required_active_card_count == 8, "无极的卡组数量应是 8")
	var dual := Battle.new()
	assert(dual.start(wuji, PackedStringArray(), -1, TEST_DECK.thunder_deck(12)))
	assert(dual.has_secondary_energy(), "无极应有两种能量")
	assert(dual.energy == 1 and dual.secondary_energy == 1, "开局各 1 点阴与阳")
	assert(dual.secondary_energy_name() == "阳")
	assert(dual.energy_of_kind(0) == 1 and dual.energy_of_kind(1) == 1)

	# 分开提取：没有「阴阳无极」时，两种能量**不能同时**提取（决策 #137）
	assert(dual.extract_point(1), "应能从阳里提取 1 点")
	assert(dual.energy == 1 and dual.secondary_energy == 0, "提取阳不该动阴")
	assert(dual.extracted_points() == 1 and dual.extracted_points_of_kind(1) == 1,
		"已提取的点数应记在阳这一池")
	assert(not dual.extract_point(1), "阳已经空了，不能再提取")
	assert(dual.extract_point(0), "阴还有 1 点")
	assert(dual.extracted_points_of_kind(0) == 1 and dual.extracted_points_of_kind(1) == 0,
		"没有「阴阳无极」时，提取阴应先退回已提取的阳")
	assert(dual.secondary_energy == 1 and dual.energy == 0, "退回的阳应回到阳池")

	# 放回：只退还给对应那一池
	assert(dual.cancel_extraction(0), "应能把阴的 1 点放回")
	assert(dual.extracted_points_of_kind(0) == 0, "阴的待注入点数应清零")
	assert(not dual.cancel_extraction(0), "阴已经没有待注入的点数了")

	# 带「阴阳无极」时可以同时提取两种能量
	var dual_deck := DeckDefinition.new()
	dual_deck.deck_id = "wuji"
	dual_deck.entries = []
	var dual_entry := DeckEntryDefinition.new()
	dual_entry.card = load("res://data/cards/qian.tres")
	dual_entry.count = 1
	dual_deck.entries.append(dual_entry)
	dual_deck.passive_card = load("res://data/cards/yinyangwuji.tres")
	var dual_passive := Battle.new()
	assert(dual_passive.start(wuji, PackedStringArray(), -1, dual_deck))
	assert(dual_passive.extract_point(1) and dual_passive.extract_point(0),
		"带「阴阳无极」时应能同时提取阴与阳")
	assert(dual_passive.extracted_points_of_kind(0) == 1
		and dual_passive.extracted_points_of_kind(1) == 1,
		"两池的待注入点数应分别记账")

	# ---- 「能量枯竭」（决策 #105）：层数 = 本回合还能打几张 ----
	assert(dual.has_energy_depletion(), "配了出牌数的角色应带能量枯竭")
	assert(dual.cards_per_turn() == 3, "无极的出牌数是 3")
	assert(dual.player_energy_depletion == 3, "开局层数应等于出牌数（实际 %d）"
		% dual.player_energy_depletion)
	var combat_rules := load("res://data/combat_rules.tres") as CombatRules
	assert(combat_rules != null)
	assert(not combat_rules.negative_player_status_ids.has("energy_depletion"),
		"能量枯竭不可移除：不在可被静炁凝神移除的负面状态列表里")

	# ---- 能量枯竭归零后仍可出牌；每张超额卡受到最大污染值 5% 的伤害 ----
	assert(dual.can_play_more_cards(), "开局还能出牌")
	for played in 3:
		var next_card: CardDefinition = dual.piles.hand.get_cards()[0]
		assert(dual.begin_aim(next_card), "第 %d 张应能拿起" % (played + 1))
		assert(dual.release_aim(null), "第 %d 张应能打出" % (played + 1))
		assert(dual.played_cards_this_turn() == played + 1)
		assert(dual.player_energy_depletion == 3 - (played + 1),
			"每打出一张应少一层能量枯竭（实际 %d）" % dual.player_energy_depletion)
	assert(dual.can_play_more_cards(), "层数归零后仍允许出牌")
	var fourth_card: CardDefinition = dual.piles.hand.get_cards()[0]
	var pollution_before_overplay := dual.pollution
	assert(dual.begin_aim(fourth_card), "归零后的第 4 张牌仍应能拿起")
	assert(dual.release_aim(null), "归零后的第 4 张牌仍应能打出")
	assert(dual.pollution - pollution_before_overplay == 5,
		"超额出牌应受到最大污染值 5%（100 上限时为 5 点）")
	assert(dual.player_energy_depletion == 0, "超额出牌后层数仍保持为 0")
	# 护盾按通用伤害规则先吸收超额出牌伤害。
	dual.player_shield = 10
	var shielded_pollution := dual.pollution
	var fifth_card: CardDefinition = dual.piles.hand.get_cards()[0]
	assert(dual.begin_aim(fifth_card) and dual.release_aim(null),
		"再次超额出牌仍应成功")
	assert(dual.player_shield == 5 and dual.pollution == shielded_pollution,
		"超额出牌伤害应先扣护盾，再扣污染值")

	# 下一回合清零
	dual.end_turn()
	if dual.phase == Battle.Phase.PLAYER_DISCARD:
		assert(dual.confirm_discard())
	assert(dual.round_number > 1, "应进入下一回合")
	while not dual.is_playable() and dual.phase != Battle.Phase.FINISHED:
		break
	assert(dual.played_cards_this_turn() == 0, "新回合的出牌计数应清零")
	assert(dual.player_energy_depletion == 3, "回合开始时能量枯竭应恢复到出牌数（实际 %d）"
		% dual.player_energy_depletion)
	assert(dual.can_play_more_cards(), "新回合又可以出牌了")

	# ---- 现世本我：本回合出牌数 +1 应把能量枯竭加回去（不是再减）----
	var xianshi_role := _role("yinian")
	assert(xianshi_role != null, "角色列表里应有一念")
	var xianshi_deck := DeckDefinition.new()
	xianshi_deck.deck_id = "yinian"
	xianshi_deck.entries = []
	var xianshi_entry := DeckEntryDefinition.new()
	xianshi_entry.card = load("res://data/cards/yinian_xianshi.tres") as CardDefinition
	xianshi_entry.count = 1
	xianshi_deck.entries.append(xianshi_entry)
	var xianshi_battle := Battle.new()
	assert(xianshi_battle.start(xianshi_role, PackedStringArray(["changyou"]), -1, xianshi_deck))
	assert(xianshi_battle.player_energy_depletion == 3, "一念开局能量枯竭应为 3")
	var xianshi_card := load("res://data/cards/yinian_xianshi.tres") as CardDefinition
	assert(xianshi_battle.piles.hand.has_card(xianshi_card), "现世本我应在手牌里")
	assert(xianshi_battle.play_card(xianshi_card), "现世本我应能直接打出")
	assert(xianshi_battle.player_energy_depletion == 3,
		"打出消耗 1 层、效果 +1 层后能量枯竭应回到 3（实际 %d）"
		% xianshi_battle.player_energy_depletion)

	# ---- 进化禅心悟道：打出后「消失」进消耗牌堆；基础禅心悟道仍进弃牌堆循环（决策 #305）----
	var chanxin_role := _role("yinian")
	assert(chanxin_role != null, "角色列表里应有一念")
	var daohua_deck := DeckDefinition.new()
	daohua_deck.deck_id = "yinian_chanxin"
	daohua_deck.entries = []
	var daohua_entry := DeckEntryDefinition.new()
	daohua_entry.card = load("res://data/cards/yinian_daohua_puti.tres") as CardDefinition
	daohua_entry.count = 1
	daohua_deck.entries.append(daohua_entry)
	var daohua_battle := Battle.new()
	assert(daohua_battle.start(chanxin_role, PackedStringArray(["changyou"]), -1, daohua_deck))
	var daohua_card := load("res://data/cards/yinian_daohua_puti.tres") as CardDefinition
	assert(daohua_battle.piles.hand.has_card(daohua_card), "道化菩提应在手牌里")
	assert(daohua_battle.play_card(daohua_card), "道化菩提应能作为首牌打出")
	assert(daohua_battle.piles.exhaust_pile.has_card(daohua_card),
		"道化菩提打出后应进消耗牌堆（消失）")
	assert(not daohua_battle.piles.discard_pile.has_card(daohua_card),
		"道化菩提不应留在弃牌堆里")
	assert(daohua_battle.piles.exhaust_pile.size() == 1, "消耗牌堆应恰有 1 张")
	# 基础禅心悟道：没有消失条款，打出后照常进弃牌堆循环（用户裁定不消耗）。
	var base_battle := Battle.new()
	var base_deck := DeckDefinition.new()
	base_deck.deck_id = "yinian_chanxin_base"
	base_deck.entries = []
	var base_entry := DeckEntryDefinition.new()
	base_entry.card = load("res://data/cards/yinian_chanxin.tres") as CardDefinition
	base_entry.count = 1
	base_deck.entries.append(base_entry)
	assert(base_battle.start(chanxin_role, PackedStringArray(["changyou"]), -1, base_deck))
	var base_card := load("res://data/cards/yinian_chanxin.tres") as CardDefinition
	if base_battle.piles.hand.has_card(base_card):
		assert(base_battle.play_card(base_card), "基础禅心悟道应能打出")
		assert(base_battle.piles.discard_pile.has_card(base_card),
			"基础禅心悟道打出后应进弃牌堆（不消耗）")
		assert(base_battle.piles.exhaust_pile.size() == 0, "基础禅心悟道不应进消耗牌堆")

	# ---- 能量枯竭：超额出牌反噬后仍应结算牌面效果（BUG-34）----
	var overplay_effect_battle := Battle.new()
	assert(overplay_effect_battle.start(_role("wuji"), PackedStringArray(["changyou"]),
		-1, TEST_DECK.thunder_deck(20)))
	for effect_step in 3:
		var effect_normal_card: CardDefinition = overplay_effect_battle.piles.hand.get_cards()[0]
		assert(overplay_effect_battle.begin_aim(effect_normal_card))
		assert(overplay_effect_battle.release_aim(null, 0))
	assert(overplay_effect_battle.player_energy_depletion == 0,
		"前三张牌打完能量枯竭应归零")
	var effect_enemy := overplay_effect_battle.enemy_state(0)
	var effect_enemy_health := effect_enemy.health
	var effect_pollution_before := overplay_effect_battle.pollution
	var overplay_card: CardDefinition = overplay_effect_battle.piles.hand.get_cards()[0]
	assert(overplay_effect_battle.begin_aim(overplay_card),
		"能量枯竭归零后仍应能拿起下一张牌")
	assert(overplay_effect_battle.release_aim(null, 0),
		"能量枯竭归零后仍应能打出下一张牌")
	assert(overplay_effect_battle.pollution - effect_pollution_before == 5,
		"超额出牌应先受到最大污染值 5% 的反噬")
	assert(effect_enemy.health == effect_enemy_health - 4,
		"反噬后仍应结算牌面伤害（生命 %d → %d）" % [
			effect_enemy_health, effect_enemy.health])
	assert(overplay_effect_battle.phase == Battle.Phase.PLAYER_PLAY,
		"反噬未致死时应继续留在出牌阶段")
	# 反噬被护盾完全吸收时也不能跳过牌面效果。
	overplay_effect_battle.player_shield = 10
	var shielded_pollution_before := overplay_effect_battle.pollution
	var shielded_enemy_health := effect_enemy.health
	var shielded_card: CardDefinition = overplay_effect_battle.piles.hand.get_cards()[0]
	assert(overplay_effect_battle.begin_aim(shielded_card))
	assert(overplay_effect_battle.release_aim(null, 0))
	assert(overplay_effect_battle.player_shield == 5
			and overplay_effect_battle.pollution == shielded_pollution_before,
		"超额反噬应优先由护盾吸收")
	assert(effect_enemy.health == shielded_enemy_health - 4,
		"反噬被护盾完全吸收时仍应结算牌面伤害")
	# 反噬直接打死玩家：结束战斗并中止牌面效果。
	var overplay_lethal_battle := Battle.new()
	assert(overplay_lethal_battle.start(_role("wuji"), PackedStringArray(["changyou"]),
		-1, TEST_DECK.thunder_deck(20)))
	for lethal_step in 3:
		var lethal_normal_card: CardDefinition = overplay_lethal_battle.piles.hand.get_cards()[0]
		assert(overplay_lethal_battle.begin_aim(lethal_normal_card))
		assert(overplay_lethal_battle.release_aim(null, 0))
	var lethal_enemy := overplay_lethal_battle.enemy_state(0)
	overplay_lethal_battle.pollution = overplay_lethal_battle.pollution_max - 4
	var lethal_enemy_health := lethal_enemy.health
	var lethal_card: CardDefinition = overplay_lethal_battle.piles.hand.get_cards()[0]
	assert(overplay_lethal_battle.begin_aim(lethal_card))
	assert(overplay_lethal_battle.release_aim(null, 0))
	assert(overplay_lethal_battle.is_defeat(),
		"超额反噬把污染打满时应判负")
	assert(overplay_lethal_battle.phase == Battle.Phase.FINISHED,
		"反噬致死后战斗应结束")
	assert(lethal_enemy.health == lethal_enemy_health,
		"反噬致死时不应再结算牌面效果")

	# ---- 「进度」（03_rules.md）：造成伤害 1:1 累积，攒够阈值换能量、余数保留 ----
	var progress_battle := Battle.new()
	assert(progress_battle.start(_yunlan(), PackedStringArray(["changyou"]), -1, test_deck))
	assert(progress_battle.progress == 0, "进度每场战斗应从 0 开始")
	assert(progress_battle.progress_name() == "进度")
	assert(progress_battle.progress_threshold() == 10, "云岚每 10 点进度换 1 点炁")
	assert(progress_battle.progress_ratio_text() == "0/10", "HUD 比例文本应是「0/10」")
	var progress_enemy := progress_battle.enemy_state(0)
	var progress_card: CardDefinition = progress_battle.piles.hand.get_cards()[0]
	var progress_health_before := progress_enemy.health
	assert(progress_battle.begin_aim(progress_card), "进度用例应能拿起第一张手牌")
	assert(progress_battle.release_aim(null, 0), "进度用例应能把牌打到敌人身上")
	var progress_dealt := progress_health_before - progress_enemy.health
	assert(progress_dealt > 0, "打出一张掌心雷应造成实际伤害")
	assert(progress_battle.progress == progress_dealt,
		"云岚造成 %d 点伤害应攒 %d 点进度（实际 %d）"
			% [progress_dealt, progress_dealt, progress_battle.progress])

	# 推到 9 点再造成伤害：攒够 10 点即兑换 1 点炁，余数保留
	progress_battle.progress = 9
	progress_battle.energy = 3
	var progress_energy_before := progress_battle.energy
	var progress_health_before_second := progress_battle.enemy_state(0).health
	var progress_card_second: CardDefinition = progress_battle.piles.hand.get_cards()[0]
	assert(progress_battle.begin_aim(progress_card_second))
	assert(progress_battle.release_aim(null, 0))
	var progress_dealt_second := progress_health_before_second \
		- progress_battle.enemy_state(0).health
	assert(progress_dealt_second > 0)
	var progress_total := 9 + progress_dealt_second
	var progress_exchanges := progress_total / 10
	assert(progress_exchanges == 1, "9 点基础上再造成 %d 点伤害应只跨过 1 个阈值"
		% progress_dealt_second)
	assert(progress_battle.energy == progress_energy_before + 1,
		"攒够 10 点应换 1 点炁（实际 %d，兑换前 %d）" % [
			progress_battle.energy, progress_energy_before])
	assert(progress_battle.progress == progress_total - 10,
		"兑换后进度应保留余数（实际 %d，期望 %d）" % [
			progress_battle.progress, progress_total - 10])
	assert(progress_battle.progress_ratio_text() == "%d/10" % (progress_total - 10))

	# 新一场战斗从 0 开始（不跨战斗保留）
	var progress_reset_probe := Battle.new()
	assert(progress_reset_probe.start(_yunlan(), PackedStringArray(), -1, test_deck))
	assert(progress_reset_probe.progress == 0, "新一场战斗的进度应从 0 开始")

	# 无极：一次兑换**阴、阳各 +1**
	var progress_wuji := Battle.new()
	assert(progress_wuji.start(wuji, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(12)))
	assert(progress_wuji.has_secondary_energy(), "无极应有两种能量")
	assert(progress_wuji.progress == 0 and progress_wuji.progress_threshold() == 10)
	progress_wuji.progress = 9
	var progress_wuji_energy_before := progress_wuji.energy
	var progress_wuji_secondary_before := progress_wuji.secondary_energy
	var progress_wuji_health_before := progress_wuji.enemy_state(0).health
	var progress_wuji_card: CardDefinition = progress_wuji.piles.hand.get_cards()[0]
	assert(progress_wuji.begin_aim(progress_wuji_card))
	assert(progress_wuji.release_aim(null, 0))
	var progress_wuji_dealt := progress_wuji_health_before \
		- progress_wuji.enemy_state(0).health
	assert(progress_wuji_dealt > 0)
	var progress_wuji_total := 9 + progress_wuji_dealt
	var progress_wuji_exchanges := progress_wuji_total / 10
	assert(progress_wuji_exchanges == 1, "无极在 9 点基础上再受伤应只兑换 1 次")
	assert(progress_wuji.energy == progress_wuji_energy_before + 1,
		"无极一次兑换应给阴 +1（实际 %d，兑换前 %d）" % [
			progress_wuji.energy, progress_wuji_energy_before])
	assert(progress_wuji.secondary_energy == progress_wuji_secondary_before + 1,
		"无极一次兑换应给阳 +1（实际 %d，兑换前 %d）" % [
			progress_wuji.secondary_energy, progress_wuji_secondary_before])
	assert(progress_wuji.progress == progress_wuji_total - 10,
		"无极兑换后进度同样保留余数（实际 %d，期望 %d）" % [
			progress_wuji.progress, progress_wuji_total - 10])

	# 兑换时**两池都受各自上限约束**：阴 4 / 阳 5 再兑换一次，阴到 5、阳不能变成 6。
	var progress_cap_battle := Battle.new()
	assert(progress_cap_battle.start(wuji, PackedStringArray(), -1, dual_deck))
	progress_cap_battle.energy = 4
	progress_cap_battle.secondary_energy = 5
	progress_cap_battle.progress = 9
	progress_cap_battle._gain_progress(1)
	assert(progress_cap_battle.energy == 5, "阴池应被夹到上限 5（实际 %d）"
		% progress_cap_battle.energy)
	assert(progress_cap_battle.secondary_energy == 5,
		"阳池也应被夹到上限 5（实际 %d）" % progress_cap_battle.secondary_energy)
	assert(progress_cap_battle.progress == 0, "进度仍应扣除本次兑换阈值")

	# 回合结束退还全部已提取能量：两池都要退，不能只退阴。
	var refund_all_battle := Battle.new()
	assert(refund_all_battle.start(wuji, PackedStringArray(), -1, dual_deck))
	assert(refund_all_battle.extract_point(0) and refund_all_battle.extract_point(1),
		"应能同时提取阴与阳")
	var refund_yin_before := refund_all_battle.energy
	var refund_yang_before := refund_all_battle.secondary_energy
	refund_all_battle.end_turn()
	assert(refund_all_battle.extracted_points() == 0,
		"回合结束后不应还有待注入能量")
	assert(refund_all_battle.energy == refund_yin_before + 1,
		"回合结束应退回阴池 1 点")
	assert(refund_all_battle.secondary_energy == refund_yang_before + 1,
		"回合结束应退回阳池 1 点（不能漏退）")

	# 阈值为 0 的角色完全不启用进度
	var no_progress_role := RoleDefinition.new()
	var no_progress_battle := Battle.new()
	assert(no_progress_battle.start(no_progress_role, PackedStringArray(), -1, test_deck))
	assert(no_progress_battle.progress_threshold() == 0)
	assert(no_progress_battle.progress_ratio_text() == "",
		"不启用进度时 HUD 比例文本应为空")
	no_progress_battle._gain_progress(5)
	assert(no_progress_battle.progress == 0 and no_progress_battle.energy == 0,
		"阈值为 0 的角色不该累积 / 兑换进度")

	# ---- 决策 C5：流血属于伤害，先扣护盾、不足的部分才转为污染值 ----
	var bleed_battle := Battle.new()
	assert(bleed_battle.start(role, PackedStringArray(["changyou"]), -1, test_deck))
	var bleed_per_layer: int = Battle.COMBAT_RULES.player_bleed_pollution_per_layer
	bleed_battle.player_shield = 3
	bleed_battle.retained_shield = 0
	bleed_battle.player_bleed = 2
	var bleed_pollution_before := bleed_battle.pollution
	assert(bleed_battle._player_resolve_judgement(), "流血结算不该直接结束战斗")
	var bleed_total := 2 * bleed_per_layer
	assert(bleed_battle.player_shield == 0, "流血应先扣光护盾")
	assert(bleed_battle.pollution == bleed_pollution_before + maxi(bleed_total - 3, 0),
		"护盾抵掉部分后，剩余流血才进污染（污染 %d → %d）" % [
			bleed_pollution_before, bleed_battle.pollution])

	# ---- 决策 C6：敌方护盾在持有者自己的回合开始清除 ----
	var shield_battle := Battle.new()
	assert(shield_battle.start(role, PackedStringArray(["changyou"]), -1, test_deck))
	var shield_enemy := shield_battle.enemy_state(0)
	shield_enemy.shield = 12
	shield_enemy.shield_granted_round = shield_battle.round_number
	shield_battle._enemy_turn_start()
	assert(shield_enemy.shield == 12, "同一回合拿到的护盾，当回合的敌人回合开始时仍在")
	shield_battle.round_number += 1
	shield_battle._enemy_turn_start()
	assert(shield_enemy.shield == 0, "下一回合的敌人回合开始时，上一回合的护盾应清除")

	# ---- 音效信号：玩家实际获得护盾、敌人攻击命中玩家 ----
	var audio_battle := Battle.new()
	assert(audio_battle.start(role, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck()))
	audio_battle.player_shield_gained.connect(_on_test_shield_gained)
	var gained := audio_battle._gain_card_shield(3)
	assert(gained >= 3, "3 点基础护盾至少应得到 3 点（实际 %d）" % gained)
	assert(_shield_events.size() == 1 and _shield_events[0] > 0,
		"实际获得护盾应发一次 player_shield_gained（实际 %s）" % [_shield_events])
	var zero_before := _shield_events.size()
	assert(audio_battle._gain_player_shield(0) == 0)
	assert(_shield_events.size() == zero_before,
		"护盾没有增加时不应发 player_shield_gained")

	audio_battle.player_hit_visual.connect(_on_test_player_hit_visual)
	var enemy_attack := EnemyCombatAction.new()
	enemy_attack.intent_name = "smoke_test_attack"
	enemy_attack.damage_per_hit = 5
	audio_battle._apply_enemy_action(audio_battle.enemy_state(0), enemy_attack)
	assert(_hit_events.size() == 1, "敌人一段攻击应发一次 player_hit_visual（实际 %d 次）"
		% _hit_events.size())
	var hit_event: Dictionary = _hit_events[0]
	assert(hit_event["index"] == 0, "命中信号的敌人下标应为 0（实际 %s）" % hit_event["index"])
	assert(hit_event["amount"] > 0, "命中信号的原始伤害应大于 0")
	assert(hit_event["hit_index"] == 1 and hit_event["hit_total"] == 1,
		"单段攻击的段序号 / 总段数应为 1/1（实际 %s/%s）" % [
			hit_event["hit_index"], hit_event["hit_total"]])

	print("Battle smoke test passed.")
	quit()


func _role(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应有 data/role_select_settings.tres")
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


## 结束出牌阶段；弃牌阶段是可选操作，测试里一律「一张都不弃」直接确认。
func _end_turn(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())
