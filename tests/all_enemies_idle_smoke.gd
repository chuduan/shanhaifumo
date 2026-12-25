extends SceneTree

## 全敌人待机动态冒烟测试：确认每个敌人都有自己的待机档位，且档位参数真实生效。
## 运行：godot --headless --path . --script res://tests/all_enemies_idle_smoke.gd

const IDLE_SETTINGS := "res://data/idle_motion_settings.tres"
const SHADER_PATH := "res://assets/shaders/enemy_hit_flash.gdshader"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var idle_settings := load(IDLE_SETTINGS) as IdleMotionSettings
	assert(idle_settings != null and idle_settings.enabled,
		"待机配置应存在且默认开启")
	assert(idle_settings.profiles.has("beast") and idle_settings.profiles.has("bird"),
		"应新增四足兽 beast 与飞鸟 bird 两档")
	assert(idle_settings.get_profile("beast") != null
		and idle_settings.get_profile("bird") != null, "新增档位应能取到参数")
	for profile_name in ["humanoid", "float", "serpent", "heavy", "beast", "bird"]:
		assert(idle_settings.profiles.has(profile_name), "缺少档位 %s" % profile_name)

	var enemy_ids := EnemyBehavior.get_enemy_ids()
	assert(not enemy_ids.is_empty(), "应能扫描到敌人")
	var used_profiles := {}
	for enemy_id in enemy_ids:
		var behavior := EnemyBehavior.load_enemy(enemy_id)
		assert(behavior != null, "应能加载敌人 %s" % enemy_id)
		var profile_name := behavior.idle_profile
		assert(not profile_name.is_empty(), "%s 应显式设置待机档位" % enemy_id)
		assert(idle_settings.profiles.has(profile_name),
			"%s 的待机档位「%s」不在配置中" % [enemy_id, profile_name])
		var profile := idle_settings.get_profile(profile_name)
		assert(profile != null and profile.loop_period > 0.0,
			"%s 的档位应有有效循环周期" % enemy_id)
		assert(profile.bob_cycles > 0 and profile.breath_cycles > 0
			and profile.sway_cycles > 0, "循环次数应为正整数才能无缝衔接")
		assert(profile.bob_amplitude > 0.0 or profile.sway_amount > 0.0,
			"%s 的档位应至少有可见位移" % enemy_id)
		used_profiles[profile_name] = true

		var sprite := StandingSprite.new()
		sprite.foot_center = Vector2(200, 300)
		sprite.max_size = Vector2(180, 260)
		root.add_child(sprite)
		# 缺美术的敌人（chou / example / tuofei / zhuhuai_ear|eye|horn）不取图，避免冒烟日志刷警告。
		var texture: Texture2D = null
		for path in behavior.art_texture_candidates():
			if ResourceLoader.exists(path):
				texture = load(path) as Texture2D
				break
		sprite.set_sprite(texture)
		sprite.setup_idle(profile_name)
		var material := sprite.material as ShaderMaterial
		assert(material != null and material.shader != null
			and material.shader.resource_path == SHADER_PATH,
			"%s 应挂上共用待机 shader" % enemy_id)
		assert(is_equal_approx(float(material.get_shader_parameter("idle_bob_amplitude")),
			profile.bob_amplitude), "%s 的浮动幅度应来自档位" % enemy_id)
		assert(is_equal_approx(float(material.get_shader_parameter("idle_breath_amount")),
			profile.breath_amount), "%s 的呼吸幅度应来自档位" % enemy_id)
		assert(is_equal_approx(float(material.get_shader_parameter("idle_sway_amount")),
			profile.sway_amount), "%s 的摆动幅度应来自档位" % enemy_id)
		assert(is_equal_approx(float(material.get_shader_parameter("idle_loop_period")),
			profile.loop_period), "%s 的循环周期应来自档位" % enemy_id)
		assert(int(material.get_shader_parameter("idle_bob_cycles")) == profile.bob_cycles
			and int(material.get_shader_parameter("idle_breath_cycles")) == profile.breath_cycles
			and int(material.get_shader_parameter("idle_sway_cycles")) == profile.sway_cycles,
			"%s 的各分量循环次数应来自档位" % enemy_id)
		assert(int(material.get_shader_parameter("idle_enabled")) == 1,
			"%s 的待机应处于开启状态" % enemy_id)
		sprite.queue_free()

	for profile_name in ["humanoid", "float", "serpent", "heavy", "beast", "bird"]:
		assert(used_profiles.has(profile_name),
			"档位 %s 应至少被一个敌人使用" % profile_name)

	print("All enemies idle profile smoke test passed (%d enemies)." % enemy_ids.size())
	quit()
