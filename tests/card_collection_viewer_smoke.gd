extends SceneTree

## 局内「卡组 / 牌堆」只读查看弹层冒烟测试（决策 #265）。
## 运行：godot --headless --script res://tests/card_collection_viewer_smoke.gd
##
## 覆盖：战斗开局卡组快照、四个 HUD 按钮打开查看弹层、内容与来源一致、
## 空牌堆显示「0 张」+ 空提示、没有选择/确定/取消、三种关闭方式、
## Esc 不误开 ESC 菜单、不暂停战斗、遮罩挡住下层。

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const VIEWER_SETTINGS := "res://data/card_collection_viewer_settings.tres"
const DECK_EDITOR_SETTINGS := "res://data/deck_editor_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const VIEWPORT := Vector2(1920, 1080)


func _initialize() -> void:
	call_deferred("_run_test")


func _card_views(container: Node) -> Array[CardView]:
	var cards: Array[CardView] = []
	for child in container.get_children():
		var card := child as CardView
		if card != null:
			cards.append(card)
	return cards


func _card_titles(cards: Array[CardView]) -> Array[String]:
	var titles: Array[String] = []
	for card in cards:
		var label := card.get_node_or_null("Title") as Label
		titles.append(label.text if label != null else "")
	return titles


func _press_escape() -> void:
	var down := InputEventKey.new()
	down.keycode = KEY_ESCAPE
	down.physical_keycode = KEY_ESCAPE
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventKey.new()
	up.keycode = KEY_ESCAPE
	up.physical_keycode = KEY_ESCAPE
	up.pressed = false
	Input.parse_input_event(up)


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null, "应有 data/in_game_settings.tres")
	var viewer_settings := load(VIEWER_SETTINGS) as CardCollectionViewerSettings
	assert(viewer_settings != null, "应有 data/card_collection_viewer_settings.tres")
	var deck_editor_settings := load(DECK_EDITOR_SETTINGS) as DeckEditorSettings
	assert(deck_editor_settings != null, "应有 data/deck_editor_settings.tres")
	assert(viewer_settings.deck_editor_settings == deck_editor_settings,
		"查看弹层应复用卡组编辑页的版式配置")
	assert(viewer_settings.title_template.contains("%s")
		and viewer_settings.title_template.contains("%d"),
		"标题模板应包含来源名与张数占位符")

	var role: RoleDefinition = settings.character_role
	assert(role != null, "配置里应有暂定角色")
	var complete_deck := TEST_DECK.complete_deck()
	assert(complete_deck.passive_card != null, "夹具卡组应带一张被动卡")
	var expanded := complete_deck.expand()

	# ---- 数据层：开局卡组快照 ----
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(), -1, complete_deck))
	assert(battle.passive_card != null, "开战后应记住被动卡")
	assert(battle.opening_deck_cards.size() == expanded.size() + 1,
		"开局快照应是「被动卡 + 展开后的主动卡」（实际 %d，期望 %d）"
		% [battle.opening_deck_cards.size(), expanded.size() + 1])
	assert(battle.opening_deck_cards[0] == battle.passive_card, "被动卡应排在快照第一张")
	for index in expanded.size():
		assert(battle.opening_deck_cards[index + 1] == expanded[index],
			"主动卡顺序应与卡组展开顺序一致（第 %d 张）" % index)
	# 开局已抽了 4 张进手牌，牌堆和开局快照已经不同；快照应保持原样
	assert(battle.piles.draw_pile.size() < expanded.size(),
		"开局抽牌后抽牌堆应少于卡组张数")
	assert(battle.opening_deck_cards.size() == expanded.size() + 1,
		"抽牌不应改变开局卡组快照")
	var plain := Battle.new()
	assert(plain.start(role, PackedStringArray(), -1, TEST_DECK.thunder_deck(10)))
	assert(plain.passive_card == null, "掌心雷夹具没有被动卡")
	assert(plain.opening_deck_cards.size() == 10, "没有被动卡时快照只有 10 张主动卡")

	# ---- 走界面：进入局内并开战 ----
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	session.clear_level()
	assert(session.save_deck_for_role(role, complete_deck))
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null, "应有 scenes/InGame.tscn")
	var screen := scene.instantiate() as Control
	assert(screen.name == "InGame")
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	assert(screen.get_node_or_null("CardCollectionViewer") == null,
		"没点击按钮前不应存在查看弹层")
	screen.show_role(role)
	screen.start_battle(role, PackedStringArray(["changyou"]))
	for _index in 3:
		await process_frame
	var in_game_battle: Battle = screen.battle()
	assert(in_game_battle != null and in_game_battle.is_playable(), "战斗应进入出牌阶段")

	var deck_button := screen.get_node_or_null("HUD/HUDTopRight/DeckButton") as TextureButton
	var draw_button := screen.get_node_or_null("HUD/CardPiles/DrawPile") as TextureButton
	var discard_button := screen.get_node_or_null("HUD/CardPiles/DiscardPile") as TextureButton
	var exhaust_button := screen.get_node_or_null("HUD/CardPiles/ExhaustPile") as TextureButton
	assert(deck_button != null and draw_button != null
		and discard_button != null and exhaust_button != null,
		"应有卡组与三个牌堆按钮")

	# ---- 点「卡组」：只读展示开局卡组 ----
	deck_button.pressed.emit()
	await process_frame
	var viewer := screen.get_node_or_null("CardCollectionViewer") as CardCollectionViewer
	assert(viewer != null, "点击「卡组」应打开查看弹层")
	assert(screen.get_child(screen.get_child_count() - 1) == viewer,
		"查看弹层应挂在最上层（最后一个子节点）")
	assert(viewer.size == VIEWPORT, "查看弹层应铺满 1920×1080（实际 %s）" % str(viewer.size))
	assert(not paused, "查看弹层打开时不应暂停游戏")
	var backdrop := viewer.get_node_or_null("Backdrop") as ColorRect
	assert(backdrop != null and backdrop.mouse_filter == Control.MOUSE_FILTER_STOP,
		"遮罩应挡住下层操作")
	assert(backdrop.size == VIEWPORT, "遮罩应铺满整屏")
	assert(viewer.mouse_filter == Control.MOUSE_FILTER_STOP, "弹层根节点应挡住下层点击")
	var panel := viewer.get_node_or_null("Panel") as TextureRect
	assert(panel != null and panel.texture == deck_editor_settings.panel_texture,
		"面板应复用卡组编辑页的面板贴图")
	assert(panel.position == deck_editor_settings.panel_rect.position
		and panel.size == deck_editor_settings.panel_rect.size,
		"面板位置与尺寸应沿用卡组编辑页的配置")
	var title := viewer.get_node_or_null("TitleLabel") as Label
	assert(title != null, "应有标题节点")
	assert(title.text == viewer_settings.title_template % [
		settings.deck_viewer_title, in_game_battle.opening_deck_cards.size()],
		"卡组弹层标题应显示来源与张数（实际 %s）" % title.text)
	var content := viewer.get_node_or_null("CardViewport/CardContent")
	assert(content != null, "应有卡牌内容容器")
	var cards := _card_views(content)
	assert(cards.size() == in_game_battle.opening_deck_cards.size(),
		"卡组弹层应展示开局快照的全部卡牌（实际 %d，期望 %d）"
		% [cards.size(), in_game_battle.opening_deck_cards.size()])
	var titles := _card_titles(cards)
	for index in in_game_battle.opening_deck_cards.size():
		assert(titles[index] == in_game_battle.opening_deck_cards[index].display_name,
			"卡组第 %d 张应是 %s（实际 %s）" % [
				index, in_game_battle.opening_deck_cards[index].display_name, titles[index]])
	assert(titles[0] == in_game_battle.passive_card.display_name, "被动卡应显示在第一位")
	# 内容只有展示：没有计数、选择标记与确定/取消
	assert(viewer.get_node_or_null("SelectionCount") == null, "查看弹层不该有计数文案")
	assert(viewer.get_node_or_null("ConfirmButton") == null, "查看弹层不该有确定按钮")
	assert(viewer.get_node_or_null("CancelButton") == null, "查看弹层不该有取消按钮")
	for card in cards:
		assert(card.get_node_or_null("SelectionMark") == null, "查看弹层不该有选择标记")
	var empty_hint := viewer.get_node_or_null("EmptyHint") as Label
	assert(empty_hint != null and not empty_hint.visible,
		"有卡牌时不该显示空提示")
	var close_button := viewer.get_node_or_null("CloseButton") as Button
	assert(close_button != null and close_button.text == viewer_settings.close_button_text,
		"应有「关闭」按钮")
	assert(close_button.position == deck_editor_settings.cancel_button_rect.position,
		"关闭按钮应放在卡组编辑取消按钮的位置")

	# 已打开时再点其它按钮不应叠加新弹层
	draw_button.pressed.emit()
	await process_frame
	assert(screen.get_node_or_null("CardCollectionViewer") == viewer,
		"已打开查看弹层时不应重复创建")
	assert(title.text.contains(settings.deck_viewer_title),
		"已打开时再点牌堆按钮不应换掉当前内容")

	# ---- 关闭按钮 ----
	close_button.pressed.emit()
	await process_frame
	await process_frame
	assert(screen.get_node_or_null("CardCollectionViewer") == null,
		"点关闭按钮应释放查看弹层")
	assert(screen._card_viewer == null, "关闭后应清空查看弹层引用")

	# ---- 抽牌堆：展示当前牌堆里的牌（与开局快照不同） ----
	draw_button.pressed.emit()
	await process_frame
	viewer = screen.get_node_or_null("CardCollectionViewer") as CardCollectionViewer
	assert(viewer != null, "点击抽牌堆应打开查看弹层")
	var draw_cards := in_game_battle.piles.draw_pile.get_cards()
	title = viewer.get_node("TitleLabel") as Label
	assert(title.text == viewer_settings.title_template % [
		settings.draw_pile_viewer_title, draw_cards.size()],
		"抽牌堆弹层标题应显示张数（实际 %s）" % title.text)
	content = viewer.get_node("CardViewport/CardContent")
	cards = _card_views(content)
	assert(cards.size() == draw_cards.size(),
		"抽牌堆弹层应展示抽牌堆里的全部卡牌（实际 %d，期望 %d）"
		% [cards.size(), draw_cards.size()])
	titles = _card_titles(cards)
	for index in draw_cards.size():
		assert(titles[index] == draw_cards[index].display_name,
			"抽牌堆第 %d 张应是 %s（实际 %s）" % [
				index, draw_cards[index].display_name, titles[index]])

	# ---- 点空白遮罩关闭 ----
	backdrop = viewer.get_node("Backdrop") as ColorRect
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(8, 8)
	backdrop.gui_input.emit(click)
	await process_frame
	await process_frame
	assert(screen.get_node_or_null("CardCollectionViewer") == null,
		"点面板外空白遮罩应关闭查看弹层")

	# ---- 空牌堆：仍弹出，显示「0 张」+ 空提示 ----
	var discard_size_before := in_game_battle.piles.discard_pile.size()
	assert(discard_size_before == 0, "出牌阶段开局弃牌堆应为空")
	discard_button.pressed.emit()
	await process_frame
	viewer = screen.get_node_or_null("CardCollectionViewer") as CardCollectionViewer
	assert(viewer != null, "空牌堆点击也应打开查看弹层")
	title = viewer.get_node("TitleLabel") as Label
	assert(title.text == viewer_settings.title_template % [
		settings.discard_pile_viewer_title, 0],
		"空牌堆标题应显示 0 张（实际 %s）" % title.text)
	empty_hint = viewer.get_node("EmptyHint") as Label
	assert(empty_hint.visible, "空牌堆应显示空提示")
	assert(empty_hint.text == viewer_settings.empty_text, "空提示文案应来自配置")
	content = viewer.get_node("CardViewport/CardContent")
	assert(_card_views(content).is_empty(), "空牌堆不该有卡牌节点")

	# ---- Esc 关闭且不触发 ESC 菜单 ----
	_press_escape()
	await process_frame
	await process_frame
	assert(screen.get_node_or_null("CardCollectionViewer") == null,
		"按 Esc 应关闭查看弹层")
	var esc_menu := root.get_node_or_null("EscMenu")
	assert(esc_menu != null, "应有 EscMenu 单例")
	assert(not esc_menu.is_open(), "Esc 应先关闭查看弹层，不该同时打开 ESC 菜单")

	# ---- 消耗牌堆：放入一张牌后应展示它 ----
	var hand_cards := in_game_battle.piles.hand.get_cards()
	assert(not hand_cards.is_empty(), "出牌阶段起手应有手牌")
	assert(in_game_battle.piles.exhaust_card(hand_cards[0]), "应能把一张手牌放进消耗牌堆")
	exhaust_button.pressed.emit()
	await process_frame
	viewer = screen.get_node_or_null("CardCollectionViewer") as CardCollectionViewer
	assert(viewer != null, "点击消耗牌堆应打开查看弹层")
	var exhaust_cards := in_game_battle.piles.exhaust_pile.get_cards()
	title = viewer.get_node("TitleLabel") as Label
	assert(title.text == viewer_settings.title_template % [
		settings.exhaust_pile_viewer_title, exhaust_cards.size()],
		"消耗牌堆弹层标题应显示张数（实际 %s）" % title.text)
	content = viewer.get_node("CardViewport/CardContent")
	cards = _card_views(content)
	assert(cards.size() == exhaust_cards.size() and cards.size() == 1,
		"消耗牌堆弹层应展示刚放进去的那张牌")
	titles = _card_titles(cards)
	assert(titles[0] == exhaust_cards[0].display_name,
		"消耗牌堆第 0 张应是 %s（实际 %s）" % [exhaust_cards[0].display_name, titles[0]])
	# 收尾：关掉弹层
	viewer.close()
	await process_frame

	print("Card collection viewer smoke test passed.")
	quit()