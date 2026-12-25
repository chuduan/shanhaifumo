extends SceneTree

## 新手教程**场景级**流程测试：把 InGame 真的开起来，验证
## 提示层出现 / 能逐条推进 / 固定牌序生效 / 教程内死亡复活 / 播完记下「已看过」。
## 运行：godot --headless --script res://tests/tutorial_flow_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const MAP_SETTINGS := "res://data/map_settings.tres"
const TUTORIAL_SETTINGS := "res://data/tutorial_settings.tres"
const VIEWPORT := Vector2(1920, 1080)


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(TUTORIAL_SETTINGS) as TutorialSettings
	assert(settings != null, "应有 data/tutorial_settings.tres")
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "项目应注册 SaveManager 单例")

	# 「教程已看过」决定是否进教程模式：用**内存覆盖**置 false（决策 #244：
	# 绝不写玩家的真实存档），测完清掉覆盖。
	saves.set_tutorial_seen(false)

	# ---- 选中山经第 0 关与云岚：选中关卡会顺带判定教程模式 ----
	var level := _tutorial_level(settings.tutorial_level_number)
	assert(level != null, "地图里应有第 0 关")
	session.select_level(_map_id_of(level), level)
	var yunlan := _role("yunlan")
	assert(yunlan != null, "角色列表里应有云岚")
	session.select_role(yunlan)
	assert(session.tutorial_mode, "第 0 关且没看过教程时应进入教程模式")
	assert(session.is_deck_ready(yunlan), "教程模式不该要求先编辑卡组")

	# ---- 开场景：战斗自动开始，教程提示层应出现 ----
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null, "应有 scenes/InGame.tscn")
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	for _frame in 4:
		await process_frame

	var battle := screen.get("_battle") as Battle
	assert(battle != null, "场景里应有 Battle")
	assert(battle.force_ordered_draw, "教程第 1 小关应走有序抽牌（固定牌序）")

	# 固定牌序：手牌就是教程卡组的前 N 张
	var deck := settings.deck_for_role("yunlan")
	assert(deck != null, "云岚应有教程卡组")
	var expected := deck.expand()
	var hand := battle.piles.hand.get_cards()
	assert(not hand.is_empty(), "开局应有手牌")
	for index in hand.size():
		assert(hand[index].card_id == expected[index].card_id,
			"固定牌序：第 %d 张应是 %s（实际 %s）" % [
				index + 1, expected[index].card_id, hand[index].card_id])

	var overlay := screen.get_node_or_null("TutorialOverlay") as TutorialOverlay
	assert(overlay != null, "教程模式应建出提示层")
	assert(overlay.is_visible_in_tree(), "第 1 小关开打后应立刻显示提示")
	var text_label := overlay.get_node_or_null("Bubble/Margin/Column/Text") as Label
	assert(text_label != null, "提示层应有文字")
	assert(text_label.text == settings.steps_for_stage(1)[0].text, "第一条应是第 1 小关的第一条提示")
	assert(text_label.get_theme_color("font_color") == settings.ink_color,
		"正文应实际使用配置里的深墨色")
	assert(text_label.get_theme_constant("outline_size") == 0,
		"浅宣纸正文不应再使用粗黑描边")
	assert(overlay.find_child("Divider", true, false) != null, "提示气泡应有细分隔线")
	var bubble_panel := overlay.get_node_or_null("Bubble") as PanelContainer
	assert(bubble_panel != null, "提示层应有气泡面板")
	var bubble_style := bubble_panel.get_theme_stylebox("panel") as StyleBoxFlat
	assert(bubble_style != null and bubble_style.bg_color == settings.paper_color,
		"气泡应实际使用配置里的浅宣纸底")
	assert(bubble_style.border_color == settings.border_color
		and bubble_style.border_width_left == settings.panel_border_width,
		"气泡应实际使用配置里的细墨线")
	assert(overlay.bubble_title() == "关卡 · 五个小关",
		"第一条的标题应是「关卡 · 五个小关」（实际 %s）" % overlay.bubble_title())
	# 第一条锚定敌群，必须框出真实部件（不是整屏压暗、也不是空框）
	var first_boxes := overlay.highlight_rects()
	assert(not first_boxes.is_empty(), "第一条提示应框住敌群区域")
	for box in first_boxes:
		assert(box.has_area(), "高亮框不该是空矩形：%s" % box)
		assert(box.position.x >= 0.0 and box.position.y >= 0.0, "高亮框不该出屏：%s" % box)
		assert(box.end.x <= VIEWPORT.x and box.end.y <= VIEWPORT.y, "高亮框不该出屏：%s" % box)

	# ---- 气泡不许跑到屏幕外（用户报过「文字到屏幕外」）----
	for _frame in 3:
		await process_frame
	var bubble := overlay.bubble_rect()
	_assert_inside_viewport(bubble, "第一条气泡")
	_assert_inside_viewport(text_label.get_global_rect(), "第一条正文")
	assert(bubble.size.x <= settings.bubble_max_width + 1.0,
		"气泡不应超过配置的最大宽度：%s" % bubble)

	# ---- 逐条推进：点「下一步」直到全部播完 ----
	var next_button := overlay.get_node_or_null("Bubble/Margin/Column/Buttons/NextButton") as Button
	assert(next_button != null, "提示气泡应有「下一步」")
	assert(next_button.text == settings.next_button_text, "下一步按钮应实际读取配置文案")
	_assert_button_states(next_button)
	var expected_total := settings.steps_for_stage(1).size() \
		+ settings.steps_for_role("yunlan").size()
	var steps: Array = screen.get("_tutorial_steps")
	var hand_slot_size: Vector2 = screen.get("in_game_settings").hand_slot_size
	var guard := 0
	var presses := 0
	var steps_without_box := 0
	var checked_hand_box := false
	var checked_hand_row := false
	while overlay.visible and guard < expected_total * 3 + 8:
		guard += 1
		# 每条都等容器完成一次布局，再检查气泡与正文，不能只查第一条。
		await process_frame
		_assert_inside_viewport(overlay.bubble_rect(), "教程步骤 %d 的气泡" % guard)
		_assert_inside_viewport(text_label.get_global_rect(), "教程步骤 %d 的正文" % guard)
		# 除「场上浮着的炁」（还没提炁时框不出来）外，每条都要框住具体部件。
		var title := overlay.bubble_title()
		var boxes := overlay.highlight_rects()
		if boxes.is_empty():
			steps_without_box += 1
			assert(title.contains("浮出来的炁"),
				"「%s」应当框住具体部件，但一个框都没有" % title)
		elif title.contains("点一张手牌"):
			# 手牌卡是 0.8 倍缩放：框必须贴合视觉上的 193.6×297.6，而不是未缩放的 242×372。
			checked_hand_box = true
			assert(absf(boxes[0].size.x - hand_slot_size.x) <= 2.0
					and absf(boxes[0].size.y - hand_slot_size.y) <= 2.0,
				"手牌框应贴合缩放后的卡面 %s（实际 %s）" % [hand_slot_size, boxes[0].size])
		elif title.contains("云岚 · 手牌"):
			# `hand` 是分组容器：必须只框手牌本身，不能把能量圆/秘技/回合结束一起框进来，
			# 更不能退化成整屏（那样压暗会"消失"）。
			checked_hand_row = true
			var box: Rect2 = boxes[0]
			assert(box.size.x <= VIEWPORT.x * 0.75,
				"手牌行的框不该接近整屏宽（实际 %s）" % box.size)
			assert(box.size.y <= VIEWPORT.y * 0.45,
				"手牌行的框不该接近整屏高（实际 %s）" % box.size)
		if next_button.visible:
			next_button.pressed.emit()
			presses += 1
		else:
			# 等动作的步骤没有按钮：替玩家「做出那个动作」。
			var step_index: int = screen.get("_tutorial_step_index")
			assert(step_index < steps.size(), "等待动作的步骤下标越界")
			var step := steps[step_index] as TutorialStep
			assert(step != null, "等待动作的步骤应存在")
			screen.call("_mark_tutorial_condition", step.condition)
		await process_frame
	assert(not overlay.visible, "播完所有提示后应收起提示层")
	assert(presses == expected_total,
		"应正好播完 %d 条提示（实际点了 %d 次「下一步」）" % [expected_total, presses])
	assert(steps_without_box <= 1,
		"最多只允许「浮出来的炁」那条没有框（实际 %d 条没框）" % steps_without_box)
	assert(checked_hand_box, "流程里应出现过「点一张手牌」并检查过它的框")
	assert(checked_hand_row, "流程里应出现过「云岚 · 手牌」并检查过整行的框")
	assert(saves.is_tutorial_seen(), "提示播完后应记下「教程已看过」")

	# ---- 关卡介绍按阶段分发：第 3 小关会单独再弹一条「精英」----
	screen.call("_play_tutorial_stage", 3)
	for _frame in 3:
		await process_frame
	assert(overlay.is_visible_in_tree(), "第 3 小关应再弹一次提示")
	assert(overlay.bubble_title() == "小关 · 精英",
		"第 3 小关的标题应是「小关 · 精英」（实际 %s）" % overlay.bubble_title())
	var elite_bubble := overlay.bubble_rect()
	_assert_inside_viewport(elite_bubble, "精英提示气泡")
	_assert_inside_viewport(text_label.get_global_rect(), "精英提示正文")
	screen.call("_tutorial_cancel_stage")
	assert(not overlay.visible, "收起后提示层应隐藏")

	# ---- 教程内死亡：清空污染复活，并弹一句嘲讽 ----
	assert(battle.defeat_interceptor.is_valid(), "教程里应挂上死亡拦截器")
	battle.pollution = battle.pollution_max
	var ended := battle._check_combat_end()
	assert(not ended, "教程内第 1 次死亡应复活而不是结束")
	assert(battle.pollution == 0, "复活应清空污染（实际 %d）" % battle.pollution)
	assert(battle.phase != Battle.Phase.FINISHED, "复活后战斗应继续")
	var popup := screen.get_node_or_null("TutorialPopup")
	assert(popup != null and popup.visible, "复活后应弹出嘲讽文案")
	var popup_panel := popup.get_node_or_null("Panel") as Panel
	assert(popup_panel != null, "死亡弹窗应保留 Panel 节点")
	_assert_inside_viewport(popup_panel.get_global_rect(), "死亡弹窗")
	var popup_style := popup_panel.get_theme_stylebox("panel") as StyleBoxFlat
	assert(popup_style != null and popup_style.bg_color == settings.death_paper_color,
		"死亡弹窗应实际使用配置里的浅宣纸底")
	var popup_text := popup.get_node_or_null("Panel/Column/Text") as Label
	assert(popup_text != null and popup_text.get_theme_color("font_color") == settings.death_ink_color,
		"死亡弹窗正文应实际使用配置里的深墨色")
	assert(popup_text.get_theme_constant("outline_size") == 0, "死亡弹窗正文不应使用粗黑描边")
	var continue_button := popup.get_node_or_null("Panel/Column/Buttons/ContinueButton") as Button
	assert(continue_button != null and continue_button.text == settings.continue_button_text,
		"继续按钮应实际读取配置文案")
	_assert_button_states(continue_button)

	# ---- 收尾：清掉内存覆盖（存档没被改过），退出 ----
	saves.set_tutorial_seen(null)
	print("Tutorial flow smoke test passed.")
	quit()


