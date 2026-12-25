extends SceneTree

## 五关奇遇的选项配置与本场战斗效果专项测试。
## 覆盖全部 30 个选项的数据接线、11 类专属状态与附属代价/上限的结算。

const EVENTS := ["dangkang", "longchi", "qitu", "xixiyu", "chenghuang"]
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const EVENT_OPTION_SCRIPT := preload("res://scripts/event_option_definition.gd")

## 每个事件的 6 个选项：状态层数 + 非状态附属字段。立即降污/力量/荆棘仍由旧路径覆盖。
const EXPECTED := {
	"dangkang": {
		"pick_grain": {},
		"harvest_song": {"statuses": {"fengrao": 2}},
		"share_meal": {"statuses": {"baoshi": 1}},
		"seize_grain": {"statuses": {"fengrao": 3}},
		"swallow_tusk": {},
		"hide_grain": {"statuses": {"fengrao": 1}, "enemy_first_attack_bonus": 2},
	},
	"longchi": {
		"horn_brush": {},
		"no_sleep": {"statuses": {"bumi": 1}},
		"resist_dream": {"statuses": {"dimeng": 2}},
		"swallow_howl": {"statuses": {"dimeng": 2}},
		"break_horn": {},
		"copper_vein": {"first_turn_end_health_loss": 2},
	},
	"qitu": {
		"three_laugh": {},
		"six_tail": {"statuses": {"jieyan": 2}},
		"feather_guard": {"statuses": {"yuxiong": 1}},
		"swallow_laugh": {"statuses": {"jieyan": 2}},
		"break_tail_omen": {},
		"curse_back": {"start_health_loss": 3},
	},
	"xixiyu": {
		"scale_fire": {"statuses": {"yuhuo": 3}},
		"clear_dan": {"statuses": {"qingdan": 1}},
		"ten_wings": {"statuses": {"shiyi_huifeng": 1}},
		"raw_flesh": {"statuses": {"danqi": 1}},
		"roast_scale": {"statuses": {"yuhuo": 4}, "start_health_loss": 5, "keep_one": true},
		"reflect_fire": {"statuses": {"yilin_fanhuo": 1}},
	},
	"chenghuang": {
		"horn_longevity": {"pollution_max_delta": -5},
		"life_buffer": {"pollution_max_delta": 10},
		"horn_guard": {},
		"touch_horn": {},
		"white_blessing": {"pollution_max_delta": 5},
		"gaze_longevity": {},
	},
}


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	_assert_all_option_data()
	var role := _role("yunlan")
	var enemy := PackedStringArray(["changyou"])
	var empty_deck := DeckDefinition.new()

	# 丰饶：开局的首个玩家回合开始就获得护盾；下一回合旧盾清除后再按层数获得。
	var fengrao := _battle_with(role, enemy, _option({
		"statuses": {"fengrao": 2}}), empty_deck)
	assert(fengrao.player_shield == 4, "2 层丰饶应在首回合开始获得 4 点护盾")
	assert(fengrao.player_status_bag.value_of("fengrao") == 2, "丰饶不应被消耗")
	fengrao._player_turn_start()
	assert(fengrao.player_shield == 4,
		"上一回合的普通护盾清除后，丰饶应重新给 4 点（实际 %d）" % fengrao.player_shield)

	# 饱食：首次任意伤害 -2 并移除。
	var baoshi := _battle_with(role, enemy, _status_option("baoshi", 1), empty_deck)
	assert(baoshi._event_modify_damage(5) == 3, "饱食应把首次 5 点伤害减至 3")
	assert(not baoshi.player_status_bag.has("baoshi"), "饱食触发后应移除")
	assert(baoshi._event_modify_damage(5) == 5, "饱食只能挡首次伤害")

	# 御凶：只挡首次攻击（不是普通持续伤害）。
	var yuxiong := _battle_with(role, enemy, _status_option("yuxiong", 1), empty_deck)
	assert(yuxiong._event_modify_damage(5, PackedStringArray(), -1, false) == 5,
		"非攻击伤害不应消耗御凶")
	assert(yuxiong._event_modify_damage(5, PackedStringArray(), -1, true) == 2,
		"御凶应把首次受击 5 点减至 2")
	assert(yuxiong._event_modify_damage(5, PackedStringArray(), -1, true) == 5,
		"御凶触发后应移除")

	# 不眯：只消耗一层，不替玩家抵消普通攻击。
	var bumi := _battle_with(role, enemy, _status_option("bumi", 1), empty_deck)
	assert(bumi._consume_bumi("恐惧"), "不眯应能免疫一次恐惧")
	assert(not bumi._consume_bumi("恐惧"), "不眯只有 1 层，第二次不应再生效")

	# 抵梦：精神/梦境伤害每层 -2，持续整场。
	var dimeng := _battle_with(role, enemy, _status_option("dimeng", 2), empty_deck)
	assert(dimeng._event_modify_damage(8, PackedStringArray(["mind"])) == 4,
		"2 层抵梦应减少 4 点精神伤害")
	assert(dimeng._event_modify_damage(8, PackedStringArray(["dream"])) == 4,
		"抵梦同样作用于梦境标签")
	assert(dimeng._event_modify_damage(8, PackedStringArray(["fire"])) == 8,
		"抵梦不应减少火焰伤害")

	# 御火：火焰伤害与灼烧结算每层 -1，持续整场。
	var yuhuo := _battle_with(role, enemy, _status_option("yuhuo", 3), empty_deck)
	assert(yuhuo._event_modify_damage(5, PackedStringArray(["fire"])) == 2,
		"3 层御火应减少 3 点火焰伤害")
	assert(yuhuo._event_modify_damage(2, PackedStringArray(["burn"])) == 0,
		"御火应把灼烧伤害减至最低 0")
	assert(yuhuo.player_status_bag.has("yuhuo"), "御火持续整场，不应被消耗")

	# 清瘅：取消首次实际增污并消耗一层；已经在 0 的增污请求不消耗。
	var qingdan := _battle_with(role, enemy, _status_option("qingdan", 1), empty_deck)
	assert(qingdan._apply_pollution_increase(0) == 0 and qingdan.player_status_bag.has("qingdan"),
		"0 点增污不应白白消耗清瘅")
	assert(qingdan._apply_pollution_increase(7) == 0 and qingdan.pollution == 0,
		"清瘅应取消首次 7 点污染增加")
	assert(not qingdan.player_status_bag.has("qingdan"), "清瘅触发后应消耗")
	assert(qingdan._apply_pollution_increase(7) == 7 and qingdan.pollution == 7,
		"清瘅消失后污染应正常增加")

	# 瘅气：每个玩家回合开始 +1，持续整场。
	var danqi := _battle_with(role, enemy, _status_option("danqi", 1), empty_deck)
	assert(danqi.pollution == 1, "瘅气应在首个玩家回合开始增加 1 污染")
	danqi._player_turn_start()
	assert(danqi.pollution == 2, "瘅气应在下一玩家回合再次增加 1 污染")

	# 解厌：每回合一次，按 X 层总共清理等量负面，不消耗解厌。
	var jieyan := _battle_with(role, enemy, _status_option("jieyan", 2), empty_deck)
	jieyan.player_fragile = 3
	jieyan.player_weak_turns = 2
	assert(jieyan._player_negative_status_count("fragile") + jieyan._player_negative_status_count("weak") == 5)
	jieyan._player_turn_start()
	assert(jieyan._player_negative_status_count("fragile") + jieyan._player_negative_status_count("weak") == 3,
		"2 层解厌应一次移除共计 2 层负面（实际剩余 %d）" % (
			jieyan._player_negative_status_count("fragile")
			+ jieyan._player_negative_status_count("weak")))
	assert(jieyan.player_status_bag.value_of("jieyan") == 2, "解厌采用每层提高清理量口径，不应消耗")

	# 翼鳞反火：首次火焰伤害免疫并把 3 层灼烧反施给真实来源。
	var reflect := _battle_with(role, enemy, _status_option("yilin_fanhuo", 1), empty_deck)
	var source_burn_before := reflect.enemy_state(0).burn
	assert(reflect._event_modify_damage(11, PackedStringArray(["fire"]), 0) == 0,
		"翼鳞反火应完全免疫首次火焰伤害")
	assert(reflect.enemy_state(0).burn == source_burn_before + 3,
		"翼鳞反火应将 3 层灼烧反施给来源")
	assert(not reflect.player_status_bag.has("yilin_fanhuo"), "翼鳞反火触发后应消耗")
	assert(reflect._event_modify_damage(5, PackedStringArray(["fire"]), 0) == 5,
		"翼鳞反火消耗后不再免疫")
	# 来源已倒下时只免疫、不随机转嫁。
	var orphan := _battle_with(role, enemy, _status_option("yilin_fanhuo", 1), empty_deck)
	orphan.enemy_state(0).health = 0
	var other_burn := orphan.enemy_state(0).burn
	assert(orphan._event_modify_damage(9, PackedStringArray(["burn"]), 0) == 0,
		"来源不存活时翼鳞反火仍应免疫")
	assert(orphan.enemy_state(0).burn == other_burn, "没有存活来源时不应凭空施加灼烧")

	# 十翼回风：只统计攻击牌，第 3 张完整结算后对随机存活敌人造成 2 点直伤，每回合一次。
	var ten_wings := _battle_with(role, enemy,
		_status_option("shiyi_huifeng", 1), _attack_deck(3))
	for index in 3:
		assert(ten_wings.play_card(ten_wings.piles.hand.get_cards()[0]),
			"第 %d 张攻击牌应成功打出" % (index + 1))
		assert(ten_wings.enemy_state(0).health == 25 - (index + 1) - (2 if index == 2 else 0),
			"十翼回风应只在第 3 张攻击牌后追加 2 点直接伤害（第 %d 张后生命 %d）" % [
				index + 1, ten_wings.enemy_state(0).health])
	assert(ten_wings.get("_shiyi_triggered_this_turn"), "本回合十翼回风触发标记应置位")

	# 敌人首次攻击 +2：只加在该次攻击的第一段；同一回合第二次攻击不再加。
	var opening := _battle_with(role, enemy, _option({
		"enemy_first_attack_bonus": 2}), empty_deck)
	var multi_hit := EnemyCombatAction.new()
	multi_hit.intent_type = EnemyCombatAction.IntentType.ATTACK
	multi_hit.damage_per_hit = 5
	multi_hit.hit_count = 2
	opening._apply_enemy_action(opening.enemy_state(0), multi_hit)
	assert(opening.pollution == 12,
		"首次两段攻击应为 (5+2)+5=12 污染（实际 %d）" % opening.pollution)
	opening._apply_enemy_action(opening.enemy_state(0), multi_hit)
	assert(opening.pollution == 22, "第二次攻击不再获得首次 +2（实际 %d）" % opening.pollution)

	# 开战失血、首回合末失血与临时污染上限。
	var start_loss := _battle_with(role, enemy, _option({"start_health_loss": 3}), empty_deck)
	assert(start_loss.pollution == 3, "开战失血 3 应立即计入污染")
	var keep_one := _battle_with(role, enemy, _option({
		"start_health_loss": 5, "keep_one": true}), empty_deck, 99)
	assert(keep_one.pollution == 99 and keep_one.phase != Battle.Phase.FINISHED,
		"保留 1 点生命的开战失血不应把玩家直接判负（实际 pollution=%d）" % keep_one.pollution)
	var turn_end_loss := _battle_with(role, enemy, _option({
		"first_turn_end_health_loss": 2}), empty_deck)
	assert(turn_end_loss._player_resolve_judgement(), "首回合末空场判定应正常完成")
	assert(turn_end_loss.pollution == 2, "首回合结束应失去 2 点生命")
	assert(turn_end_loss._player_resolve_judgement() and turn_end_loss.pollution == 2,
		"首回合末失血只触发一次")
	var max_minus := _battle_with(role, enemy, _option({"pollution_max_delta": -5}), empty_deck)
	assert(max_minus.pollution_max == 95, "角寿延年应令下一场污染上限临时 -5")
	var max_plus := _battle_with(role, enemy, _option({"pollution_max_delta": 10}), empty_deck)
	assert(max_plus.pollution_max == 110, "寿数缓冲应令下一场污染上限临时 +10")

	# 11 个状态都必须真正进入统一词条表。
	var catalog := load("res://data/status_catalog.tres") as StatusCatalog
	for status_id in ["fengrao", "baoshi", "jieyan", "yuxiong", "bumi", "dimeng",
			"yuhuo", "qingdan", "danqi", "shiyi_huifeng", "yilin_fanhuo"]:
		assert(catalog.find(status_id) != null, "缺少奇遇状态词条：%s" % status_id)

	print("Event effects smoke test passed.")
	quit()


