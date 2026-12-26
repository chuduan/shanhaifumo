extends SceneTree

## 无极卡牌冒烟测试：卡面状态、三种注入路（阳 / 阴 / 阴阳）、以及新状态与结算的挂点。
## 运行：godot --headless --script res://tests/wuji_cards_smoke.gd

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const DECK_EDITOR_SETTINGS := "res://data/deck_editor_settings.tres"

const ACTIVE_IDS := ["qian", "kun", "xun", "zhen", "kan", "li", "gen", "dui"]


func _initialize() -> void:
	call_deferred("_run_test")


func _wuji() -> RoleDefinition:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应有角色选择配置")
	for role in settings.roles:
		if role.role_id == "wuji":
			return role
	assert(false, "角色列表里应有无极")
	return null


func _card(card_id: String) -> CardDefinition:
	var settings := load(DECK_EDITOR_SETTINGS) as DeckEditorSettings
	assert(settings != null)
	for card in settings.cards:
		if card != null and card.card_id == card_id:
			return card
	assert(false, "缺少卡牌资源：%s" % card_id)
	return null


func _deck_for(card: CardDefinition) -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = "wuji"
	deck.entries = []
	var entry := DeckEntryDefinition.new()
	entry.card = card
	entry.count = 1
	deck.entries.append(entry)
	return deck


func _new_battle(role: RoleDefinition, card: CardDefinition) -> Battle:
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1, _deck_for(card)),
		"战斗应能开始：%s" % card.card_id)
	return battle


func _new_battle_with_passive(role: RoleDefinition, card: CardDefinition) -> Battle:
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1,
		_deck_with(_card("yinyangwuji"), [card])),
		"战斗应能开始：%s" % card.card_id)
	return battle


func _deck_with(passive: CardDefinition, actives: Array) -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = "wuji"
	deck.entries = []
	for card in actives:
		var entry := DeckEntryDefinition.new()
		entry.card = card
		entry.count = 1
		deck.entries.append(entry)
	deck.passive_card = passive
	return deck