func _assert_inside_viewport(rect: Rect2, label: String) -> void:
	assert(rect.size.x > 0.0 and rect.size.y > 0.0, "%s必须有尺寸：%s" % [label, rect])
	assert(rect.position.x >= 0.0 and rect.position.y >= 0.0,
		"%s左上角不该出屏：%s" % [label, rect])
	assert(rect.end.x <= VIEWPORT.x and rect.end.y <= VIEWPORT.y,
		"%s右下角不该出屏：%s" % [label, rect])


func _assert_button_states(button: Button) -> void:
	var normal := button.get_theme_stylebox("normal") as StyleBoxFlat
	var hover := button.get_theme_stylebox("hover") as StyleBoxFlat
	var pressed := button.get_theme_stylebox("pressed") as StyleBoxFlat
	assert(normal != null and hover != null and pressed != null,
		"%s 应配置 normal / hover / pressed 三态" % button.name)
	assert(normal.bg_color != hover.bg_color and normal.bg_color != pressed.bg_color
		and hover.bg_color != pressed.bg_color, "%s 的三态应有可区分的反馈" % button.name)


## 地图配置里 level_number == number 的关卡。
func _tutorial_level(number: int) -> LevelButtonDefinition:
	var maps := load(MAP_SETTINGS) as MapSettings
	assert(maps != null, "应有 data/map_settings.tres")
	for map in maps.maps:
		if map == null:
			continue
		for level in map.level_buttons:
			if level != null and level.level_number == number:
				return level
	return null


## 关卡所属地图的 id（`select_level` 需要）。
func _map_id_of(level: LevelButtonDefinition) -> String:
	var maps := load(MAP_SETTINGS) as MapSettings
	for map in maps.maps:
		if map == null:
			continue
		if map.level_buttons.has(level):
			return map.map_id
	return ""


func _role(role_id: String) -> RoleDefinition:
	var settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	assert(settings != null, "应有 data/role_select_settings.tres")
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	return null