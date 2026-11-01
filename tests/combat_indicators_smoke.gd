extends SceneTree

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null)
	assert(settings.status_icon_definitions.size() == 4)
	assert(settings.intent_icon_definitions.size() == 4)
	for definition in settings.status_icon_definitions:
		assert(definition.description == " ")
		assert(definition.icon_texture.get_size() == Vector2(64, 64))
	for definition in settings.intent_icon_definitions:
		assert(definition.icon_texture.get_size() == Vector2(64, 64))

	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	screen.start_battle(settings.character_role, PackedStringArray(["changyou", "huaihuai"]))

	var battle: Battle = screen.call("battle")
	var enemies := screen.get_node("Battlefield/Enemies") as Control
	var changyou := enemies.get_child(0) as Control
	var huaihuai := enemies.get_child(1) as Control
	assert(battle.enemy_state(0).behavior.get_intent() == "lament",
		"玩家第一个回合开始时应预告长右悲鸣")
	assert(battle.enemy_state(1).behavior.get_intent() == "chop_heavy",
		"玩家第一个回合开始时应预告猾褢斲木·重击")

	var changyou_intent := changyou.get_node("Intent") as Control
	var changyou_icon := changyou_intent.get_node("Icon") as TextureRect
	var changyou_value := changyou_intent.get_node("Value") as Label
	assert(changyou_intent.visible, "敌人意图应常驻显示")
	assert(changyou_icon.texture == settings.intent_icon_definitions[0].icon_texture)
	assert(changyou_value.text == "8", "单段攻击显示实际伤害数值")
	assert(changyou_intent.tooltip_text == "悲鸣\n ")

	var player_status_icons := screen.get_node("Battlefield/Player/StatusIcons") as Control
	assert(player_status_icons.visible, "玩家已有状态时应常驻显示")
	var labor_icon := player_status_icons.get_child(0) as Control
	assert(labor_icon.tooltip_text == "劳役\n ")
	assert(labor_icon.get_node("Count").text == "1", "玩家状态层数显示在图标上")

	var health_button := screen.get_node(
		"HUD/HUDTopRight/EnemyHealthBarButton") as TextureButton
	health_button.set_pressed_no_signal(true)
	health_button.pressed.emit()
	for enemy in enemies.get_children():
		assert(enemy.get_node("StatusIcons").visible,
			"敌人状态图标应与血条同步显示")

	var changyou_behavior := battle.enemy_state(0).behavior
	changyou_behavior.prepare_enemy_intent(2)
	screen.call("_refresh_enemy_displays")
	assert(battle.enemy_intent_display_value(0) == "（1*9）",
		"多段攻击应按每段实际伤害与段数显示")
	assert((changyou_intent.get_node("Value") as Label).text == "（1*9）")

	changyou_behavior.prepare_enemy_intent(3)
	battle.enemy_state(0).shield = 16
	screen.call("_refresh_enemy_displays")
	assert(battle.enemy_intent_action(0).intent_type == EnemyCombatAction.IntentType.DEFENSE)
	assert((changyou_intent.get_node("Value") as Label).text == "16",
		"防御意图显示获得的护盾数值")
	var changyou_statuses := changyou.get_node("StatusIcons") as Control
	assert(changyou_statuses.visible)
	assert(changyou_statuses.get_child_count() == 1, "敌人护盾应显示为一个状态图标")
	var shield_icon := changyou_statuses.get_child(0) as Control
	assert(shield_icon.tooltip_text == "护盾\n ")
	assert(shield_icon.get_node("Count").text == "16",
		"敌人状态层数显示在图标右下角")

	var huaihuai_behavior := battle.enemy_state(1).behavior
	for turn_index in 3:
		huaihuai_behavior.prepare_enemy_intent(turn_index + 2)
	screen.call("_refresh_enemy_displays")
	assert((huaihuai.get_node("Intent/Value") as Label).text == "2",
		"钻出意图应显示施加的劳役层数")
	battle.player_labor = 6
	huaihuai_behavior.prepare_enemy_intent(5)
	screen.call("_refresh_pollution_value")
	assert(battle.enemy_intent_display_value(1) == "22",
		"繇兆预告应按当前劳役状态显示玩家实际受到的伤害")
	battle.player_labor = 2
	screen.call("_refresh_pollution_value")
	assert((huaihuai.get_node("Intent/Value") as Label).text.is_empty(),
		"条件未满足时应预告该行动不会造成伤害")

	huaihuai_behavior._current_intent = "emerge"
	battle.enemy_state(1).shield = 0
	huaihuai_behavior.on_enemy_shield_broken()
	screen.call("_refresh_enemy_displays")
	var huaihuai_statuses := huaihuai.get_node("StatusIcons") as Control
	assert(huaihuai_behavior.get_intent() == "stunned")
	assert(huaihuai_statuses.get_child_count() == 1)
	var stun_icon := huaihuai_statuses.get_child(0) as Control
	assert(stun_icon.tooltip_text == "眩晕\n ")
	assert(stun_icon.get_node("Count").text == "1")
	battle.player_weak_turns = 1
	screen.call("_refresh_pollution_value")
	assert(player_status_icons.get_child_count() == 2,
		"玩家劳役和虚弱应同时显示")

	screen.queue_free()
	print("Combat indicators smoke test passed.")
	quit()
