extends SceneTree

## 秘技冒烟测试：验证角色秘技接线、解封进度、效果与重封。
## 运行：godot --headless --path . --script res://tests/ultimate_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const WUJI_TRIGRAMS := ["qian", "kun", "xun", "zhen", "kan", "li", "gen", "dui"]


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(role_settings != null and not role_settings.roles.is_empty())
	var role: RoleDefinition = role_settings.roles[0]
	assert(role.ultimates.size() == 2, "云岚应有「无尽炁海」与「云流绝炁」两项已定义秘技")
	var yunlan_ultimate := role.ultimate_for("yunlan_ultimate")
	assert(yunlan_ultimate != null, "云岚秘技应可按 ID 查找")
	assert(yunlan_ultimate.ultimate_name == "无尽炁海")
	assert(yunlan_ultimate.ultimate_texture != null)
	assert(yunlan_ultimate.ultimate_temporary_energy_multiplier == 1)
	assert(yunlan_ultimate.unlock_description == "无需解封")
	assert(yunlan_ultimate.ultimate_cooldown_rounds == 3,
		"无尽炁海应新增 3 回合冷却")
	var run_session := root.get_node_or_null("RunSession") as GameSession
	if run_session == null:
		run_session = GameSession.new()
		run_session.name = "RunSession"
		root.add_child(run_session)
	assert(run_session != null, "测试需要 RunSession")
	assert(run_session.has_method("select_ultimate"),
		"GameSession 应提供按角色保存秘技选择的接口")
	assert(run_session.has_method("selected_ultimate_for"),
		"GameSession 应提供读取角色秘技选择的接口")
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	screen.call("start_battle", role)

	var battle: Battle = screen.call("battle")
	var ultimate_button := screen.get_node("HUD/HandArea/UltimateButton") as TextureButton
	var energy_button := screen.get_node("HUD/HandArea/EnergyButton") as TextureButton
	assert(not battle.dev_unlock_selected_ultimate(),
		"无解封条件的云岚秘技不应被控制台标记为解锁")
	assert(battle.can_use_ultimate(), "有非临时炁时秘技应可用")
	assert(not ultimate_button.disabled, "可用秘技按钮不应禁用")
	assert(ultimate_button.tooltip_text.contains(yunlan_ultimate.ultimate_name),
		"秘技提示应显示角色名称")

	var starting_energy := battle.energy
	ultimate_button.pressed.emit()
	assert(battle.energy == starting_energy * 2
		and battle.temporary_energy == starting_energy,
		"秘技应按非临时炁数量生成临时炁")
	assert(ultimate_button.disabled, "本玩家回合使用后秘技按钮应禁用")
	assert(energy_button.tooltip_text.contains("临时炁：%d" % starting_energy),
		"能量提示应显示临时炁数量")

	ultimate_button.pressed.emit()
	assert(battle.energy == starting_energy * 2,
		"同一玩家回合重复触发秘技不得增加能量")

	_end_turn(battle)
	assert(battle.temporary_energy == 0 and battle.energy == role.starting_energy + role.energy_per_turn,
		"玩家回合结束应清除临时炁，再进入下一回合")
	assert(ultimate_button.disabled, "新增 3 回合冷却：下一玩家回合秘技按钮仍应禁用")
	ultimate_button.pressed.emit()
	assert(battle.temporary_energy == 0, "冷却期间触发秘技不得获得临时炁")
	_end_turn(battle)
	_end_turn(battle)
	assert(not ultimate_button.disabled, "冷却 3 回合后秘技应恢复可用")
	var energy_before_second_ultimate := battle.energy
	ultimate_button.pressed.emit()
	assert(battle.temporary_energy == energy_before_second_ultimate,
		"秘技应按冷却结束时的非临时炁量计算")

	var test_ultimate := UltimateDefinition.new()
	test_ultimate.ultimate_id = "test_double_energy"
	test_ultimate.ultimate_name = "测试倍炁"
	test_ultimate.ultimate_texture = load("res://assets/textures/roles/yunlan_energy.png")
	test_ultimate.ultimate_description = "测试使用两倍能量。"
	test_ultimate.unlock_description = "无需解封"
	test_ultimate.ultimate_temporary_energy_multiplier = 2
	role.ultimates.append(test_ultimate)
	assert(run_session.select_ultimate(role, test_ultimate.ultimate_id),
		"配置存在的秘技应能选中")
	assert(run_session.selected_ultimate_for(role) == test_ultimate,
		"GameSession 应返回按角色保存的秘技")
	assert(not run_session.select_ultimate(role, "unknown_ultimate"),
		"角色未配置的秘技不应选中")
	assert(run_session.selected_ultimate_for(role) == test_ultimate,
		"无效 ID 不应覆盖原选项")
	screen.call("start_battle", role)
	assert(ultimate_button.texture_normal == test_ultimate.ultimate_texture,
		"局内秘技按钮应显示已选图标")
	assert(ultimate_button.tooltip_text.contains(test_ultimate.ultimate_name),
		"局内秘技悬浮说明应使用已选秘技")
	var selected_battle: Battle = screen.call("battle")
	var energy_before_selected_ultimate := selected_battle.energy
	assert(selected_battle.activate_ultimate(), "已选秘技应由战斗结算")
	assert(selected_battle.temporary_energy == energy_before_selected_ultimate * 2,
		"战斗应按所选秘技的数据结算")
	role.ultimates.erase(test_ultimate)
	assert(run_session.select_ultimate(role, "yunlan_ultimate"), "应能恢复选择云岚秘技")

	if not _test_wuji_secret_technique(role_settings):
		quit(1)
		return
	if not _test_yinian_secret_techniques(role_settings):
		quit(1)
		return
	var wangyin: RoleDefinition
	for entry in role_settings.roles:
		if entry.role_id == "wangyinshaonian":
			wangyin = entry
	assert(wangyin != null, "角色选择配置应包含网瘾少年")
	assert(wangyin.ultimates.size() == 1, "网瘾少年应有一项新秘技")
	var wangyin_ultimate := wangyin.ultimate_for("wangyin_duanwang")
	assert(wangyin_ultimate != null, "网瘾秘技应可按 ID 查找")
	assert(wangyin_ultimate.ultimate_name == "断网重连·全服掉线")
	assert(wangyin_ultimate.ultimate_art != null, "网瘾秘技应有全屏插画")
	assert(wangyin_ultimate.ultimate_texture != null, "网瘾秘技按钮图标应已接入")
	assert(wangyin_ultimate.ultimate_texture
		== load("res://assets/textures/roles/wangyin_duanwang.png"),
		"网瘾秘技应使用新接入的秘技图标")

	print("Secret technique smoke test passed.")
	quit()


