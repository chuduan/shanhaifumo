extends SceneTree

## 状态特效冒烟测试：验证
## 1. status_fx_settings 能加载，五个持续状态绑定、惊雷启蛰的感电绑定与回血脚本可实例化；
## 2. 玩家状态（中毒 / 属性增幅）出现特效，位置在脚底、缩放按显示高度换算；
## 3. 敌人状态（灼烧 / 流血）出现特效；流血 show_wound=false 且缺少 wound.png 不报错；
## 4. 状态归零、敌人死亡、战斗结束都会释放对应节点；
## 5. 玩家回血事件生成一次性回血特效，重复触发复用同一节点并在时长结束后释放；
## 6. 特效开关关闭或无战斗时不生成任何节点。
##
## 运行：godot --headless --path . --script res://tests/status_fx_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const STATUS_FX_SETTINGS := "res://data/status_fx_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const REQUIRED_STATUSES: Array[String] = ["poison", "bleed", "burn", "weak", "attribute_buff"]


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(STATUS_FX_SETTINGS) as StatusFxSettings
	assert(settings != null, "状态特效配置应能加载")
	assert(settings.enabled, "状态特效配置应默认启用")
	for status_id in REQUIRED_STATUSES:
		var binding := settings.binding_for(status_id)
		assert(binding != null, "缺少状态绑定：%s" % status_id)
		assert(binding.effect_script != null, "状态 %s 应有特效脚本" % status_id)
		assert(binding.effect_script.can_instantiate(), "状态 %s 的特效脚本应能实例化" % status_id)
		assert(binding.effect_script.resource_path.begins_with("res://scripts/status_"),
			"状态特效脚本应放在 scripts/status_*_fx.gd（实际 %s）" % binding.effect_script.resource_path)
	assert(settings.binding_for("shock") == null, "感电本期不接入状态映射")
	var thunder_binding := settings.binding_for("thunder_dormancy")
	assert(thunder_binding != null, "惊雷启蛰应接入感电特效（Bug3）")
	assert(thunder_binding.effect_script != null
		and thunder_binding.effect_script.resource_path.ends_with("status_shock_fx.gd"),
		"惊雷启蛰应使用感电特效脚本")
	assert(settings.heal_effect_script != null and settings.heal_effect_script.can_instantiate(),
		"回血特效脚本应能实例化")
	assert(ResourceLoader.exists("res://scripts/status_shock_fx.gd"), "感电脚本应作为备用保留在工程里")
	assert(ResourceLoader.exists("res://assets/textures/effects/status/spark_electric.png"),
		"感电备用贴图应存在")
	for texture_path in [
		"res://assets/textures/effects/status/ember.png",
		"res://assets/textures/effects/status/glow_warm.png",
	]:
		assert(ResourceLoader.exists(texture_path), "缺少粒子贴图：%s" % texture_path)
	var bleed_binding := settings.binding_for("bleed")
	assert(bleed_binding.parameter_overrides.get("show_wound", true) == false,
		"流血应通过配置关闭伤口贴图（素材未提供 wound.png）")
	assert(is_equal_approx(float(bleed_binding.parameter_overrides.get("drop_radius", 0.0)), 2.4)
		and is_equal_approx(float(bleed_binding.parameter_overrides.get("drop_highlight_radius", 0.0)), 0.7)
		and is_equal_approx(float(bleed_binding.parameter_overrides.get("pool_radius", 0.0)), 2.8),
		"流血血珠 / 高光 / 血泊应通过参数覆盖缩小（Bug4）")
	assert(is_equal_approx(settings.min_scale, 0.3),
		"状态特效最小缩放应允许小体型怪物（Bug4）")
	assert(settings.reference_body_height == 150.0)
	assert(settings.min_scale < settings.max_scale)

	var in_game_settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(in_game_settings != null, "局内配置应能加载")
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null, "局内场景应能加载")
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	assert(session.save_deck_for_role(in_game_settings.character_role, TEST_DECK.complete_deck()))
	screen.start_battle(in_game_settings.character_role, PackedStringArray(["changyou", "huaihuai"]))
	await process_frame
	await process_frame

	var battle: Battle = screen._battle
	assert(battle != null, "战斗模块应已创建")
	var controller := screen._status_fx as StatusFxController
	assert(controller != null, "InGame 应创建状态特效控制器")
	assert(controller.active_effect_count() == 0, "开局没有状态时不应有状态特效")
	var battlefield := screen.get_node_or_null("Battlefield") as Control
	assert(battlefield != null)
	var layer := battlefield.get_node_or_null("StatusEffects") as Control
	assert(layer != null, "Battlefield 下应有 StatusEffects 层")
	var enemies_node := battlefield.get_node_or_null("Enemies") as Control
	var effects_back := battlefield.get_node_or_null("EffectsBack") as Control
	assert(enemies_node != null and effects_back != null)
	assert(layer.get_index() > enemies_node.get_index() and layer.get_index() < effects_back.get_index(),
		"状态特效层应在敌人之后、受击特效之前")
	var player := battlefield.get_node_or_null("Player") as StandingSprite
	assert(player != null)
	assert(player.size.y > 0.0, "玩家立绘应有显示尺寸")

	# ---- 1. 开关关闭 / 无战斗：不生成节点 --------------------------------
	var off_settings := settings.duplicate(true) as StatusFxSettings
	assert(off_settings != null)
	off_settings.enabled = false
	var off_controller := StatusFxController.new()
	off_controller.configure(off_settings, layer, player, enemies_node, battle)
	battle.player_poison = 1
	off_controller.tick(0.016)
	assert(off_controller.active_effect_count() == 0, "特效开关关闭时不应生成节点")
	battle.player_poison = 0
	var idle_controller := StatusFxController.new()
	idle_controller.configure(settings, layer, player, enemies_node, null)
	idle_controller.tick(0.016)
	assert(idle_controller.active_effect_count() == 0, "没有战斗时不应生成节点")

	# ---- 2. 玩家持续状态：中毒 + 属性增幅 --------------------------------
	battle.player_poison = 2
	battle.player_attribute_buff_percent = 20
	battle.player_attribute_buff_turns = 1
	controller.tick(0.016)
	var poison_fx := controller.effect_for("player", "poison")
	assert(poison_fx != null, "玩家中毒应生成中毒特效")
	assert(layer.get_node_or_null("PlayerPoison") == poison_fx, "中毒节点应挂在 StatusEffects 层")
	var buff_fx := controller.effect_for("player", "attribute_buff")
	assert(buff_fx != null, "玩家属性增幅应生成增幅特效")
	assert(controller.active_effect_count() == 2, "玩家两个状态应各有一个特效")
	var player_anchor := layer.get_global_transform().affine_inverse() * player.foot_center
	assert(poison_fx.position.is_equal_approx(player_anchor), "状态特效应落在玩家脚底中心")
	var player_scale := _expected_scale(player, settings)
	assert(absf(poison_fx.scale.x - player_scale) <= 0.01,
		"中毒特效应按玩家显示高度换算缩放（期望 %.3f，实际 %.3f）" % [player_scale, poison_fx.scale.x])
	assert(absf(buff_fx.scale.x - player_scale) <= 0.01)

	battle.player_poison = 0
	controller.tick(0.016)
	await _wait_frames(2)
	assert(controller.effect_for("player", "poison") == null, "状态归零后中毒特效应移除")
	assert(layer.get_node_or_null("PlayerPoison") == null, "中毒节点应已释放")
	assert(controller.effect_for("player", "attribute_buff") != null, "未归零的状态特效应保留")

	# ---- 3. 敌人持续状态：灼烧 + 流血 -------------------------------------
	var enemy_state := battle.enemy_states[0]
	var enemy_node := enemies_node.get_child(0) as StandingSprite
	assert(enemy_state != null and enemy_node != null)
	enemy_state.burn = 2
	enemy_state.bleed = 2
	controller.tick(0.016)
	var burn_fx := controller.effect_for("enemy_0", "burn")
	var bleed_fx := controller.effect_for("enemy_0", "bleed")
	assert(burn_fx != null and bleed_fx != null, "敌人灼烧/流血应生成对应特效")
	assert(layer.get_node_or_null("Enemy0Burn") == burn_fx)
	assert(layer.get_node_or_null("Enemy0Bleed") == bleed_fx)
	var enemy_anchor := layer.get_global_transform().affine_inverse() * enemy_node.foot_center
	assert(burn_fx.position.is_equal_approx(enemy_anchor), "敌人状态特效应落在敌人脚底")
	var enemy_scale := _expected_scale(enemy_node, settings)
	assert(absf(burn_fx.scale.x - enemy_scale) <= 0.01,
		"敌人特效应按敌人显示高度换算缩放（期望 %.3f，实际 %.3f）" % [enemy_scale, burn_fx.scale.x])
	assert(bleed_fx.get("show_wound") == false, "流血应关闭伤口贴图")
	assert(bleed_fx.get("wound_tex") == null, "缺少 wound.png 时不应加载伤口贴图")

	# ---- 4. 敌人状态归零 / 死亡清理 ---------------------------------------
	var second_state := battle.enemy_states[1]
	second_state.status_bag.set_value("weak", 1)
	controller.tick(0.016)
	assert(controller.effect_for("enemy_1", "weak") != null, "第二个敌人的虚弱应生成特效")
	second_state.status_bag.set_value("weak", 0)
	controller.tick(0.016)
	await _wait_frames(2)
	assert(controller.effect_for("enemy_1", "weak") == null, "敌人状态归零后特效应移除")

	battle._damage_enemy(0, 999, true)
	controller.tick(0.016)
	await _wait_frames(2)
	assert(not battle.enemy_states[0].is_alive(), "攻击后敌人应已死亡")
	assert(controller.effect_for("enemy_0", "burn") == null, "敌人死亡后灼烧特效应移除")
	assert(controller.effect_for("enemy_0", "bleed") == null, "敌人死亡后流血特效应移除")

	# ---- 5. 回血：一次性、复用、到期释放 ----------------------------------
	battle.player_attribute_buff_percent = 0
	controller.tick(0.016)
	await _wait_frames(2)
	assert(controller.active_effect_count() == 0, "此时所有状态特效都应已清理")
	battle.pollution = maxi(battle.pollution, 10)
	battle._reduce_pollution(3)
	await _wait_frames(1)
	var heal_fx := controller.heal_effect()
	assert(heal_fx != null, "玩家回血应触发回血特效")
	assert(heal_fx.name == "PlayerHeal", "回血节点名应为 PlayerHeal")
	var reuse_fx := heal_fx
	controller.play_heal()
	assert(controller.heal_effect() == reuse_fx, "重复回血应复用同一个回血节点")
	controller.tick(settings.heal_duration + 0.05)
	await _wait_frames(2)
	assert(controller.heal_effect() == null, "回血特效应在配置时长后释放")
	assert(layer.get_node_or_null("PlayerHeal") == null)

	# ---- 6. 战斗结束：清空全部状态特效 ------------------------------------
	battle.player_poison = 2
	controller.tick(0.016)
	assert(controller.effect_for("player", "poison") != null)
	battle.phase = Battle.Phase.FINISHED
	controller.tick(0.016)
	await _wait_frames(2)
	assert(controller.active_effect_count() == 0, "战斗结束后不应保留状态特效")
	assert(layer.get_child_count() == 0, "StatusEffects 层不应遗留节点")

	print("Status fx smoke test passed.")
	quit()


func _expected_scale(sprite: StandingSprite, settings: StatusFxSettings) -> float:
	return clampf(sprite.size.y / settings.reference_body_height, settings.min_scale, settings.max_scale)


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame
