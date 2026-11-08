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

	var completed := []
	popup.event_completed.connect(func(event_id: String, stage_number: int,
			branch_id: String, option_id: String) -> void:
		completed.append([event_id, stage_number, branch_id, option_id]))
	popup.present_event(event, 4, 85, 100)
	assert(popup.visible)
	assert(popup.current_step() == EventPopup.Step.BRANCH)

	var content := popup.get_node(
		"DialogCenter/EventPanel/ContentMargin/EventContent") as VBoxContainer
	var branch_buttons := content.get_child(3) as HBoxContainer
	(branch_buttons.get_child(1) as Button).pressed.emit()
	assert(popup.current_step() == EventPopup.Step.OPTION)

	content = popup.get_node(
		"DialogCenter/EventPanel/ContentMargin/EventContent") as VBoxContainer
	var burn_option := content.get_child(2) as Button
	assert(burn_option.disabled, "污染加 15 将达到上限时应禁用赤尾引火")
	(content.get_child(5) as Button).pressed.emit()
	assert(popup.current_step() == EventPopup.Step.BRANCH,
		"确定效果前应允许返回分支选择")

	content = popup.get_node(
		"DialogCenter/EventPanel/ContentMargin/EventContent") as VBoxContainer
	(content.get_child(3).get_child(0) as Button).pressed.emit()
	content = popup.get_node(
		"DialogCenter/EventPanel/ContentMargin/EventContent") as VBoxContainer
	(content.get_child(2) as Button).pressed.emit()
	assert(popup.current_step() == EventPopup.Step.RESULT)
	var result_text := (content.get_child(4) as Label).text
	assert(result_text == popup.popup_settings.preview_notice_text
		and not result_text.contains("尚未接入战斗"),
		"结果页应说明效果会在继续后结算")
	(content.get_child(5) as Button).pressed.emit()
	assert(completed.size() == 1)
	assert(completed[0] == ["lushu", 4, "release", "white_head_sign"])

	popup.queue_free()
	await process_frame
	print("Event popup smoke test passed.")
	quit()
