extends SceneTree

## 音频管理器冒烟测试：5 个新音效事件、SFX 播放池 / 总线，以及统一按钮监听。
## 运行：godot --headless --script res://tests/audio_manager_smoke.gd
##
## 说明：这里只验证资源存在、播放接口返回成功、按钮该播哪个音效；实际听感由用户试听。

const EXPECTED := {
	"menu_button": "res://assets/audio/sfx/menu_button.wav",
	"start_battle": "res://assets/audio/sfx/start_battle.wav",
	"ultimate_click": "res://assets/audio/sfx/ultimate_click.wav",
	"gain_shield": "res://assets/audio/sfx/gain_shield.wav",
	"attack_hit": "res://assets/audio/sfx/attack_hit.wav",
}


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var audio := root.get_node_or_null("AudioManager")
	assert(audio != null, "项目应注册 AudioManager 单例")
	assert(AudioServer.get_bus_index("SFX") >= 0, "SFX 总线应存在")
	assert(audio.sfx_voice_count() == 8,
		"音效播放池应为 8 路（实际 %d）" % audio.sfx_voice_count())

	# 启动时三条总线都应遵循设置存档；否则新音效会无视已保存的 SFX 音量。
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "项目应注册 SaveManager 单例")
	var config: ConfigFile = saves.load_settings()
	for key in ["master", "music", "sfx"]:
		var bus_name: String = str(audio.VOLUME_BUSES[key])
		var bus_index := AudioServer.get_bus_index(bus_name)
		assert(bus_index >= 0, "%s 总线应存在" % bus_name)
		var percent := float(config.get_value(saves.SECTION_AUDIO, key, 100.0))
		var linear := clampf(percent / 100.0, 0.0, 1.0)
		var expected_db := linear_to_db(maxf(linear, 0.0001))
		assert(absf(AudioServer.get_bus_volume_db(bus_index) - expected_db) <= 0.01,
			"%s 启动音量应取自存档（期望 %.2f dB，实际 %.2f dB）" % [
				key, expected_db, AudioServer.get_bus_volume_db(bus_index)])
		assert(AudioServer.is_bus_mute(bus_index) == (linear <= 0.001),
			"%s 总线的静音状态应取自存档" % key)

	var ids: Array[String] = audio.sfx_ids()
	assert(ids.size() == EXPECTED.size(),
		"应恰好登记 5 个音效事件（实际 %d 个）" % ids.size())
	for sfx_id in EXPECTED:
		assert(ids.has(sfx_id), "缺少音效事件：%s" % sfx_id)
		assert(audio.sfx_path(sfx_id) == EXPECTED[sfx_id],
			"%s 的资源路径不对：%s" % [sfx_id, audio.sfx_path(sfx_id)])
		assert(ResourceLoader.exists(EXPECTED[sfx_id]), "音效文件不存在：%s" % EXPECTED[sfx_id])
		assert(load(EXPECTED[sfx_id]) is AudioStream, "音效资源应能加载为 AudioStream：%s" % sfx_id)
		assert(audio.play_sfx(sfx_id), "play_sfx(%s) 应成功" % sfx_id)
		assert(audio.last_sfx_id() == sfx_id,
			"play_sfx(%s) 后 last_sfx_id 应为自身（实际 %s）" % [sfx_id, audio.last_sfx_id()])

	# ---- 统一按钮监听：无元数据 → 菜单音；有 sfx_id → 覆盖；空串 → 静默 ----
	var menu_button := Button.new()
	menu_button.name = "AudioTestMenuButton"
	root.add_child(menu_button)
	await process_frame
	assert(audio.button_sfx_id(menu_button) == "menu_button",
		"菜单按钮默认应播 menu_button（实际 %s）" % audio.button_sfx_id(menu_button))
	menu_button.pressed.emit()
	assert(audio.last_sfx_id() == "menu_button",
		"界面按钮按下后应播放 menu_button（实际 %s）" % audio.last_sfx_id())

	var start_button := Button.new()
	start_button.name = "AudioTestStartButton"
	start_button.set_meta("sfx_id", "start_battle")
	root.add_child(start_button)
	await process_frame
	assert(audio.button_sfx_id(start_button) == "start_battle",
		"sfx_id 元数据应覆盖默认按钮音")
	start_button.pressed.emit()
	assert(audio.last_sfx_id() == "start_battle",
		"开始战斗按钮按下后应播放 start_battle（实际 %s）" % audio.last_sfx_id())

	var silent_button := Button.new()
	silent_button.name = "AudioTestSilentButton"
	silent_button.set_meta("sfx_id", "")
	root.add_child(silent_button)
	await process_frame
	audio.play_sfx("menu_button")
	assert(audio.last_sfx_id() == "menu_button")
	silent_button.pressed.emit()
	assert(audio.last_sfx_id() == "menu_button",
		"sfx_id 为空串的按钮应显式静默（last_sfx_id 不应变化）")

	menu_button.queue_free()
	start_button.queue_free()
	silent_button.queue_free()
	await process_frame
	print("Audio manager smoke test passed.")
	quit()
