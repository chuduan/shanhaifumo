extends SceneTree

## 多存档冒烟：新建 / 选择 / 重命名 / 删除 / 删空重建 / 持久化 / 设置面板交互。
## 运行：godot --headless --path . --script res://tests/save_slots_smoke.gd
## 全部走内存覆盖或临时文件，不碰玩家真实 saves.json。

const SAVE_MANAGER_SCRIPT := "res://scripts/save_manager.gd"
const TMP_SLOTS_PATH := "user://save/_save_slots_smoke_tmp.json"

func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "项目应注册 SaveManager 单例")
	saves.set_difficulty_override(null)
	saves.set_save_slots_path_override("")
	saves.set_save_slots_override(_fresh_document())

	# ---- 初始档与关卡进度 ----
	assert(saves.get_save_slots().size() == 1, "初始应有一档存档")
	var current: Dictionary = saves.get_current_save()
	assert(current["id"] == "save_1" and current["name"] == "存档1")
	assert((current["cleared_levels"] as Array).is_empty())
	assert(saves.save_progress_text(current) == "关卡1", "初始应显示下一关（1 基）")
	assert(saves.next_level_number(current) == 0)
	assert(saves.max_level_number() == 5, "关卡 0–5 共 6 关")
	assert(saves.is_level_unlocked(0), "第 0 关初始解锁")
	assert(not saves.is_level_unlocked(1), "第 1 关初始锁定")

	assert(saves.mark_level_cleared(0))
	current = saves.get_current_save()
	assert(current["cleared_levels"] == [0])
	assert(saves.is_level_unlocked(1), "通关第 0 关后第 1 关解锁")
	assert(not saves.is_level_unlocked(2), "第 2 关仍未解锁")
	assert(saves.save_progress_text(current) == "关卡2")
	assert(saves.mark_level_cleared(0), "重复标记应幂等")
	assert((saves.get_current_save()["cleared_levels"] as Array).size() == 1)
	for level in [1, 2, 3, 4, 5]:
		assert(saves.mark_level_cleared(level))
	current = saves.get_current_save()
	assert(saves.next_level_number(current) == -1, "全通关后没有下一关")
	assert(saves.save_progress_text(current) == "已通关")

	# ---- 新建 / 选择 / 重命名 / 删除 ----
	var created: Dictionary = saves.create_save()
	assert(created["id"] == "save_2" and created["name"] == "存档2")
	assert(saves.get_save_slots().size() == 2)
	assert(saves.get_current_save_id() == "save_2", "新建后自动设为当前存档")
	assert(saves.save_progress_text(created) == "关卡1", "新档从关卡1开始")
	var third: Dictionary = saves.create_save()
	assert(third["id"] == "save_3" and third["name"] == "存档3")

	assert(saves.select_save("save_1"), "应能选择已有存档")
	assert(saves.get_current_save_id() == "save_1")
	assert(not saves.select_save("missing"), "不存在的存档不能选")
	assert(saves.rename_save("save_1", "  主存档  "), "重命名应成功并去掉首尾空白")
	assert(saves.get_current_save()["name"] == "主存档")
	assert(not saves.rename_save("save_1", "   "), "空名应被拒绝")
	assert(not saves.rename_save("save_1", "12345678901234567"), "超过 16 字应被拒绝")
	assert(saves.get_current_save()["name"] == "主存档")

	assert(saves.delete_save("save_2"), "应能删除非当前存档")
	assert(saves.get_save_slots().size() == 2)
	assert(saves.get_current_save_id() == "save_1", "删除非当前档不应切换当前档")
	assert(not saves.delete_save("missing"))

	for raw in saves.get_save_slots():
		assert(saves.delete_save(str(raw["id"])))
	var rebuilt: Dictionary = saves.get_current_save()
	assert(saves.get_save_slots().size() == 1, "删光后应自动剩一档")
	assert(rebuilt["id"] == "save_1" and rebuilt["name"] == "存档1")
	assert((rebuilt["cleared_levels"] as Array).is_empty(), "自动重建的存档应是全新档")
	assert(saves.save_progress_text(rebuilt) == "关卡1")

	# ---- 文件持久化（临时路径）----
	_remove_if_exists(TMP_SLOTS_PATH)
	_remove_if_exists(TMP_SLOTS_PATH + ".corrupt")
	saves.set_save_slots_override(null)
	saves.set_save_slots_path_override(TMP_SLOTS_PATH)
	var persisted: Dictionary = saves.create_save()
	assert(persisted["id"] == "save_2")
	assert(saves.mark_level_cleared(0))
	assert(FileAccess.file_exists(TMP_SLOTS_PATH), "操作后应写出 saves.json")

	var fresh = (load(SAVE_MANAGER_SCRIPT) as GDScript).new()
	fresh.set_save_slots_path_override(TMP_SLOTS_PATH)
	assert(fresh.get_save_slots().size() == 2, "新实例应能从文件读回两档")
	assert(fresh.get_current_save_id() == "save_2", "当前存档应持久化")
	var fresh_current: Dictionary = fresh.get_current_save()
	assert(fresh_current["name"] == "存档2")
	assert(fresh_current["cleared_levels"] == [0])
	assert(fresh.save_progress_text(fresh_current) == "关卡2")
	fresh.free()

	# 损坏的 JSON：备份为 .corrupt 并自动重建存档1。
	_remove_if_exists(TMP_SLOTS_PATH)
	_remove_if_exists(TMP_SLOTS_PATH + ".corrupt")
	var bad_file := FileAccess.open(TMP_SLOTS_PATH, FileAccess.WRITE)
	assert(bad_file != null)
	bad_file.store_string("{not valid json")
	bad_file.close()
	var corrupt_reader = (load(SAVE_MANAGER_SCRIPT) as GDScript).new()
	corrupt_reader.set_save_slots_path_override(TMP_SLOTS_PATH)
	var recovered: Array = corrupt_reader.get_save_slots()
	assert(recovered.size() == 1 and recovered[0]["name"] == "存档1",
		"损坏文件应自动重建存档1")
	assert(FileAccess.file_exists(TMP_SLOTS_PATH + ".corrupt"),
		"损坏文件应保留 .corrupt 备份")
	corrupt_reader.free()
	_remove_if_exists(TMP_SLOTS_PATH)
	_remove_if_exists(TMP_SLOTS_PATH + ".corrupt")
	saves.set_save_slots_path_override("")

	# ---- 设置 → 存档页 ----
	saves.set_save_slots_override(_two_save_document())
	var overlay := SettingsOverlay.new()
	root.add_child(overlay)
	await process_frame
	assert(overlay.find_child("Nav_save", true, false) != null, "设置导航应有「存档」")
	assert(overlay.find_child("ContentBox_save", true, false) != null)
	var save_list := overlay.find_child("SaveList", true, false) as VBoxContainer
	assert(save_list != null and save_list.get_child_count() == 3,
		"两档存档 + 新建存档应显示 3 行")
	var row1 := overlay.find_child("SaveRow_save_1", true, false)
	assert(row1 != null)
	assert((row1.find_child("LevelLabel", true, false) as Label).text == "关卡2")
	var row2 := overlay.find_child("SaveRow_save_2", true, false)
	assert(row2 != null)
	assert((row2.find_child("LevelLabel", true, false) as Label).text == "关卡3")
	var panel1 := row1.find_child("SavePanel_save_1", true, false) as PanelContainer
	var panel2 := row2.find_child("SavePanel_save_2", true, false) as PanelContainer
	var style1 := panel1.get_theme_stylebox("panel") as StyleBoxFlat
	var style2 := panel2.get_theme_stylebox("panel") as StyleBoxFlat
	assert(style1.border_width_left == 2 and style2.border_width_left == 1,
		"当前存档应有高亮边框")

	var new_button := overlay.find_child("NewSaveButton", true, false) as Button
	assert(new_button != null)
	new_button.pressed.emit()
	await process_frame
	assert(saves.get_save_slots().size() == 3, "点新建应增加一档")
	assert(saves.get_current_save_id() == "save_3", "新建后自动成为当前档")
	assert(overlay.find_child("SaveRow_save_3", true, false) != null)

	var rename_button := overlay.find_child("RenameSave_save_1", true, false) as Button
	assert(rename_button != null)
	rename_button.pressed.emit()
	await process_frame
	var name_dialog := overlay.find_child("SaveNameDialog", true, false) as Control
	assert(name_dialog.visible, "点重命名应弹出输入弹窗")
	var name_edit := overlay.find_child("NameEdit", true, false) as LineEdit
	assert(name_edit != null)
	name_edit.text = "  新名字  "
	(overlay.find_child("NameConfirm", true, false) as Button).pressed.emit()
	await process_frame
	assert(_slot_by_id(saves, "save_1")["name"] == "新名字", "重命名应生效")
	assert(not name_dialog.visible, "重命名后弹窗应关闭")

	rename_button = overlay.find_child("RenameSave_save_1", true, false) as Button
	rename_button.pressed.emit()
	await process_frame
	name_edit = overlay.find_child("NameEdit", true, false) as LineEdit
	name_edit.text = "   "
	(overlay.find_child("NameConfirm", true, false) as Button).pressed.emit()
	await process_frame
	assert((overlay.find_child("NameError", true, false) as Label).visible,
		"空名应显示错误提示")
	assert(_slot_by_id(saves, "save_1")["name"] == "新名字")
	(overlay.find_child("NameCancel", true, false) as Button).pressed.emit()
	await process_frame
	assert(not name_dialog.visible)

	(overlay.find_child("SaveSelect_save_1", true, false) as Button).pressed.emit()
	await process_frame
	assert(saves.get_current_save_id() == "save_1", "点存档行应切换当前存档")

	var delete_button := overlay.find_child("DeleteSave_save_3", true, false) as Button
	delete_button.pressed.emit()
	await process_frame
	var delete_dialog := overlay.find_child("SaveDeleteDialog", true, false) as Control
	assert(delete_dialog.visible, "点删除应弹出二次确认弹窗")
	assert((overlay.find_child("DeleteText", true, false) as Label).text.contains("存档3"))
	(overlay.find_child("DeleteCancel", true, false) as Button).pressed.emit()
	await process_frame
	assert(not delete_dialog.visible)
	assert(not _slot_by_id(saves, "save_3").is_empty(), "取消不应删除存档")

	delete_button = overlay.find_child("DeleteSave_save_3", true, false) as Button
	delete_button.pressed.emit()
	await process_frame
	(overlay.find_child("DeleteConfirm", true, false) as Button).pressed.emit()
	await process_frame
	assert(_slot_by_id(saves, "save_3").is_empty(), "确认后应删除存档")

	saves.delete_save("save_2")
	await process_frame
	saves.delete_save("save_1")
	await process_frame
	var auto_created: Dictionary = saves.get_current_save()
	assert(saves.get_save_slots().size() == 1)
	assert(auto_created["name"] == "存档1" and auto_created["id"] == "save_1")
	assert((auto_created["cleared_levels"] as Array).is_empty())
	assert(overlay.find_child("SaveRow_save_1", true, false) != null)

	# ---- 局内只读 ----
	overlay.set_in_game(true)
	assert((overlay.find_child("NewSaveButton", true, false) as Button).disabled)
	assert((overlay.find_child("RenameSave_save_1", true, false) as Button).disabled)
	assert((overlay.find_child("DeleteSave_save_1", true, false) as Button).disabled)
	assert((overlay.find_child("SaveSelect_save_1", true, false) as Button).disabled)
	assert((overlay.find_child("SaveReadonlyHint", true, false) as Label).visible)
	overlay.set_in_game(false)
	assert(not (overlay.find_child("NewSaveButton", true, false) as Button).disabled)

	overlay.free()
	saves.set_save_slots_override(null)
	saves.set_save_slots_path_override("")
	saves.set_difficulty_override(null)
	print("Save slots smoke test passed.")
	quit()


func _fresh_document() -> Dictionary:
	return {
		"version": 1,
		"current": "save_1",
		"saves": [{"id": "save_1", "name": "存档1", "cleared_levels": []}],
	}


func _two_save_document() -> Dictionary:
	return {
		"version": 1,
		"current": "save_1",
		"saves": [
			{"id": "save_1", "name": "存档1", "cleared_levels": [0]},
			{"id": "save_2", "name": "存档2", "cleared_levels": [0, 1]},
		],
	}


func _slot_by_id(saves, slot_id: String) -> Dictionary:
	for raw in saves.get_save_slots():
		if typeof(raw) == TYPE_DICTIONARY \
				and str((raw as Dictionary).get("id", "")) == slot_id:
			return raw
	return {}


func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
