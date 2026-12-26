extends SceneTree

## 闯关解锁冒烟：初始只解锁第 0 关，通关后解锁下一关，地图按钮未解锁置灰。
## 运行：godot --headless --path . --script res://tests/level_unlock_smoke.gd
## 用 SaveManager 内存覆盖，不写玩家真实存档。

const MAP_SCENE := "res://scenes/MapScreen.tscn"

func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "项目应注册 SaveManager 单例")
	saves.set_save_slots_override(_document_with_cleared([]))

	var map_scene := load(MAP_SCENE) as PackedScene
	assert(map_scene != null)
	var map := map_scene.instantiate()
	root.add_child(map)
	current_scene = map
	await process_frame
	await process_frame

	var buttons := map.get_node_or_null("LevelButtons")
	assert(buttons != null)
	var level0 := buttons.get_node_or_null("Level0Button") as TextureButton
	var level1 := buttons.get_node_or_null("Level1Button") as TextureButton
	var level2 := buttons.get_node_or_null("Level2Button") as TextureButton
	assert(level0 != null and level1 != null and level2 != null)
	assert(not level0.disabled, "第 0 关初始应解锁")
	assert(level1.disabled, "第 1 关初始应锁定")
	assert(level1.tooltip_text.contains("通关上一关后解锁"),
		"锁定关卡应提示解锁条件（实际：%s）" % level1.tooltip_text)
	assert(level2.disabled, "第 2 关初始应锁定")

	assert(saves.mark_level_cleared(0))
	await process_frame
	buttons = map.get_node_or_null("LevelButtons")
	assert(not (buttons.get_node("Level0Button") as TextureButton).disabled)
	assert(not (buttons.get_node("Level1Button") as TextureButton).disabled,
		"通关第 0 关后第 1 关应解锁")
	assert((buttons.get_node("Level2Button") as TextureButton).disabled,
		"第 2 关仍需通关第 1 关才解锁")

	for level in [1, 2, 3]:
		assert(saves.mark_level_cleared(level))
		await process_frame
	buttons = map.get_node_or_null("LevelButtons")
	assert(not (buttons.get_node("Level4Button") as TextureButton).disabled,
		"通关第 3 关后第 4 关应解锁")

	# 海经第 5 关：未通关第 4 关前锁定。
	map.set("_current_map_index", 1)
	map.call("_set_map_content", 1)
	await process_frame
	buttons = map.get_node_or_null("LevelButtons")
	var level5 := buttons.get_node_or_null("Level5Button") as TextureButton
	assert(level5 != null)
	assert(level5.disabled, "未通关第 4 关时海经第 5 关应锁定")
	assert(saves.mark_level_cleared(4))
	await process_frame
	buttons = map.get_node_or_null("LevelButtons")
	level5 = buttons.get_node_or_null("Level5Button") as TextureButton
	assert(level5 != null and not level5.disabled,
		"通关第 4 关后第 5 关应解锁")
	assert(saves.save_progress_text(saves.get_current_save()) == "关卡6")
	assert(saves.mark_level_cleared(5))
	assert(saves.save_progress_text(saves.get_current_save()) == "已通关")

	saves.set_save_slots_override(null)
	map.queue_free()
	await process_frame
	print("Level unlock smoke test passed.")
	quit()


func _document_with_cleared(cleared: Array) -> Dictionary:
	return {
		"version": 1,
		"current": "save_1",
		"saves": [{"id": "save_1", "name": "存档1", "cleared_levels": cleared}],
	}
