extends SceneTree

## 设置浮层布局回归（决策 #302）：四个分页的内容面板都收在设置面板内，高度等于设计值，
## 不再被自动换行的提示标签顶开、向下溢出到面板底边之外。
## 运行：godot --headless --path . --script res://tests/settings_layout_smoke.gd

const SECTIONS := ["misc", "audio", "video", "save"]
## `_relayout()` 里内容面板的上下边距各 24px。
const CONTENT_MARGIN := 24.0


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "应有 SaveManager")
	saves.set_save_slots_override({
		"version": 1,
		"current": "save_1",
		"saves": [
			{"id": "save_1", "name": "存档1", "cleared_levels": [0, 1, 2, 3, 4]},
			{"id": "save_2", "name": "存档2", "cleared_levels": [0, 1]},
		],
	})
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var overlay := SettingsOverlay.new()
	layer.add_child(overlay)
	overlay.open()
	await process_frame
	await process_frame

	var panel := overlay.find_child("SettingsPanel", true, false) as Control
	var body := overlay.find_child("SettingsBody", true, false) as Control
	var content := overlay.find_child("ContentPanel", true, false) as Control
	assert(panel != null and body != null and content != null,
		"设置浮层应有 SettingsPanel / SettingsBody / ContentPanel")
	var panel_rect := panel.get_global_rect()
	var expected_height := body.size.y - CONTENT_MARGIN * 2.0
	for section in SECTIONS:
		overlay.call("_on_nav_pressed", section)
		await process_frame
		await process_frame
		var content_rect := content.get_global_rect()
		assert(panel_rect.grow(1.0).encloses(content_rect),
			"[%s] 内容面板应收在设置面板内（实际 %s，面板 %s）"
			% [section, content_rect, panel_rect])
		assert(absf(content_rect.size.y - expected_height) <= 1.0,
			"[%s] 内容面板高度应为 %.1f（实际 %.1f）"
			% [section, expected_height, content_rect.size.y])
		var page := overlay.find_child("ContentBox_" + section, true, false) as Control
		assert(page != null and page.get_global_rect().end.y <= panel_rect.end.y + 1.0,
			"[%s] 分页内容不应超出面板底边" % section)

	saves.set_save_slots_override(null)
	overlay.free()
	layer.free()
	print("settings_layout_smoke: test passed")
	quit()
