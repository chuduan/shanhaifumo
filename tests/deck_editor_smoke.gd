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
	# 云岚的默认卡组是十张主动 + 被动「煞炁五劫」（决策 #255）：打开编辑器会预选它。
	assert(editor.selected_active_count() == 10,
		"默认十张主动卡应预选（实际 %d）" % editor.selected_active_count())
	assert(editor.selected_passive_card() != null, "默认被动卡应预选")
	var default_deck := editor.build_selected_deck()
	assert(default_deck != null and default_deck.total_count() == 10)
	# 后面「从 0 开始自己选」的流程需要一个空编辑器：先把默认预选全部取消。
	for entry in default_deck.entries:
		editor.toggle_card(entry.card)
	editor.toggle_card(default_deck.passive_card)
	assert(editor.selected_active_count() == 0, "取消后应一张都不选")
	assert(editor.selected_passive_card() == null, "取消后不该有被动卡")
	var settings := editor.deck_editor_settings
	assert(settings.cards.size() == 72)
	assert(settings.card_columns == 5, "卡面放大后卡组编辑应改为 5 列（决策 #288）")
	assert(settings.card_display_size == Vector2(242, 372),
		"卡组编辑单卡显示尺寸应为 242×372")
	assert(is_equal_approx(settings.card_scale, 1.0),
		"卡组编辑单卡应按 1.0 倍铺满显示尺寸")
	var grid_width := float(settings.card_columns) * settings.card_display_size.x \
		+ float(settings.card_columns - 1) * settings.card_gap
	assert(grid_width <= settings.viewport_rect.size.x,
		"5 列卡牌网格应落在 1300px 视口内（实际 %.1f）" % grid_width)
	var expected_descriptions := {
		"qi_body_origin_flow": "被动；玩家每持有4点炁减少1点受到的伤害，每持有5点炁增加1点造成的伤害。",
		"five_calamities_of_malignant_qi": "被动；每使用5点炁对随机敌人造成5点伤害。",
		"qi_spirit_wind_blade": "造成5点伤害，并施加一层流血；每注入1点炁伤害增加2，每注入3点炁增加一层流血。",
		"qi_circulating_through_dantian": "无效果；每注入3点炁下回合获得4点炁。",
		"breathing_technique": "获得1点炁，回复3点生命；每注入1点炁增加3点生命回复。",
		"neutralizing_force_unloading_power": "减少受到的20%伤害（向下取整）；每注入1点炁额外减少5%伤害。",
		"hand_thunder": "造成4点伤害；每注入1点炁伤害增加3。",
		"origin_flow_protection": "获得2点护盾；每注入1点炁增加4点护盾。",
		"calming_qi_focusing_spirit": "随机移除自身1层负面状态；每注入1点炁增加1层。",
		"qi_blade_formless": "造成3点伤害；每注入1点炁额外造成1次。",
		"cloud_dew_condense_qi": "获取2点临时炁；每注入1点炁额外获得2点临时炁。",
		"myriad_qi_return_to_origin": "本回合自身获得20%属性增强；每注入1点炁额外获得30%。",
		"qian": "阳·君临：本回合获得25%属性增幅；每注入1点阳，额外获得14%。阴·潜龙：本回合在怪物进攻回合结束后，对所有敌人造成相当于伤害总额22%的伤害；每注入1点阴，额外造成8%。阴阳·天行昭临：对所有敌人立即造成6%最大生命值伤害。削减所有敌人8%属性，持续三回合；除去原先1点阴和1点阳，每额外注入1点阴或阳，额外造成2%最大生命值伤害，额外削减敌人3%属性。",
		"kun": "阳·黄裳：获得8%减伤，持续3回合，且将本回合损失的生命值记录，视作存血；每注入1点阳，额外获得3%减伤。阴·养息：回复22%的存血，并清空存血条；每注入1点阴，额外恢复8%存血。阴阳·厚土承元：获得8%减伤，持续3回合，立即回复8%已损失生命值，并获得8%当前生命值的护盾（以此方式获得的护盾可跨回合保留）；除去原先1点阴和1点阳，每额外注入1点阴或阳，额外获得3%减伤，额外恢复3%已损失生命值，额外获得3%当前生命值的护盾。",
		"xun": "阳·罡风：减少目标3点生命值；每注入1点阳，额外减少2点生命值。阴·申命：下一张卡额外打出一次；每注入1点阴，下一张额外打出的卡会附带1点阴。阴阳·巽风逐影：生成一个风像残影，拥有相当于你9%最大生命值，它会优先受到怪物攻击，且可以复制打出你接下来的所有卡牌，但只有16%的效能；除去原先1点阴和1点阳，每额外注入1点阴或阳，额外获得2%最大生命值和4%效能。",
		"zhen": "阳·雷罚：对目标造成7点伤害；每注入1点阳，额外造成3点伤害。阴·雷鸣：本回合减少所有敌人8%伤害，减少32%将要生成的护盾；每注入1点阴，额外减少3%伤害，减少7%护盾。阴阳·惊雷启蛰：每当有敌人的状态、意图或属性发生改变时，造成相当于其3%最大生命值的伤害，持续1回合；除去原先1点阴和1点阳，每额外注入1点阴或阳，额外造成1%最大生命值伤害。",
		"kan": "阳·壁海：获得5点护盾；每注入1点阳，额外获得3点护盾。阴·水镜：获得 4 点护盾。你受到伤害时，对来源反弹等同于本次伤害的伤害，上限为你当前护盾值；每注入1点阴，额外获得2点护盾。阴阳·玄渊陷寂：目标立刻失去22%属性，且每回合结束额外永久失去4%属性，持续2回合；除去原先1点阴和1点阳，每额外注入1点阴或阳，立刻额外失去4%属性，每回合额外永久失去1%。",
		"li": "阳·燎原：对所有敌人造成3点伤害；每注入1点阳，额外造成1点伤害并附加1层灼烧。阴·灼魂：对目标造成4点伤害，并引爆目标身上的灼烧，每层灼烧额外造成1点伤害；每注入1点阴，额外造成1点伤害，且每层灼烧额外造成1点伤害。阴阳·离明焚曜：对所有敌人造成4点伤害，并施加3层灼烧；除去原先1点阴和1点阳，每额外注入1点阴或阳，额外造成1点伤害，并额外施加1层灼烧。",
		"gen": "阳·五岳：获得26%伤害减免，并获得5点护盾；每注入1点阳，额外获得4%伤害减免和1点护盾。阴·闭阙：减少目标26%伤害；每注入1点阴，额外减少4%，达到1点可让小怪眩晕1回合，达到3点可让精英怪眩晕1回合，达到4点可让BOSS眩晕1回合。阴阳·艮岳封关：获得16%伤害减免，和16%最大生命值护盾（此护盾可跨回合保留）；除去原先1点阴和1点阳，每额外注入1点阴或阳，额外获得4%伤害减免和4%最大生命值护盾。",
		"dui": "阳·幻泽：本回合根据目标意图夺取目标16%攻击或防御；每注入1点阳，额外夺取7%。阴·泽困：减少目标8%属性，持续3回合；每注入1点阴，额外减少3%。阴阳·泽韵凝和：随机消除2层自身的负面buff，每消除1层，回复5点生命值；除去原先1点阴和1点阳，每额外注入1点阴或阳，额外消除1层负面buff。",
		"yinyangwuji": "允许同时调用阴与阳。若只调用一种且与卡牌属性相合则增强20%卡牌效果，相反则额外返还50%另一种能量（向下取整）。",
		"daohewuxing": "若连续打出的两张卡牌存在相生关系，触发特殊效果；水生木：减少3点污染值；木生火：对随机目标造成4点伤害；火生土：获得4点护盾；土生金：获得4%伤害增幅，持续2回合；金生水：获得4%伤害减免，持续2回合。",
	}
	for card in settings.cards:
		# 新角色的卡不在旧卡面文案表里，跳过。
		if not expected_descriptions.has(card.card_id):
			continue
		assert(card.description == expected_descriptions[card.card_id],
			"卡牌简介应精确展示具体数值与注入说明：%s" % card.card_id)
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
		var expected_short := definition.description_short
		if expected_short.is_empty():
			expected_short = definition.description
		assert((card_view.get_node("Description") as RichTextLabel).get_parsed_text()
			== expected_short,
			"卡牌选择界面应显示每张卡的简化描述")
		assert(card_view.get_node("Frame").texture == role.card_frame_texture_for(definition.frame_state()),
			"卡牌选择界面应显示角色卡面")
		visible_card_index += 1
	var expected_visible := 0
	for card in settings.cards:
		if card.role_id == "yunlan":
			expected_visible += 1
	assert(visible_card_index == expected_visible,
		"卡牌选择界面应显示该角色卡池中的全部卡牌")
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
	assert(not editor.is_selection_complete(), "清空后没有被动卡，应视为未选完")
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

	# ---- 一念：确认被动卡才写入路线选择；取消不覆盖 ----
	var yinian: RoleDefinition
	var yinian_index := -1
	for index in role_settings.roles.size():
		if role_settings.roles[index].role_id == "yinian":
			yinian = role_settings.roles[index]
			yinian_index = index
	assert(yinian != null and yinian_index >= 0)
	session.clear_level()
	session.select_role(yinian)
	var yinian_role_screen := current_scene as Control
	yinian_role_screen.call("select_role", yinian_index)
	await process_frame
	assert(session.selected_passive_card(yinian) == null, "测试前不应有一念已确认被动卡")
	yinian_role_screen.call("_on_deck_edit_pressed")
	await process_frame
	editor = current_scene as DeckEditor
	assert(editor != null, "一念应能进入卡组编辑")
	var fati_passive := _card(settings, "yinian_passive_fati")
	var luocha_passive := _card(settings, "yinian_passive_luocha")
	assert(fati_passive != null and luocha_passive != null)
	assert(editor.toggle_card(fati_passive), "应能为神路线选择法天象地")
	assert(editor.is_selection_complete(), "一念选定被动卡后应可确认")
	assert(editor.confirm_selection(), "确认应保存一念卡组并返回")
	await process_frame
	assert(current_scene != null and current_scene.name == "RoleSelect")
	assert(session.selected_passive_card(yinian) == fati_passive,
		"点击确定后才应写入路线被动卡")
	assert(session.deck_for_role(yinian).passive_card == fati_passive,
		"保存的一念卡组应携带法天象地")
	assert(session.can_select_ultimate(yinian), "确认被动卡后应开放秘技选择")
	var yinian_returned := current_scene as Control
	yinian_returned.call("select_role", yinian_index)
	await process_frame
	yinian_returned.call("_on_deck_edit_pressed")
	await process_frame
	editor = current_scene as DeckEditor
	assert(editor != null)
	assert(editor.selected_passive_card() == fati_passive,
		"再次打开应读回已确认的被动卡")
	assert(editor.toggle_card(luocha_passive), "应能改选伏魔罗刹")
	assert(editor.selected_passive_card() == luocha_passive)
	assert(editor.cancel_selection(), "取消应返回角色选择界面")
	await process_frame
	assert(session.selected_passive_card(yinian) == fati_passive,
		"取消编辑不得改写已确认的路线被动卡")
	assert(session.deck_for_role(yinian).passive_card == fati_passive,
		"取消编辑不得覆盖已保存的一念卡组")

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
