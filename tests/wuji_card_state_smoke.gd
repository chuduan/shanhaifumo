extends SceneTree

## 无极卡面当前阴阳联动冒烟测试（决策 #287）。
## 覆盖：固有阴阳 / 当前阴阳映射、阴 / 阳 / 阴阳三态、被动牌 neutral、
## 真实 InGame 手牌在切换状态与提取 / 退还能量后的即时换框、牌堆弹层跟随当前状态。
## 运行：godot --headless --script res://tests/wuji_card_state_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const ACTIVE_IDS := ["qian", "kun", "xun", "zhen", "kan", "li", "gen", "dui"]
const PASSIVE_ID := "yinyangwuji"


func _initialize() -> void:
	call_deferred("_run_test")


func _card(card_id: String) -> CardDefinition:
	var card := load("res://data/cards/%s.tres" % card_id) as CardDefinition
	assert(card != null, "缺少卡牌资源：%s" % card_id)
	return card


func _wuji_role() -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应有角色选择配置")
	for role in settings.roles:
		if role != null and role.role_id == "wuji":
			return role
	assert(false, "角色列表里应有无极")
	return null


func _wuji_deck() -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = "wuji"
	var entries: Array[DeckEntryDefinition] = []
	for card_id in ACTIVE_IDS:
		var entry := DeckEntryDefinition.new()
		entry.card = _card(card_id)
		entry.count = 1
		entries.append(entry)
	deck.entries = entries
	deck.passive_card = _card(PASSIVE_ID)
	return deck


func _open_screen(session: GameSession, role: RoleDefinition,
		deck: DeckDefinition) -> Control:
	session.clear_level()
	session.select_role(role)
	session.select_passive_card(role, _card(PASSIVE_ID))
	assert(session.save_deck_for_role(role, deck), "测试卡组应能保存")
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null, "应有 scenes/InGame.tscn")
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	screen.call("start_battle", role, PackedStringArray(["changyou"]))
	await process_frame
	await process_frame
	return screen


func _hand_entries(screen: Control) -> Array:
	var entries = screen.get("_hand_cards")
	assert(entries is Array, "InGame 应维护手牌视图列表")
	return entries as Array


func _hand_view(screen: Control, card_id: String) -> CardView:
	for entry in _hand_entries(screen):
		var definition := entry.get("card") as CardDefinition
		if definition != null and definition.card_id == card_id:
			return entry.get("node") as CardView
	return null


func _frame_of(view: CardView) -> TextureRect:
	var frame := view.get_node_or_null("Frame") as TextureRect
	assert(frame != null, "卡面应有 Frame 节点")
	return frame


## 除内部底色 Background 外，不应有任何 Panel 叠层（阅读底已移除，决策 #287）。
func _extra_panels(view: CardView) -> int:
	var count := 0
	for child in view.get_children():
		if child is Panel and child.name != "Background":
			count += 1
	return count


func _first_card_view(container: Node) -> CardView:
	for child in container.get_children():
		if child is CardView:
			return child as CardView
	return null


## 每张手牌都必须用配色的当前卡框，并显示当前阴阳路的描述；不允许残留阅读底。
func _assert_hand_state(screen: Control, role: RoleDefinition, battle: Battle,
		expected_mode: String, label: String) -> void:
	var entries := _hand_entries(screen)
	assert(entries.size() == ACTIVE_IDS.size(),
		"%s：无极应正好有 8 张主动手牌（实际 %d）" % [label, entries.size()])
	for entry in entries:
		var definition := entry.get("card") as CardDefinition
		var view := entry.get("node") as CardView
		assert(definition != null and view != null, "%s：手牌条目应完整" % label)
		var mode := battle.card_display_mode(definition)
		assert(mode == expected_mode,
			"%s：%s 的当前路应为 %s（实际 %s）" % [
				label, definition.display_name, expected_mode, mode])
		var frame_state := definition.frame_state_for_mode(mode)
		var expected_state := "neutral" if expected_mode == "both" else expected_mode
		assert(frame_state == expected_state,
			"%s：%s 的卡框状态应为 %s（实际 %s）" % [
				label, definition.display_name, expected_state, frame_state])
		assert(_frame_of(view).texture == role.card_frame_texture_for(frame_state),
			"%s：%s 的 Frame 贴图应跟随当前阴阳" % [label, definition.display_name])
		assert(_extra_panels(view) == 0,
			"%s：手牌不应再有遮住卡框的阅读底" % label)
		var description := view.get_node_or_null("Description") as RichTextLabel
		assert(description != null, "%s：手牌应有 Description" % label)
		assert(description.get_parsed_text() == definition.description_for_mode(mode),
			"%s：%s 的描述也应走同一当前路" % [label, definition.display_name])


