extends SceneTree

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	var yunlan: RoleDefinition
	for role in role_settings.roles:
		if role.role_id == "yunlan":
			yunlan = role
	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	for _frame in 2:
		await process_frame
	screen.call("start_battle", yunlan, PackedStringArray(["changyou"]))
	screen.call("_toggle_dev_console")
	for _frame in 2:
		await process_frame
	var console := screen.get_node_or_null("DevConsole") as Control
	assert(console != null)
	var paths := [
		"DevConsole/ConsoleCenter/ConsoleWindow",
		"DevConsole/ConsoleCenter/ConsoleWindow/ConsoleMargin/ConsoleRoot",
		"DevConsole/ConsoleCenter/ConsoleWindow/ConsoleMargin/ConsoleRoot/ConsoleContent",
		"DevConsole/ConsoleCenter/ConsoleWindow/ConsoleMargin/ConsoleRoot/ConsoleContent/CommandPanel",
		"DevConsole/ConsoleCenter/ConsoleWindow/ConsoleMargin/ConsoleRoot/ConsoleContent/InfoPanel",
	]
	for path in paths:
		var control := screen.get_node_or_null(path) as Control
		print("%s | %s" % [path.get_file(), control.get_global_rect() if control != null else Rect2()])
	for child_name in ["CommandBox", "CommandHeading", "KillAllEnemiesButton", "UnlockUltimateButton", "CommandDescription", "UnlockCommandDescription", "BattleSummary", "BattleLog"]:
		var control := console.find_child(child_name, true, false) as Control
		var parent_name: String = str(control.get_parent().name) if control != null and control.get_parent() != null else ""
		print("%s | parent=%s | %s" % [child_name, parent_name, control.get_global_rect() if control != null else Rect2()])
	var content := console.find_child("ConsoleContent", true, false) as Control
	print("CommandPanel children=", content.get_node("CommandPanel").get_children())
	var command_panel := content.get_node("CommandPanel") as Control
	for child in command_panel.get_children():
		print("  panel child=", child.name, " type=", child.get_class(), " rect=", child.get_global_rect())
		for grandchild in child.get_children():
			print("    child=", grandchild.name, " type=", grandchild.get_class(), " rect=", grandchild.get_global_rect())
	print("root_rect=", root.get_visible_rect())
	quit()