func _test_wuji_secret_technique(role_settings: RoleSelectSettings) -> bool:
	var wuji: RoleDefinition
	for entry in role_settings.roles:
		if entry.role_id == "wuji":
			wuji = entry
	assert(wuji != null, "角色选择配置应包含无极")
	assert(wuji.ultimates.size() == 2, "无极应有八卦归道与阴阳倒转两项秘技")
	var baguaguidao := wuji.ultimate_for("baguaguidao")
	assert(baguaguidao != null, "八卦归道应可按 ID 查找")
	assert(baguaguidao.ultimate_effects.size() == 5,
		"八卦归道的五项现有效果应完整迁移")
	assert(baguaguidao.release_conditions.size() == 1
		and baguaguidao.release_conditions[0].condition_kind
			== UltimateConditionDefinition.Kind.WUJI_TRIGRAMS
		and baguaguidao.release_conditions[0].required_value == 8,
		"八卦归道应由 8 卦条件解锁")
	var yinyang_daozhuan := wuji.ultimate_for("yinyang_daozhuan")
	assert(yinyang_daozhuan != null, "阴阳倒转应已追加到无极秘技列表")
	assert(yinyang_daozhuan.ultimate_cooldown_rounds == 1,
		"阴阳倒转的冷却应为 1 回合")
	assert(yinyang_daozhuan.release_conditions.is_empty(),
		"阴阳倒转只有冷却，不应伪造额外解封条件")
	assert(baguaguidao.unlock_description.contains("所有卦的阴形态与阳形态各使用1次"),
		"八卦归道应保留已定义的解封条件")
	var run_session := root.get_node_or_null("RunSession") as GameSession
	if run_session == null:
		run_session = GameSession.new()
		run_session.name = "RunSession"
		root.add_child(run_session)
	assert(run_session.select_ultimate(wuji, "baguaguidao"), "应能选择八卦归道")
	assert(run_session.selected_ultimate_for(wuji) == baguaguidao,
		"无极选择应按角色单独保存")
	assert(run_session.selected_ultimate_for(role_settings.roles[0]).ultimate_id
		== "yunlan_ultimate", "选择无极秘技不应覆盖云岚的选择")
	assert(baguaguidao.ultimate_name == "八卦归道", "无极秘技名称应为八卦归道")
	assert(baguaguidao.unlock_description.contains("所有卦的阴形态与阳形态各使用1次"),
		"无极秘技提示应说明解封方式")
	run_session.select_level("secret_technique_test", LevelButtonDefinition.new())
	run_session.select_role(wuji)

	# 开发者控制台：只绕过本场解封条件，不改真实卦象进度。
	var dev_unlock_battle := _wuji_test_battle(wuji)
	assert(not dev_unlock_battle.can_use_ultimate(), "测试前八卦归道应仍封印")
	assert(dev_unlock_battle.dev_unlock_selected_ultimate(),
		"有解封条件的无极秘技应能被控制台解锁")
	assert(dev_unlock_battle.can_use_ultimate(),
		"控制台解锁后本场八卦归道应可用")
	var dev_rows := dev_unlock_battle.ultimate_condition_rows(baguaguidao)
	assert(not dev_rows.is_empty()
		and bool(dev_rows[0].get("met", false))
		and int(dev_rows[0].get("current", 0)) == 8
		and str(dev_rows[0].get("detail", "")) == "开发者控制台解锁（仅本场）",
		"开发者解锁后条件行应显示满进度，避免 HUD 出现可用但仍显示 0/8")
	assert(run_session.wuji_secret_technique_completed_count() == 0,
		"控制台解锁不得写入真实卦象进度")
	var next_battle := _wuji_test_battle(wuji)
	assert(not next_battle.can_use_ultimate(),
		"控制台解锁只影响当前战斗，下一场应重新封印")

	# 一关内跨 Battle 实例累计形态使用次数；阴阳形态合用应当同时记录两个形态。
	for card_id in WUJI_TRIGRAMS:
		var yin_battle := _wuji_test_battle(wuji)
		assert(_play_wuji_form(yin_battle, card_id, 0), "%s 阴形态应成功打出" % card_id)
		assert(not yin_battle.can_use_ultimate(), "形态尚未全齐时秘技仍应封印")
	for card_id in WUJI_TRIGRAMS.slice(0, 7):
		var both_battle := _wuji_test_battle(wuji)
		assert(_play_wuji_form(both_battle, card_id, 2), "%s 阴阳形态应成功打出" % card_id)
		assert(not both_battle.can_use_ultimate(), "还缺一个阳形态时秘技仍应封印")

	var final_form_battle := _wuji_test_battle(wuji)
	assert(_play_wuji_form(final_form_battle, "dui", 1), "兑阳形态应成功打出")
	assert(final_form_battle.can_use_ultimate(), "全卦阴阳形态齐全后秘技应解封")

	# 解封状态跨本关战斗保留，释放后立即重封并清空本轮解封进度。
	var enemies := PackedStringArray(["changyou", "huaihuai"])
	var effect_battle := Battle.new()
	assert(effect_battle.start(wuji, enemies, -1, TEST_DECK.thunder_deck(1)))
	var first_enemy := effect_battle.enemy_state(0)
	var second_enemy := effect_battle.enemy_state(1)
	var first_health := first_enemy.health
	var second_health := second_enemy.health
	effect_battle.pollution = 80
	assert(effect_battle.can_use_ultimate(), "下一场战斗应保留秘技解封状态")
	assert(effect_battle.activate_ultimate(), "已解封的八卦归道应可使用")
	assert(first_enemy.health == first_health - floori(first_enemy.definition.max_health * 0.2))
	assert(second_enemy.health == second_health - floori(second_enemy.definition.max_health * 0.2))
	assert(first_enemy.stat_reduction_percent == 20 and first_enemy.stat_reduction_turns == 2)
	assert(second_enemy.stat_reduction_percent == 20 and second_enemy.stat_reduction_turns == 2)
	assert(effect_battle.player_damage_reduction_percent == 20
		and effect_battle.player_damage_reduction_turns == 2)
	assert(effect_battle.pollution == 60, "秘技应回复最大污染值的 20%")
	assert(effect_battle.player_shield == 20 and effect_battle.retained_shield == 20,
		"秘技应获得 20 点永恒护盾")
	assert(not effect_battle.can_use_ultimate(), "秘技使用后应重新封印")

	run_session.select_level("next_secret_technique_test", LevelButtonDefinition.new())
	var next_level_battle := _wuji_test_battle(wuji)
	assert(not next_level_battle.can_use_ultimate(), "换关后解封进度应清零")

	# 阴阳倒转：需要先有已提取能量；交换阴阳类型但不消耗提取点，冷却 1 回合。
	assert(run_session.select_ultimate(wuji, "yinyang_daozhuan"))
	var reverse_battle := _wuji_test_battle(wuji)
	assert(not reverse_battle.can_use_ultimate(), "没有已提取能量时阴阳倒转应禁用")
	assert(reverse_battle.extract_point(0) and reverse_battle.extract_point(1))
	assert(reverse_battle.extracted_points_of_kind(0) == 1
		and reverse_battle.extracted_points_of_kind(1) == 1)
	assert(reverse_battle.can_use_ultimate(), "有已提取能量且冷却就绪时应可倒转")
	assert(reverse_battle.activate_ultimate(), "阴阳倒转应能释放")
	assert(reverse_battle.extracted_points_of_kind(0) == 1
		and reverse_battle.extracted_points_of_kind(1) == 1,
		"阴阳倒转应保留提取点总数与两池数量")
	var swapped_kinds: Array = reverse_battle.get("_extracted_energy_kinds")
	assert(swapped_kinds == [1, 0], "已提取点的阴阳类型应互换（实际 %s）" % str(swapped_kinds))
	assert(not reverse_battle.can_use_ultimate(), "阴阳倒转同一回合不可再次使用")
	reverse_battle.round_number += 1
	assert(reverse_battle.can_use_ultimate(), "冷却 1 回合后阴阳倒转应恢复可用")

	# 单形态提示：打出乾阴后必须显示已记录形态数与乾缺阳，而不是只重复卦名。
	assert(run_session.select_ultimate(wuji, "baguaguidao"))
	run_session.select_level("wuji_unlock_hint_test", LevelButtonDefinition.new())
	var yin_battle := _wuji_test_battle(wuji)
	assert(_play_wuji_form(yin_battle, "qian", 0), "乾阴形态应成功打出")
	assert(run_session.wuji_secret_technique_used_form_count() == 1,
		"乾阴后应记录 1 个形态")
	assert(run_session.wuji_secret_technique_completed_count() == 0,
		"只记录乾阴时还不应算完成一卦")
	var yin_row := _wuji_condition_row(yin_battle.ultimate_condition_rows(baguaguidao))
	assert(int(yin_row.get("current", -1)) == 0, "单形态后完成卦数仍应为 0")
	var yin_detail := String(yin_row.get("detail", ""))
	assert(yin_detail.contains("已记录 1/16 形态"),
		"单形态提示应显示已记录形态数（实际：%s）" % yin_detail)
	assert(yin_detail.contains("乾（缺阳）"),
		"乾已用阴时应只提示缺阳（实际：%s）" % yin_detail)
	assert(not yin_detail.contains("乾（缺阴、阳）"),
		"已记录的阴形态不应仍被提示为未使用（实际：%s）" % yin_detail)
	var yang_battle := _wuji_test_battle(wuji)
	assert(_play_wuji_form(yang_battle, "qian", 1), "乾阳形态应成功打出")
	assert(run_session.wuji_secret_technique_used_form_count() == 2,
		"乾阴 + 乾阳后应记录 2 个形态")
	assert(run_session.wuji_secret_technique_completed_count() == 1,
		"乾阴阳齐全后应完成一卦")
	var yang_detail := String(
		_wuji_condition_row(yang_battle.ultimate_condition_rows(baguaguidao)).get("detail", ""))
	assert(yang_detail.contains("已记录 2/16 形态"),
		"补出阳形态后应显示 2/16 形态（实际：%s）" % yang_detail)
	assert(not yang_detail.contains("乾"),
		"乾阴阳齐全后不应再出现在缺失列表（实际：%s）" % yang_detail)

	# 阴阳同用一次：乾直接完成 2 个形态。
	run_session.select_level("wuji_unlock_both_hint_test", LevelButtonDefinition.new())
	var both_battle := _wuji_test_battle(wuji)
	assert(_play_wuji_form(both_battle, "qian", 2), "乾阴阳同用形态应成功打出")
	assert(run_session.wuji_secret_technique_used_form_count() == 2,
		"乾阴阳同用一次应记录 2 个形态")
	assert(run_session.wuji_secret_technique_completed_count() == 1,
		"乾阴阳同用一次应直接完成一卦")
	var both_detail := String(
		_wuji_condition_row(both_battle.ultimate_condition_rows(baguaguidao)).get("detail", ""))
	assert(both_detail.contains("已记录 2/16 形态"),
		"乾阴阳同用后应显示 2/16 形态（实际：%s）" % both_detail)
	assert(not both_detail.contains("乾"),
		"乾阴阳同用后不应再出现在缺失列表（实际：%s）" % both_detail)
	return true


