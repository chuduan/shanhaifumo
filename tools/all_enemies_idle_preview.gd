extends SceneTree

## 全敌人待机动态总览工具：把全部敌人按 8×4 网格一次性摊开展示各自的待机档位。
## 配合 Godot 的 Movie Maker 模式录制两个完整循环（4.8 秒 × 2），
## 后期截取中间恰好一个循环时长即可得到无缝循环的总览视频。
##
## 运行（开窗口 + 写 AVI，固定 30 帧/秒）：
##   godot --path <工程目录> --write-movie <输出.avi> --fixed-fps 30 \
##     --script res://tools/all_enemies_idle_preview.gd
##
## 录制内容：全部敌人（缺失贴图的敌人用全局占位图）静置两个循环，
## 先等 1.2 秒让画面稳定，然后是 9.6 秒展示，总时长 10.8 秒。

const SETTINGS_PATH := "res://data/in_game_settings.tres"
const IDLE_SETTINGS_PATH := "res://data/idle_motion_settings.tres"
const LEAD_IN := 1.2
const COLUMNS := 8


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var settings := load(SETTINGS_PATH) as InGameSettings
	var idle_settings := load(IDLE_SETTINGS_PATH) as IdleMotionSettings
	assert(settings != null and idle_settings != null)

	var canvas := Control.new()
	canvas.name = "AllEnemiesIdlePreview"
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(canvas)

	var background := ColorRect.new()
	background.color = Color(0.10, 0.11, 0.14)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(background)

	var viewport_size := Vector2(1920.0, 1080.0)
	var title := Label.new()
	title.text = "全敌人待机动态总览（共 %d 个）" % EnemyBehavior.get_enemy_ids().size()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 6)
	title.size = Vector2(viewport_size.x, 28)
	title.add_theme_font_size_override("font_size", 20)
	canvas.add_child(title)

	var enemy_ids := EnemyBehavior.get_enemy_ids()
	var rows := int(ceil(float(enemy_ids.size()) / float(COLUMNS)))
	var cell_width := viewport_size.x / float(COLUMNS)
	var cell_height := (viewport_size.y - 40.0) / float(maxi(rows, 1))

	for index in enemy_ids.size():
		var enemy_id := enemy_ids[index]
		var behavior := EnemyBehavior.load_enemy(enemy_id)
		if behavior == null:
			continue
		var column := index % COLUMNS
		var row := index / COLUMNS
		var cell_left := float(column) * cell_width
		var cell_top := 40.0 + float(row) * cell_height
		var label := Label.new()
		label.text = "%s · %s" % [behavior.display_name, behavior.idle_profile]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(cell_left, cell_top + cell_height - 24.0)
		label.size = Vector2(cell_width, 22.0)
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.96))
		canvas.add_child(label)

		var sprite := StandingSprite.new()
		sprite.name = "Enemy_%s" % enemy_id
		sprite.foot_center = Vector2(
			cell_left + cell_width * 0.5,
			cell_top + cell_height - 30.0)
		sprite.max_size = Vector2(190.0, 190.0)
		canvas.add_child(sprite)
		var texture := behavior.get_texture()
		sprite.set_sprite(texture if texture != null else settings.enemy_texture)
		sprite.setup_idle(behavior.idle_profile)

	var loop_period := maxf(idle_settings.get_profile("humanoid").loop_period, 0.1)
	await create_timer(LEAD_IN).timeout
	print("开始录制全敌人待机动态，%.1f 秒（%.1f 秒 × 2 个循环）..."
		% [loop_period * 2.0, loop_period])
	await create_timer(loop_period * 2.0).timeout
	print("录制结束。")
	quit()
