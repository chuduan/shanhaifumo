extends SceneTree

## 小怪受击表现冒烟测试：验证
## 1. 每个敌人节点都挂上了 `HitFeedback`，且闪白用的是专用 shader；
## 2. 闪白 / 震动 / 后仰 / 压缩的曲线在关键时刻取值正确，且**动画期间血条与意图框不动**；
## 3. 动画结束后 position / rotation / scale / 闪白强度全部归位；
## 4. 连续受击不会让站位漂移；
## 5. 格挡的闪白强度弱于掉血，且不震动；
## 6. 精英关（阶段 3）不触发受击表现。
##
## 说明：headless 帧率不可控（实测约 8 fps），所以曲线断言**直接喂时间点**给
## `EnemyHitFeedback._apply_elapsed()`，只有"动画能自己跑完并归位"这一段走真实 Tween。
## 运行：godot --headless --path . --script res://tests/enemy_hit_feedback_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const SHADER_PATH := "res://assets/shaders/enemy_hit_flash.gdshader"
const TEST_DECK := preload("res://tests/test_deck.gd")

## 等 Tween 自己跑完用的真实时间（远大于 TOTAL_DURATION = 0.32s）。
const SETTLE_SECONDS := 1.5


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null)
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	assert(session.save_deck_for_role(settings.character_role, TEST_DECK.complete_deck()),
		"应能把完整卡组存进本次运行")
	screen.start_battle(settings.character_role, PackedStringArray(["changyou", "huaihuai"]))
	await process_frame
	await process_frame

	var enemies := screen.get_node("Battlefield/Enemies") as Control
	assert(enemies.get_child_count() == 2, "应生成两个敌人节点")
	var enemy := enemies.get_child(0) as StandingSprite
	assert(enemy != null)
	var feedback := enemy.get_node_or_null("HitFeedback") as EnemyHitFeedback
	assert(feedback != null, "敌人节点下应挂受击表现组件")

	# 基准站位 = 脚底中心推出来的位置（和 StandingSprite.apply_layout 同一算法）。
	var base_position := enemy.position
	var expected_base := (enemy.foot_center
		- Vector2(enemy.size.x * 0.5, enemy.size.y)).round()
	assert(base_position.is_equal_approx(expected_base),
		"受击表现的基准应与敌人实际站位一致")

	var health_bar := enemy.get_node("HealthBar") as Control
	var intent := enemy.get_node("Intent") as Control
	# 位置属性会被反向补偿改掉，这里要验证的是**屏幕上的位置**不变。
	var bar_rect := health_bar.get_global_rect()
	var intent_rect := intent.get_global_rect()

	# ---- 掉血命中：逐时间点确认曲线 ---------------------------------------
	screen._on_enemy_hit_visual(0, 7, 0, 7, 1, 1)
	assert(feedback.is_playing(), "命中后应立即开始播放受击表现")
	_stop_tween(feedback)
	var material := enemy.material as ShaderMaterial
	assert(material != null, "受击时应给敌人挂上闪白材质")
	assert(material.shader != null and material.shader.resource_path == SHADER_PATH,
		"闪白材质应使用 enemy_hit_flash.gdshader")
	var damage_strength := float(settings.enemy_hit_flash_strength)

	feedback._apply_elapsed(0.0)
	assert(_flash(material) > damage_strength - 0.001, "命中瞬间应满强度闪白")
	assert(enemy.position.is_equal_approx(base_position), "t=0 时不应有位移")
	assert(enemy.scale.is_equal_approx(Vector2.ONE), "t=0 时不应有缩放")

	feedback._apply_elapsed(0.03)
	assert(_flash(material) > damage_strength - 0.001,
		"命中停顿期间闪白应保持在峰值（30ms 时仍应满强度）")

	feedback._apply_elapsed(0.08)
	var decayed := _flash(material)
	assert(decayed > 0.4 and decayed < damage_strength,
		"停顿结束后闪白应开始衰减（80ms 时为 %.2f）" % decayed)
	assert(absf(enemy.rotation) > 0.01, "命中后应出现后仰")
	assert(enemy.scale.y < 1.0, "命中后应有纵向压缩")
	assert(enemy.scale.y > 0.9, "压缩应是轻微的（不应压太狠）")
	assert(absf(enemy.position.y - base_position.y) <= 0.001,
		"震动应只发生在水平方向")
	# 子节点反向补偿：血条 / 意图框的位置在动画期间应保持不变。
	assert((health_bar.get_global_rect().position - bar_rect.position).length() < 0.5,
		"动画期间血条应保持在原位（屏幕上不动）")
	assert((intent.get_global_rect().position - intent_rect.position).length() < 0.5,
		"动画期间意图框应保持在原位（屏幕上不动）")

	feedback._apply_elapsed(0.05)
	var shift := absf(enemy.position.x - base_position.x)
	assert(shift > 1.0, "命中后应有左右震动（偏移 %.2f px）" % shift)

	feedback._restore()
	assert(not feedback.is_playing(), "手动归位后应停止播放")
	assert(enemy.position.is_equal_approx(base_position), "归位后应回到基准站位")
	assert(absf(enemy.rotation) <= 0.0001, "归位后应回正")
	assert(enemy.scale.is_equal_approx(Vector2.ONE), "归位后应恢复原始缩放")
	assert(_flash(material) <= 0.001, "归位后应完全退掉闪白")

	# ---- Tween 能自己跑完并归位 -------------------------------------------
	screen._on_enemy_hit_visual(0, 3, 0, 3, 1, 1)
	assert(feedback.is_playing(), "再次命中应重新开始播放")
	await create_timer(SETTLE_SECONDS).timeout
	assert(not feedback.is_playing(), "动画应自己结束")
	assert(enemy.position.is_equal_approx(base_position), "动画结束应回到基准站位")
	assert(absf(enemy.rotation) <= 0.0001, "动画结束应回正")
	assert(enemy.scale.is_equal_approx(Vector2.ONE), "动画结束应恢复原始缩放")
	assert(_flash(material) <= 0.001, "动画结束应完全退掉闪白")

	# ---- 连续受击：不漂移、不叠加 -------------------------------------------
	screen._on_enemy_hit_visual(0, 3, 0, 3, 1, 1)
	await process_frame
	screen._on_enemy_hit_visual(0, 3, 0, 3, 1, 1)
	await create_timer(SETTLE_SECONDS).timeout
	assert(enemy.position.is_equal_approx(base_position),
		"连续受击后仍应回到基准站位（不漂移）")
	assert(absf(enemy.rotation) <= 0.0001, "连续受击后仍应回正")

	# ---- 格挡命中：冷白、更弱、不震 --------------------------------
	screen._on_enemy_hit_visual(0, 5, 5, 0, 1, 1)
	_stop_tween(feedback)
	feedback._apply_elapsed(0.0)
	var block_strength := _flash(material)
	assert(block_strength > 0.0, "格挡命中也应闪白")
	assert(block_strength < damage_strength, "格挡的闪白应比掉血弱")
	feedback._apply_elapsed(0.05)
	assert(absf(enemy.position.x - base_position.x) <= 0.001, "格挡命中不应左右震动")
	feedback._restore()
	assert(enemy.position.is_equal_approx(base_position), "格挡归位后应回到基准站位")

	# ---- 精英关（阶段 3）不触发 --------------------------------------------
	assert(screen._hit_feedback_enabled(), "阶段 0 应启用受击表现")
	var stage_three_level := LevelButtonDefinition.new()
	var stage_three := LevelEncounterDefinition.new()
	stage_three.stage_number = 3
	stage_three.enemy_ids = PackedStringArray(["changyou"])
	stage_three_level.encounters.append(stage_three)
	session.selected_level = stage_three_level
	session.encounter_index = 0
	assert(not screen._hit_feedback_enabled(), "阶段 3（精英关）不应启用受击表现")
	screen._on_enemy_hit_visual(0, 4, 0, 4, 1, 1)
	await process_frame
	await process_frame
	assert(_flash(material) <= 0.001, "精英关命中时不应触发闪白")
	assert(not feedback.is_playing(), "精英关命中时不应播放受击动画")

	print("Enemy hit feedback smoke test passed.")
	quit()


## 停掉 Tween，改为手动喂时间点（曲线断言不依赖帧率）。
func _stop_tween(feedback: EnemyHitFeedback) -> void:
	if feedback._tween != null and feedback._tween.is_valid():
		feedback._tween.kill()


func _flash(material: ShaderMaterial) -> float:
	return float(material.get_shader_parameter("flash_strength"))