func _test_yinian_secret_techniques(role_settings: RoleSelectSettings) -> bool:
	var yinian: RoleDefinition
	for entry in role_settings.roles:
		if entry.role_id == "yinian":
			yinian = entry
	assert(yinian != null, "角色选择配置应包含一念")
	var run_session := root.get_node_or_null("RunSession") as GameSession
	assert(run_session != null)
	var demon_passive := load("res://data/cards/yinian_passive_luocha.tres") as CardDefinition
	var god_passive := load("res://data/cards/yinian_passive_fati.tres") as CardDefinition
	assert(demon_passive != null and god_passive != null)
	var deck := DeckDefinition.new()
	deck.passive_card = demon_passive
	var entry := DeckEntryDefinition.new()
	entry.card = load("res://data/cards/yinian_bengshan.tres") as CardDefinition
	entry.count = 1
	deck.entries = [entry]
	var god_deck := DeckDefinition.new()
	god_deck.passive_card = god_passive
	var god_entry := DeckEntryDefinition.new()
	god_entry.card = entry.card
	god_entry.count = 1
	god_deck.entries = [god_entry]

	assert(not run_session.can_select_ultimate(yinian),
		"未确认被动卡前不应开放一念秘技选择")
	assert(not run_session.select_ultimate(yinian, "yinian_luocha"),
		"未确认被动卡前选择秘技应被拒绝")
	run_session.select_passive_card(yinian, demon_passive)
	assert(run_session.can_select_ultimate(yinian), "确认魔路线后应开放秘技选择")
	assert(run_session.ultimate_choices_for(yinian).size() == 1,
		"魔路线只应显示罗刹焚世炎")
	assert(not run_session.select_ultimate(yinian, "yinian_jiushi"),
		"魔路线不能选九转轮回身")
	assert(not run_session.select_ultimate(yinian, "yinian_jingshi_wuliangjie"),
		"魔路线不能选净世无量劫")
	assert(run_session.select_ultimate(yinian, "yinian_luocha"))
	var luocha_def := yinian.ultimate_for("yinian_luocha")
	assert(luocha_def.release_conditions.size() == 2,
		"罗刹焚世炎应同时要求觉醒 50% 与累计造成 200 伤害")
	assert(luocha_def.ultimate_cooldown_rounds == 0,
		"罗刹焚世炎应取消固定回合冷却，改为释放后清零累计伤害")
	var raksha := Battle.new()
	assert(raksha.start(yinian, PackedStringArray(["zhuhuai"]), -1, deck))
	raksha.set("_yinian_awaken", 49)
	assert(not raksha.can_use_ultimate(), "觉醒 49% 时一念秘技仍应封印")
	raksha.set("_yinian_awaken", 50)
	# 已损失污染值 = 当前累计污染值；满血（污染 0）时只按基础 20 点算，不能把剩余生命算进去。
	raksha.pollution = 0
	var raksha_enemy := raksha.enemy_state(0)
	var raksha_max_health := raksha_enemy.current_max_health()
	assert(not raksha.can_use_ultimate(), "累计造成伤害未满 200 时罗刹焚世炎仍应封印")
	raksha.set("_jingshi_damage_dealt", 200)
	assert(raksha.can_use_ultimate(), "觉醒 50% 且累计造成 200 伤害后应可释放")
	assert(raksha.activate_ultimate(), "罗刹焚世炎应能真正释放")
	assert(raksha_enemy.health == raksha_max_health - 20,
		"污染值 0 时应只造成基础 20 点直接伤害（实际 %d → %d）" % [
			raksha_max_health, raksha_enemy.health])
	assert(raksha_enemy.burn == 5,
		"污染值 0、敌人未掉血时应为基础 5 层灼烧（实际 %d）" % raksha_enemy.burn)
	assert(raksha.energy == 0 and raksha.temporary_energy == 0,
		"一念秘技不应走云岚的临时能量复制")
	assert(raksha.get("_jingshi_damage_dealt") == 0,
		"罗刹焚世炎释放后累计造成伤害应清零（本次释放伤害不计入下一轮）")
	assert(not raksha.activate_ultimate(), "同一回合不能重复释放一念秘技")
	raksha.set("_jingshi_damage_dealt", 200)
	assert(not raksha.can_use_ultimate(), "同一回合即使重新累计 200 伤害也不能再次释放")
	raksha.round_number += 1
	assert(raksha.can_use_ultimate(), "下一回合重新累计 200 伤害后应恢复可用")
	# 已损失污染值 30：伤害 = 20 + 30 = 50，灼烧 = 5 + floor(30/5) = 11。
	var raksha_mid := Battle.new()
	assert(raksha_mid.start(yinian, PackedStringArray(["zhuhuai"]), -1, deck))
	raksha_mid.set("_yinian_awaken", 50)
	raksha_mid.set("_jingshi_damage_dealt", 200)
	raksha_mid.pollution = 30
	var raksha_mid_enemy := raksha_mid.enemy_state(0)
	var raksha_mid_max := raksha_mid_enemy.current_max_health()
	assert(raksha_mid.activate_ultimate(), "罗刹焚世炎应能真正释放")
	assert(raksha_mid_enemy.health == raksha_mid_max - 50,
		"已损失污染值 30 时伤害应为 20 + 30 = 50（实际 %d → %d）" % [
			raksha_mid_max, raksha_mid_enemy.health])
	assert(raksha_mid_enemy.burn == 11,
		"已损失污染值 30 应提供 6 层额外灼烧，加基础 5 共 11 层（实际 %d）" % raksha_mid_enemy.burn)

	run_session.select_passive_card(yinian, god_passive)
	assert(run_session.selected_ultimate_for(yinian) == yinian.ultimate_for("yinian_jiushi"),
		"切到神路线后应回退到该路线首个可用秘技")
	assert(run_session.ultimate_choices_for(yinian).size() == 2,
		"神路线应显示九转轮回身与净世无量劫")
	assert(not run_session.select_ultimate(yinian, "yinian_luocha"),
		"神路线不能选罗刹焚世炎")
	assert(run_session.select_ultimate(yinian, "yinian_jiushi"))
	var jiushi_def := yinian.ultimate_for("yinian_jiushi")
	assert(jiushi_def.once_per_battle and jiushi_def.ultimate_cooldown_rounds == 0,
		"九转轮回身应设为本场战斗只能使用一次（不再用固定回合冷却）")
	var nine_lives := Battle.new()
	assert(nine_lives.start(yinian, PackedStringArray(["changyou"]), -1, god_deck))
	nine_lives.set("_yinian_awaken", 50)
	assert(nine_lives.can_use_ultimate())
	assert(nine_lives.activate_ultimate(), "九转轮回身应能真正释放")
	assert(nine_lives.get("_nine_lives_turns") == 9,
		"九转轮回身应启动 9 回合防御累积")
	assert(nine_lives.get("_nine_lives_bonus") == 0,
		"九转轮回身初始递增值应为 0")
	assert(not nine_lives.can_use_ultimate(), "九转轮回身本场已使用后不应再次可用")
	nine_lives.round_number += 20
	assert(not nine_lives.can_use_ultimate(), "推进回合也不能恢复本场一次的秘技")
	var nine_lives_next := Battle.new()
	assert(nine_lives_next.start(yinian, PackedStringArray(["changyou"]), -1, god_deck))
	nine_lives_next.set("_yinian_awaken", 50)
	assert(nine_lives_next.can_use_ultimate(), "新一场战斗应重置九转轮回身的一次限制")

	assert(yinian.ultimates.size() == 3, "一念应有三个可选秘技")
	var jingshi := yinian.ultimate_for("yinian_jingshi_wuliangjie")
	assert(jingshi != null, "净世无量劫应已追加为一念第三个秘技")
	assert(jingshi.release_conditions.size() == 3,
		"净世无量劫应有三条释放条件")
	assert(run_session.select_ultimate(yinian, "yinian_jingshi_wuliangjie"))
	var net := Battle.new()
	assert(net.start(yinian, PackedStringArray(["changyou"]), -1, god_deck))
	net.set("_yinian_awaken", 60)
	assert(not net.can_use_ultimate(), "净世三项进度为零时不应可用")
	assert(net.ultimate_condition_rows(jingshi)[0].current == 0,
		"造成伤害进度应从未满足状态开始")
	net.set("_jingshi_damage_dealt", 75)
	net.set("_jingshi_damage_blocked", 75)
	net.set("_jingshi_fanin", 20)
	assert(net.can_use_ultimate(), "三项进度达标后净世无量劫应可释放")
	var net_enemy := net.enemy_state(0)
	var catalog := load("res://data/status_catalog.tres") as StatusCatalog
	net_enemy.status_bag.set_value("fanin", 3, 0, catalog.find("fanin"))
	var enemy_max_health := net_enemy.current_max_health()
	var enemy_health_before := net_enemy.health
	assert(net.activate_ultimate(), "净世无量劫应能真正释放")
	assert(net_enemy.health == enemy_health_before
		- floori(float(enemy_max_health) * 0.2),
		"净世无量劫应对全体敌人造成 20%% 最大生命值伤害（实际 %d → %d）" % [
			enemy_health_before, net_enemy.health])
	assert(net_enemy.status_bag.value_of("fanin") == 8,
		"3 层梵音翻倍但至少施加 5 层，结果应为 8（实际 %d）" % net_enemy.status_bag.value_of("fanin"))
	assert(net.get("_jingshi_damage_dealt") == 0
		and net.get("_jingshi_damage_blocked") == 0
		and net.get("_jingshi_fanin") == 0,
		"释放净世无量劫后三项进度应清零")
	assert(not net.can_use_ultimate(), "进度清零后净世无量劫不应立即可再次释放")
	assert(jingshi.ultimate_cooldown_rounds == 3,
		"净世无量劫应设 3 回合冷却（实际 %d）" % jingshi.ultimate_cooldown_rounds)
	assert(jingshi.unlock_description.contains("冷却 3 回合"),
		"净世无量劫解锁说明应写明冷却 3 回合")
	# 即使三条进度重新满足，3 回合冷却内也不能再放。
	net.set("_jingshi_damage_dealt", 75)
	net.set("_jingshi_damage_blocked", 75)
	net.set("_jingshi_fanin", 20)
	assert(not net.can_use_ultimate(), "刚释放完、3 回合冷却内不能再放（即使进度重新满足）")
	net.round_number += 2
	assert(not net.can_use_ultimate(), "冷却未满 3 回合时仍应禁用")
	net.round_number += 1
	assert(net.can_use_ultimate(), "等满 3 回合后净世无量劫应恢复可用")

	assert(not yinian.uses_energy, "一念应是不使用能量的角色")
	for ultimate in yinian.ultimates:
		assert(ultimate != null and not ultimate.requires_energy,
			"一念秘技不应要求普通能量")
	var energy_battle := Battle.new()
	assert(energy_battle.start(yinian, PackedStringArray(["changyou"]), 1, deck))
	assert(energy_battle.energy == 0 and energy_battle.temporary_energy == 0
		and energy_battle.secondary_energy == 0,
		"一念开局不应带入任何能量")
	energy_battle.energy = 1
	assert(not energy_battle.extract_point(0), "一念不能提取能量")
	assert(energy_battle.energy == 1, "被拒绝的提取不应扣除点数")
	var energy_session := GameSession.new()
	energy_session.carried_energy = 4
	energy_session.encounter_index = 1
	assert(energy_session.starting_energy_for_current_encounter(3, yinian) == 0,
		"一念后续战斗不应补发或继承能量")
	energy_session.select_role(yinian)
	assert(energy_session.starting_energy_for_current_encounter(3) == 0,
		"省略角色参数时也应按选中的一念角色返回 0 能量")
	energy_session.free()
	var tutorial_session := GameSession.new()
	tutorial_session.tutorial_mode = true
	assert(tutorial_session.can_select_ultimate(yinian),
		"教程固定卡组应视为已确认被动卡，允许选择对应路线秘技")
	tutorial_session.free()
	return true


