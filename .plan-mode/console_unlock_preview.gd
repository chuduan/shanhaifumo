extends SceneTree

## 临时验收工具：真窗口检查开发者控制台的“解锁秘技”按钮。
## 运行：godot --path <工程> --script res://.plan-mode/console_unlock_preview.gd
## 输出：.plan-mode/screenshots/visual_console_unlock_{before,after}.png

const OUT_DIR := "res://.plan-mode/screenshots"
const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	var yinian: RoleDefinition
	for role in settings.roles:
		if role != null and role.role_id == "yinian":
			yinian = role
	assert(yinian != null, "缺少一念角色")
	var session := root.get_node("RunSession") as GameSession
	session.clear_level()
	session.select_role(yinian)
	assert(session.select_ultimate(yinian, "yinian_luocha"),
		"应能选择一念罗刹焚世劫")
	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	screen.call("start_battle", yinian, PackedStringArray(["changyou"]))
	await process_frame
	await process_frame
	await create_timer(0.6).timeout
	var battle := screen.call("battle") as Battle
	assert(battle != null and not battle.can_use_ultimate(),
		"截图前罗刹焚世劫应处于封印状态")
	screen.call("_toggle_dev_console")
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	var console := screen.get_node_or_null("DevConsole") as Control
	assert(console != null and console.visible, "开发者控制台应已打开")
	var window := console.get_node("ConsoleCenter/ConsoleWindow") as Control
	assert(window != null, "应找到 ConsoleWindow")
	var unlock_button := console.find_child("UnlockUltimateButton", true, false) as SmartButton
	assert(unlock_button != null, "应找到解锁秘技按钮")
	var command_panel := console.find_child("CommandPanel", true, false) as Control
	var command_box := console.find_child("CommandBox", true, false) as Control
	var unlock_description := console.find_child(
		"UnlockCommandDescription", true, false) as Control
	assert(command_panel.get_global_rect().encloses(command_box.get_global_rect()),
		"命令区不应溢出命令面板")
	assert(command_panel.get_global_rect().encloses(
		unlock_description.get_global_rect()), "解锁说明不应溢出命令面板")
	await _save_control_crop("visual_console_unlock_before.png", window)
	unlock_button.pressed.emit()
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	assert(battle.can_use_ultimate(), "点击后当前秘技应在本场可用")
	var log_view := console.find_child("BattleLog", true, false) as Label
	assert(log_view.text.contains("解封条件已满足"), "控制台日志应显示解锁结果")
	await _save_control_crop("visual_console_unlock_after.png", window)
	print("CONSOLE_UNLOCK_PREVIEW_DONE")
	quit(0)


func _save_control_crop(file_name: String, control: Control) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var rect := control.get_global_rect()
	var region := Rect2i(
		Vector2i(floori(rect.position.x * scale), floori(rect.position.y * scale)),
		Vector2i(ceili(rect.size.x * scale), ceili(rect.size.y * scale)))
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop := image.get_region(region)
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := crop.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, crop.get_width(),
		crop.get_height(), error])
