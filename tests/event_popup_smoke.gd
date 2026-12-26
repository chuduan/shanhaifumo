extends SceneTree

const EVENT_POPUP_SCENE := "res://scenes/EventPopup.tscn"
const LUSHU_EVENT := "res://data/events/lushu.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var popup_scene := load(EVENT_POPUP_SCENE) as PackedScene
	var event := load(LUSHU_EVENT) as EventDefinition
	assert(popup_scene != null and event != null)
	var popup := popup_scene.instantiate() as EventPopup
	assert(popup != null)
	root.add_child(popup)
	await process_frame
	await process_frame

	var completed := []
	popup.event_completed.connect(func(event_id: String, stage_number: int,
			branch_id: String, option_id: String) -> void:
		completed.append([event_id, stage_number, branch_id, option_id]))
	popup.present_event(event, 4, 85, 100)
	await process_frame
	assert(popup.visible)
	assert(popup.current_step() == EventPopup.Step.BRANCH)

	# ---- 顶部信息条：当前污染值 +「卡组」按钮（决策 #306） ----
	var pollution_label := popup.get_node_or_null("PollutionLabel") as Label
	assert(pollution_label != null, "奇遇界面应显示当前污染值")
	assert(pollution_label.text == "污染值 85 / 100",
		"污染值文本应正确（实际 %s）" % pollution_label.text)
	assert(pollution_label.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"污染值标签不应挡住点击")
	var deck_button := popup.get_node_or_null("DeckButton") as Button
	assert(deck_button != null and deck_button.visible, "奇遇界面应有「卡组」按钮")
	assert(deck_button.text == "卡组", "卡组按钮文案应为「卡组」")
	var deck_requests := []
	popup.deck_view_requested.connect(func() -> void: deck_requests.append(true))
	deck_button.pressed.emit()
	await process_frame
	assert(deck_requests.size() == 1, "点击卡组按钮应发出 deck_view_requested")

	var background := popup.get_node("Background") as TextureRect
	assert(background != null, "奇遇界面应有一层整屏底图")
	assert(background.size == popup.size,
		"底图必须铺满整屏，不能为 UI 预留空间")
	assert(background.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED,
		"底图应等比覆盖整屏")
	var bottom_shade := popup.get_node("BottomShade") as TextureRect
	assert(bottom_shade != null and bottom_shade.size == popup.size,
		"底部渐变遮罩应覆盖整屏，只在下方压暗")
	assert(not popup.get_node("BackgroundFill").visible,
		"鹿蜀已接入正式底图，不应再显示深色兜底")
	assert(background.texture != null, "鹿蜀应接入了固定的全屏底图")

	var stack := popup.get_node("ContentMargin/ContentStack") as VBoxContainer
	assert(stack != null)
	assert((stack.get_node("TitleLabel") as Label).text == "鹿蜀")
	var description := stack.get_node_or_null("DescriptionLabel") as Label
	assert(description != null and description.text.contains("白首赤尾"),
		"事件描述应悬浮显示在标题下方")

	var option_list := stack.get_node("OptionList") as VBoxContainer
	assert(option_list.get_child_count() == 2, "放走 / 吃掉 两个分支卡片")
	assert((option_list.get_child(1) as Button).custom_minimum_size.y >= 80.0,
		"分支卡片应为横向悬浮卡片")
	(option_list.get_child(1) as Button).pressed.emit()
	await process_frame
	assert(popup.current_step() == EventPopup.Step.OPTION)

	stack = popup.get_node("ContentMargin/ContentStack") as VBoxContainer
	option_list = stack.get_node("OptionList") as VBoxContainer
	assert(option_list.get_child_count() == 3)
	var burn_card := option_list.get_child(0) as Button
	assert(burn_card.disabled, "污染加 15 将达到上限时应禁用赤尾引火")
	var burn_detail := burn_card.get_node("CardContent/CardDetail") as Label
	assert(burn_detail.text.contains("污染 +15"),
		"选项卡片应保留效果说明与污染代价")
	var back_button := popup.get_node("BackButton") as Button
	assert(back_button.visible, "选项页应显示返回按钮")
	back_button.pressed.emit()
	await process_frame
	assert(popup.current_step() == EventPopup.Step.BRANCH,
		"确定效果前应允许返回分支选择")
	assert(not back_button.visible, "分支页不应显示返回按钮")

	stack = popup.get_node("ContentMargin/ContentStack") as VBoxContainer
	option_list = stack.get_node("OptionList") as VBoxContainer
	(option_list.get_child(0) as Button).pressed.emit()
	await process_frame
	stack = popup.get_node("ContentMargin/ContentStack") as VBoxContainer
	option_list = stack.get_node("OptionList") as VBoxContainer
	(option_list.get_child(0) as Button).pressed.emit()
	await process_frame
	assert(popup.current_step() == EventPopup.Step.RESULT)

	stack = popup.get_node("ContentMargin/ContentStack") as VBoxContainer
	assert((stack.get_node("TitleLabel") as Label).text == "白首祥兆")
	assert(stack.get_node_or_null("ResultDetailLabel") != null,
		"结果页应显示所选效果说明")
	var result_text := (stack.get_node("ResultNotice") as Label).text
	assert(result_text == popup.popup_settings.preview_notice_text
		and not result_text.contains("尚未接入战斗"),
		"结果页应说明效果会在继续后结算")
	var continue_button := (stack.get_node("OptionList") as VBoxContainer) \
		.get_node("ContinueButton") as Button
	continue_button.pressed.emit()
	assert(completed.size() == 1)
	assert(completed[0] == ["lushu", 4, "release", "white_head_sign"])

	popup.queue_free()
	await process_frame
	print("Event popup smoke test passed.")
	quit()