extends SceneTree

## 卡牌打出特效冒烟：54 个书法映射（含 8 卦 × 3 形态）、透明资源、真实出牌触发、视觉层属性与清理。
## 运行：godot --headless --path . --script res://tests/card_play_fx_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const SETTINGS_PATH := "res://data/card_play_fx_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(SETTINGS_PATH) as CardPlayFxSettings
	assert(settings != null, "应能加载卡牌打出特效配置")
	assert(settings.enabled, "卡牌打出特效应启用")
	assert(settings.card_textures.size() == 54,
		"应配置 54 个卡名贴图（实际 %d）" % settings.card_textures.size())

	# ---- 一念 10 张基础卡 + 20 张神/魔进化卡，30 个名字全部有特效 ----
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	var yinian: RoleDefinition
	var yunlan: RoleDefinition
	for role in role_settings.roles:
		if role.role_id == "yinian":
			yinian = role
		elif role.role_id == "yunlan":
			yunlan = role
	assert(yinian != null and yunlan != null)
	var covered: Dictionary = {}
	for card in yinian.card_pool:
		if card == null or card.is_passive:
			continue
		covered[card.display_name] = true
		for key in ["divine_evolution", "demon_evolution"]:
			var evolved := card.get(key) as CardDefinition
			assert(evolved != null, "%s 缺少 %s 定义" % [card.display_name, key])
			covered[evolved.display_name] = true
	assert(covered.size() == 30, "一念基础卡与进化卡应合计 30 个卡名（实际 %d）" % covered.size())
	# ---- 无极 8 张卦卡 × 3 形态，24 个形态名也必须有独立书法图 ----
	for card_id in ["qian", "kun", "xun", "zhen", "kan", "li", "gen", "dui"]:
		var glyph_card := load("res://data/cards/%s.tres" % card_id) as CardDefinition
		assert(glyph_card != null, "卦卡 %s 应存在" % card_id)
		for field in ["fx_name_yang", "fx_name_yin", "fx_name_both"]:
			var fx_name := String(glyph_card.get(field))
			assert(not fx_name.is_empty(), "%s 缺少 %s" % [card_id, field])
			covered[fx_name] = true
	assert(covered.size() == 54, "一念 30 + 无极 24 个特效名应合计 54（实际 %d）" % covered.size())
	for display_name in covered:
		var texture := settings.texture_for(display_name)
		assert(texture != null, "卡名「%s」缺少打出特效" % display_name)
		assert(texture.get_size() == Vector2(768, 768),
			"「%s」特效应为 768×768（实际 %s）" % [display_name, texture.get_size()])
		var image := texture.get_image()
		assert(image.detect_alpha() != Image.ALPHA_NONE,
			"「%s」特效应带透明通道，不能把白底方图直接铺到屏幕上" % display_name)

	# ---- 实际场景：只有成功打出的牌触发，取消瞄准不触发 ----
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession")
	var effect_card := CardDefinition.new()
	effect_card.card_id = "card_play_fx_test_card"
	effect_card.role_id = "yunlan"
	effect_card.display_name = "禅心悟道"
	effect_card.target = CardDefinition.Target.NONE
	var effect := CardEffectDefinition.new()
	effect.kind = CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES
	effect.amount = 1
	effect_card.effects = [effect]
	assert(session.save_deck_for_role(yunlan, TEST_DECK.single_card_deck(effect_card, 10)))

	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	screen.start_battle(yunlan, PackedStringArray(["changyou"]))
	for _frame in 2:
		await process_frame
	var battle: Battle = screen.get("_battle")
	var layer := screen.get_node_or_null("CardPlayFxLayer") as CardPlayFx
	assert(battle != null and layer != null, "局内应有战斗与卡牌特效层")
	assert(layer.settings == settings, "局内特效层应使用集中配置")
	assert(layer.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"整层必须忽略鼠标，不能挡住出牌/结束回合")
	assert(layer.z_index > 50, "特效层应在 HUD 之上、教程与 ESC 菜单之下")

	var resolved: Array = []
	battle.card_resolved.connect(func(card: CardDefinition) -> void:
		resolved.append(card.display_name))
	var card := effect_card
	var hand := battle.piles.hand.get_cards()
	assert(hand.has(card))
	assert(battle.begin_aim(card), "拿起卡牌不应触发打出特效")
	battle.cancel_aim()
	assert(resolved.is_empty() and layer.active_count() == 0,
		"取消瞄准不应发打出信号或创建特效")
	assert(battle.begin_aim(card) and battle.release_aim(null),
		"测试卡应成功打出并结算")
	assert(resolved == ["禅心悟道"], "成功打出后应发一次卡名信号（实际 %s）" % [resolved])
	assert(layer.active_count() == 1, "对应卡名应创建 1 个特效")
	assert(layer.last_display_name() == "禅心悟道")
	var visual := layer.get_child(0) as TextureRect
	assert(visual != null and visual.texture == settings.texture_for("禅心悟道"),
		"显示贴图应与配置中的卡名对应")
	assert(visual.mouse_filter == Control.MOUSE_FILTER_IGNORE, "特效本体也不能接管鼠标")
	assert(visual.expand_mode == TextureRect.EXPAND_IGNORE_SIZE
		and visual.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
		"书法图应等比完整显示，不拉伸变形")
	var center := visual.position + visual.pivot_offset
	assert(center.is_equal_approx(root.get_visible_rect().size / 2.0 + settings.center_offset),
		"书法应出现在屏幕中央配置偏移处（实际中心 %s）" % center)
	assert(not paused, "特效不应暂停游戏")
	assert(battle.phase == Battle.Phase.PLAYER_PLAY, "特效不应改变出牌阶段")
	for _frame in 2:
		await process_frame
	assert(visual.modulate.a > 0.0, "特效应在淡入后可见")

	# ---- 未配置卡名不产生节点；新牌替换旧牌；clear 立即清空 ----
	var before := layer.active_count()
	assert(not layer.play("不存在的卡名"), "未配置卡名不应播放")
	assert(layer.active_count() == before, "未配置卡名不应创建节点")
	assert(layer.play("黄泉讼") and layer.play("道化菩提"), "已配置卡名应可播放")
	assert(layer.active_count() == 1, "默认同屏最多保留 1 个书法特效")
	assert(layer.last_display_name() == "道化菩提", "新特效应替换旧特效")
	layer.clear()
	assert(layer.active_count() == 0, "clear 应立即清空所有特效")
	for _frame in 2:
		await process_frame
	assert(layer.get_child_count() == 0, "clear 后不应残留特效节点")

	# ---- 到时自动清理；重开战斗也清空 ----
	assert(layer.play("禅心悟道"))
	await create_timer(settings.duration + 0.35).timeout
	assert(layer.active_count() == 0, "播完配置时长后应自动清理")
	assert(layer.get_child_count() == 0, "自动清理后不应残留节点")
	assert(layer.play("禅心悟道"))
	screen.start_battle(yunlan, PackedStringArray(["changyou"]))
	assert(layer.active_count() == 0, "重新开战时旧书法特效应清空")

	# ---- 无极八卡三形态的真实出牌命中（以乾卡为例） ----
	var wuji: RoleDefinition
	for role in role_settings.roles:
		if role.role_id == "wuji":
			wuji = role
	assert(wuji != null, "角色配置应包含无极")
	var qian := load("res://data/cards/qian.tres") as CardDefinition
	assert(qian != null and qian.card_id == "qian")
	var glyph_deck := TEST_DECK.single_card_deck(qian, 10)
	glyph_deck.passive_card = load("res://data/cards/yinyangwuji.tres") as CardDefinition
	assert(session.save_deck_for_role(wuji, glyph_deck))
	screen.show_role(wuji)
	screen.start_battle(wuji, PackedStringArray(["changyou"]))
	var glyph_battle: Battle = screen.get("_battle")
	glyph_battle.energy = 10
	glyph_battle.secondary_energy = 10
	for _copy in 3:
		glyph_battle.piles.hand.add_card(qian)
	assert(glyph_battle.extract_point(1))
	assert(glyph_battle.play_card(qian))
	assert(glyph_battle.last_resolved_cast_mode() == "yang")
	assert(layer.last_display_name() == "君临", "乾·阳应命中「君临」")
	assert(glyph_battle.extract_point(0))
	assert(glyph_battle.play_card(qian))
	assert(glyph_battle.last_resolved_cast_mode() == "yin")
	assert(layer.last_display_name() == "潜龙", "乾·阴应命中「潜龙」")
	assert(glyph_battle.extract_point(0) and glyph_battle.extract_point(1))
	assert(glyph_battle.play_card(qian))
	assert(glyph_battle.last_resolved_cast_mode() == "both")
	assert(layer.last_display_name() == "天行昭临", "乾·阴阳应命中「天行昭临」")

	print("Card play fx smoke test passed.")
	quit()
