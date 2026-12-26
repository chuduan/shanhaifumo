extends SceneTree

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _hover_status_name(screen: Control, icon: Control) -> String:
	icon.mouse_entered.emit()
	var tip := screen.get("_status_tip") as Control
	assert(tip != null and tip.visible, "悬停状态图标应弹出圆角提示")
	var name_label := screen.get("_status_tip_name") as Label
	var result := name_label.text
	icon.mouse_exited.emit()
	return result


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null)
	assert(settings.status_icon_definitions.size() == 121)
	assert(settings.intent_icon_definitions.size() == 8)
	for definition in settings.status_icon_definitions:
		assert(definition.icon_texture.get_size() == Vector2(64, 64))
	for definition in settings.intent_icon_definitions:
		assert(definition.icon_texture.get_size() == Vector2(64, 64))
	assert(settings.status_icon_definitions[0].description == "3层时获得虚弱")
	assert(settings.status_icon_definitions[1].description == "减少造成的25%伤害")
	assert(settings.status_icon_definitions[2].description == "抵挡伤害，回合开始时消失")
	assert(settings.status_icon_definitions[3].description == "无法行动。")
	assert(settings.status_icon_definitions[0].category
		== CombatIndicatorDefinition.Category.NEGATIVE)
	assert(settings.status_icon_definitions[1].category
		== CombatIndicatorDefinition.Category.NEGATIVE)
	assert(settings.status_icon_definitions[2].category
		== CombatIndicatorDefinition.Category.POSITIVE)
	assert(settings.status_icon_definitions[3].category
		== CombatIndicatorDefinition.Category.SPECIAL)
	assert(settings.status_icon_definitions[4].category
		== CombatIndicatorDefinition.Category.NEGATIVE)
	assert(settings.status_icon_definitions[5].category
		== CombatIndicatorDefinition.Category.POSITIVE)
	assert(settings.status_icon_definitions[6].category
		== CombatIndicatorDefinition.Category.POSITIVE)
	assert(settings.status_icon_definitions[7].category
		== CombatIndicatorDefinition.Category.POSITIVE)
	# 被动卡带来的常驻状态（炁体源流 · 攻 / 防、煞炁五劫）都算正面
	for index in [8, 9, 10]:
		assert(settings.status_icon_definitions[index].category
			== CombatIndicatorDefinition.Category.POSITIVE)
		assert(not settings.status_icon_definitions[index].display_name.is_empty(),
			"被动状态图标应有名称")
	# 「能量枯竭」（决策 #105）：负面、有名称，简介说明归零后可继续出牌但会受伤
	assert(settings.status_icon_definitions[11].indicator_id == "energy_depletion")
	assert(settings.status_icon_definitions[11].category
		== CombatIndicatorDefinition.Category.NEGATIVE)
	assert(settings.status_icon_definitions[11].display_name == "能量枯竭")
	assert(settings.status_icon_definitions[11].description.contains("层数为0后仍可出牌"))
	assert(settings.status_icon_definitions[11].description.contains("最大污染值5%的伤害"))
	# 力量 / 荆棘 / 灼烧：与分支合并后统一成通用 id（决策 #129）
	assert(settings.status_icon_definitions[12].indicator_id == "strength")
	assert(settings.status_icon_definitions[12].category
		== CombatIndicatorDefinition.Category.POSITIVE)
	assert(settings.status_icon_definitions[20].indicator_id == "thorns")
	assert(settings.status_icon_definitions[20].category
		== CombatIndicatorDefinition.Category.POSITIVE)
	assert(settings.status_icon_definitions[21].indicator_id == "burn")
	assert(settings.status_icon_definitions[21].category
		== CombatIndicatorDefinition.Category.NEGATIVE)

	# 默认卡组是空的（决策 #95）：走界面的测试要先把一份完整卡组存进 RunSession
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	assert(session.save_deck_for_role(settings.character_role, TEST_DECK.complete_deck()),
		"应能把完整卡组存进本次运行")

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
	assert(changyou_intent.tooltip_text.is_empty(), "意图不再使用系统 tooltip")

	var player_status_icons := screen.get_node("Battlefield/Player/StatusIcons") as Control
	assert(player_status_icons.visible, "玩家已有状态时应常驻显示")
	var labor_icon := player_status_icons.get_child(0) as Control
	assert(labor_icon.tooltip_text.is_empty(), "状态图标不再使用系统 tooltip")
	assert(_hover_status_name(screen, labor_icon) == "劳役")
	assert(labor_icon.get_node("Count").text == "1", "玩家状态层数显示在图标上")
	assert(labor_icon.size.is_equal_approx(settings.status_icon_size),
		"状态图标应按 status_icon_size 排布（实际 %s）" % str(labor_icon.size))
	assert(settings.status_icon_size == Vector2(48, 48),
		"状态图标应放大到 48×48（实际 %s）" % str(settings.status_icon_size))
	var count_label := labor_icon.get_node("Count") as Label
	assert(count_label.get_theme_font_size("font_size")
		== settings.status_count_font_size, "状态角标字号应来自 status_count_font_size")
	assert(settings.status_count_font_size == 20,
		"状态角标字号应为 20（实际 %d）" % settings.status_count_font_size)
	assert(count_label.get_theme_color("font_color") == settings.indicator_count_color,
		"状态角标应使用高对比度颜色")
	assert(count_label.get_theme_constant("outline_size")
		== settings.indicator_count_outline_size, "状态角标描边应来自配置")
	assert(settings.indicator_count_outline_size >= 3, "状态角标描边应加深到至少 3")
	var backdrop := labor_icon.get_node_or_null("Backdrop") as Panel
	assert(backdrop != null, "每个状态图标背后应有圆角底衬")
	var backdrop_style := backdrop.get_theme_stylebox("panel") as StyleBoxFlat
	assert(backdrop_style != null, "状态底衬应使用 StyleBoxFlat 圆角矩形")
	assert(backdrop_style.bg_color == settings.status_icon_backdrop_color,
		"状态底衬填充色应来自配置")
	assert(backdrop_style.border_color == settings.status_icon_backdrop_border_color,
		"状态底衬描边色应来自配置")
	assert(backdrop_style.border_width_left == settings.status_icon_backdrop_border_width,
		"状态底衬描边宽度应来自配置")
	assert(backdrop_style.corner_radius_top_left
		== settings.status_icon_backdrop_corner_radius, "状态底衬圆角应来自配置")
	assert(backdrop.size.is_equal_approx(settings.status_icon_size),
		"状态底衬应覆盖整个图标区域")
	assert(backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"底衬不应拦截状态图标的悬停")
	# 玩家状态图标**竖排在角色左侧、从上到下**（决策 #108）
	assert(player_status_icons.position.x < 0.0,
		"状态图标列应在角色左侧（实际 x=%.1f）" % player_status_icons.position.x)
	assert(is_equal_approx(player_status_icons.position.x,
		-(settings.status_icon_size.x + settings.player_status_side_gap)),
		"状态图标列左沿应距角色左沿 %.1f" % settings.player_status_side_gap)
	var previous_bottom := -1.0
	for index in player_status_icons.get_child_count():
		var icon := player_status_icons.get_child(index) as Control
		assert(icon.position.x == 0.0, "竖排时每个图标的 x 应相同")
		assert(icon.position.y > previous_bottom, "第 %d 个图标应在上一个下方" % index)
		previous_bottom = icon.position.y
	assert(player_status_icons.size.y >= settings.status_icon_size.y,
		"竖排容器高度应容纳至少一个图标")
	var viewport_rect := Rect2(Vector2.ZERO, screen.get_viewport_rect().size)
	assert(viewport_rect.encloses(player_status_icons.get_global_rect()),
		"状态图标列不该越出屏幕")

	var health_button := screen.get_node(
		"HUD/HUDTopRight/EnemyHealthBarButton") as TextureButton
	health_button.set_pressed_no_signal(true)
	health_button.pressed.emit()
	for enemy in enemies.get_children():
		var enemy_status_icons := enemy.get_node("StatusIcons") as Control
		assert(enemy_status_icons.visible,
			"敌人状态图标应与血条同步显示")
		assert(enemy_status_icons.z_index > 1,
			"敌人状态图标应高于悬浮手牌，避免被手牌遮挡")

	var changyou_behavior := battle.enemy_state(0).behavior
	changyou_behavior.prepare_enemy_intent(2)
	screen.call("_refresh_enemy_displays")
	assert(battle.enemy_intent_display_value(0) == "（1*9）",
		"多段攻击应按每段实际伤害与段数显示")
	assert((changyou_intent.get_node("Value") as Label).text == "（1*9）")
	# 多段数字比原矩形宽：向左伸展后，右缘不能压到附加意图图标（Bug1）。
	var extra_intent := changyou_intent.get_node_or_null("ExtraIntent1") as Control
	assert(extra_intent != null, "四耳兴浪应带一个附加的减益意图图标")
	assert(changyou_value.get_global_rect().end.x
			<= extra_intent.get_global_rect().position.x + 0.5,
		"多段伤害数字不应被附加意图图标遮住")
	assert(changyou_value.size.x >= changyou_value.get_minimum_size().x - 0.5,
		"多段伤害数字应能完整显示")

	changyou_behavior.prepare_enemy_intent(3)
	battle.enemy_state(0).shield = 16
	screen.call("_refresh_enemy_displays")
	assert(battle.enemy_intent_action(0).intent_type == EnemyCombatAction.IntentType.DEFENSE)
	assert((changyou_intent.get_node("Value") as Label).text == "",
		"除攻击外的意图不显示数字")
	var changyou_statuses := changyou.get_node("StatusIcons") as Control
	assert(changyou_statuses.visible)
	assert(changyou_statuses.get_child_count() == 1, "敌人护盾应显示为一个状态图标")
	var shield_icon := changyou_statuses.get_child(0) as Control
	assert(_hover_status_name(screen, shield_icon) == "护盾")
	assert(shield_icon.get_node("Count").text == "16",
		"敌人状态层数显示在图标右下角")

	var huaihuai_behavior := battle.enemy_state(1).behavior
	for turn_index in 3:
		huaihuai_behavior.prepare_enemy_intent(turn_index + 2)
	screen.call("_refresh_enemy_displays")
	assert((huaihuai.get_node("Intent/Value") as Label).text == "",
		"除攻击外的意图不显示数字（钻出不显示劳役层数）")
	battle.player_labor = 6
	huaihuai_behavior.prepare_enemy_intent(5)
	screen.call("_refresh_pollution_value")
	assert(battle.enemy_intent_display_value(1) == "22",
		"繇兆预告应按当前劳役状态显示玩家实际受到的伤害")
	# 属性降低后，预告伤害要按与实战相同的修正链重算（Bug5）。
	battle.enemy_state(1).stat_reduction_percent = 50
	screen.call("_refresh_pollution_value")
	assert(battle.enemy_intent_display_value(1) == "11",
		"属性降低后意图预告伤害应同步减少（实际 %s）"
		% battle.enemy_intent_display_value(1))
	battle.enemy_state(1).stat_reduction_percent = 0
	screen.call("_refresh_pollution_value")
	assert(battle.enemy_intent_display_value(1) == "22",
		"属性降低效果结束后预告伤害应恢复")
	# ---- 意图层级与 0 伤害隐藏（决策 #306） ----
	assert((changyou_intent as Control).z_index == 0,
		"意图图标不该高于 z=0 的 HUD / 瞄准卡 / 覆盖层")
	changyou_behavior._current_intent = "lament"
	battle.enemy_state(0).stat_reduction_percent = 100
	screen.call("_refresh_enemy_displays")
	assert(battle.enemy_intent_display_value(0) == "",
		"意图伤害归 0 时应返回空文本")
	assert((changyou_value as Label).text == "",
		"意图伤害归 0 时不应显示数字")
	assert(not (changyou_value as Label).visible,
		"意图伤害归 0 时数值标签应隐藏")
	battle.enemy_state(0).stat_reduction_percent = 0
	screen.call("_refresh_enemy_displays")
	assert((changyou_value as Label).visible, "恢复正常伤害后数值标签应重新显示")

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
	assert(_hover_status_name(screen, stun_icon) == "眩晕")
	assert(stun_icon.get_node("Count").text == "1")
	var huaihuai_intent := huaihuai.get_node("Intent") as Control
	var stun_intent := settings.intent_icon_definitions[4]
	assert(battle.enemy_intent_action(1).intent_type == EnemyCombatAction.IntentType.STUN,
		"眩晕应作为独立的敌人意图类型")
	assert((huaihuai_intent.get_node("Icon") as TextureRect).texture
		== stun_intent.icon_texture, "敌人眩晕时意图图标应显示眩晕")
	assert(huaihuai_intent.tooltip_text.is_empty(), "意图不再使用系统 tooltip")
	# 「能量枯竭」（决策 #105）对配了出牌数的角色常驻，所以玩家状态从它开始多一个
	assert(player_status_icons.get_child_count() == 2,
		"劳役 + 能量枯竭应同时显示")
	var depletion_icon := player_status_icons.get_child(1) as Control
	assert(_hover_status_name(screen, depletion_icon) == "能量枯竭")
	assert(depletion_icon.get_node("Count").text == "3",
		"开局能量枯竭层数应等于角色的出牌数（云岚 3）")
	battle.player_weak_turns = 1
	screen.call("_refresh_pollution_value")
	assert(player_status_icons.get_child_count() == 3,
		"玩家劳役、虚弱与能量枯竭应同时显示")
	battle.player_bleed = 2
	screen.call("_refresh_pollution_value")
	assert(player_status_icons.get_child_count() == 4,
		"玩家流血应显示在状态图标中")
	var player_bleed_icon := player_status_icons.get_child(2) as Control
	assert(_hover_status_name(screen, player_bleed_icon) == "流血")
	assert(player_bleed_icon.get_node("Count").text == "2")
	battle.player_attribute_buff_percent = 50
	screen.call("_refresh_pollution_value")
	assert(player_status_icons.get_child_count() == 5)
	# 万炁归元排在能量枯竭之前：劳役 / 虚弱 / 流血 / 万炁归元 / 能量枯竭
	var attribute_buff_icon := player_status_icons.get_child(3) as Control
	assert(_hover_status_name(screen, attribute_buff_icon) == "万炁归元")
	assert(attribute_buff_icon.get_node("Count").text == "50")
	battle.event_strength = 1
	battle.event_thorns = 2
	screen.call("_refresh_pollution_value")
	assert(player_status_icons.get_child_count() == 7,
		"力量与荆棘应显示为玩家状态图标")
	var strength_icon: Control = null
	var thorns_icon: Control = null
	for child in player_status_icons.get_children():
		if (child as Control).name == "Status_strength":
			strength_icon = child
		elif (child as Control).name == "Status_thorns":
			thorns_icon = child
	assert(strength_icon != null, "力量应显示为玩家状态图标")
	assert((strength_icon.get_node("Count") as Label).text == "1")
	assert(thorns_icon != null, "荆棘应显示为玩家状态图标")
	assert((thorns_icon.get_node("Count") as Label).text == "2")
	battle.enemy_state(0).burn = 2
	screen.call("_refresh_enemy_displays")
	var burn_icon: Control = null
	for child in changyou.get_node("StatusIcons").get_children():
		if (child as Control).name == "Status_burn":
			burn_icon = child
	assert(burn_icon != null, "灼烧应显示为敌人状态图标")
	# 状态图标顺序随状态栏条目变化，这里只校验悬浮文案非空（具体名称由 catalog 保证）。
	assert(not _hover_status_name(screen, burn_icon).is_empty(),
		"灼烧图标悬浮应有状态名称")
	assert(burn_icon.get_node("Count").text == "2",
		"灼烧层数应显示在敌方状态图标上")

	# 格挡与伤害同锚点会叠字：格挡固定上移，伤害数字改黄色（Bug2）。
	assert(settings.combat_number_damage_color == Color(1.0, 0.85098, 0.4, 1.0),
		"伤害数字应为黄色")
	assert(settings.combat_number_block_vertical_offset < 0.0,
		"格挡数字应相对伤害数字上移")
	screen.call("_spawn_combat_number", "damage", "enemy", 0, 5, 0.9)
	screen.call("_spawn_combat_number", "block", "enemy", 0, 5, 0.9)
	var damage_label: Label = null
	var block_label: Label = null
	for child in screen.get_children():
		if child is Label and (child as Label).text == "-5":
			damage_label = child as Label
		elif child is Label and (child as Label).text == "格挡":
			block_label = child as Label
	assert(damage_label != null and block_label != null, "伤害与格挡应各自弹出数字")
	assert(damage_label.get_theme_color("font_color")
		== settings.combat_number_damage_color, "伤害数字应使用黄色配置")
	assert(block_label.position.y < damage_label.position.y - 20.0,
		"格挡数字应固定上移，不应与伤害数字叠在一起")

	screen.queue_free()
	print("Combat indicators smoke test passed.")
	quit()
