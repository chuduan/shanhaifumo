extends SceneTree

## 荧惑数值平衡（2026-12-26 文档）冒烟：费用 / 关键数值 / 抽牌修正 / 不烧心破盾 / 三连分段 / 退退退保留沉默。

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _role() -> RoleDefinition:
	for entry in (load(ROLE_SELECT_SETTINGS) as RoleSelectSettings).roles:
		if entry != null and entry.role_id == "wangyinshaonian":
			return entry
	return null


func _card(id: String) -> CardDefinition:
	return load("res://data/cards/%s.tres" % id) as CardDefinition


func _battle(role: RoleDefinition, card: CardDefinition,
		enemies: Array = ["changyou"]) -> Battle:
	var entry := DeckEntryDefinition.new()
	entry.card = card
	entry.count = 10
	var deck := DeckDefinition.new()
	deck.deck_id = "wangyin_balance"
	deck.entries = [entry]
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(enemies), -1, deck))
	return battle


func _run_test() -> void:
	var role := _role()
	assert(role != null, "角色列表应有荧惑")

	# ---- 费用 ----
	var costs := {
		"wangyin_wa_ya_wa": 20, "wangyin_babi_q": 30, "wangyin_ban_wei": 20,
		"wangyin_tui_tui_tui": 20, "wangyin_xiang_liu": 20, "wangyin_po_da_fang": 30,
		"wangyin_chong_dian": 0, "wangyin_kuai_chong": 0, "wangyin_qiu_fang": 10,
		"wangyin_lvxin_huitian": 10, "wangyin_bi_fang": 20, "wangyin_hun_dun": 30,
		"wangyin_dao_dun": 5, "wangyin_zundu_jiadu": 15, "wangyin_chi_mei": 20,
		"wangyin_bei_shou": 5, "wangyin_huo_ren": 10, "wangyin_xie_ze": 0,
		"wangyin_bu_shao_xin": 20, "wangyin_xing_tian_wu": 30,
		"wangyin_sanjian": 0, "wangyin_huancun_qingdao": 20, "wangyin_danmu_chuwu": 15,
	}
	for id in costs:
		var c := _card(id)
		assert(c != null, "缺卡 %s" % id)
		assert(int(c.get("battery_cost")) == int(costs[id]),
			"%s 费用应为 %d（实际 %d）" % [id, costs[id], int(c.get("battery_cost"))])

	# ---- 单段数值 ----
	var damage_cards := {
		"wangyin_wa_ya_wa": 3, "wangyin_babi_q": 6, "wangyin_ban_wei": 2,
		"wangyin_po_da_fang": 4, "wangyin_hun_dun": 4, "wangyin_xing_tian_wu": 5,
	}
	for id in damage_cards:
		var c := _card(id)
		assert(c.effects[0].amount == int(damage_cards[id]),
			"%s 第一段效果数值应为 %d（实际 %d）" % [id, damage_cards[id], c.effects[0].amount])
	assert(_card("wangyin_qiu_fang").effects[1].amount == 15, "已老实减伤应为 15%")
	assert(_card("wangyin_bi_fang").effects[0].amount == 5, "毕方护盾应为 5")
	assert(_card("wangyin_huo_ren").effects[1].amount == 3, "活人感护盾应为 3")
	assert(_card("wangyin_xiang_liu").get("role_action_values") == PackedInt32Array([3, 1, 2, 2]),
		"相柳缠身 role_action_values 应为 (3, 1, 2, 2)")
	assert(_card("wangyin_tui_tui_tui").get("role_action_values")
		== PackedInt32Array([3, 15, 2, 3, 1]),
		"却邪步 role_action_values 应为 (3, 15, 2, 3, 1)")
	assert(_card("wangyin_sanjian").get("role_action_values") == PackedInt32Array([2, 5, 10]),
		"三山印 role_action_values 应为 (2, 5, 10)")
	# 不烧心：条件伤害（有护盾时 +2 并清 3 护盾）
	var bu_shao := _card("wangyin_bu_shao_xin")
	assert(bu_shao.effects[0].kind == CardEffectDefinition.Kind.CONDITIONAL_DAMAGE,
		"不烧心应使用「目标有护盾时额外伤害」效果")
	assert(bu_shao.effects[0].amount == 4 and bu_shao.effects[0].amount2 == 2
		and bu_shao.effects[0].amount3 == 3, "不烧心应为 4 伤害 / +2 / 清 3 护盾")
	# 抽牌类效果不能再指向「现世本我·选弃」效果
	for id in ["wangyin_chong_dian", "wangyin_bei_shou", "wangyin_chi_mei"]:
		var c := _card(id)
		var expected_draw := 2 if id == "wangyin_chi_mei" else 1
		var draw_counts := 0
		for effect in c.effects:
			if effect.kind == CardEffectDefinition.Kind.DRAW_CARDS:
				draw_counts += effect.amount
		assert(draw_counts == expected_draw,
			"%s 的抽牌数应为 %d（实际 %d）" % [id, expected_draw, draw_counts])
	assert(_card("wangyin_zundu_jiadu").effects[0].kind == CardEffectDefinition.Kind.COIN_STATUS,
		"尊嘟假嘟应是抛硬币状态效果")

	# ---- 充电宝：抽 1 张牌且不触发「现世本我」的选弃 ----
	var chong_battle := _battle(role, _card("wangyin_chong_dian"))
	var chong_draw_before := chong_battle.piles.draw_pile.size()
	chong_battle.piles.hand.add_card(_card("wangyin_chong_dian"))
	assert(chong_battle.play_card(_card("wangyin_chong_dian")))
	assert(not chong_battle.awaiting_xianshi, "充电宝抽牌不应触发选弃")
	assert(chong_battle.energy == 100,
		"充电宝应获得 20 电并封顶 100（实际 %d）" % chong_battle.energy)
	assert(chong_battle.piles.draw_pile.size() == chong_draw_before - 1,
		"充电宝应抽 1 张牌")

	# ---- 不烧心：目标有护盾时 4+2 伤害并清 3 护盾 ----
	var bu_battle := _battle(role, _card("wangyin_bu_shao_xin"))
	bu_battle.energy = 100
	var bu_enemy := bu_battle.enemy_state(0)
	bu_enemy.shield = 10
	var bu_health := bu_enemy.health
	bu_battle.piles.hand.add_card(_card("wangyin_bu_shao_xin"))
	assert(bu_battle.begin_aim(_card("wangyin_bu_shao_xin")), "不烧心应能拿起")
	assert(bu_battle.release_aim(null, 0), "不烧心应能释放")
	assert(bu_enemy.health == bu_health, "6 点伤害应先由 10 点护盾吸收")
	assert(bu_enemy.shield == 1, "10 护盾 - 6 伤害 - 3 破盾 = 1（实际 %d）" % bu_enemy.shield)

	# ---- 一键三连：三段合计正好等于配置总伤害 2 / 5 / 10 ----
	var sanjian := _card("wangyin_sanjian")
	for tier in 3:
		var sj_battle := _battle(role, sanjian)
		sj_battle.energy = 100
		sj_battle.set("_sanjian_tier", {"sanjian": tier})
		var sj_enemy := sj_battle.enemy_state(0)
		var sj_health := sj_enemy.health
		sj_battle.piles.hand.add_card(sanjian)
		assert(sj_battle.begin_aim(sanjian), "三山印应能拿起（档位 %d）" % tier)
		assert(sj_battle.release_aim(null, 0), "三山印应能释放（档位 %d）" % tier)
		var expected_total: int = [2, 5, 10][tier]
		assert(sj_health - sj_enemy.health == expected_total,
			"三山印 %d 档总伤害应为 %d（实际 %d）" % [tier, expected_total,
				sj_health - sj_enemy.health])

	print("wangyin_balance_smoke: test passed")
	quit()