func _run_test() -> void:
	var role := _wuji()
	assert(role.role_id == "wuji" and role.secondary_energy_name == "阳")

	# ---- 卡池：8 张八卦主动 + 2 张被动 ----
	for card_id in ACTIVE_IDS:
		var card := _card(card_id)
		assert(card != null and card.role_id == "wuji", "缺无极卡：%s" % card_id)
		assert(not card.is_passive, "%s 应是主动卡" % card_id)
		assert(card.polarity != CardDefinition.Polarity.NONE, "%s 应有阴阳标记" % card_id)
		assert(card.element != CardDefinition.Element.NONE, "%s 应有五行标记" % card_id)
	assert(_card("yinyangwuji").is_passive, "阴阳无极应是被动卡")
	assert(_card("daohewuxing").is_passive, "道合五行应是被动卡")

	# ---- 卡面状态：阴阳决定 yin / yang，被动牌是 neutral ----
	assert(_card("qian").frame_state() == "yang", "乾是阳卡")
	assert(_card("kun").frame_state() == "yin", "坤是阴卡")
	assert(_card("yinyangwuji").frame_state() == "neutral", "被动牌用 neutral 卡面")
	assert(_card("qian").element_label() == "金", "乾的五行大字是「金」")
	assert(_card("li").element_label() == "火", "离的五行大字是「火」")

	# ---- 阳路：震·雷罚 造成 7 + 3×1 = 10 点伤害 ----
	var zhen := _card("zhen")
	var yang_battle := _new_battle(role, zhen)
	var target := yang_battle.enemy_state(0)
	var hp_before := target.health
	assert(yang_battle.extract_point(1), "应能提取 1 点阳")
	assert(yang_battle.begin_aim(zhen))
	assert(yang_battle.release_aim(null, 0), "震应能对目标释放")
	assert(yang_battle.enemy_state(0).health == hp_before - 10,
		"阳路应只结算伤害（7 + 3×1）")
	assert(yang_battle.enemy_state(0).damage_reduction_percent == 0,
		"阳路不该触发阴路的减伤")
	assert(yang_battle.yin_yang_state == 0, "阳路出牌后应保持阳状态")

	# ---- 阴路：震·雷鸣 给敌人挂减伤与护盾削减 ----
	var yin_battle := _new_battle(role, zhen)
	assert(yin_battle.extract_point(0), "应能提取 1 点阴")
	assert(yin_battle.begin_aim(zhen))
	assert(yin_battle.release_aim(null, 0))
	assert(yin_battle.yin_yang_state == 1,
		"阴路出牌后当前阴阳状态应延续为阴，而不是默认回阳")
	assert(yin_battle.card_display_mode(zhen) == "yin",
		"出牌后未提取新能量时，手牌应继续显示上一次出牌的阴路")
	assert(yin_battle.enemy_state(0).damage_reduction_percent == 11,
		"阴路：8 + 3×1 = 11% 减伤")
	assert(yin_battle.enemy_state(0).shield_reduction_percent == 39,
		"阴路：32 + 7×1 = 39% 护盾削减")

	# ---- 阴阳路：两种都注入才走 BOTH（前 1 阴 + 1 阳是门槛） ----
	var both_battle := _new_battle_with_passive(role, zhen)
	assert(both_battle.extract_point(0))
	assert(both_battle.extract_point(1))
	assert(both_battle.begin_aim(zhen))
	assert(both_battle.release_aim(null, 0))
	assert(both_battle.enemy_states[0].thunder_percent == 3,
		"阴阳路：敌人获得 3% 惊雷启蛰")
	assert(both_battle.thunder_count_turns == 1,
		"阴阳路：自身惊雷启蛰·计数为 1 回合")
	assert(both_battle.enemy_states[0].damage_reduction_percent == 0,
		"阴阳路不该同时走阴路的减伤")

	# ---- 敏捷：先加敏捷再乘百分比 ----
	var kan := _card("kan")
	var shield_battle := _new_battle(role, kan)
	shield_battle.player_agility = 2
	assert(shield_battle.extract_point(1))
	assert(shield_battle.begin_aim(kan))
	assert(shield_battle.release_aim())
	assert(shield_battle.player_shield == 10, "坎·壁海 5 + 3×1 + 敏捷 2 = 10 点护盾")
	assert(shield_battle.retained_shield == 0, "普通护盾不跨回合保留")

	# ---- 灼烧与引爆（离·灼魂） ----
	var li := _card("li")
	var burn_battle := _new_battle(role, li)
	burn_battle.enemy_state(0).burn = 3
	assert(burn_battle.extract_point(0))
	assert(burn_battle.begin_aim(li))
	assert(burn_battle.release_aim(null, 0))
	assert(burn_battle.enemy_state(0).burn == 0, "引爆后灼烧应清空")

	# ---- 存血（坤·黄裳 记录 / 养息 回复） ----
	var kun := _card("kun")
	var blood_battle := _new_battle(role, kun)
	assert(blood_battle.extract_point(1))
	assert(blood_battle.begin_aim(kun))
	assert(blood_battle.release_aim())
	assert(blood_battle.player_damage_reduction_percent == 11,
		"坤·黄裳：8 + 3×1 = 11% 伤害减免")
	assert(blood_battle.player_damage_reduction_turns == 3,
		"坤·黄裳的伤害减免持续 3 回合")

	# ---- 厚土承元：8% 当前生命护盾；先回复，再按回复后的当前生命计算 ----
	var kun_base_battle := _new_battle_with_passive(role, kun)
	kun_base_battle.pollution = 30
	assert(kun_base_battle.extract_point(0) and kun_base_battle.extract_point(1))
	assert(kun_base_battle.begin_aim(kun))
	assert(kun_base_battle.release_aim())
	assert(kun_base_battle.pollution == 28, "厚土承元先回复 30 点已损生命的 8%，即 2 点")
	assert(kun_base_battle.player_shield == 5 and kun_base_battle.retained_shield == 5,
		"回复后当前生命 72，基础 8% 护盾应为 5，且可跨回合保留")
	kun_base_battle._player_turn_start()
	assert(kun_base_battle.player_shield == 5, "厚土承元的保留护盾不应在回合开始消失")

	var kun_inject_battle := _new_battle_with_passive(role, kun)
	kun_inject_battle.pollution = 30
	kun_inject_battle.energy = 2
	assert(kun_inject_battle.extract_point(0) and kun_inject_battle.extract_point(0)
		and kun_inject_battle.extract_point(1))
	assert(kun_inject_battle.begin_aim(kun))
	assert(kun_inject_battle.release_aim())
	assert(kun_inject_battle.pollution == 27, "额外注入 1 点后回复 11%，30 点已损生命回复 3 点")
	assert(kun_inject_battle.player_shield == 8 and kun_inject_battle.retained_shield == 8,
		"回复后当前生命 73，11% 当前生命护盾应向下取整为 8")
	assert(kun.description_short.contains("8%当前生命值护盾"),
		"简短卡面应与当前生命口径一致")

	# ---- 被动「阴阳无极」：相合 +20%，相反返还一半 ----
	var yinyang := _card("yinyangwuji")
	var match_battle := Battle.new()
	assert(match_battle.start(role, PackedStringArray(["changyou"]), -1,
		_deck_with(yinyang, [zhen])))
	var match_hp := match_battle.enemy_state(0).health
	assert(match_battle.extract_point(1))
	assert(match_battle.begin_aim(zhen))
	assert(match_battle.release_aim(null, 0))
	assert(match_battle.enemy_state(0).health == match_hp - 12,
		"阴阳无极·相合：10 点伤害 ×1.2 = 12")

	var refund_battle := Battle.new()
	assert(refund_battle.start(role, PackedStringArray(["changyou"]), -1,
		_deck_with(yinyang, [zhen])))
	refund_battle.energy = 5
	assert(refund_battle.extract_point(0))
	assert(refund_battle.extract_point(0))
	assert(refund_battle.extract_point(0))
	assert(refund_battle.extract_point(0))
	assert(refund_battle.begin_aim(zhen))
	assert(refund_battle.release_aim(null, 0))
	assert(refund_battle.secondary_energy == 3,
		"阴阳无极·相反：注入 4 点阴应返还 2 点阳（50%，向下取整；开局 1 + 2）")

	# ---- 被动「道合五行」：金生水 → 伤害减免 +4%（2 回合） ----
	var wuxing := _card("daohewuxing")
	var five_battle := Battle.new()
	assert(five_battle.start(role, PackedStringArray(["changyou"]), -1,
		_deck_with(wuxing, [_card("qian"), kan])))
	assert(five_battle.begin_aim(_card("qian")))
	assert(five_battle.release_aim())
	assert(five_battle.player_damage_reduction_percent == 0,
		"第一张卡没有「上一张五行」，不触发相生")
	assert(five_battle.begin_aim(kan))
	assert(five_battle.release_aim())
	assert(five_battle.metal_water_turns == 2,
		"道合五行·金生水：获得 2 层「金生水」（每层 4% 减伤，层数=持续回合）")
	assert(five_battle.player_damage_reduction_percent == 0,
		"「金生水」是独立状态，不再写进通用的伤害减免")

	# ---- 残影效能随注入提高：阴阳路注入 2 阴 + 2 阳 → 额外 2 点，效能 16 + 4×2 = 24 ----
	var clone_battle := _new_battle_with_passive(role, _card("xun"))
	clone_battle.energy = 5
	clone_battle.secondary_energy = 5
	assert(clone_battle.extract_point(0))
	assert(clone_battle.extract_point(0))
	assert(clone_battle.extract_point(1))
	assert(clone_battle.extract_point(1))
	assert(clone_battle.begin_aim(_card("xun")))
	assert(clone_battle.release_aim(null, 0))
	assert(clone_battle.clone_efficiency_percent == 24,
		"残影效能应是 16 + 4×2 = 24%")
	assert(clone_battle.clone_health == 13, "残影生命应是 9 + 2×2 = 13% 最大生命")

	# ---- 申命：额外打出的那次附带注入点数那么多点阴 ----
	var extra_battle := _new_battle(role, _card("xun"))
	extra_battle.energy = 5
	assert(extra_battle.extract_point(0))
	assert(extra_battle.extract_point(0))
	assert(extra_battle.begin_aim(_card("xun")))
	assert(extra_battle.release_aim(null, 0))
	assert(extra_battle.shenming_layers == 1,
		"巽·阴应给予 1 层申命状态，让下一张卡额外打出")

	# ---- 玄渊陷寂：除了立刻 22%，之后每回合再流失 4% ----
	var decay_battle := _new_battle_with_passive(role, _card("kan"))
	decay_battle.energy = 5
	decay_battle.secondary_energy = 5
	assert(decay_battle.extract_point(0))
	assert(decay_battle.extract_point(1))
	assert(decay_battle.begin_aim(_card("kan")))
	assert(decay_battle.release_aim(null, 0))
	assert(decay_battle.enemy_state(0).stat_reduction_percent == 22,
		"玄渊陷寂：立刻 22% 数值降低")
	assert(decay_battle.enemy_state(0).xuanyuan == 2,
		"玄渊陷寂：给予 2 回合玄渊")

	# ---- 兑·幻泽：夺取的力量 = 减少的百分比 × 敌人基础伤害（向下取整）----
	var dui := _card("dui")
	var steal_battle := _new_battle(role, dui)
	var steal_target := steal_battle.enemy_state(0)
	var steal_action := steal_target.definition.action_for(steal_target.behavior.get_intent())
	assert(steal_action != null, "夺取需要一个已预告的敌人意图")
	var steal_expected := floori(23.0 * float(steal_action.damage_per_hit) / 100.0)
	assert(steal_battle.extract_point(1))
	assert(steal_battle.begin_aim(dui))
	assert(steal_battle.release_aim(null, 0))
	assert(steal_battle.player_temporary_strength == steal_expected,
		"夺取的力量应是 23%（16 + 7×1）× 基础伤害向下取整（临时力量）")
	assert(steal_target.stat_reduction_percent == 23,
		"夺取同时给目标 23% 数值降低")

	# ---- 无极跳过弃牌阶段（决策 #116）----
	var skip_battle := _new_battle(role, _card("kan"))
	assert(skip_battle.phase == Battle.Phase.PLAYER_PLAY, "应在出牌阶段")
	skip_battle.end_turn()
	assert(skip_battle.phase != Battle.Phase.PLAYER_DISCARD,
		"无极点回合结束后不该停在弃牌阶段")

	# ---- 乾·阴「潜龙」：敌方回合结束时按本回合实际掉血的 X% 直接打全体 ----
	var qian := _card("qian")
	var qian_battle := Battle.new()
	assert(qian_battle.start(role, PackedStringArray(["changyou"]), -1,
		_deck_with(null, [zhen, qian])))
	var qian_target := qian_battle.enemy_state(0)
	var qian_hp_start := qian_target.health
	assert(qian_battle.extract_point(1), "应能提取 1 点阳")
	assert(qian_battle.begin_aim(zhen))
	assert(qian_battle.release_aim(null, 0), "震·阳应能对目标释放")
	assert(qian_target.health == qian_hp_start - 10, "震·阳应造成 10 点实际掉血")
	assert(qian_battle.extract_point(0), "应能提取 1 点阴")
	assert(qian_battle.begin_aim(qian))
	assert(qian_battle.release_aim(), "乾·阴应能打出")
	assert(qian_battle.damage_dealt_this_round == 10,
		"潜龙应按本回合对敌人的实际掉血累计（实际 %d）" % qian_battle.damage_dealt_this_round)
	assert(qian_battle.hidden_dragon_guard_percent == 30,
		"乾·阴·潜龙：22%% + 每点阴 8%% = 30%%（实际 %d）"
		% qian_battle.hidden_dragon_guard_percent)
	var qian_hp_before_turn := qian_target.health
	qian_battle.set("_skip_enemy_turn_once", true)
	qian_battle.end_turn()
	assert(qian_target.health == qian_hp_before_turn - 3,
		"敌方回合结束后潜龙应直接结算 10×30%% = 3 点伤害（实际 %d → %d）" % [
			qian_hp_before_turn, qian_target.health])

	# ---- 敌人分级 ----
	var huaihuai := load("res://data/enemies/huaihuai.tres") as EnemyCombatDefinition
	var gudiao := load("res://data/enemies/gudiao.tres") as EnemyCombatDefinition
	assert(huaihuai.tier == EnemyCombatDefinition.Tier.NORMAL, "猾褢是小怪")
	assert(gudiao.tier == EnemyCombatDefinition.Tier.ELITE, "蛊雕是精英")

	print("Wuji cards smoke test passed.")
	quit()
