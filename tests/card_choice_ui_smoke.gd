extends SceneTree

## 选卡覆盖层冒烟：居中高亮、整屏压暗、选中只改高亮、确认才结算、重开替换与清理。
## 覆盖现世本我（2 选 1 弃）与来生/往生选卡（当前抽 2 张选 1 张）两条真实 InGame 信号。
## Run: powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -Only card_choice_ui

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const SETTINGS_PATH := "res://data/card_choice_settings.tres"
const CARD_CHOICE_SETTINGS: CardChoiceSettings = preload("res://data/card_choice_settings.tres")
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const XIANSHI := "res://data/cards/yinian_xianshi.tres"
const LAISHENG := "res://data/cards/yinian_laisheng.tres"
const WANGSHENG := "res://data/cards/yinian_wangsheng.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	assert(await _test_overlay_contract(), "覆盖层独立契约测试未完整执行")
	assert(await _test_in_game_choices(), "局内选卡流程测试未完整执行")
	print("card_choice_ui_smoke: test passed")
	quit()


func _test_overlay_contract() -> bool:
	var settings := CARD_CHOICE_SETTINGS
	var dim_color: Color = settings.get("dim_color")
	assert(settings != null, "应能加载选卡覆盖层配置")
	assert(settings.confirm_text == "确认", "确认按钮文案应为「确认」")
	assert(dim_color.a >= 0.6, "背景遮罩应足够压暗其余画面")

	var xianshi := load(XIANSHI) as CardDefinition
	var laisheng := load(LAISHENG) as CardDefinition
	var wangsheng := load(WANGSHENG) as CardDefinition
	assert(xianshi != null and laisheng != null and wangsheng != null)

	var overlay := CardChoiceOverlay.new()
	overlay.name = "ChoiceOverlayProbe"
	overlay.settings = settings
	root.add_child(overlay)
	overlay.open([xianshi, laisheng], settings.xianshi_title)
	await process_frame

	assert(overlay.card_count() == 2, "现世本我应显示 2 张候选牌")
	assert(overlay.selected_index() == -1, "打开时应未选中")
	assert(overlay.z_index > 60, "选卡层应高于卡牌打出特效层")
	assert(overlay.mouse_filter == Control.MOUSE_FILTER_STOP, "选卡层应拦截下层点击")
	var dim := overlay.get_node_or_null("Dim") as ColorRect
	assert(dim != null and dim.color == dim_color,
		"整屏遮罩应使用配置中的压暗颜色")
	var title := overlay.get_node_or_null("Title") as Label
	assert(title != null and title.text == settings.xianshi_title,
		"标题应显示现世本我选卡文案")
	var cards_row := overlay.get_node_or_null("Cards") as HBoxContainer
	assert(cards_row != null and cards_row.get_child_count() == 2,
		"候选牌应在屏幕中央的 Cards 容器内")
	# 选卡层不传描述时应显示短描述（决策 #138 / #288），不把完整三路文案挤进卡面。
	var first_choice := overlay.get_node_or_null("Cards/ChoiceCard0/CardView") as CardView
	assert(first_choice != null, "候选牌应使用 CardView")
	var first_description := first_choice.get_node("Description") as RichTextLabel
	var first_expected := xianshi.description_short
	if first_expected.is_empty():
		first_expected = xianshi.description
	assert(first_description.get_parsed_text() == first_expected,
		"选卡层应优先显示 description_short（实际 %s）"
		% first_description.get_parsed_text())
	var row_center := cards_row.get_global_rect().get_center()
	var viewport_center := root.get_visible_rect().get_center()
	assert(absf(row_center.x - viewport_center.x) <= 2.0,
		"候选牌应水平居中（实际中心 x=%.1f）" % row_center.x)
	var confirm := overlay.get_node_or_null("ConfirmButton") as SmartButton
	assert(confirm != null, "应有确认按钮")
	var confirm_label := confirm.get_node_or_null("ConfirmLabel") as Label
	assert(confirm_label != null and confirm_label.text == settings.confirm_text,
		"确认按钮应显示「确认」")
	assert(confirm.position.y > viewport_center.y,
		"确认按钮应在屏幕中心偏下")
	assert(absf(confirm.position.x + confirm.size.x / 2.0 - viewport_center.x) <= 1.0,
		"确认按钮应水平居中")
	assert(confirm.disabled, "未选牌时确认按钮必须禁用")

	var emitted: Array[int] = []
	overlay.confirmed.connect(func(index: int) -> void:
		emitted.append(index))
	confirm.pressed.emit()
	assert(emitted.is_empty(), "未选牌时按确认不能提交")
	overlay.select_index(0)
	assert(overlay.selected_index() == 0 and not confirm.disabled,
		"选中第一张后确认按钮应可用")
	var frame0 := overlay.get_node("Cards/ChoiceCard0/SelectionFrame") as Panel
	var frame1 := overlay.get_node("Cards/ChoiceCard1/SelectionFrame") as Panel
	assert(frame0.visible and not frame1.visible, "只有选中卡显示高亮边框")
	assert(emitted.is_empty(), "点击卡牌只做选中，不能直接结算")
	overlay.select_index(1)
	assert(overlay.selected_index() == 1, "应能改选第二张")
	assert(not frame0.visible and frame1.visible, "高亮应跟随改选移动")
	assert(emitted.is_empty(), "改选仍不能直接结算")
	await create_timer(settings.scale_tween_duration + 0.05).timeout
	var holder0 := overlay.get_node("Cards/ChoiceCard0") as Control
	var holder1 := overlay.get_node("Cards/ChoiceCard1") as Control
	assert(holder1.scale.x > holder0.scale.x, "选中卡应比未选中卡更大")
	confirm.pressed.emit()
	assert(emitted == [1], "按确认后只提交当前选中的序号")
	assert(confirm.disabled, "提交后确认按钮应禁用")
	confirm.pressed.emit()
	assert(emitted.size() == 1, "同一选择不能重复提交")

	# 重新打开：节点清空重建，选中态与确认状态复位。
	overlay.open([xianshi, laisheng, wangsheng], settings.play_choice_title)
	await process_frame
	assert(overlay.card_count() == 3, "三选一应显示 3 张候选牌")
	assert(overlay.selected_index() == -1, "重新打开后不能保留旧的选中序号")
	var reopened_confirm := overlay.get_node("ConfirmButton") as SmartButton
	assert(reopened_confirm.disabled, "重新打开后确认按钮应恢复禁用")
	assert((overlay.get_node("Title") as Label).text == settings.play_choice_title,
		"重新打开的标题应切到三选一文案")
	assert((overlay.get_node("Cards") as HBoxContainer).get_child_count() == 3,
		"重新打开不应叠加旧的候选牌节点")

	overlay.queue_free()
	await process_frame
	return true


