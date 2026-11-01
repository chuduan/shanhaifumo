extends SceneTree

## 敌人血条冒烟测试：验证默认隐藏、悬停单显、按钮全显和生命值更新。
## 运行：godot --headless --path . --script res://tests/enemy_health_bar_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null)
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	root.add_child(screen)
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
	screen._refresh_enemy_health_bar_visibility(Vector2(-1, -1))
	assert(not first_health_bar.visible, "鼠标离开敌人后血条应隐藏")
	assert(not name_label.visible, "鼠标离开敌人后名称应隐藏")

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
