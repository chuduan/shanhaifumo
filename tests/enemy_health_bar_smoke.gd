extends SceneTree

## 敌人血条冒烟测试：验证默认隐藏、悬停单显、按钮全显和生命值更新。
## 运行：godot --headless --path . --script res://tests/enemy_health_bar_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null)
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	# 默认卡组是空的（决策 #95）：走界面的测试要先把一份完整卡组存进 RunSession
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	assert(session.save_deck_for_role(settings.character_role, TEST_DECK.complete_deck()),
		"应能把完整卡组存进本次运行")
	screen.start_battle(settings.character_role, PackedStringArray(["changyou", "huaihuai"]))

	var enemies := screen.get_node("Battlefield/Enemies") as Control
	var first_enemy := enemies.get_child(0) as Control
	var first_health_bar := first_enemy.get_node("HealthBar") as Control
	var name_label := first_enemy.get_node("Name") as Label
	var health_label := first_health_bar.get_node("Value") as Label
	var fill := first_health_bar.get_node("Fill") as ColorRect
	var battle: Battle = screen.call("battle")
	var first_state := battle.enemy_state(0)
	assert(not first_health_bar.visible, "敌人血条默认应隐藏")
	assert(name_label.text == first_state.behavior.get_display_name(), "应显示敌人名称")
	assert(is_equal_approx(name_label.position.y + name_label.size.y,
		first_health_bar.position.y),
		"敌人名称应位于血条正上方")
	assert(not name_label.visible, "名称应跟随默认隐藏的血条")
	assert(health_label.text == "%d/%d" % [
		first_state.health, first_state.definition.max_health], "血条应显示当前/最大生命值")

	var button := screen.get_node("HUD/HUDTopRight/EnemyHealthBarButton") as TextureButton
	button.set_pressed_no_signal(true)
	button.pressed.emit()
	for enemy in enemies.get_children():
		assert(enemy.get_node("HealthBar").visible, "开启按钮后应显示所有存活敌人的血条")
		assert(enemy.get_node("Name").visible, "开启按钮后应同时显示敌人名称")

	button.set_pressed_no_signal(false)
	button.pressed.emit()
	var enemy_center := first_enemy.get_global_rect().get_center()
	screen._refresh_enemy_health_bar_visibility(enemy_center)
	assert(first_health_bar.visible, "鼠标位于敌人上时应显示其血条")
	assert(name_label.visible, "鼠标位于敌人上时应显示其名称")
	for index in range(1, enemies.get_child_count()):
		assert(not enemies.get_child(index).get_node("HealthBar").visible,
			"悬停单个敌人时不应显示其他敌人的血条")

	first_state.shield = 3
	screen.call("_refresh_enemy_displays")
	screen._refresh_enemy_health_bar_visibility(enemy_center)
	var status_icons := first_enemy.get_node("StatusIcons") as Control
	assert(status_icons.visible and status_icons.get_child_count() == 1,
		"敌人悬停时应显示其状态图标")
	var shield_icon := status_icons.get_child(0) as Control
	assert(shield_icon.tooltip_text.is_empty(), "状态图标不再使用系统 tooltip")
	assert(shield_icon.size.is_equal_approx(settings.status_icon_size),
		"敌人状态图标应按 status_icon_size 排布（实际 %s）" % str(shield_icon.size))
	assert(shield_icon.mouse_filter == Control.MOUSE_FILTER_PASS,
		"状态图标应接收悬停以显示状态提示")
	var enemy_backdrop := shield_icon.get_node_or_null("Backdrop") as Panel
	assert(enemy_backdrop != null, "敌人状态图标也应有圆角底衬")
	assert(enemy_backdrop.size.is_equal_approx(settings.status_icon_size),
		"敌人状态底衬应覆盖整个图标区域")
	var enemy_rect: Rect2 = screen.call("_enemy_rect", first_enemy)
	var body_to_bar_gap := Vector2(
		enemy_rect.get_center().x, enemy_rect.end.y + settings.enemy_health_bar_gap / 2.0)
	assert(screen.call("_enemy_under_pointer", body_to_bar_gap) == first_enemy,
		"从敌人本体向血条移动时，中间间隙不应中断悬停")
	screen._refresh_enemy_health_bar_visibility(body_to_bar_gap)
	assert(first_health_bar.visible,
		"经过敌人与血条之间的间隙时血条应保持显示")
	var health_bar_center := first_health_bar.get_global_rect().get_center()
	assert(screen.call("_enemy_under_pointer", health_bar_center) == first_enemy,
		"鼠标从敌人移到血条时仍应命中该敌人")
	screen._refresh_enemy_health_bar_visibility(health_bar_center)
	assert(first_health_bar.visible and name_label.visible and status_icons.visible,
		"悬停血条时血条、名称与状态栏应保持显示")
	var shield_icon_center := shield_icon.get_global_rect().get_center()
	var bar_to_status_gap := Vector2(shield_icon_center.x,
		first_health_bar.get_global_rect().end.y + settings.enemy_status_vertical_gap / 2.0)
	assert(screen.call("_enemy_under_pointer", bar_to_status_gap) == first_enemy,
		"从血条向状态图标移动时，中间间隙不应中断悬停")
	screen._refresh_enemy_health_bar_visibility(bar_to_status_gap)
	assert(first_health_bar.visible,
		"经过血条与状态图标之间的间隙时血条应保持显示")
	assert(screen.call("_enemy_under_pointer", shield_icon_center) == first_enemy,
		"鼠标从血条移到状态图标时仍应命中该敌人")
	screen._refresh_enemy_health_bar_visibility(shield_icon_center)
	assert(first_health_bar.visible and status_icons.visible,
		"悬停状态图标时血条与状态栏应保持显示")

	screen._refresh_enemy_health_bar_visibility(Vector2(-1, -1))
	assert(not first_health_bar.visible, "鼠标离开敌人后血条应隐藏")
	assert(not name_label.visible, "鼠标离开敌人后名称应隐藏")
	assert(not status_icons.visible, "鼠标离开状态栏后状态图标应隐藏")

	var initial_fill_position := fill.position
	var initial_fill_width := fill.size.x
	first_state.health -= 5
	screen._refresh_enemy_displays()
	assert(health_label.text == "%d/%d" % [
		first_state.health, first_state.definition.max_health], "受伤后数值应同步")
	assert(fill.position == initial_fill_position, "红色填充左边缘应保持不动")
	assert(fill.size.x < initial_fill_width, "生命值降低时填充应从右侧缩短")

	first_state.health = 0
	screen._refresh_enemy_displays()
	assert(not first_enemy.visible and not first_health_bar.visible and not name_label.visible,
		"敌人死亡后应隐藏本体、血条与名称")
	print("Enemy health bar smoke test passed.")
	quit()