func _assert_all_option_data() -> void:
	var option_count := 0
	for event_id in EVENTS:
		var event := load("res://data/events/%s.tres" % event_id) as EventDefinition
		assert(event != null, "缺少奇遇资源：%s" % event_id)
		assert(event.branches.size() == 2, "%s 应有 2 个分支" % event_id)
		var seen_in_event: Array[String] = []
		for branch in event.branches:
			assert(branch.options.size() == 3, "%s/%s 应有 3 个选项" % [event_id, branch.branch_id])
			for option in branch.options:
				option_count += 1
				assert(not seen_in_event.has(option.option_id),
					"%s 的选项 id 重复：%s" % [event_id, option.option_id])
				seen_in_event.append(option.option_id)
				assert(EXPECTED[event_id].has(option.option_id),
					"未知选项 %s/%s" % [event_id, option.option_id])
				var expected: Dictionary = EXPECTED[event_id].get(option.option_id, {})
				assert(option.next_battle_statuses == expected.get("statuses", {}),
					"%s/%s 的状态映射不符：%s" % [event_id, option.option_id,
						option.next_battle_statuses])
				assert(option.next_battle_enemy_first_attack_bonus == expected.get(
					"enemy_first_attack_bonus", 0), "%s/%s 首次攻击加成不符" % [event_id, option.option_id])
				assert(option.next_battle_start_health_loss == expected.get(
					"start_health_loss", 0), "%s/%s 开战失血不符" % [event_id, option.option_id])
				assert(option.next_battle_start_health_loss_keep_one == expected.get(
					"keep_one", false), "%s/%s 保留 1 血标记不符" % [event_id, option.option_id])
				assert(option.next_battle_first_turn_end_health_loss == expected.get(
					"first_turn_end_health_loss", 0), "%s/%s 首回合末失血不符" % [event_id, option.option_id])
				assert(option.next_battle_pollution_max_delta == expected.get(
					"pollution_max_delta", 0), "%s/%s 污染上限变化不符" % [event_id, option.option_id])
				var has_immediate := option.pollution_cost > 0 \
					or option.immediate_pollution_recovery > 0
				assert(has_immediate or option.has_next_battle_effect(),
					"%s/%s 既无立即结算也未被识别为下一战效果，会被静默丢弃" % [
						event_id, option.option_id])
	assert(option_count == 30, "五关应合计 30 个奇遇选项（实际 %d）" % option_count)
	for event_id in ["qitu"]:
		var event := load("res://data/events/%s.tres" % event_id) as EventDefinition
		for branch in event.branches:
			for option in branch.options:
				if option.option_id in ["six_tail", "swallow_laugh"]:
					assert(option.description.contains("共计 2 层"), "解厌选项描述应符合已确认口径")


