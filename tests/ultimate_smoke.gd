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
	assert(role.ultimates.size() == 1, "云岚应有一项已定义秘技")
	var yunlan_ultimate := role.ultimate_for("yunlan_ultimate")
	assert(yunlan_ultimate != null, "云岚秘技应可按 ID 查找")
	assert(yunlan_ultimate.ultimate_name == "无尽炁海")
	assert(yunlan_ultimate.ultimate_texture != null)
	assert(yunlan_ultimate.ultimate_temporary_energy_multiplier == 1)
	assert(yunlan_ultimate.unlock_description == "无需解封")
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
	assert(not ultimate_button.disabled, "下一玩家回合秘技应恢复可用")
	ultimate_button.pressed.emit()
	assert(battle.temporary_energy == role.starting_energy + role.energy_per_turn,
		"秘技应按下一回合的非临时炁量计算")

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

	print("Secret technique smoke test passed.")
	quit()


func _test_wuji_secret_technique(role_settings: RoleSelectSettings) -> bool:
	var wuji: RoleDefinition
	for entry in role_settings.roles:
		if entry.role_id == "wuji":
			wuji = entry
	assert(wuji != null, "角色选择配置应包含无极")
	assert(wuji.ultimates.size() == 1, "无极应有一项已定义秘技")
	var baguaguidao := wuji.ultimate_for("baguaguidao")
	assert(baguaguidao != null, "八卦归道应可按 ID 查找")
	assert(baguaguidao.ultimate_effects.size() == 5,
		"八卦归道的五项现有效果应完整迁移")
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
	return true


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