func _test_in_game_choices() -> bool:
	var role := _role_by_id("yunlan")
	assert(role != null, "应有云岚角色供真实场景测试")
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession")
	assert(session.save_deck_for_role(role, TEST_DECK.thunder_deck(10)),
		"应能保存一份测试卡组")

	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	for _frame in 2:
		await process_frame
	screen.start_battle(role, PackedStringArray(["changyou"]))
	for _frame in 2:
		await process_frame
	var battle: Battle = screen.get("_battle")
	assert(battle != null, "局内应存在战斗")

	# ---- 现世本我：真实 xianshi_choice_required → 选卡层 → 确认 → 旧结算 ----
	var xianshi := load(XIANSHI) as CardDefinition
	var other := load(LAISHENG) as CardDefinition
	battle.piles.hand.add_card(xianshi)
	battle.piles.hand.add_card(other)
	battle.awaiting_xianshi = true
	battle._xianshi_cards = [xianshi, other]
	battle.xianshi_choice_required.emit([xianshi, other])
	await process_frame
	var xianshi_overlay := screen.get("_card_choice_overlay") as CardChoiceOverlay
	assert(xianshi_overlay != null and xianshi_overlay.card_count() == 2,
		"现世本我信号应打开 2 张选卡层")
	assert((xianshi_overlay.get_node("Title") as Label).text
		== CARD_CHOICE_SETTINGS.xianshi_title, "现世本我标题应来自配置")
	assert((xianshi_overlay.get_node("ConfirmButton") as SmartButton).disabled,
		"现世本我打开时确认按钮应禁用")
	xianshi_overlay.select_index(1)
	assert(battle.awaiting_xianshi, "选卡但未确认时不能提前结算")
	(xianshi_overlay.get_node("ConfirmButton") as SmartButton).pressed.emit()
	await process_frame
	assert(not battle.awaiting_xianshi, "确认后应退出等待")
	assert(battle.piles.discard_pile.has_card(other), "确认的牌应进入弃牌堆")
	assert(not battle.piles.hand.has_card(other), "弃掉的牌应离开手牌")
	assert(screen.get("_card_choice_overlay") == null, "确认后应清理当前选卡层")
	assert(screen.get_node_or_null("CardChoiceLayer") == null, "确认后不应残留活动选卡节点")

	# ---- 三选一：真实 play_choice_required → 3 张选卡层 → 确认 → 入手结算 ----
	var offered: Array[CardDefinition] = []
	for index in 3:
		var probe := CardDefinition.new()
		probe.card_id = "choice_ui_probe_%d" % index
		probe.role_id = role.role_id
		probe.display_name = "选卡测试%d" % index
		probe.description = "测试用候选牌"
		probe.target = CardDefinition.Target.NONE
		offered.append(probe)
	battle.awaiting_play_choice = true
	battle._play_choice_cards = offered.duplicate()
	battle._play_choice_to_hand = true
	battle._play_choice_source = "draw"
	battle.play_choice_required.emit(offered.duplicate())
	await process_frame
	var play_overlay := screen.get("_card_choice_overlay") as CardChoiceOverlay
	assert(play_overlay != null and play_overlay.card_count() == 3,
		"三选一信号应打开 3 张选卡层")
	assert((play_overlay.get_node("Title") as Label).text
		== CARD_CHOICE_SETTINGS.play_choice_title, "三选一标题应来自配置")
	play_overlay.select_index(1)
	assert(battle.awaiting_play_choice, "三选一选卡后未确认不能提前结算")
	(play_overlay.get_node("ConfirmButton") as SmartButton).pressed.emit()
	await process_frame
	assert(not battle.awaiting_play_choice, "三选一确认后应退出等待")
	assert(battle.piles.hand.has_card(offered[1]), "三选一选中的牌应加入手牌")
	assert(battle.piles.draw_pile.has_card(offered[0])
		and battle.piles.draw_pile.has_card(offered[2]),
		"三选一没选中的两张应回抽牌堆")
	assert(screen.get("_card_choice_overlay") == null, "三选一确认后应清理选卡层")

	# ---- 三选一打出：确认进入瞄准；右键取消后应回到同一选卡层并清空选中态 ----
	var play_probes: Array[CardDefinition] = []
	for index in 3:
		var play_probe := CardDefinition.new()
		play_probe.card_id = "choice_ui_play_%d" % index
		play_probe.role_id = role.role_id
		play_probe.display_name = "打出测试%d" % index
		play_probe.description = "测试用候选牌"
		play_probe.target = CardDefinition.Target.NONE
		play_probes.append(play_probe)
	battle.awaiting_play_choice = true
	battle._play_choice_cards = play_probes.duplicate()
	battle._play_choice_to_hand = false
	battle._play_choice_source = "draw"
	battle.play_choice_required.emit(play_probes.duplicate())
	await process_frame
	var aim_overlay := screen.get("_card_choice_overlay") as CardChoiceOverlay
	assert(aim_overlay != null and aim_overlay.card_count() == 3,
		"打出式三选一应打开 3 张选卡层")
	aim_overlay.select_index(0)
	(aim_overlay.get_node("ConfirmButton") as SmartButton).pressed.emit()
	await process_frame
	assert(battle.aimed_card() == play_probes[0], "打出式三选一确认后应进入瞄准态")
	assert(screen.get("_card_choice_overlay") == null, "进入瞄准后选卡层应关闭")
	screen._cancel_aim()
	await process_frame
	var returned_overlay := screen.get("_card_choice_overlay") as CardChoiceOverlay
	assert(returned_overlay != null and returned_overlay.card_count() == 3,
		"右键取消瞄准后应回到三选一选卡层")
	assert(returned_overlay.selected_index() == -1, "取消瞄准回来应清空选中态")
	assert((returned_overlay.get_node("ConfirmButton") as SmartButton).disabled,
		"回到选卡层后确认按钮应重新禁用")
	# 清理：只结束本次选卡，不真的打出测试牌；后续重复打开用例会重新赋状态。
	screen._close_card_choice()
	battle.awaiting_play_choice = false
	battle._play_choice_chosen = null
	battle._aimed_card = null

	# ---- 重复打开：旧层立即失去可见性/输入，新层成为唯一活动层 ----
	battle.awaiting_play_choice = true
	battle._play_choice_cards = offered.duplicate()
	battle._play_choice_to_hand = true
	battle.play_choice_required.emit(offered.duplicate())
	await process_frame
	var old_overlay := screen.get("_card_choice_overlay") as CardChoiceOverlay
	battle.play_choice_required.emit(offered.duplicate())
	await process_frame
	var new_overlay := screen.get("_card_choice_overlay") as CardChoiceOverlay
	assert(new_overlay != null and new_overlay != old_overlay,
		"重复打开应替换为新的选卡层")
	assert(new_overlay.card_count() == 3, "新选卡层应完整重建")
	new_overlay.select_index(0)
	(new_overlay.get_node("ConfirmButton") as SmartButton).pressed.emit()
	await process_frame
	assert(screen.get_node_or_null("CardChoiceLayer") == null,
		"结算后不应有两个活动选卡层")

	# ---- 重新开战：残留的选卡层必须被清除，不能跨战斗挡住输入 ----
	screen._show_play_choice(offered)
	await process_frame
	assert(screen.get("_card_choice_overlay") != null, "清理测试前应存在选卡层")
	screen.start_battle(role, PackedStringArray(["changyou"]))
	await process_frame
	assert(screen.get("_card_choice_overlay") == null, "重新开战应清理选卡层")
	assert(screen.get_node_or_null("CardChoiceLayer") == null,
		"重新开战后不应残留活动选卡节点")

	screen.queue_free()
	await process_frame
	return true


func _role_by_id(role_id: String) -> RoleDefinition:
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	for role in role_settings.roles:
		if role != null and role.role_id == role_id:
			return role
	return null
