extends SceneTree

## 弃牌阶段冒烟测试：**规则**（什么情况跳过、可选任意张、确认后推进）与
## **界面**（场景变暗、提示文案、右侧确认按钮、选中标记、变暗后仍可交互）。
## 运行：godot --headless --script res://tests/discard_phase_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const VIEWPORT := Vector2(1920, 1080)


func _initialize() -> void:
	call_deferred("_run_test")


func _click(card: CardView) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	card.gui_input.emit(click)


func _hand_cards(hand_node: Node) -> Array[CardView]:
	var cards: Array[CardView] = []
	for child in hand_node.get_children():
		if child.name.begins_with("HandCard"):
			cards.append(child as CardView)
	return cards


## 卡牌在屏幕上的实际矩形（卡面是缩放显示的，`scale` 要算进去）。
func _visual_rect(control: Control) -> Rect2:
	var scale := control.get_global_transform().get_scale()
	return Rect2(control.global_position, control.size * scale)


func _mark_of(card: CardView) -> TextureRect:
	return card.get_node_or_null("DiscardMark") as TextureRect


## 屏幕中心那排半透明已选卡（按容器内顺序）。
func _center_cards(container: Node) -> Array[CardView]:
	var cards: Array[CardView] = []
	for child in container.get_children():
		var card := child as CardView
		if card != null:
			cards.append(card)
	return cards


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null, "应有 data/in_game_settings.tres")
	var role: RoleDefinition = settings.character_role
	assert(role != null and role.deck != null, "配置里应有暂定角色与卡组")
	# 默认卡组是空的（决策 #95），要出牌 / 要手牌的地方一律用夹具卡组
	var test_deck := TEST_DECK.thunder_deck(10)

	# ---- 规则：有手牌时停在弃牌阶段等选择 ----
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(), -1, test_deck))
	assert(battle.is_playable(), "战斗应从出牌阶段开始")
	var hand_before := battle.hand_size()
	assert(hand_before > 0, "起手应有手牌")
	battle.end_turn()
	assert(battle.phase == Battle.Phase.PLAYER_DISCARD, "有手牌时弃牌阶段应等玩家选择")
	assert(battle.is_discard_selectable())
	assert(not battle.is_playable(), "弃牌阶段不能再出牌")

	var discard_before: int = battle.pile_sizes()["discard"]
	assert(battle.confirm_discard([0, 2]), "确认弃牌应成功")
	assert(battle.pile_sizes()["discard"] == discard_before + 2, "只丢掉选中的两张（弃牌堆应 +2）")
	assert(not battle.is_discard_selectable(), "确认后应离开弃牌阶段")
	assert(battle.phase != Battle.Phase.PLAYER_DISCARD)
	# 确认后一路推进到下一轮，抽牌阶段再把手牌补回抽牌数
	assert(battle.round_number == 2, "确认后应推进到第 2 轮")
	assert(battle.hand_size() == role.draw_count, "下一轮抽牌阶段应把手牌补回抽牌数")

	# ---- 规则：可以一张都不弃 ----
	var keep_battle := Battle.new()
	assert(keep_battle.start(role, PackedStringArray(), -1, test_deck))
	var keep_discard: int = keep_battle.pile_sizes()["discard"]
	keep_battle.end_turn()
	assert(keep_battle.is_discard_selectable())
	assert(keep_battle.confirm_discard())
	assert(keep_battle.pile_sizes()["discard"] == keep_discard, "不选就一张都不该弃")
	assert(keep_battle.round_number == 2, "不选也能结束弃牌阶段并推进到下一轮")

	# ---- 规则：没有手牌时跳过整个弃牌阶段 ----
	var empty_battle := Battle.new()
	assert(empty_battle.start(role, PackedStringArray(), -1, test_deck))
	empty_battle.piles.discard_hand()
	assert(empty_battle.hand_size() == 0, "先把整手牌清空，构造没有手牌的情况")
	var round_before := empty_battle.round_number
	empty_battle.end_turn()
	assert(not empty_battle.is_discard_selectable(), "没有手牌时弃牌阶段应跳过，不停下来等选择")
	assert(empty_battle.round_number == round_before + 1,
		"跳过弃牌阶段后应推进到下一轮（实际第 %d 轮）" % empty_battle.round_number)

	# ---- 界面 ----
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null, "应有 scenes/InGame.tscn")
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	# 默认卡组是空的（决策 #95）：走界面的测试要先把一份完整卡组存进 RunSession
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	assert(session.save_deck_for_role(role, TEST_DECK.complete_deck()),
		"应能把完整卡组存进本次运行")
	screen.start_battle(role, PackedStringArray(["changyou", "huaihuai"]))
	await process_frame

	var ui_battle: Battle = screen.battle()
	assert(ui_battle.is_playable(), "界面战斗应从出牌阶段开始")
	var background := screen.get_node("Background") as TextureRect
	var card_piles := screen.get_node("HUD/CardPiles") as Control
	var hand_node := screen.get_node("HUD/HandArea")
	var discard_layer := screen.get_node_or_null("DiscardLayer") as Control
	assert(discard_layer != null, "应有弃牌阶段覆盖层（DiscardLayer）")
	assert(not discard_layer.visible, "出牌阶段不该显示弃牌界面")
	assert(background.modulate == Color.WHITE, "出牌阶段不该变暗")

	var end_turn_button := screen.get_node("HUD/HandArea/EndTurnButton") as TextureButton
	end_turn_button.pressed.emit()
	await process_frame
	assert(ui_battle.is_discard_selectable(), "点「回合结束」后应停在弃牌阶段")
	assert(discard_layer.visible, "弃牌阶段应显示提示与确认按钮")

	var prompt := discard_layer.get_node_or_null("Prompt") as Label
	assert(prompt != null and prompt.text == settings.discard_prompt_text, "应显示弃牌提示文案")
	assert(prompt.get_global_rect().get_center().y < VIEWPORT.y / 2.0, "提示应在屏幕中心偏上")
	var confirm := discard_layer.get_node_or_null("ConfirmButton") as TextureButton
	assert(confirm != null and confirm.visible, "应有确认按钮")
	# 确认按钮放在「回合结束」按钮附近（决策 #109）：水平居中对齐、在它正上方、两者不重叠，
	# 且不会压到手牌区 —— 弃牌阶段回合结束按钮是灰的，确认动作落在它上方那一块。
	var confirm_rect := confirm.get_global_rect()
	var end_turn_rect := end_turn_button.get_global_rect()
	assert(is_equal_approx(confirm_rect.get_center().x, end_turn_rect.get_center().x),
		"确认按钮应与「回合结束」水平居中对齐（%.1f vs %.1f）"
		% [confirm_rect.get_center().x, end_turn_rect.get_center().x])
	assert(confirm_rect.end.y <= end_turn_rect.position.y,
		"确认按钮应在「回合结束」上方且不重叠")
	assert(end_turn_rect.position.y - confirm_rect.end.y <= 64.0,
		"确认按钮应紧邻「回合结束」（间距 %.1f）" % (end_turn_rect.position.y - confirm_rect.end.y))
	# 手牌区容器本身铺满整屏，所以不能用它的矩形判断；用配置里的手牌区来判断。
	var hand_area := Rect2(settings.hand_area_rect.position, settings.hand_area_rect.size)
	assert(not confirm_rect.intersects(hand_area),
		"确认按钮不该压住手牌区（%s vs %s）" % [str(confirm_rect), str(hand_area)])

	# 变暗：场景压暗，抽牌 / 弃牌堆与手牌保持原样
	assert(background.modulate == settings.discard_dim_modulate, "弃牌阶段整个场景应变暗")
	assert(card_piles.modulate == Color.WHITE, "抽牌 / 弃牌堆在弃牌阶段仍是可交互 UI，不该变暗")
	var cards := _hand_cards(hand_node)
	assert(cards.size() == ui_battle.hand_size(), "手牌卡面数量应等于手牌张数")
	for card in cards:
		assert(card.modulate == Color.WHITE, "手牌在弃牌阶段不该变暗")
		var mark := _mark_of(card)
		assert(mark != null and not mark.visible, "刚进弃牌阶段不该有选中标记")

	# 变暗的部分仍可交互：悬浮敌人照旧显示血条
	var enemies_node := screen.get_node("Battlefield/Enemies") as Control
	var first_enemy := enemies_node.get_child(0) as Control
	var enemy_center := first_enemy.get_global_rect().get_center()
	assert(screen.enemy_at(enemy_center) == first_enemy, "变暗不该影响敌人吸附")
	screen._refresh_enemy_health_bar_visibility(enemy_center)
	assert((first_enemy.get_node("HealthBar") as Control).visible,
		"变暗后悬浮敌人仍应显示血条")

	# 左键单击选中 / 再次单击取消
	_click(cards[0])
	assert(_mark_of(cards[0]).visible, "左键单击应选中该卡并显示标记")
	assert(not _mark_of(cards[1]).visible, "只选中的那张才有标记")

	# 选中的牌半透明地横向排列在屏幕中心
	var selected_layer := discard_layer.get_node_or_null("SelectedCards") as Control
	assert(selected_layer != null, "应有屏幕中心的已选卡容器")
	var center_cards := _center_cards(selected_layer)
	assert(center_cards.size() == 1, "选一张就应显示一张中心卡（实际 %d）" % center_cards.size())
	var center_card := center_cards[0]
	assert(is_equal_approx(center_card.modulate.a, settings.discard_selected_card_opacity),
		"中心卡应采用配置的半透明度 %.2f" % settings.discard_selected_card_opacity)
	assert(_visual_rect(center_card).size.is_equal_approx(settings.discard_selected_card_size),
		"中心卡的显示尺寸应等于配置值")
	assert(_visual_rect(center_card).get_center().is_equal_approx(
		settings.discard_selected_card_rect.get_center()), "单张中心卡应在屏幕正中")

	# 两张时横向排列、不重叠、保持水平居中
	_click(cards[1])
	assert(_mark_of(cards[0]).visible and _mark_of(cards[1]).visible, "两张都应显示选中标记")
	center_cards = _center_cards(selected_layer)
	assert(center_cards.size() == 2, "选两张就应显示两张中心卡（实际 %d）" % center_cards.size())
	var first_rect := _visual_rect(center_cards[0])
	var second_rect := _visual_rect(center_cards[1])
	assert(is_equal_approx(first_rect.position.y, second_rect.position.y), "中心卡应横排（同一行）")
	assert(first_rect.end.x <= second_rect.position.x, "横排的中心卡不该互相压住")
	assert(is_equal_approx((first_rect.position.x + second_rect.end.x) / 2.0,
		settings.discard_selected_card_rect.get_center().x), "横排的中心卡应整体水平居中")

	# 点屏幕中心的卡牌取消选中
	_click(center_cards[0])
	center_cards = _center_cards(selected_layer)
	assert(center_cards.size() == 1, "点中心卡应取消选中一张（实际剩 %d）" % center_cards.size())
	assert(not _mark_of(cards[0]).visible, "被取消的那张手牌不该再有标记")
	assert(_mark_of(cards[1]).visible, "另一张的选中状态应保留")

	# 再选一张凑成两张后确认丢弃
	_click(cards[0])
	assert(_center_cards(selected_layer).size() == 2, "重新选中后应回到两张中心卡")
	var discard_before_ui: int = ui_battle.pile_sizes()["discard"]
	confirm.pressed.emit()
	await process_frame
	assert(not ui_battle.is_discard_selectable(), "确认后应离开弃牌阶段")
	assert(ui_battle.pile_sizes()["discard"] == discard_before_ui + 2,
		"确认后应丢掉选中的两张（弃牌堆应 +2，实际 %d）" % ui_battle.pile_sizes()["discard"])
	assert(ui_battle.hand_size() == role.draw_count, "下一轮抽牌阶段应把手牌补回抽牌数")
	assert(not discard_layer.visible, "离开弃牌阶段应隐藏弃牌界面")
	assert(_center_cards(selected_layer).is_empty(), "离开弃牌阶段应清空中心那排已选卡")
	assert(background.modulate == Color.WHITE, "离开弃牌阶段应恢复正常亮度")
	assert(card_piles.modulate == Color.WHITE, "牌堆亮度应保持原样")
	# 回归（决策 #101）：离开弃牌阶段后「回合结束」必须回到正常亮度、且仍可点。
	# 它自身也列在压暗目标里，若明暗靠零散赋值复位，按钮会停在弃牌阶段的灰上。
	assert(not end_turn_button.disabled, "新回合的出牌阶段「回合结束」应可点")
	assert(end_turn_button.modulate == Color.WHITE,
		"离开弃牌阶段后「回合结束」应恢复原亮度（实际 %s）"
		% str(end_turn_button.modulate))

	print("Discard phase smoke test passed.")
	quit()
