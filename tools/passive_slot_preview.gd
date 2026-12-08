extends SceneTree

## 预览工具：把**局内战斗**拉起来并截图，用来看左下角被动卡槽的实际样子（决策 #259）。
##
## 与 `tests/in_game_smoke.gd` 走同一套启动方式：从 `RunSession` 取单例、存一份卡组，
## 再把 `InGame.tscn` 实例化后 `start_battle()`。需要 GPU（不是 headless）。
##
## 运行：
##   godot --path <工程目录> --script res://tools/passive_slot_preview.gd
##
## 输出：`<用户数据目录>/passive_slot_preview.png`（整屏 1920×1080，运行时会打印路径）。

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
## 用哪套卡组预览：1 = 网瘾少年第二套（被动「断网重连」，唯一有数字状态的）。
const DECK_OPTION_INDEX := 1
const ENEMIES := ["changyou"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var session := root.get_node_or_null("RunSession") as GameSession
	if session == null:
		push_error("预览失败：项目没有注册 RunSession 单例")
		quit(1)
		return
	var role_settings := load(ROLE_SETTINGS) as RoleSelectSettings
	var role: RoleDefinition = null
	if role_settings != null:
		for candidate in role_settings.roles:
			if candidate != null and candidate.role_id == "wangyinshaonian":
				role = candidate
	if role == null:
		push_error("预览失败：角色列表里没有网瘾少年")
		quit(1)
		return
	if role.deck_options.size() <= DECK_OPTION_INDEX:
		push_error("预览失败：网瘾少年没有第 %d 套卡组" % (DECK_OPTION_INDEX + 1))
		quit(1)
		return
	session.save_deck_for_role(role, role.deck_options[DECK_OPTION_INDEX])

	var scene := load(IN_GAME_SCENE) as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	# 真实流程里角色选择界面会先 `show_role()` 再 `start_battle()`：
	# `show_role` 才设置 `_current_role`，卡面贴图要靠它按角色取（漏了就回落到兜底卡面）。
	screen.show_role(role)
	screen.start_battle(role, PackedStringArray(ENEMIES))

	# 等几帧：卡面文字、HUD 数字与被动槽都要走完一次布局。
	for i in 6:
		await process_frame
	await _capture("user://passive_slot_preview.png")

	# 再来一张悬停态（headless 之外的场景没有真实鼠标，直接调处理函数）。
	screen._on_passive_hover(true)
	for i in 4:
		await process_frame
	await _capture("user://passive_slot_hover_preview.png")
	quit()


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(path)
	if error != OK:
		push_error("截图保存失败（错误码 %d）" % error)
		return
	print("已保存：%s（%d×%d）" % [
		ProjectSettings.globalize_path(path), image.get_width(), image.get_height()])