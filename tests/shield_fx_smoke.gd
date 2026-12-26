extends SceneTree

## 护盾特效冒烟测试：验证
## 1. shield_fx_settings 能加载，六套护盾场景与角色 / 武僧形态映射正确；
## 2. 云岚用气流屏障、无极用八卦、网瘾用立方体、武僧普通 / 神 / 魔用白 / 金 / 紫；
## 3. 玩家与敌人有护盾时生成特效，位置、尺寸按单位显示高度换算；受击调用 hit；
## 4. 护盾归零淡出后释放，开关关闭 / 无战斗 / 战斗结束清空节点；
## 5. 护盾特效层位于敌人之后、状态特效之前。
##
## 运行：godot --headless --path . --script res://tests/shield_fx_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const SHIELD_FX_SETTINGS := "res://data/shield_fx_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const ROLES := {
	"yunlan": "res://data/roles/yunlan.tres",
	"wuji": "res://data/roles/wuji.tres",
	"wangyinshaonian": "res://data/roles/wangyinshaonian.tres",
	"yinian": "res://data/roles/yinian.tres",
}
const TEST_ENEMIES := ["changyou", "huaihuai"]


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(SHIELD_FX_SETTINGS) as ShieldFxSettings
	assert(settings != null, "护盾特效配置应能加载")
	assert(settings.enabled, "护盾特效配置应默认启用")
	for style in ["white", "gold", "purple", "qi_barrier", "bagua", "cube"]:
		assert(settings.scene_for_style(style) != null,
			"缺少护盾样式场景：%s" % style)
	assert(settings.style_for("yunlan") == "qi_barrier", "云岚应使用气流屏障")
	assert(settings.style_for("wuji") == "bagua", "无极应使用八卦")
	assert(settings.style_for("wangyinshaonian") == "cube", "网瘾少年应使用立方体")
	assert(settings.style_for("yinian", "default") == "white", "武僧普通形态应使用白色金光护体")
	assert(settings.style_for("yinian", "god") == "gold", "武僧神形态应使用金色金光护体")
	assert(settings.style_for("yinian", "demon") == "purple", "武僧魔形态应使用紫色金光护体")
	assert(settings.enemy_style == "white", "普通敌人应使用白色金光护体")

	var in_game_settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(in_game_settings != null, "局内配置应能加载")
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null, "局内场景应能加载")
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")

	var yunlan_role := load(ROLES["yunlan"]) as RoleDefinition
	assert(yunlan_role != null, "云岚角色应能加载")
	assert(session.save_deck_for_role(yunlan_role, TEST_DECK.complete_deck()))
	screen.show_role(yunlan_role)
	screen.start_battle(yunlan_role, PackedStringArray(TEST_ENEMIES))
	await process_frame
	await process_frame

	var battle: Battle = screen._battle
	assert(battle != null, "战斗模块应已创建")
	var controller := screen._shield_fx as ShieldFxController
	assert(controller != null, "InGame 应创建护盾特效控制器")
	assert(controller.active_effect_count() == 0, "开局没有护盾时不应有护盾特效")
	var battlefield := screen.get_node_or_null("Battlefield") as Control
	assert(battlefield != null)
	var layer := battlefield.get_node_or_null("ShieldEffects") as Control
	assert(layer != null, "Battlefield 下应有 ShieldEffects 层")
	var enemies_node := battlefield.get_node_or_null("Enemies") as Control
	var status_layer := battlefield.get_node_or_null("StatusEffects") as Control
	assert(enemies_node != null and status_layer != null)
	assert(layer.get_index() > enemies_node.get_index() and layer.get_index() < status_layer.get_index(),
		"护盾特效层应在敌人之后、状态特效之前")
	var player := battlefield.get_node_or_null("Player") as StandingSprite
	assert(player != null and player.size.y > 0.0, "玩家立绘应有显示尺寸")

	# ---- 1. 云岚（气流屏障）+ 敌方白色罩 --------------------------------
	battle.player_shield = 8
	battle.enemy_states[0].shield = 6
	controller.tick(0.016)
	await _wait_frames(2)
	var player_fx := controller.effect_for("player")
	var enemy_fx := controller.effect_for("enemy_0")
	assert(player_fx != null and enemy_fx != null, "玩家和敌人有护盾时应生成特效")
	assert(controller.active_style_for("player") == "qi_barrier", "云岚护盾应为气流屏障")
	assert(controller.active_style_for("enemy_0") == "white", "敌人护盾应为白色罩")
	assert(player_fx is QiBarrier, "云岚护盾场景应为 QiBarrier")
	assert(bool(player_fx.get("use_light")), "云岚气流屏障应使用亮色贴图")
	assert(enemy_fx is JinGuangWhite, "敌人护盾场景应为 JinGuangWhite")
	assert(layer.get_node_or_null("PlayerShield") == player_fx, "玩家护盾节点名应为 PlayerShield")
	assert(layer.get_node_or_null("Enemy0Shield") == enemy_fx, "敌人护盾节点名应为 Enemy0Shield")
	var inverse := layer.get_global_transform().affine_inverse()
	var player_anchor := inverse * player.foot_center
	var expected_player := player_anchor + settings.front_offset_ratio * player.size.y
	assert(player_fx.position.is_equal_approx(expected_player), "气流屏障应立在玩家右侧身前")
	var enemy_anchor := inverse * (enemies_node.get_child(0) as StandingSprite).foot_center
	enemy_anchor.y -= (enemies_node.get_child(0) as StandingSprite).size.y * 0.5
	assert(enemy_fx.position.is_equal_approx(enemy_anchor), "白色罩应罩住敌人身体中心")
	var expected_diameter := player.size.y * settings.front_height_ratio / 1024.0
	assert(absf(float(player_fx.get("diameter")) - expected_diameter) <= 0.001,
		"气流屏障尺寸应按玩家显示高度换算")
	var enemy_height := (enemies_node.get_child(0) as StandingSprite).size.y
	assert(absf(float(enemy_fx.get("width_px")) - enemy_height * settings.shell_width_ratio) <= 0.001,
		"白色罩宽度应按敌人显示高度换算")
	controller.hit_player(1.0)
	controller.hit_enemy(0, 1.0)
	assert(float(player_fx.get("_kick")) > 0.0, "受击应触发护盾 hit")
	assert(float(enemy_fx.get("_kick")) > 0.0, "敌人受击应触发护盾 hit")

	# ---- 2. 护盾归零：淡出后释放 ----------------------------------------
	battle.player_shield = 0
	battle.enemy_states[0].shield = 0
	controller.tick(0.016)
	assert(controller.effect_for("player") != null, "护盾归零后应先播放收盾淡出")
	controller.tick(settings.fade_time + 0.05)
	await _wait_frames(2)
	assert(controller.effect_for("player") == null, "淡出结束后应释放玩家护盾")
	assert(controller.effect_for("enemy_0") == null, "淡出结束后应释放敌人护盾")
	assert(layer.get_child_count() == 0, "ShieldEffects 层不应遗留节点")

	# ---- 3. 开关关闭 / 无战斗：不生成节点 --------------------------------
	var off_settings := settings.duplicate(true) as ShieldFxSettings
	assert(off_settings != null)
	off_settings.enabled = false
	var off_controller := ShieldFxController.new()
	off_controller.configure(off_settings, layer, player, enemies_node, battle)
	battle.player_shield = 5
	off_controller.tick(0.016)
	assert(off_controller.active_effect_count() == 0, "护盾特效开关关闭时不应生成节点")
	battle.player_shield = 0
	var idle_controller := ShieldFxController.new()
	idle_controller.configure(settings, layer, player, enemies_node, null)
	idle_controller.tick(0.016)
	assert(idle_controller.active_effect_count() == 0, "没有战斗时不应生成护盾特效")

	# ---- 4. 各角色 / 武僧形态映射 ----------------------------------------
	var expectations := {
		"wuji": ["bagua", "res://shields/bagua_shield/bagua_shield.gd"],
		"wangyinshaonian": ["cube", "res://shields/cube_shield/cube_shield.gd"],
		"yinian": ["white", "res://shields/jinguang_white/jinguang_white.gd"],
	}
	for role_id in expectations.keys():
		var role := load(ROLES[role_id]) as RoleDefinition
		assert(role != null, "角色应能加载：%s" % role_id)
		assert(session.save_deck_for_role(role, TEST_DECK.complete_deck()))
		screen.show_role(role)
		screen.start_battle(role, PackedStringArray(TEST_ENEMIES))
		await process_frame
		await process_frame
		battle = screen._battle
		battle.player_shield = 5
		controller.tick(0.016)
		await _wait_frames(1)
		var expected_style: String = expectations[role_id][0]
		var expected_script: String = expectations[role_id][1]
		assert(controller.active_style_for("player") == expected_style,
			"%s 护盾样式应为 %s" % [role_id, expected_style])
		var fx := controller.effect_for("player")
		assert(fx != null and fx.get_script().resource_path == expected_script,
			"%s 护盾场景类型不正确" % role_id)

	# 武僧神 / 魔形态换色
	var yinian_role := load(ROLES["yinian"]) as RoleDefinition
	battle = screen._battle
	battle._yinian_route = "god"
	battle._yinian_awaken = 100
	screen._refresh_role_form_visuals()
	controller.tick(0.016)
	await _wait_frames(1)
	assert(controller.active_style_for("player") == "gold", "武僧神形态护盾应为金色")
	assert(controller.effect_for("player") is JinGuang, "武僧神形态应使用金色金光护体")
	battle._yinian_route = "demon"
	screen._refresh_role_form_visuals()
	controller.tick(0.016)
	await _wait_frames(1)
	assert(controller.active_style_for("player") == "purple", "武僧魔形态护盾应为紫色")
	assert(controller.effect_for("player") is JinGuangPurple, "武僧魔形态应使用紫色金光护体")

	# ---- 5. 战斗结束清空 ------------------------------------------------
	battle.phase = Battle.Phase.FINISHED
	controller.tick(0.016)
	await _wait_frames(2)
	assert(controller.active_effect_count() == 0, "战斗结束后不应保留护盾特效")
	assert(layer.get_child_count() == 0, "ShieldEffects 层结束时不应遗留节点")

	print("Shield fx smoke test passed.")
	quit()


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame
