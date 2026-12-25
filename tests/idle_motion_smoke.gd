extends SceneTree

## 待机动态冒烟测试：验证
## 1. 玩家不参与待机（保持静态），怪物按档位（float / serpent）写入共用 shader 参数；
## 2. 待机只在顶点阶段变形图片，**不修改节点 position / rotation / scale**；
## 3. 等待一段时间后，血条 / 名称 / 状态图标等子节点屏幕位置保持不动；
## 4. 受击表现复用同一材质，不会把待机参数冲掉，且归位后待机仍在；
## 5. 未知档位退回默认档位；`enabled = false` 时关闭待机。
##
## 运行：godot --headless --path . --script res://tests/idle_motion_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const IDLE_SETTINGS := "res://data/idle_motion_settings.tres"
const SHADER_PATH := "res://assets/shaders/enemy_hit_flash.gdshader"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null)
	var idle_settings := load(IDLE_SETTINGS) as IdleMotionSettings
	assert(idle_settings != null and idle_settings.enabled, "待机配置应默认开启")
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	assert(session.save_deck_for_role(settings.character_role, TEST_DECK.complete_deck()))
	screen.start_battle(settings.character_role, PackedStringArray(["feiyu", "xuanshe"]))
	await process_frame
	await process_frame

	var player := screen.get_node("Battlefield/Player") as StandingSprite
	assert(player != null, "应生成玩家节点")
	assert(player.material == null, "玩家不做待机动态，不应挂待机材质")

	var enemies := screen.get_node("Battlefield/Enemies") as Control
	assert(enemies.get_child_count() == 2, "应生成两个敌人节点")
	var float_sprite := enemies.get_child(0) as StandingSprite
	var serpent_sprite := enemies.get_child(1) as StandingSprite
	assert(float_sprite != null and float_sprite.idle_profile == "float",
		"飞鱼应使用 float 档位")
	assert(serpent_sprite != null and serpent_sprite.idle_profile == "serpent",
		"玄蛇应使用 serpent 档位")

	var float_profile := idle_settings.get_profile("float")
	var float_material := float_sprite.material as ShaderMaterial
	assert(float_material != null and float_material.shader != null
		and float_material.shader.resource_path == SHADER_PATH)
	assert(is_equal_approx(float(float_material.get_shader_parameter("idle_bob_amplitude")),
		float_profile.bob_amplitude), "漂浮幅度应来自配置档位")
	assert(is_equal_approx(float(float_material.get_shader_parameter("idle_breath_amount")),
		float_profile.breath_amount), "呼吸幅度应来自配置档位")
	assert(is_equal_approx(float(float_material.get_shader_parameter("idle_loop_period")),
		float_profile.loop_period), "循环周期应来自配置档位")
	assert(int(float_material.get_shader_parameter("idle_bob_cycles")) == float_profile.bob_cycles
		and int(float_material.get_shader_parameter("idle_breath_cycles")) == float_profile.breath_cycles,
		"各分量循环次数应来自配置档位")
	assert(is_equal_approx(float(serpent_sprite.material.get_shader_parameter("idle_sway_amount")),
		idle_settings.get_profile("serpent").sway_amount), "蛇形摆动幅度应来自配置档位")

	# 节点变换不变：待机不影响站位，也不与受击 / 平移抢变换。
	var positions: Array[Vector2] = []
	var rotations: Array[float] = []
	var scales: Array[Vector2] = []
	var ui_rects: Array[Rect2] = []
	var sprites: Array[StandingSprite] = [float_sprite, serpent_sprite]
	for sprite in sprites:
		positions.append(sprite.position)
		rotations.append(sprite.rotation)
		scales.append(sprite.scale)
		var health_bar := sprite.get_node_or_null("HealthBar") as Control
		if health_bar != null:
			ui_rects.append(health_bar.get_global_rect())
	await create_timer(0.4).timeout
	for index in sprites.size():
		var sprite := sprites[index]
		assert(sprite.position.is_equal_approx(positions[index]),
			"待机不应改节点 position（%s）" % sprite.name)
		assert(is_equal_approx(sprite.rotation, rotations[index]),
			"待机不应改节点 rotation（%s）" % sprite.name)
		assert(sprite.scale.is_equal_approx(scales[index]),
			"待机不应改节点 scale（%s）" % sprite.name)
	var ui_index := 0
	for sprite in sprites:
		var health_bar := sprite.get_node_or_null("HealthBar") as Control
		if health_bar != null:
			assert((health_bar.get_global_rect().position - ui_rects[ui_index].position).length() < 0.5,
				"待机期间血条应保持在原位（%s）" % sprite.name)
			ui_index += 1

	# 受击复用共用材质：不冲掉待机参数，归位后待机仍在。
	screen._on_enemy_hit_visual(0, 3, 0, 3, 1, 1)
	await process_frame
	var feedback := float_sprite.get_node_or_null("HitFeedback") as EnemyHitFeedback
	assert(feedback != null and feedback.is_playing(), "受击应开始播放")
	assert(float_sprite.material == float_material, "受击应复用已有材质而不是替换它")
	assert(is_equal_approx(float(float_material.get_shader_parameter("idle_enabled")), 1.0),
		"受击不应关掉待机")
	assert(is_equal_approx(float(float_material.get_shader_parameter("idle_bob_amplitude")),
		float_profile.bob_amplitude), "受击不应改写待机幅度")
	await create_timer(1.2).timeout
	assert(not feedback.is_playing(), "受击动画应自行结束")
	assert(is_equal_approx(float(float_material.get_shader_parameter("idle_enabled")), 1.0),
		"受击归位后待机仍应开启")

	# 未知档位退回默认 humanoid；关闭总开关后 idle_enabled = 0。
	var standalone := StandingSprite.new()
	standalone.foot_center = Vector2(300, 300)
	standalone.max_size = Vector2(200, 300)
	root.add_child(standalone)
	standalone.set_sprite(settings.character_texture)
	standalone.setup_idle("not_a_real_profile")
	var standalone_material := standalone.material as ShaderMaterial
	assert(standalone_material != null, "独立单位也应挂上材质")
	assert(is_equal_approx(float(standalone_material.get_shader_parameter("idle_breath_amount")),
		idle_settings.get_profile("humanoid").breath_amount), "未知档位应退回 humanoid")
	var disabled_settings := IdleMotionSettings.new()
	disabled_settings.enabled = false
	standalone.setup_idle("float", disabled_settings)
	assert(is_zero_approx(float(standalone_material.get_shader_parameter("idle_enabled"))),
		"关闭总开关后应停用待机")
	standalone.queue_free()

	print("Idle motion smoke test passed.")
	quit()
