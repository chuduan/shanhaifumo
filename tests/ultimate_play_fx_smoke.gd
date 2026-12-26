extends SceneTree

## 秘技全屏特写冒烟：八个 ultimate_art 数据、按钮图标不变、InGame 特写层与播放。
## 运行：godot --headless --path . --script res://tests/ultimate_play_fx_smoke.gd

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ULTIMATE_SETTINGS := "res://data/ultimate_play_fx_settings.tres"
const OLD_YUNLAN_ICON := "res://assets/textures/roles/yunlan_ultimate.png"
const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	var yunlan: RoleDefinition
	var wuji: RoleDefinition
	var wangyin: RoleDefinition
	var yinian: RoleDefinition
	for entry in role_settings.roles:
		if entry.role_id == "yunlan":
			yunlan = entry
		elif entry.role_id == "wuji":
			wuji = entry
		elif entry.role_id == "wangyinshaonian":
			wangyin = entry
		elif entry.role_id == "yinian":
			yinian = entry
	assert(yunlan != null and wuji != null and wangyin != null and yinian != null)
	var yunlan_ultimate := yunlan.ultimate_for("yunlan_ultimate")
	var yunliu := yunlan.ultimate_for("yunliu_jueqi")
	var baguaguidao := wuji.ultimate_for("baguaguidao")
	var yinyang_daozhuan := wuji.ultimate_for("yinyang_daozhuan")
	var wangyin_ultimate := wangyin.ultimate_for("wangyin_duanwang")
	var yinian_luocha := yinian.ultimate_for("yinian_luocha")
	var yinian_jiushi := yinian.ultimate_for("yinian_jiushi")
	var yinian_jingshi := yinian.ultimate_for("yinian_jingshi_wuliangjie")
	var all_ultimates := [yunlan_ultimate, yunliu, baguaguidao, yinyang_daozhuan,
		wangyin_ultimate, yinian_luocha, yinian_jiushi, yinian_jingshi]
	for ultimate in all_ultimates:
		assert(ultimate != null, "八个秘技资源应全部存在")
		assert(ultimate.ultimate_art != null,
			"%s 应有释放全屏插画" % ultimate.ultimate_name)
	assert(yunlan_ultimate.ultimate_texture == load(OLD_YUNLAN_ICON),
		"无尽炁海按钮图标应是新接入的 无尽炁海 图标，且不应被全屏插画替换")
	assert(yunliu.ultimate_texture
		== load("res://assets/textures/roles/yunliu_jueqi.png"),
		"云流绝炁应使用新接入的秘技图标")
	assert(baguaguidao.ultimate_texture
		== load("res://assets/textures/roles/baguaguidao.png"),
		"八卦归道应使用新接入的秘技图标")
	assert(wangyin_ultimate.ultimate_texture
		== load("res://assets/textures/roles/wangyin_duanwang.png"),
		"网瘾秘技应使用新接入的秘技图标")
	assert(yinian_luocha.ultimate_texture
		== load("res://assets/textures/roles/yinian_luocha.png")
		and yinian_jiushi.ultimate_texture
		== load("res://assets/textures/roles/yinian_jiushi.png")
		and yinian_jingshi.ultimate_texture
		== load("res://assets/textures/roles/yinian_jingshi_wuliangjie.png"),
		"一念三个秘技应使用各自新接入的秘技图标")
	assert(yinyang_daozhuan.ultimate_texture
		== load("res://assets/textures/roles/yinyang_daozhuan.png"),
		"阴阳倒转应使用新接入的秘技图标")
	for ultimate in all_ultimates:
		assert(ultimate.ultimate_art.get_width() == 1920
			and ultimate.ultimate_art.get_height() == 1080,
			"%s 全屏插画应为 1920×1080" % ultimate.ultimate_name)
		assert(ultimate.ultimate_art != ultimate.ultimate_texture,
			"%s 全屏插画不应等同于按钮图标" % ultimate.ultimate_name)

	var fx_settings := load(ULTIMATE_SETTINGS) as CardPlayFxSettings
	assert(fx_settings != null and fx_settings.enabled)
	assert(fx_settings.image_size == Vector2(1920, 1080))
	assert(fx_settings.start_scale == 1.0 and fx_settings.end_scale == 1.0)
	assert(fx_settings.start_rotation_degrees == 0.0 and fx_settings.rise_distance == 0.0)
	assert(fx_settings.card_textures.is_empty())

	# 直接用 CardPlayFx.play_texture 播放一张任意贴图。
	var standalone := CardPlayFx.new()
	standalone.settings = fx_settings
	root.add_child(standalone)
	assert(standalone.play_texture(yunliu.ultimate_art), "play_texture 应接受自定义贴图")
	assert(standalone.active_count() == 1)
	var standalone_effect := standalone.get_child(0) as TextureRect
	assert(standalone_effect.texture == yunliu.ultimate_art)
	standalone.queue_free()

	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession")
	assert(session.select_ultimate(yunlan, "yunliu_jueqi"))

	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	screen.call("start_battle", yunlan)
	await process_frame
	var battle: Battle = screen.call("battle")
	assert(battle != null)
	battle.set("_yunlan_high_injection_plays", 3)
	assert(battle.can_use_ultimate(), "云流绝炁应可在局内释放")
	var layer := screen.get_node_or_null("UltimatePlayFxLayer") as CardPlayFx
	assert(layer != null, "InGame 应有秘技全屏特写层")
	assert(layer.z_index == 65, "秘技特写层应位于 z=65")
	screen.call("_on_ultimate_pressed")
	assert(layer.active_count() == 1, "释放带插画的秘技应播放一次全屏特写")
	var effect := layer.get_child(0) as TextureRect
	assert(effect.texture == yunliu.ultimate_art,
		"特写应使用当前秘技的 ultimate_art")
	var ultimate_button := screen.get_node("HUD/HandArea/UltimateButton") as TextureButton
	assert(ultimate_button.texture_normal == yunliu.ultimate_texture,
		"释放特写不应改变秘技按钮图标")

	screen.queue_free()
	await process_frame

	var luocha_passive := load("res://data/cards/yinian_passive_luocha.tres") as CardDefinition
	var fati_passive := load("res://data/cards/yinian_passive_fati.tres") as CardDefinition
	assert(luocha_passive != null and fati_passive != null)
	await _assert_ultimate_play(session, yinian, "yinian_luocha", luocha_passive, "luocha")
	await _assert_ultimate_play(session, yinian, "yinian_jiushi", fati_passive, "awaken")
	await _assert_ultimate_play(session, yinian, "yinian_jingshi_wuliangjie",
		fati_passive, "jingshi")
	var wuji_deck := TEST_DECK.thunder_deck(10)
	wuji_deck.deck_id = "wuji"
	assert(session.save_deck_for_role(wuji, wuji_deck), "测试前应能给无极保存一套卡组")
	await _assert_ultimate_play(session, wuji, "yinyang_daozhuan", null, "extract")
	print("Ultimate play fx smoke test passed.")
	quit()


