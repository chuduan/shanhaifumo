extends SceneTree

## 小怪受击「灵炁」特效冒烟测试：验证
## 1. 战斗层每次 `_damage_enemy()` 只发一次 `enemy_hit_visual`，护盾+掉血不拆成两次；
## 2. 持续伤害（from_player_attack=false 且非卡牌）不发信号；
## 3. 多段攻击会带上真实的 hit_index / hit_total；
## 4. 攻击分级：护盾吸收 / 连击 / 重击 / 普通，顺序与阈值正确；
## 5. 每敌最多一个控制器、最多两组重叠粒子，超限清最旧；
## 6. 敌人死亡 / 重建 / 退出战斗时特效被清理，且特效不改变战斗站位；
## 7. 素材与配置能被加载（不伪造路径）。
##
## 运行：godot --headless --path . --script res://tests/enemy_hit_visual_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const FX_SETTINGS := "res://data/enemy_hit_fx_settings.tres"
const RIBBON_SHADER := "res://assets/shaders/hit_ribbon_flow.gdshader"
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
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	assert(session.save_deck_for_role(settings.character_role, TEST_DECK.complete_deck()))
	screen.start_battle(settings.character_role, PackedStringArray(["changyou", "huaihuai"]))
	await process_frame
	await process_frame

	var battle: Battle = screen._battle
	assert(battle != null, "战斗模块应已创建")
	var events: Array = []
	battle.enemy_hit_visual.connect(func(index: int, amount: int, absorbed: int, health_loss: int,
			hit_index: int, hit_total: int) -> void:
		events.append({
			"index": index, "amount": amount, "absorbed": absorbed,
			"health_loss": health_loss, "hit_index": hit_index, "hit_total": hit_total,
		}))
	var enemy := battle.enemy_states[0]
	assert(screen._hit_fx.is_empty(), "未命中前不应创建控制器")

	# ---- 1. 护盾 + 掉血：一次结算只发一次 --------------------------------
	enemy.health = enemy.current_max_health()
	enemy.shield = 5
	events.clear()
	battle._damage_enemy(0, 8, true)
	assert(events.size() == 1, "一次结算只能发一次视觉信号（实际 %d 次）" % events.size())
	assert(events[0]["absorbed"] == 5 and events[0]["health_loss"] == 3,
		"信号应同时带护盾吸收与实际掉血")
	assert(events[0]["hit_index"] == 1 and events[0]["hit_total"] == 1)

	# ---- 2. 持续伤害 / 敌人自伤：不发 -------------------------------------
	events.clear()
	battle._damage_enemy(0, 4, false)
	assert(events.is_empty(), "持续伤害不应触发视觉信号")

	# ---- 3. 多段攻击：真实 hit_index / hit_total --------------------------
	events.clear()
	battle._damage_enemy(0, 3, true, 2, 4)
	assert(events.size() == 1 and events[0]["hit_index"] == 2 and events[0]["hit_total"] == 4,
		"多段攻击应传入真实的段序号与总段数")

	# ---- 4. 完全被护盾吸收：仍然只发一次 ----------------------------------
	enemy.shield = 10
	events.clear()
	battle._damage_enemy(0, 4, true)
	assert(events.size() == 1, "护盾完全吸收时不能额外触发第二次")
	assert(events[0]["health_loss"] == 0 and events[0]["absorbed"] == 4)

	# ---- 5. 卡牌 AoE / 直伤也会发（不能漏卡） ------------------------------
	enemy.shield = 0
	events.clear()
	battle._damage_all_enemies(2)
	assert(events.size() >= 1, "群攻卡牌应经过同一视觉信号")
	events.clear()
	battle._damage_enemy_direct(0, 3)
	assert(events.size() == 1 and events[0]["absorbed"] == 0,
		"直伤（巽·罡风）也应发一次视觉信号")

	# ---- 6. 分级规则（顺序：护盾 → 连击 → 重击 → 普通） --------------------
	assert(screen._hit_visual_tier(4, 0, 4, 1) == "block", "完全吸收应判护盾档")
	assert(screen._hit_visual_tier(3, 3, 0, 3) == "combo", "多段应判连击档")
	assert(screen._hit_visual_tier(14, 14, 0, 1) == "heavy", "单段 >= 阈值应判重击档")
	assert(screen._hit_visual_tier(11, 11, 0, 1) == "normal", "低于阈值应判普通档")
	assert(screen._hit_visual_tier(30, 30, 0, 1) == "heavy", "连击优先于重击之前判定")
	assert(screen._hit_visual_tier(30, 30, 0, 2) == "combo", "多段优先于重击")

	# ---- 7. 配置与素材（缺失就只能是整条跳过，不能伪造） --------------------
	var fx_settings := load(FX_SETTINGS) as EnemyHitFxSettings
	assert(fx_settings != null, "应存在受击特效配置")
	assert(fx_settings.ribbon_textures.size() == 3, "流带素材应为 3 张")
	assert(fx_settings.filament_textures.size() == 2, "光丝素材应为 2 张")
	assert(fx_settings.dust_textures.size() == 2, "光尘素材应为 2 张")
	assert(fx_settings.orb_textures.size() == 2, "光珠素材应为 2 张")
	assert(fx_settings.shockwave_texture != null, "冲击波素材应存在")
	for texture in fx_settings.ribbon_textures:
		assert(texture != null and texture.get_width() > 0, "流带素材应可加载")
	assert(load(RIBBON_SHADER) is Shader, "流带流动 shader 应存在")
	assert(fx_settings.max_groups_per_enemy == 2)

	# ---- 8. 控制器：一敌一个、最多两组、超限清最旧 --------------------------
	enemy.health = enemy.current_max_health()
	enemy.shield = 0
	screen._dispose_hit_fx()
	await process_frame
	await process_frame
	assert(screen._hit_fx.is_empty(), "清理后应可重新开始")
	screen._on_enemy_hit_visual(0, 6, 0, 6, 1, 1)
	var controller := screen._hit_fx.get(0) as EnemyHitFx
	assert(controller != null, "命中后应创建控制器")
	assert(screen._hit_fx.size() == 1, "同一敌人只应有一个控制器")
	assert(controller.group_count() == 1, "第一次命中应有一组特效")
	assert(screen._hit_fx_front.get_child_count() > 0, "前景层应有光丝/光珠/冲击波")
	assert(screen._hit_fx_back.get_child_count() > 0, "后景层应有流带/光尘")
	controller.play(screen._hit_fx_back.global_position, Vector2.LEFT, fx_settings.tier("heavy"))
	assert(controller.group_count() == 2, "第二次命中允许两组短暂重叠")
	controller.play(screen._hit_fx_back.global_position, Vector2.LEFT, fx_settings.tier("combo"))
	assert(controller.group_count() == 2, "超过上限应清最旧，保持两组")

	# ---- 9. 特效不改战斗站位/血量 ------------------------------------------
	var enemy_node := (screen.get_node("Battlefield/Enemies") as Control).get_child(0) as Control
	var position_before := enemy_node.position
	var health_before := enemy.health
	screen._on_enemy_hit_visual(0, 9, 0, 9, 1, 1)
	assert(enemy_node.position.is_equal_approx(position_before), "特效不得改变敌人站位")
	assert(enemy.health == health_before, "特效不得改变血量")

	# ---- 10. 死亡：停新组并移出映射 ----------------------------------------
	enemy.health = 1
	battle._damage_enemy(0, 20, true)
	await process_frame
	assert(not screen._hit_fx.has(0), "敌人死亡后控制器应被停用并移出映射")

	# ---- 11. 重建 / 退出：清空所有特效 ------------------------------------
	screen._dispose_hit_fx()
	await process_frame
	await process_frame
	assert(screen._hit_fx.is_empty(), "清理后映射应为空")
	assert(screen._hit_fx_front.get_child_count() == 0, "前景层不应遗留节点")
	assert(screen._hit_fx_back.get_child_count() == 0, "后景层不应遗留节点")

	print("Enemy hit visual smoke test passed.")
	quit()
