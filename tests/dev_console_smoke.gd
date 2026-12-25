extends SceneTree

## 开发者控制台冒烟：新墨金面板、战斗摘要 / 日志、秒杀 / 解锁按钮与关闭按钮。
## 运行：godot --headless --path . --script res://tests/dev_console_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const SETTINGS_PATH := "res://data/dev_console_settings.tres"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(SETTINGS_PATH) as DevConsoleSettings
	assert(settings != null, "应能加载开发者控制台配置")
	assert(settings.command_button_texture != null, "指令按钮应有贴图")
	assert(settings.close_button_texture != null, "关闭按钮应有贴图")
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	var yunlan: RoleDefinition
	var yinian: RoleDefinition
	for role in role_settings.roles:
		if role.role_id == "yunlan":
			yunlan = role
		elif role.role_id == "yinian":
			yinian = role
	assert(yunlan != null)
	assert(yinian != null)

	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	for _frame in 2:
		await process_frame
	screen.call("start_battle", yunlan, PackedStringArray(["changyou"]))
	var battle: Battle = screen.call("battle")
	assert(battle != null)
	screen.call("_toggle_dev_console")
	for _frame in 2:
		await process_frame
	var console := screen.get_node_or_null("DevConsole") as Control
	assert(console != null and console.visible, "` / ~ 应能打开控制台")
	assert(console.z_index >= 80, "控制台应盖在卡牌飞行 / 选卡层之上")
	assert(console.process_mode == Node.PROCESS_MODE_ALWAYS)
	assert(console.get_node_or_null("ConsoleCenter/ConsoleWindow") != null,
		"控制台应保留 ConsoleWindow 节点名")
	assert(screen.get_node_or_null(
		"DevConsole/ConsoleCenter/ConsoleWindow/ConsoleMargin/ConsoleRoot/ConsoleContent") != null,
		"控制台应保留 ConsoleContent 节点名")

	var window := screen.get_node("DevConsole/ConsoleCenter/ConsoleWindow") as Control
	assert(window.get_global_rect().size.x >= settings.window_size.x
		and window.get_global_rect().size.y >= settings.window_size.y,
		"控制台窗口应按配置的最小尺寸展开")
	assert(window.get_global_rect().size.x < root.get_visible_rect().size.x
		and window.get_global_rect().size.y < root.get_visible_rect().size.y,
		"控制台窗口不应铺满屏幕")
	assert(root.get_visible_rect().grow(2.0).encloses(window.get_global_rect()),
		"控制台窗口应完整留在屏幕内")
	var window_center := window.get_global_rect().get_center()
	assert(window_center.distance_to(root.get_visible_rect().size / 2.0) <= 2.0,
		"控制台窗口应居中显示")

	var title := screen.get_node("DevConsole/ConsoleCenter/ConsoleWindow/ConsoleMargin/ConsoleRoot/TitleBar/TitleBlock/Title") as Label
	var close_button := screen.get_node("DevConsole/ConsoleCenter/ConsoleWindow/ConsoleMargin/ConsoleRoot/TitleBar/ConsoleClose") as SmartButton
	var kill_button := console.find_child("KillAllEnemiesButton", true, false) as SmartButton
	var unlock_button := console.find_child("UnlockUltimateButton", true, false) as SmartButton
	var log_view := console.find_child("BattleLog", true, false) as Label
	assert(title.text == settings.title_text, "标题应使用控制台配置")
	assert(close_button != null and close_button.texture_normal == settings.close_button_texture,
		"关闭按钮应复用配置的 SmartButton 贴图")
	assert(kill_button != null and kill_button.texture_normal == settings.command_button_texture,
		"秒杀按钮应复用配置的 SmartButton 贴图")
	assert(unlock_button != null
		and unlock_button.texture_normal == settings.command_button_texture,
		"解锁按钮应复用配置的 SmartButton 贴图")
	assert(kill_button.texture_hover == null and kill_button.texture_pressed == null,
		"控制台按钮仍由 SmartButton 统一表态")
	assert(unlock_button.texture_hover == null and unlock_button.texture_pressed == null,
		"解锁按钮也应由 SmartButton 统一表态")
	var unlock_label := unlock_button.get_node("ButtonLabel") as Label
	assert(unlock_label != null and unlock_label.text == settings.unlock_command_title
		and unlock_label.text == "解锁秘技", "解锁按钮文案应为“解锁秘技”")
	var unlock_description := console.find_child("UnlockCommandDescription", true, false) as Label
	assert(unlock_description != null
		and unlock_description.text == settings.unlock_command_description,
		"解锁按钮说明应使用控制台配置")
	var command_panel := console.find_child("CommandPanel", true, false) as Control
	var command_box := console.find_child("CommandBox", true, false) as Control
	assert(command_panel != null and command_box != null
		and command_panel.get_global_rect().encloses(command_box.get_global_rect())
		and command_panel.get_global_rect().encloses(
			unlock_description.get_global_rect()),
		"两个快捷按钮与说明应完整落在命令面板内")
	var log_text := log_view.text
	assert(not log_text.is_empty(), "战斗日志应填入最近记录")
	assert((screen.get("_battle_log_lines") as Array).size() > 0,
		"控制台打开时应读取战斗日志缓冲")

	# 打开状态下的摘要与日志应随控制台指令刷新。
	kill_button.pressed.emit()
	for _frame in 2:
		await process_frame
	var alive := 0
	for enemy in battle.enemy_states:
		if enemy != null and enemy.is_alive():
			alive += 1
	assert(alive == 0, "秒杀按钮应杀死当前全部存活敌人")
	var summary := console.find_child("BattleSummary", true, false) as Label
	assert(summary.text.contains("存活敌人  0 / 1"),
		"战斗摘要应在秒杀后刷新为 0 / 1（实际：%s）" % summary.text)
	assert(log_view.text != log_text, "战斗日志应在控制台指令后刷新")
	assert(close_button.visible and close_button.mouse_filter != Control.MOUSE_FILTER_IGNORE)
	close_button.pressed.emit()
	assert(not console.visible, "关闭按钮应能关闭控制台")

	# 解锁按钮：换一念（默认罗刹焚世炎，需觉醒 50%）后应真正解除本场封印。
	var run_session := root.get_node_or_null("RunSession") as GameSession
	assert(run_session != null, "测试需要 RunSession")
	var luocha_passive := load("res://data/cards/yinian_passive_luocha.tres") as CardDefinition
	assert(luocha_passive != null)
	run_session.select_passive_card(yinian, luocha_passive)
	assert(run_session.select_ultimate(yinian, "yinian_luocha"),
		"应能为测试选择一念秘技")
	screen.call("start_battle", yinian, PackedStringArray(["changyou"]))
	for _frame in 2:
		await process_frame
	var yinian_battle: Battle = screen.call("battle")
	assert(not yinian_battle.can_use_ultimate(),
		"默认觉醒 0 时罗刹焚世炎应处于封印状态")
	screen.call("_toggle_dev_console")
	for _frame in 2:
		await process_frame
	assert(console.visible, "再次按 ` / ~ 应重新打开控制台")
	unlock_button.pressed.emit()
	for _frame in 2:
		await process_frame
	assert(yinian_battle.can_use_ultimate(),
		"点击解锁按钮后当前秘技应在本场可用")
	assert(yinian_battle.awaken_percent() == 0,
		"解锁按钮不得伪造觉醒值")
	assert(log_view.text.contains("罗刹焚世炎")
		and log_view.text.contains("解封条件已满足"),
		"解锁后控制台日志应显示当前秘技的解封提示")

	print("dev_console_smoke: test passed")
	quit()