func _assert_ultimate_play(session: GameSession, role: RoleDefinition,
		ultimate_id: String, passive: CardDefinition, setup: String) -> void:
	if passive != null:
		session.select_passive_card(role, passive)
	assert(session.select_ultimate(role, ultimate_id),
		"%s 应能按当前路线选中" % ultimate_id)
	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	screen.call("start_battle", role, PackedStringArray(["xiangyao"]))
	await process_frame
	var battle := screen.call("battle") as Battle
	assert(battle != null)
	match setup:
		"awaken":
			battle.pollution = 80
			battle.set("_yinian_awaken", 50)
		"luocha":
			battle.pollution = 80
			battle.set("_yinian_awaken", 50)
			battle.set("_jingshi_damage_dealt", 200)
		"jingshi":
			battle.pollution = 80
			battle.set("_yinian_awaken", 60)
			battle.set("_jingshi_damage_dealt", 75)
			battle.set("_jingshi_damage_blocked", 75)
			battle.set("_jingshi_fanin", 20)
		"extract":
			assert(battle.extract_point(0), "阴阳倒转前应能提取 1 点阴")
	assert(battle.can_use_ultimate(), "%s 应能在本场释放" % ultimate_id)
	screen.call("_on_ultimate_pressed")
	var layer := screen.get_node_or_null("UltimatePlayFxLayer") as CardPlayFx
	assert(layer != null)
	assert(layer.active_count() == 1, "%s 应播放一次全屏特写" % ultimate_id)
	var effect := layer.get_child(0) as TextureRect
	var ultimate := role.ultimate_for(ultimate_id)
	assert(effect.texture == ultimate.ultimate_art,
		"%s 特写应使用其 ultimate_art" % ultimate_id)
	screen.queue_free()
	await process_frame