func _role(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	assert(false, "找不到角色：%s" % role_id)
	return null


func _battle_with(role: RoleDefinition, enemy: PackedStringArray,
		option: EventOptionDefinition, deck: DeckDefinition,
		starting_pollution: int = 0) -> Battle:
	var battle := Battle.new()
	if deck.entries.is_empty():
		var entry := DeckEntryDefinition.new()
		entry.card = load("res://data/cards/hand_thunder.tres") as CardDefinition
		entry.count = 1
		deck.entries = [entry]
	assert(battle.start(role, enemy, -1, deck, starting_pollution, option),
		"测试战斗应能开始")
	return battle


func _option(values: Dictionary) -> EventOptionDefinition:
	var option := EVENT_OPTION_SCRIPT.new() as EventOptionDefinition
	option.option_id = "test_option"
	option.next_battle_statuses = values.get("statuses", {})
	option.next_battle_enemy_first_attack_bonus = values.get("enemy_first_attack_bonus", 0)
	option.next_battle_start_health_loss = values.get("start_health_loss", 0)
	option.next_battle_start_health_loss_keep_one = values.get("keep_one", false)
	option.next_battle_first_turn_end_health_loss = values.get("first_turn_end_health_loss", 0)
	option.next_battle_pollution_max_delta = values.get("pollution_max_delta", 0)
	return option


func _status_option(status_id: String, amount: int) -> EventOptionDefinition:
	return _option({"statuses": {status_id: amount}})


func _attack_deck(count: int) -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.entries = []
	for _index in count:
		var card := CardDefinition.new()
		card.card_id = "event_test_area_attack"
		card.role_id = "yunlan"
		card.display_name = "测试范围攻击"
		card.target = CardDefinition.Target.NONE
		var effect := CardEffectDefinition.new()
		effect.kind = CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES
		effect.amount = 1
		card.effects = [effect]
		var entry := DeckEntryDefinition.new()
		entry.card = card
		entry.count = 1
		deck.entries.append(entry)
	return deck
