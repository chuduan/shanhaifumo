extends SceneTree

const ROLE_SELECT_SCENE := "res://scenes/RoleSelect.tscn"
const DECK_EDITOR_SCENE := "res://scenes/DeckEditor.tscn"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role_settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	assert(role_settings != null)
	var role := role_settings.roles[0]
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null)
	session.clear_level()
	session.select_role(role)

	var role_scene := load(ROLE_SELECT_SCENE) as PackedScene
	assert(role_scene != null)
	var role_screen := role_scene.instantiate() as Control
	root.add_child(role_screen)
	current_scene = role_screen
	await process_frame
	role_screen.call("_on_deck_edit_pressed")
	await process_frame

	var editor := current_scene as DeckEditor
	assert(editor != null, "角色选择界面的卡组编辑按钮应打开编辑场景")
	assert(editor.get_node("Panel").size != editor.size, "编辑面板不能覆盖整个屏幕")
	assert(editor.selected_active_count() == 0,
		"默认卡组是空的（决策 #95），打开编辑界面时一张都不该预选")
	assert(editor.selected_passive_card() == null, "默认不该预选被动卡")
	var settings := editor.deck_editor_settings
	assert(settings.cards.size() == 12)
	var expected_descriptions := {
		"qi_body_origin_flow": "每持有4点炁，受到伤害减少1点；每持有5点炁，造成伤害增加1点。",
		"five_calamities_of_malignant_qi": "每累计消耗5点炁，对随机敌人造成5点伤害。",
		"qi_spirit_wind_blade":
			"造成5点伤害，每注入1点炁增加2点；施加1层流血，持续1个敌人回合（回合结束造成2点伤害），每注入3点炁额外增加1层。",
		"qi_circulating_through_dantian":
			"每注入3点炁，下个玩家回合开始获得4点炁；延迟炁状态持续至该回合开始（1回合）。",
		"breathing_technique": "获得1点炁并降低3点污染；每注入1点炁额外降低3点污染。",
		"neutralizing_force_unloading_power":
			"减少受到的20%伤害；每注入1点炁额外减少5%，最高100%，持续1回合（至下个玩家回合开始）。",
		"hand_thunder": "造成4点伤害；每注入1点炁增加3点伤害。",
		"origin_flow_protection": "获得2点护盾；每注入1点炁增加4点，持续至下回合开始。",
		"calming_qi_focusing_spirit":
			"随机移除1层劳役、1回合虚弱或1层流血；每注入1点炁额外随机移除1层负面状态。",
		"qi_blade_formless": "每段造成3点伤害，基础1段；每注入1点炁增加1段。",
		"cloud_dew_condense_qi": "获得2点临时炁；每注入1点炁额外获得2点，回合结束时清除。",
		"myriad_qi_return_to_origin":
			"伤害与护盾效果提升20%；每注入1点炁额外提升30%，持续1回合（至下个玩家回合开始），增幅向下取整。",
	}
	for card in settings.cards:
		assert(card.description == expected_descriptions[card.card_id],
			"卡牌简介应明确展示基础数值与注炁增益：%s" % card.card_id)
	var card_content := editor.get_node("CardViewport/CardContent")
	var visible_card_index := 0
	for child in card_content.get_children():
		if not child is TextureButton:
			continue
		assert(visible_card_index < settings.cards.size())
		var definition: CardDefinition = settings.cards[visible_card_index]
		var card_view := child.get_node_or_null("Card") as CardView
		assert(card_view != null, "卡组编辑中的每张卡都应使用 CardView")
		assert(card_view.get_node("Title").text == definition.display_name,
			"卡牌选择界面应显示每张卡的名称")
		assert(card_view.get_node("Description").text == definition.description,
			"卡牌选择界面应显示每张卡的描述")
		assert(card_view.get_node("Illustration").texture == definition.illustration_texture,
			"卡牌选择界面应显示卡牌资源配置的插画")
		assert(card_view.get_node("Frame").texture == role.card_frame_texture,
			"卡牌选择界面应显示角色卡框")
		visible_card_index += 1
	assert(visible_card_index == settings.cards.size(),
		"卡牌选择界面应显示卡池中的全部卡牌")
	assert(editor.get_node("ScrollTrack/ScrollThumb") != null)
	assert(settings.scroll_thumb_normal_texture != settings.scroll_thumb_hover_texture)
	assert(settings.scroll_thumb_hover_texture != settings.scroll_thumb_pressed_texture)
	assert(editor.get_node("ConfirmButton").position.y < editor.get_node("CancelButton").position.y)
	editor.scroll_to_offset(9999.0)
	assert(editor.get_scroll_offset() > 0.0, "卡牌内容超出视口时滚动条应可滚动")

	var origin := _card(settings, "qi_body_origin_flow")
	var calamities := _card(settings, "five_calamities_of_malignant_qi")
	var wind_blade := _card(settings, "qi_spirit_wind_blade")
	var confirm_button := editor.get_node("ConfirmButton") as Button
	assert(not editor.is_selection_complete(), "默认卡组没有被动卡，应视为未选完")
	assert(confirm_button.disabled, "数量不足时「确定」应变灰不可点")
	assert(confirm_button.modulate == settings.confirm_disabled_modulate,
		"数量不足时「确定」应套用配置的灰色")
	assert(not editor.confirm_selection(), "数量不足时不该能确认")
	await process_frame
	assert(current_scene is DeckEditor, "数量不足时确认不该离开卡组编辑界面")

	assert(editor.toggle_card(origin))
	assert(editor.selected_passive_card() == origin)
	assert(editor.selected_passive_count() == 1)
	assert(editor.toggle_card(calamities))
	assert(editor.selected_passive_card() == calamities, "选择新被动卡应自动替换旧卡")
	assert(editor.selected_passive_count() == 1, "被动卡始终只占 1 张")
	assert(editor.toggle_card(calamities))
	assert(editor.selected_passive_card() == null, "再次选择被动卡应取消选择")
	assert(not editor.is_selection_complete(), "被动卡为空时不该算选完")
	assert(confirm_button.disabled, "被动卡为空时「确定」应保持灰色")

	# 非被动卡：从 0 开始自己选，凑满 10 种才亮
	assert(editor.selected_active_count() == 0)
	assert(editor.toggle_card(wind_blade))
	assert(editor.toggle_card(wind_blade), "非被动卡再次点击应取消选择")
	assert(editor.toggle_card(wind_blade))
	var active_ids := [
		"qi_spirit_wind_blade", "qi_circulating_through_dantian", "breathing_technique",
		"neutralizing_force_unloading_power", "hand_thunder", "origin_flow_protection",
		"calming_qi_focusing_spirit", "qi_blade_formless", "cloud_dew_condense_qi",
		"myriad_qi_return_to_origin",
	]
	for card_id in active_ids:
		var card := _card(settings, card_id)
		if editor.is_card_selected(card):
			continue
		assert(editor.toggle_card(card), "非被动卡未到上限时应能继续选：%s" % card_id)
	assert(editor.selected_active_count() == settings.target_active_card_count,
		"非被动卡应正好选满 %d 种（实际 %d）" % [
			settings.target_active_card_count, editor.selected_active_count()])
	assert(not editor.is_selection_complete(), "还缺被动卡，不该算选完")
	assert(confirm_button.disabled, "被动卡未选时「确定」仍应是灰色")

	assert(editor.toggle_card(origin))
	assert(editor.selected_passive_count() == 1)
	assert(editor.is_selection_complete(), "被动卡 1 张 + 非被动卡 10 种才算选完")
	assert(not confirm_button.disabled, "数量满足后「确定」应可点")
	assert(confirm_button.modulate == Color.WHITE, "数量满足后「确定」应恢复正常颜色")

	var deck := editor.build_selected_deck()
	assert(deck != null and deck.total_count() == 10, "卡组应正好 10 张")
	assert(deck.passive_card == origin)
	assert(deck.entries.size() == 10, "不应把被动卡放入战斗牌堆")
	for entry in deck.entries:
		assert(entry.count == 1, "每张非被动卡只放 1 份（不再用掌心雷补齐）")
		assert(not entry.card.is_passive, "被动卡不该进牌堆")

	# 数量不对立刻变灰
	assert(editor.toggle_card(wind_blade))
	assert(not editor.is_selection_complete())
	assert(confirm_button.disabled, "少选一张后「确定」应立即变灰")
	assert(editor.toggle_card(wind_blade))
	assert(editor.is_selection_complete() and not confirm_button.disabled)

	assert(editor.confirm_selection(), "确认应保存并返回角色选择界面")
	await process_frame
	assert(current_scene != null and current_scene.name == "RoleSelect")
	var saved_deck := session.deck_for_role(role)
	assert(saved_deck != role.deck and saved_deck.passive_card == origin)
	assert(saved_deck.total_count() == 10)
	assert(saved_deck.entries.size() == 10)

	var returned_role_screen := current_scene as Control
	returned_role_screen.call("_on_deck_edit_pressed")
	await process_frame
	editor = current_scene as DeckEditor
	assert(editor != null)
	assert(editor.toggle_card(wind_blade))
	assert(editor.cancel_selection(), "取消应返回角色选择界面")
	await process_frame
	assert(current_scene != null and current_scene.name == "RoleSelect")
	assert(session.deck_for_role(role) == saved_deck, "取消不能覆盖已保存卡组")

	current_scene.queue_free()
	await process_frame
	session.clear_level()
	print("Deck editor smoke test passed.")
	quit()


func _card(settings: DeckEditorSettings, card_id: String) -> CardDefinition:
	for card in settings.cards:
		if card != null and card.card_id == card_id:
			return card
	assert(false, "缺少卡牌资源：%s" % card_id)
	return null
