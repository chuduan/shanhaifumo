extends SceneTree

## 角色选择界面新手教程冒烟（决策 #306）：
## 教程模式 + 未看过 → 自动弹出步骤，覆盖所有按钮；推进完关闭并记「已看过」；
## 已看过 / 非教程模式不再弹。
## 运行：godot --headless --script res://tests/role_select_tutorial_smoke.gd

const ROLE_SELECT_SCENE := "res://scenes/RoleSelect.tscn"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load("res://data/tutorial_settings.tres") as TutorialSettings
	assert(settings != null, "应能加载教程配置")
	assert(settings.role_select_steps.size() >= 6,
		"角色选择教程步骤应覆盖各按钮（实际 %d 步）" % settings.role_select_steps.size())
	var steps := settings.role_select_steps
	var anchors := []
	for step in steps:
		assert(not step.title.is_empty() and not step.text.is_empty(), "教程步骤应有标题与说明")
		anchors.append(step.anchor)
	# 所有按钮都要有对应步骤：返回 / 左右切换 / 卡组编辑 / 秘技 / 开始战斗 / 角色方框 / 信息面板。
	for required in ["back", "prev", "next", "deck_edit", "ultimate", "start", "slots", "description"]:
		var found := false
		for anchor in anchors:
			for part in String(anchor).split("|", false):
				if part.strip_edges() == required:
					found = true
		assert(found, "角色选择教程应覆盖锚点 %s（实际 %s）" % [required, str(anchors)])

	var session := root.get_node_or_null("RunSession") as GameSession
	var saves := root.get_node_or_null("SaveManager")
	assert(session != null and saves != null, "应有 RunSession 与 SaveManager 单例")
	saves.set_role_select_tutorial_seen(false)
	session.tutorial_mode = true

	var scene := load(ROLE_SELECT_SCENE) as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame

	# 教程模式 + 未看过 → 弹出，且显示第 1 步。
	assert(screen.has_method("is_role_select_tutorial_showing"), "应提供教程显示状态查询")
	assert(screen.call("is_role_select_tutorial_showing"), "教程模式首次进入应显示教程")
	var overlay := screen.get_node_or_null("TutorialOverlay") as TutorialOverlay
	assert(overlay != null, "应创建 TutorialOverlay")
	assert(overlay.visible, "教程层应可见")
	var first_step: TutorialStep = screen.call("current_role_select_tutorial_step")
	assert(first_step == steps[0], "初始应显示第 1 步")
	# 每一步的锚点都能解析出非空矩形（按钮实际存在）。
	for index in steps.size():
		var step: TutorialStep = steps[index]
		var rects: Array = screen.call("_role_select_anchor_rects", step.anchor)
		assert(not rects.is_empty(), "步骤「%s」的锚点 %s 应能解析出控件（实际 %s）"
			% [step.step_id, step.anchor, str(rects)])
		if index + 1 < steps.size():
			assert(overlay.advance_requested.has_connections(), "教程层应连接推进信号")
			overlay.advance_requested.emit()
			await process_frame
			assert(screen.call("current_role_select_tutorial_step") == steps[index + 1],
				"推进后应进入下一步（%s）" % steps[index + 1].step_id)
	# 最后一步推进 → 关闭并记「已看过」。
	overlay.advance_requested.emit()
	await process_frame
	await process_frame
	assert(not screen.call("is_role_select_tutorial_showing"), "走完后教程层应关闭")
	assert(saves.is_role_select_tutorial_seen(), "走完后应记「已看过」")
	assert(screen.get_node_or_null("TutorialOverlay") == null,
		"关闭后教程层节点应被释放")
	screen.queue_free()
	await process_frame

	# 已看过 → 不再弹。
	var seen_screen := scene.instantiate() as Control
	root.add_child(seen_screen)
	await process_frame
	await process_frame
	assert(not seen_screen.call("is_role_select_tutorial_showing"),
		"已看过时不应再弹角色选择教程")
	assert(seen_screen.get_node_or_null("TutorialOverlay") == null)
	seen_screen.queue_free()
	await process_frame

	# 非教程模式 → 即使未看过也不弹。
	saves.set_role_select_tutorial_seen(false)
	session.tutorial_mode = false
	var normal_screen := scene.instantiate() as Control
	root.add_child(normal_screen)
	await process_frame
	await process_frame
	assert(not normal_screen.call("is_role_select_tutorial_showing"),
		"非教程模式不应弹角色选择教程")
	normal_screen.queue_free()
	await process_frame

	# 恢复内存覆盖，不污染真实存档。
	saves.set_role_select_tutorial_seen(null)
	session.tutorial_mode = false
	print("role_select_tutorial_smoke: test passed")
	quit()