func _wuji_condition_row(rows: Array[Dictionary]) -> Dictionary:
	for row in rows:
		if int(row.get("kind", -1)) == UltimateConditionDefinition.Kind.WUJI_TRIGRAMS:
			return row
	assert(false, "条件列表应包含 WUJI_TRIGRAMS")
	return {}


func _wuji_test_battle(wuji: RoleDefinition) -> Battle:
	var battle := Battle.new()
	var deck := DeckDefinition.new()
	deck.passive_card = load("res://data/cards/yinyangwuji.tres") as CardDefinition
	assert(battle.start(wuji, PackedStringArray(), -1, deck))
	battle.energy = 100
	battle.secondary_energy = 100
	return battle


func _play_wuji_form(battle: Battle, card_id: String, energy_kind: int) -> bool:
	var card := load("res://data/cards/%s.tres" % card_id) as CardDefinition
	if card == null:
		return false
	battle.piles.hand.add_card(card)
	match energy_kind:
		0, 1:
			if not battle.extract_point(energy_kind):
				return false
		2:
			if not battle.extract_point(0) or not battle.extract_point(1):
				return false
		_:
			return false
	if not battle.begin_aim(card):
		return false
	return battle.release_aim(null)


## 结束出牌阶段；弃牌阶段是可选操作，测试里一律「一张都不弃」直接确认。
func _end_turn(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())