func _run_test() -> void:
	var wuji := _wuji_role()
	assert(wuji != null)
	var qian := _card("qian")
	var kun := _card("kun")
	var passive := _card(PASSIVE_ID)

	# ---- 数据层：固有阴阳不变，当前路单独映射 ----
	assert(qian.frame_state() == "yang" and kun.frame_state() == "yin",
		"乾固有阳、坤固有阴")
	assert(passive.frame_state() == "neutral", "被动牌没有极性")
	assert(qian.frame_state_for_mode("yang") == "yang", "阳路用阳框")
	assert(qian.frame_state_for_mode("yin") == "yin", "阴路用阴框")
	assert(qian.frame_state_for_mode("both") == "neutral", "阴阳同调用太极框")
	assert(kun.frame_state_for_mode("yang") == "yang",
		"坤固有阴，但当前阳路也应显示阳框")
	assert(kun.frame_state_for_mode("both") == "neutral",
		"坤阴阳同调也用太极框")
	assert(qian.frame_state_for_mode("default") == "yang"
		and kun.frame_state_for_mode("default") == "yin",
		"没有当前路时回落卡牌固有阴阳")
	assert(passive.frame_state_for_mode("default") == "neutral",
		"被动牌任何时候都回落 neutral")
	assert(qian.frame_state() == "yang" and kun.frame_state() == "yin",
		"当前路映射不得改写卡牌固有极性")
	for card_id in ACTIVE_IDS:
		var definition := _card(card_id)
		for state in ["yin", "yang", "neutral"]:
			assert(wuji.card_frame_texture_for(state) != null,
				"无极应配置 %s 卡框" % state)
		assert(definition.frame_state_for_mode("both") == "neutral")

	# ---- 纯 Battle：当前路随玩家阴阳与提取变化，但 yin_yang_state 不被 both 污染 ----
	var battle := Battle.new()
	assert(battle.start(wuji, PackedStringArray(["changyou"]), -1, _wuji_deck()),
		"无极测试战斗应能开始")
	assert(battle.is_playable(), "开局应进入出牌阶段")
	assert(battle.yin_yang_state == 0, "无极开局默认阳状态")
	for card_id in ACTIVE_IDS:
		assert(battle.card_display_mode(_card(card_id)) == "yang",
			"未提取时全部主动牌都应显示当前阳路，而不是各自的固有阴阳")
	battle.yin_yang_state = 1
	for card_id in ACTIVE_IDS:
		assert(battle.card_display_mode(_card(card_id)) == "yin",
			"当前状态切阴后全部主动牌都应显示阴路")
	battle.yin_yang_state = 0
	battle.energy = 2
	battle.secondary_energy = 2
	assert(battle.extract_point(0), "应能提取阴")
	for card_id in ACTIVE_IDS:
		assert(battle.card_display_mode(_card(card_id)) == "yin", "只提取阴应显示阴路")
	assert(battle.extract_point(1), "带「阴阳无极」应能同时提取阳")
	for card_id in ACTIVE_IDS:
		assert(battle.card_display_mode(_card(card_id)) == "both", "阴阳同提取应显示阴阳路")
		assert(_card(card_id).frame_state_for_mode("both") == "neutral", "阴阳路用太极框")
	assert(battle.yin_yang_state == 0, "待注入的阴阳同时提取不应改写玩家阴阳状态")
	battle.cancel_all_extractions()
	assert(battle.extracted_points() == 0, "退还后应没有待注入点数")

	# ---- 真实 InGame：手牌换框不需要重建战斗 ----
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	var screen := await _open_screen(session, wuji, _wuji_deck())
	var ui_battle := screen.call("battle") as Battle
	assert(ui_battle != null and ui_battle.is_playable(), "局内无极战斗应可出牌")
	assert(ui_battle.yin_yang_state == 0, "局内开局应为阳")
	_assert_hand_state(screen, wuji, ui_battle, "yang", "局内开局阳")

	# 玩家当前阴阳变化（正常由出牌后 hand_changed → 手牌重建）：坤等固有阴牌也必须换阳框。
	ui_battle.yin_yang_state = 1
	screen.call("_refresh_battle_hud")
	_assert_hand_state(screen, wuji, ui_battle, "yin", "局内当前阴")
	ui_battle.yin_yang_state = 0
	screen.call("_refresh_battle_hud")
	_assert_hand_state(screen, wuji, ui_battle, "yang", "局内切回阳")

	# 真实交互：提取阴 → 提取阳 → 退光。手牌是原地刷新描述 + 卡框，不重建节点。
	ui_battle.energy = 2
	ui_battle.secondary_energy = 2
	screen.call("_run_energy_gesture", MOUSE_BUTTON_LEFT, false, 0)
	assert(ui_battle.extracted_points_of_kind(0) == 1, "左键应提取 1 点阴")
	_assert_hand_state(screen, wuji, ui_battle, "yin", "局内提取阴")
	screen.call("_run_energy_gesture", MOUSE_BUTTON_LEFT, false, 1)
	assert(ui_battle.extracted_points_of_kind(1) == 1, "左键应提取 1 点阳")
	_assert_hand_state(screen, wuji, ui_battle, "both", "局内提取阴阳")
	# 纯被动牌没有极性，即使当前是阴阳同调也应保持太极 / neutral。
	var passive_view := screen.get("_passive_card") as CardView
	assert(passive_view != null, "无极的被动卡槽应显示卡面")
	assert(passive_view.role_id() == "wuji", "被动卡面也应属于无极")
	assert(ui_battle.card_display_mode(passive) == "default",
		"被动牌没有当前阴阳路")
	assert(_frame_of(passive_view).texture == wuji.card_frame_texture_for("neutral"),
		"被动牌应保持 neutral 卡框")

	# 局内牌堆弹层：卡片虽不在手牌，卡框也必须跟随此刻的阴阳同调。
	var viewer_cards: Array[CardDefinition] = [qian]
	screen.call("_open_card_collection_viewer", "阴阳同调", viewer_cards)
	await process_frame
	var viewer := screen.get_node_or_null("CardCollectionViewer") as CardCollectionViewer
	assert(viewer != null, "应能打开局内牌堆查看弹层")
	var content := viewer.get_node_or_null("CardViewport/CardContent")
	assert(content != null, "弹层应有卡面容器")
	var viewer_card := _first_card_view(content)
	assert(viewer_card != null, "弹层应显示传入的卡牌")
	assert(_frame_of(viewer_card).texture == wuji.card_frame_texture_for("neutral"),
		"牌堆弹层也应显示当前阴阳的太极框")
	viewer.call("close")
	await process_frame
	await process_frame
	assert(screen.get_node_or_null("CardCollectionViewer") == null,
		"弹层关闭后应清理")

	# 退光待注入后回到玩家当前阴阳（阳），不能残留太极框或某张牌的固有阴框。
	ui_battle.cancel_all_extractions()
	screen.call("_refresh_energy_gesture_hud")
	assert(ui_battle.extracted_points() == 0, "应已退光待注入能量")
	_assert_hand_state(screen, wuji, ui_battle, "yang", "局内退光后回阳")

	root.remove_child(screen)
	screen.free()
	current_scene = null
	await process_frame
	print("Wuji card state smoke test passed.")
	quit()
