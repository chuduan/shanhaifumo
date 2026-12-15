extends SceneTree

## 九尾狐倒地立绘冒烟测试：验证
## 1. 倒地立绘按 `<变体键>_fallen.png` 解析，三尾 / 六尾各对应正确的一张；
## 2. 没有倒地图的变体（九尾）与单形态敌人静默回退到站立图，不报错；
## 3. 阶段血量归零进入「倒地」时，敌人节点立刻换成倒地图，显示尺寸与站位不变，
##    血条 / 名字 / 意图框的位置也不动；
## 4. 倒地瞬间会收掉还在播的受击表现，倒地立绘不会继续闪白 / 震动；
## 5. 重生进入下一阶段时自动换回该阶段的站立图；
## 6. 倒地图是 512×512 的 RGBA 透明 PNG（四角透明），不是黑底或棋盘格。
##
## 运行：godot --headless --path . --script res://tests/jiuweihu_fallen_art_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const TEXTURE_DIR := "res://assets/textures/enemies/"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	_check_behavior_candidates()
	_check_texture_files()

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
	screen.start_battle(settings.character_role, PackedStringArray(["jiuweihu"]))
	await process_frame
	await process_frame

	var battle: Battle = screen._battle
	assert(battle != null, "应能进入战斗")
	assert(battle.enemy_states.size() == 1, "九尾狐应只有一个敌人单位")
	var enemy_state := battle.enemy_states[0]
	var enemies := screen.get_node("Battlefield/Enemies") as Control
	assert(enemies.get_child_count() == 1, "应生成一个敌人节点")
	var sprite := enemies.get_child(0) as StandingSprite
	assert(sprite != null)
	assert(enemy_state.stage == 0, "开局应是三尾阶段")
	assert(_texture_path(sprite.texture).ends_with("jiuweihu/three_tail.png"),
		"开局应显示三尾站立图（实际「%s」）" % _texture_path(sprite.texture))

	var standing_size := sprite.size
	var standing_position := sprite.position
	var health_bar := sprite.get_node("HealthBar") as Control
	var name_label := sprite.get_node("Name") as Control
	var intent := sprite.get_node("Intent") as Control

	# 站立图与倒地图画布长边同为 512，但裁切高度不同（495 vs 512）：
	# 显示尺寸会按比例差几个像素，**脚底线与横向中心必须不动**，
	# 子控件（血条/名字/意图）的局部位置也不能被重排。
	var foot_y := standing_position.y + standing_size.y
	var center_x := standing_position.x + standing_size.x * 0.5
	var bar_local := health_bar.position
	var name_local := name_label.position
	var intent_local := intent.position

	# ---- 三尾阶段被打空：立刻换成三尾倒地图 --------------------------------
	battle._knock_down_enemy(enemy_state)
	assert(enemy_state.is_downed(), "阶段归零后应进入倒地状态")
	assert(_texture_path(sprite.texture).ends_with("jiuweihu/three_tail_fallen.png"),
		"倒地后应显示三尾倒地图（实际「%s」）" % _texture_path(sprite.texture))
	_assert_layout_kept(sprite, foot_y, center_x, "三尾倒地")
	assert(health_bar.position.is_equal_approx(bar_local)
		and name_label.position.is_equal_approx(name_local)
		and intent.position.is_equal_approx(intent_local),
		"倒地不应重排血条 / 名字 / 意图的相对位置")
	assert(sprite.size.x == standing_size.x,
		"倒地立绘的显示宽度应与站立图一致（站立 %.1f，倒地 %.1f）"
		% [standing_size.x, sprite.size.x])

	# ---- 重生进入六尾阶段：换回六尾站立图 ----------------------------------
	battle._revive_next_stage(enemy_state)
	assert(enemy_state.stage == 1 and not enemy_state.is_downed(), "重生后应进入第二阶段")
	assert(_texture_path(sprite.texture).ends_with("jiuweihu/six_tail.png"),
		"重生后应显示六尾站立图（实际「%s」）" % _texture_path(sprite.texture))
	_assert_layout_kept(sprite, foot_y, center_x, "重生六尾")

	# ---- 六尾阶段被打空：先播受击，再倒地，受击必须立刻收掉 ----------------
	var feedback := sprite.get_node_or_null("HitFeedback") as EnemyHitFeedback
	assert(feedback != null, "敌人节点下应挂受击表现组件")
	feedback.play_hit("normal", 1.0)
	assert(feedback.is_playing(), "受击表现应开始播放")
	battle._knock_down_enemy(enemy_state)
	assert(_texture_path(sprite.texture).ends_with("jiuweihu/six_tail_fallen.png"),
		"六尾倒地应显示六尾倒地图（实际「%s」）" % _texture_path(sprite.texture))
	assert(not feedback.is_playing(), "进入倒地后应立刻停止受击表现")
	_assert_layout_kept(sprite, foot_y, center_x, "六尾倒地")

	# ---- 重生进入九尾阶段：没有倒地图，站立图照旧 --------------------------
	battle._revive_next_stage(enemy_state)
	assert(enemy_state.stage == 2, "重生后应进入第三阶段")
	assert(_texture_path(sprite.texture).ends_with("jiuweihu/nine_tail.png"),
		"九尾阶段应显示九尾站立图（实际「%s」）" % _texture_path(sprite.texture))
	assert(enemy_state.behavior.get_downed_texture() == enemy_state.behavior.get_texture(),
		"九尾没有倒地图时应回退到站立图")

	print("Jiuweihu fallen art smoke test passed.")
	quit()


