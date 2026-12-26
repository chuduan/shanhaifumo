extends SceneTree

## 设置浮层越界检查：遍历每个分页里所有「树内可见」的 Control，
## 报告任何超出 SettingsPanel 矩形的节点（底部突出一块的元凶）。
## 运行：godot --headless --path . --script res://.plan-mode/settings_bounds_check.gd
## 期望输出最后一行：settings_bounds_ok=true

const SECTIONS := ["misc", "audio", "video", "save"]


func _initialize() -> void:
	call_deferred("_run")


func _two_save_document() -> Dictionary:
	return {
		"version": 1,
		"current": "save_1",
		"saves": [
			{"id": "save_1", "name": "存档1", "cleared_levels": [0, 1, 2, 3, 4]},
			{"id": "save_2", "name": "存档2", "cleared_levels": [0, 1]},
		],
	}


func _path(node: Node) -> String:
	var names: Array[String] = []
	var cursor: Node = node
	while cursor != null and cursor != root:
		names.push_front(cursor.name)
		cursor = cursor.get_parent()
	return "/".join(names)


func _visible_controls(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			var control := child as Control
			if control.is_visible_in_tree():
				out.push_back(control)
		_visible_controls(child, out)


func _run() -> void:
	var saves := root.get_node_or_null("SaveManager")
	if saves != null and saves.has_method("set_save_slots_override"):
		saves.set_save_slots_override(_two_save_document())
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var overlay := SettingsOverlay.new()
	layer.add_child(overlay)
	overlay.open()
	await process_frame
	await process_frame

	# 诊断：各页与提示标签的最小尺寸（排查是谁把内容面板顶开）。
	for key in overlay.call("_get_section_pages_keys") if overlay.has_method("_get_section_pages_keys") else ["misc", "audio", "video", "save"]:
		var page := overlay.find_child("ContentBox_" + key, true, false) as Control
		if page != null:
			print("PAGE %s visible=%s min=%s size=%s" % [key, page.is_visible_in_tree(), page.get_combined_minimum_size(), page.size])
	var hint := overlay.find_child("TutorialHint", true, false) as Label
	if hint != null:
		print("HINT visible=%s min=%s size=%s autowrap=%d" % [hint.is_visible_in_tree(), hint.get_combined_minimum_size(), hint.size, hint.autowrap_mode])
	var content_panel := overlay.find_child("ContentPanel", true, false) as Control
	print("CONTENT min=%s size=%s" % [content_panel.get_combined_minimum_size(), content_panel.size])

	var ok := true
	var panel := overlay.find_child("SettingsPanel", true, false) as Control
	var rect := panel.get_global_rect()
	for section in SECTIONS:
		overlay.call("_on_nav_pressed", section)
		await process_frame
		await process_frame
		var controls: Array[Control] = []
		_visible_controls(overlay, controls)
		for control in controls:
			if control == overlay or control.name == "SettingsDim":
				continue
			var control_rect := control.get_global_rect()
			if control_rect.size.x <= 0.0 and control_rect.size.y <= 0.0:
				continue
			if not rect.grow(1.0).encloses(control_rect):
				ok = false
				print("OUT  [%s] %s  rect=%s  panel=%s" % [section, _path(control), control_rect, rect])
	print("viewport=%s panel=%s" % [root.get_visible_rect().size, rect])
	print("settings_bounds_ok=%s" % str(ok))
	quit()
