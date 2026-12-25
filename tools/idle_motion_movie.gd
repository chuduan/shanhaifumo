extends SceneTree

## 待机动态录像工具：配合 Godot 的 Movie Maker 模式按固定帧率录制一段战斗画面，
## 用来生成流畅的待机动态预览（避免逐帧截图间隔抖动导致“卡卡的”）。
##
## 运行（开窗口 + 写 AVI，固定 30 帧/秒）：
##   godot --path <工程目录> --write-movie <输出.avi> --fixed-fps 30 \
##     --script res://tools/idle_motion_movie.gd
##
## 录制内容：「玩家(静态) + 飞鱼(float) + 玄蛇(serpent)」，入场后静置两个完整循环，
## 后期截取中间恰好一个循环时长（4.8 秒）即可无缝循环播放。

const SCENE_PATH := "res://scenes/InGame.tscn"
const SETTINGS_PATH := "res://data/in_game_settings.tres"
const IDLE_SETTINGS_PATH := "res://data/idle_motion_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const ENEMY_IDS := ["feiyu", "xuanshe"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var settings := load(SETTINGS_PATH) as InGameSettings
	var scene := load(SCENE_PATH) as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	var session := root.get_node_or_null("RunSession") as GameSession
	session.save_deck_for_role(settings.character_role, TEST_DECK.complete_deck())
	screen.start_battle(settings.character_role, PackedStringArray(ENEMY_IDS))
	await process_frame
	await process_frame
	var idle_settings := load(IDLE_SETTINGS_PATH) as IdleMotionSettings
	var loop_period := maxf(idle_settings.get_profile("float").loop_period, 0.1)
	var record_seconds := loop_period * 2.0
	await create_timer(1.2).timeout
	print("开始录制待机动态，%.1f 秒（%.1f 秒 × 2 个循环）..." % [record_seconds, loop_period])
	await create_timer(record_seconds).timeout
	print("录制结束。")
	quit()
