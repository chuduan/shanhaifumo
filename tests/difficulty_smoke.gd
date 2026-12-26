extends SceneTree

## 难度选项冒烟：四档数值、默认普通、敌人生命 / 伤害倍率、局内设置只读。
## 运行：godot --headless --path . --script res://tests/difficulty_smoke.gd

const DIFFICULTY_SETTINGS_PATH := "res://data/difficulty_settings.tres"
const ROLE_PATH := "res://data/roles/yunlan.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")

func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(DIFFICULTY_SETTINGS_PATH) as DifficultySettings
	assert(settings != null, "应能加载难度配置")
	assert(settings.levels.size() == 4, "应有简单 / 普通 / 困难 / 地狱四档")
	var expected := [
		["easy", "简单", 0.8, 0.9],
		["normal", "普通", 1.0, 1.0],
		["hard", "困难", 1.25, 1.1],
		["hell", "地狱", 1.5, 1.25],
	]
	for index in expected.size():
		var level := settings.levels[index]
		assert(level != null)
		assert(level.difficulty_id == expected[index][0],
			"第 %d 档 id 不符：%s" % [index, level.difficulty_id])
		assert(level.display_name == expected[index][1],
			"第 %d 档名称不符：%s" % [index, level.display_name])
		assert(is_equal_approx(level.enemy_damage_multiplier, expected[index][2]),
			"%s 的敌人伤害倍率应为 %.2f" % [level.display_name, expected[index][2]])
		assert(is_equal_approx(level.enemy_health_multiplier, expected[index][3]),
			"%s 的敌人生命倍率应为 %.2f" % [level.display_name, expected[index][3]])
	assert(settings.default_difficulty_id == "normal", "默认难度应为普通")
	assert(settings.default_level().difficulty_id == "normal")
	assert(settings.resolve("").difficulty_id == "normal", "空 id 应回落默认档")
	assert(settings.resolve("nope").difficulty_id == "normal", "无效 id 应回落默认档")
	assert(settings.labels() == ["简单", "普通", "困难", "地狱"])

	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "项目应注册 SaveManager 单例")
	saves.set_difficulty_override("hard")
	assert(saves.get_difficulty_id() == "hard", "内存覆盖应能指定当前难度")
	assert(saves.get_difficulty() == settings.level_for("hard"))
	assert(saves.set_difficulty_id("easy"), "有效难度 id 应可写入")
	assert(saves.get_difficulty_id() == "easy")
	assert(not saves.set_difficulty_id("bogus"), "无效难度 id 应被拒绝")
	assert(saves.get_difficulty_id() == "easy", "拒绝后当前难度不应改变")
	saves.set_difficulty_override("bogus")
	assert(saves.get_difficulty_id() == "normal", "无效的当前值应回落普通")
	assert(saves.get_difficulty().difficulty_id == "normal")

	# ---- 敌人生命 / 伤害倍率 ----
	var role := load(ROLE_PATH) as RoleDefinition
	assert(role != null, "应能加载测试角色")
	var normal_battle := _start_battle(role, null)
	var easy_battle := _start_battle(role, settings.level_for("easy"))
	var hard_battle := _start_battle(role, settings.level_for("hard"))
	var hell_battle := _start_battle(role, settings.level_for("hell"))
	var normal_enemy := normal_battle.enemy_state(0)
	var base_health := normal_enemy.definition.max_health
	assert(normal_enemy.current_max_health() == base_health,
		"普通难度的敌人生命上限不应变化")

	for pair in [[easy_battle, 0.9], [hard_battle, 1.1], [hell_battle, 1.25]]:
		var battle: Battle = pair[0]
		var scale: float = pair[1]
		var enemy := battle.enemy_state(0)
		var expected_health := maxi(roundi(float(base_health) * scale), 1)
		assert(enemy.current_max_health() == expected_health,
			"生命倍率 %.2f 应得到上限 %d（实际 %d）" % [
				scale, expected_health, enemy.current_max_health()])
		assert(enemy.health == enemy.current_max_health(),
			"开战初始生命应等于带倍率的上限")

	var action := EnemyCombatAction.new()
	action.intent_name = "difficulty_test"
	action.intent_type = EnemyCombatAction.IntentType.ATTACK
	action.damage_per_hit = 8
	var base_damage := normal_battle._enemy_damage_after_modifiers(action, normal_enemy)
	for pair in [[easy_battle, 0.8], [hard_battle, 1.25], [hell_battle, 1.5]]:
		var battle: Battle = pair[0]
		var scale: float = pair[1]
		var damage := battle._enemy_damage_after_modifiers(action, battle.enemy_state(0))
		var expected_damage := maxi(roundi(float(base_damage) * scale), 1)
		assert(damage == expected_damage,
			"伤害倍率 %.2f 应得到 %d（实际 %d）" % [scale, expected_damage, damage])

	# ---- 设置面板：局外可选、局内只读置灰 ----
	saves.set_difficulty_override("hard")
	var overlay := SettingsOverlay.new()
	root.add_child(overlay)
	await process_frame
	var options := overlay.find_child("DifficultyOptions", true, false) as OptionButton
	assert(options != null, "「游戏设置」页应有难度下拉框")
	assert(options.item_count == 4, "难度下拉应有四档")
	assert(options.selected == 2, "当前难度 hard 应显示为第 3 项（困难）")
	var row := overlay.find_child("DifficultyRow", true, false) as Control
	assert(row != null, "应有难度行")
	overlay.set_in_game(true)
	assert(options.disabled, "局内难度必须禁用")
	assert(row.modulate.r < 1.0, "局内难度一行应置灰")
	assert(overlay.find_child("DifficultyOptions", true, false) != null)
	overlay.call("_on_difficulty_selected", 0)
	assert(saves.get_difficulty_id() == "hard", "局内回调不应改变难度")
	overlay.set_in_game(false)
	assert(not options.disabled, "局外难度应可调")
	overlay.call("_on_difficulty_selected", 0)
	assert(saves.get_difficulty_id() == "easy", "局外应能切到简单")
	assert(options.selected == 0)
	overlay.free()
	saves.set_difficulty_override(null)

	print("Difficulty smoke test passed.")
	quit()


func _start_battle(role: RoleDefinition, difficulty: DifficultyLevelDefinition) -> Battle:
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1,
		TEST_DECK.thunder_deck(), -1, null, 0, -1, difficulty),
		"测试战斗应能启动")
	return battle
