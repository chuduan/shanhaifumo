extends SceneTree

## 待机动态预览工具：开窗口跑一场「玩家 + 飞鱼(float) + 玄蛇(serpent)」的战斗，
## 隔帧截图到 `user://idle_preview/`，用来核对待机呼吸/漂浮/摆动的手感。
##
## 运行（**必须开窗口**，headless 下截不到画面）：
##   godot --path <工程目录> --script res://tools/idle_motion_preview.gd
##
## 只做显示，不参与游戏运行；不需要时删掉整个 tools/ 目录即可。

const SCENE_PATH := "res://scenes/InGame.tscn"
const SETTINGS_PATH := "res://data/in_game_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const OUTPUT_DIR := "user://idle_preview"

const ENEMY_IDS := ["feiyu", "xuanshe"]
const FRAME_COUNT := 36
const FRAME_INTERVAL := 0.16


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.title = "idle preview"
	var settings := load(SETTINGS_PATH) as InGameSettings
	var scene := load(SCENE_PATH) as PackedScene
	if settings == null or scene == null:
		push_error("无法加载战斗场景或设置")
		quit(1)
		return
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	var session := root.get_node_or_null("RunSession") as GameSession
	if session == null:
		push_error("找不到 RunSession 单例")
		quit(1)
		return
	session.save_deck_for_role(settings.character_role, TEST_DECK.complete_deck())
	screen.start_battle(settings.character_role, PackedStringArray(ENEMY_IDS))
	await process_frame
	await process_frame
	await create_timer(1.5).timeout

	var abs_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	var enemies := screen.get_node_or_null("Battlefield/Enemies") as Control
	var player := screen.get_node_or_null("Battlefield/Player") as StandingSprite
	if player != null:
		print("player profile=%s size=%s material=%s" % [player.idle_profile, player.size,
			"shader" if player.material is ShaderMaterial else "none"])
	if enemies != null:
		for child in enemies.get_children():
			var sprite := child as StandingSprite
			if sprite != null:
				print("enemy %s profile=%s size=%s material=%s" % [sprite.name,
					sprite.idle_profile, sprite.size,
					"shader" if sprite.material is ShaderMaterial else "none"])

	var viewport_size: Vector2i = root.get_visible_rect().size
	for index in FRAME_COUNT:
		await create_timer(FRAME_INTERVAL).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image().get_region(
			Rect2i(Vector2i.ZERO, viewport_size))
		var path := "%s/frame_%02d.png" % [abs_dir, index]
		var error := image.save_png(path)
		if error != OK:
			push_error("截图保存失败（错误码 %d）：%s" % [error, path])
			quit(1)
			return
	print("待机预览帧已保存：%s（%d 帧，间隔 %.2fs）" % [abs_dir, FRAME_COUNT, FRAME_INTERVAL])
	quit()