## 行为层：候选路径与回退规则。
func _check_behavior_candidates() -> void:
	var fox := _behavior("jiuweihu")
	fox.on_combat_start(null)

	assert(_candidates(fox) == PackedStringArray([TEXTURE_DIR + "jiuweihu/three_tail_fallen.png"]),
		"三尾阶段的倒地候选应只有 three_tail_fallen.png")
	assert(ResourceLoader.exists(_candidates(fox)[0]), "三尾倒地图应存在")
	assert(fox.get_downed_texture() != null, "三尾应能取到倒地图")

	fox.on_stage_changed(1)
	assert(_candidates(fox) == PackedStringArray([TEXTURE_DIR + "jiuweihu/six_tail_fallen.png"]),
		"六尾阶段的倒地候选应只有 six_tail_fallen.png")
	assert(ResourceLoader.exists(_candidates(fox)[0]), "六尾倒地图应存在")

	fox.on_stage_changed(2)
	assert(_candidates(fox) == PackedStringArray([TEXTURE_DIR + "jiuweihu/nine_tail_fallen.png"]),
		"九尾阶段也应按同一命名给出候选（文件不存在）")
	assert(not ResourceLoader.exists(_candidates(fox)[0]), "九尾倒地图目前不存在")
	assert(fox.get_downed_texture() == fox.get_texture(), "九尾没有倒地图时应回退站立图")

	# 单形态敌人：没有变体键，不倒地图，回退站立图。
	var gu := _behavior("gu")
	gu.on_combat_start(null)
	assert(_candidates(gu).is_empty(), "没有变体键的敌人不应有倒地候选")
	assert(gu.get_downed_texture() == gu.get_texture(), "单形态敌人应回退站立图")


## 贴图文件：512×512、RGBA、四角透明。
func _check_texture_files() -> void:
	for file_name in ["three_tail_fallen.png", "six_tail_fallen.png"]:
		var path: String = TEXTURE_DIR + "jiuweihu/" + file_name
		assert(ResourceLoader.exists(path), "倒地图应存在：%s" % path)
		var texture := load(path) as Texture2D
		assert(texture != null, "倒地图应能加载：%s" % path)
		assert(texture.get_size() == Vector2(512, 512),
			"倒地图应保持 512×512：%s（实际 %s）" % [file_name, texture.get_size()])
		var image := texture.get_image()
		assert(image != null)
		if image.is_compressed():
			image.decompress()
		assert(image.detect_alpha() != Image.ALPHA_NONE,
			"倒地图应带 alpha 通道：%s" % file_name)
		for corner in [Vector2i(0, 0), Vector2i(511, 0), Vector2i(0, 511), Vector2i(511, 511)]:
			assert(image.get_pixelv(corner).a < 0.05,
				"%s 的角 %s 应是透明，检查是否黑底 / 棋盘格" % [file_name, corner])


func _behavior(enemy_id: String) -> EnemyBehavior:
	var script := load("res://enemies/%s.gd" % enemy_id) as Script
	assert(script != null, "应能加载敌人行为 %s" % enemy_id)
	return script.new() as EnemyBehavior


func _candidates(behavior: EnemyBehavior) -> PackedStringArray:
	return behavior.downed_texture_candidates()


## 换图后立绘仍应「底边贴脚底线、横向居中」，且宽度不超过敌人最大宽度。
func _assert_layout_kept(sprite: StandingSprite, foot_y: float, center_x: float, label: String) -> void:
	assert(is_equal_approx(sprite.position.y + sprite.size.y, foot_y),
		"%s换图后脚底线应保持不动（实际 %.1f，期望 %.1f）"
		% [label, sprite.position.y + sprite.size.y, foot_y])
	assert(is_equal_approx(sprite.position.x + sprite.size.x * 0.5, center_x),
		"%s换图后横向中心应保持不动" % label)
	assert(sprite.size.x <= sprite.max_size.x + 0.5 and sprite.size.y <= sprite.max_size.y + 0.5,
		"%s换图后应仍在敌人最大尺寸内（%s / %s）" % [label, str(sprite.size), str(sprite.max_size)])


func _texture_path(texture: Texture2D) -> String:
	return "" if texture == null else texture.resource_path
