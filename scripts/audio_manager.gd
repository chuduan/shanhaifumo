extends Node

## 音频统一入口（决策 #239）。
## 游戏脚本不允许直接操作 AudioStreamPlayer，全部走这里。
## 界面音乐：山经界面/选人、海经界面/选人，循环播放并带淡入淡出。
## 环境音乐队列（决策 #240）：16 首随机循环，普通/精英战斗与奇遇共用；
## Boss 战淡出队列切到 Boss 曲，离开 Boss 再回到队列（从新的随机曲开始）。

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

const TRACKS := {
	"shanjing_ui": "res://assets/audio/music/shanjing_ui.mp3",
	"haijing_ui": "res://assets/audio/music/haijing_ui.mp3",
}

## 音效事件：id -> 资源路径。文件名与 id 一致（资源命名见 08_naming.md）。
const SFX := {
	"menu_button": "res://assets/audio/sfx/menu_button.wav",
	"start_battle": "res://assets/audio/sfx/start_battle.wav",
	"ultimate_click": "res://assets/audio/sfx/ultimate_click.wav",
	"gain_shield": "res://assets/audio/sfx/gain_shield.wav",
	"attack_hit": "res://assets/audio/sfx/attack_hit.wav",
}

## 旁白朗读：id -> 资源路径（开场演出、终章结局等；男声合成配音，可替换为正式配音）。
## 结局旁白（决策 #326）：题头 `ending_title`、引子 `ending_prologue`、
## 每幕幕名 `ending_<幕>_heading`、每行字幕 `ending_<幕>_<行>`（幕 / 行从 1 起）。
const NARRATION := {
	"opening": "res://assets/audio/voice/opening_narration.mp3",
	"ending_title": "res://assets/audio/voice/ending/ending_title.mp3",
	"ending_prologue": "res://assets/audio/voice/ending/ending_prologue.mp3",
	"ending_1_heading": "res://assets/audio/voice/ending/ending_1_heading.mp3",
	"ending_1_1": "res://assets/audio/voice/ending/ending_1_1.mp3",
	"ending_1_2": "res://assets/audio/voice/ending/ending_1_2.mp3",
	"ending_1_3": "res://assets/audio/voice/ending/ending_1_3.mp3",
	"ending_1_4": "res://assets/audio/voice/ending/ending_1_4.mp3",
	"ending_1_5": "res://assets/audio/voice/ending/ending_1_5.mp3",
	"ending_1_6": "res://assets/audio/voice/ending/ending_1_6.mp3",
	"ending_1_7": "res://assets/audio/voice/ending/ending_1_7.mp3",
	"ending_1_8": "res://assets/audio/voice/ending/ending_1_8.mp3",
	"ending_2_heading": "res://assets/audio/voice/ending/ending_2_heading.mp3",
	"ending_2_1": "res://assets/audio/voice/ending/ending_2_1.mp3",
	"ending_2_2": "res://assets/audio/voice/ending/ending_2_2.mp3",
	"ending_2_3": "res://assets/audio/voice/ending/ending_2_3.mp3",
	"ending_2_4": "res://assets/audio/voice/ending/ending_2_4.mp3",
	"ending_2_5": "res://assets/audio/voice/ending/ending_2_5.mp3",
	"ending_2_6": "res://assets/audio/voice/ending/ending_2_6.mp3",
	"ending_2_7": "res://assets/audio/voice/ending/ending_2_7.mp3",
	"ending_2_8": "res://assets/audio/voice/ending/ending_2_8.mp3",
	"ending_2_9": "res://assets/audio/voice/ending/ending_2_9.mp3",
	"ending_3_heading": "res://assets/audio/voice/ending/ending_3_heading.mp3",
	"ending_3_1": "res://assets/audio/voice/ending/ending_3_1.mp3",
	"ending_3_2": "res://assets/audio/voice/ending/ending_3_2.mp3",
	"ending_3_3": "res://assets/audio/voice/ending/ending_3_3.mp3",
	"ending_3_4": "res://assets/audio/voice/ending/ending_3_4.mp3",
	"ending_3_5": "res://assets/audio/voice/ending/ending_3_5.mp3",
	"ending_4_heading": "res://assets/audio/voice/ending/ending_4_heading.mp3",
	"ending_4_1": "res://assets/audio/voice/ending/ending_4_1.mp3",
	"ending_4_2": "res://assets/audio/voice/ending/ending_4_2.mp3",
	"ending_4_3": "res://assets/audio/voice/ending/ending_4_3.mp3",
	"ending_4_4": "res://assets/audio/voice/ending/ending_4_4.mp3",
	"ending_4_5": "res://assets/audio/voice/ending/ending_4_5.mp3",
	"ending_4_6": "res://assets/audio/voice/ending/ending_4_6.mp3",
	"ending_4_7": "res://assets/audio/voice/ending/ending_4_7.mp3",
	"ending_4_8": "res://assets/audio/voice/ending/ending_4_8.mp3",
	"ending_5_heading": "res://assets/audio/voice/ending/ending_5_heading.mp3",
	"ending_5_1": "res://assets/audio/voice/ending/ending_5_1.mp3",
	"ending_5_2": "res://assets/audio/voice/ending/ending_5_2.mp3",
	"ending_5_3": "res://assets/audio/voice/ending/ending_5_3.mp3",
	"ending_5_4": "res://assets/audio/voice/ending/ending_5_4.mp3",
	"ending_5_5": "res://assets/audio/voice/ending/ending_5_5.mp3",
	"ending_5_6": "res://assets/audio/voice/ending/ending_5_6.mp3",
	"ending_5_7": "res://assets/audio/voice/ending/ending_5_7.mp3",
	"ending_5_8": "res://assets/audio/voice/ending/ending_5_8.mp3",
	"ending_5_9": "res://assets/audio/voice/ending/ending_5_9.mp3",
}

## 环境音乐目录；下列 id 即目录内的文件名（不含扩展名），按序号排列。
const AMBIENT_DIR := "res://assets/audio/music/ambient/"
const AMBIENT_TRACK_IDS := [
	"01_wind_from_the_east",
	"02_the_dragons_dream",
	"03_eyes_of_the_white_tiger",
	"04_mask_of_the_moon",
	"05_whispers_of_the_oni",
	"06_whispers_from_the_mountain",
	"07_a_wind_from_the_east",
	"08_the_sleeping_mountain",
	"09_garden_of_falling_leaves",
	"10_tea_beneath_the_pines",
	"11_echoes_of_the_old_temple",
	"12_beyond_the_bamboo_gate",
	"13_the_path_of_white_stones",
	"14_the_village_beyond_the_clouds",
	"15_footsteps_through_the_fog",
	"16_jade_river",
]

## Boss 战音乐。**素材尚未加入**：文件不存在时 `play_boss_music()` 只告警，
## 并让环境队列继续播放（不静音）。
const BOSS_TRACK := "res://assets/audio/music/boss_battle.ogg"

const FADE_SECONDS := 0.8

## 音效播放池大小：多段攻击与连续按钮可以同时发声，互不打断。
const SFX_VOICE_COUNT := 8

## 设置存档里的音量键 → 总线名（与 SettingsOverlay.DEFAULT_VOLUMES / BUS_BY_KEY 同口径）。
const VOLUME_BUSES := {
	"master": "Master",
	"music": MUSIC_BUS,
	"sfx": SFX_BUS,
}

## 界面音乐播放器（山经 / 海经）。
var _music: AudioStreamPlayer
var _current_track: String = ""
var _fade_tween: Tween

## 环境音乐队列（常驻 autoload 持有，切换场景继续播当前曲）。
var _ambient: AudioStreamPlayer
var _ambient_fade: Tween
## 本轮洗牌后的曲目下标序列。
var _ambient_order: Array[int] = []
var _ambient_cursor: int = -1
## 上一次播放的曲目下标：洗牌边界用它避免「同一首连着放」。
var _ambient_last_index: int = -1
var _ambient_active: bool = false
var _ambient_track: String = ""

## Boss 音乐播放器（与环境队列并行存在，各自独立淡入淡出）。
var _boss: AudioStreamPlayer
var _boss_fade: Tween

## 音效播放池（SFX 总线）与已缓存音效。
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_streams: Dictionary = {}
var _sfx_cursor: int = 0
var _last_sfx_id: String = ""

## 旁白朗读播放器（独立于音效池；不参与轮转，不打断音效）。
var _narration: AudioStreamPlayer
var _narration_id: String = ""
var _last_narration_id: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_music = _create_player("MusicPlayer")
	_ambient = _create_player("AmbientMusicPlayer")
	_boss = _create_player("BossMusicPlayer")
	_ambient.finished.connect(_on_ambient_finished)
	for index in SFX_VOICE_COUNT:
		_sfx_players.append(_create_sfx_player("SfxPlayer%d" % index))
	_narration = _create_sfx_player("NarrationPlayer")
	# 统一监听场景里新加入的按钮；按钮也可以自己带 `sfx_id` 元数据覆盖默认音效。
	get_tree().node_added.connect(_on_node_added)
	_apply_bus_volumes()


func _create_player(node_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = MUSIC_BUS
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player


func _create_sfx_player(node_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = SFX_BUS
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player


## 确保 Music / SFX 总线存在。
func _ensure_buses() -> void:
	for bus_name in [MUSIC_BUS, SFX_BUS]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


## 主菜单 / 山经地图 / 山经选人 → 山经曲；海经地图 / 海经选人 → 海经曲。
func track_for_map(map_id: String) -> String:
	return "haijing_ui" if map_id == "sea" else "shanjing_ui"


func current_track() -> String:
	return _current_track


## 播放界面曲目；同一首正在播则忽略。空 id 表示停止。
## 界面曲与局内音乐（环境队列 / Boss）互斥：切回界面时局内音乐淡出，
## 免得两首曲子叠在一起（决策 #240）。
func play_music(track_id: String) -> void:
	if track_id == _current_track and _music != null and _music.playing:
		return
	if track_id.is_empty():
		stop_music()
		return
	var path: String = TRACKS.get(track_id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("音乐资源不存在：%s" % track_id)
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	# 界面曲接管之前先淡出局内音乐。
	stop_boss_music(false)
	stop_ambient_queue()
	_current_track = track_id
	_music.stream = stream
	_apply_bus_volumes()
	_music.volume_db = -40.0
	_music.play()
	_fade_to(0.0, FADE_SECONDS)


func stop_music() -> void:
	if _music == null or not _music.playing:
		_current_track = ""
		return
	_current_track = ""
	_fade_to(-40.0, FADE_SECONDS, true)


func _fade_to(target_db: float, duration: float, stop_after: bool = false) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music, "volume_db", target_db, duration)
	if stop_after:
		_fade_tween.tween_callback(_music.stop)


# ---------------------------------------------------------------- 音效（SFX）

## 一个音效事件对应的资源路径；未知 id 返回空串。
func sfx_path(sfx_id: String) -> String:
	return str(SFX.get(sfx_id, ""))


## 全部音效事件 id（按 SFX 常量顺序）。
func sfx_ids() -> Array[String]:
	var ids: Array[String] = []
	for key in SFX:
		ids.append(str(key))
	return ids


## 最近一次成功播放的音效 id（供测试与调试）。
func last_sfx_id() -> String:
	return _last_sfx_id


## 音效播放池大小。
func sfx_voice_count() -> int:
	return _sfx_players.size()


## 播放一次音效；未知 id 或资源缺失只告警并返回 false。
## 多个音效可以同时播放（轮转使用播放池），不打断正在播的另一个音效。
func play_sfx(sfx_id: String) -> bool:
	var path := sfx_path(sfx_id)
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("音效资源不存在：%s" % sfx_id)
		return false
	if _sfx_players.is_empty():
		return false
	var stream := _sfx_streams.get(sfx_id) as AudioStream
	if stream == null:
		stream = load(path) as AudioStream
		if stream == null:
			push_warning("音效加载失败：%s" % path)
			return false
		_sfx_streams[sfx_id] = stream
	var player := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stream = stream
	player.play()
	_last_sfx_id = sfx_id
	return true


# ---------------------------------------------------------------- 旁白朗读

## 一条旁白（开场演出等）的资源路径；未知 id 返回空串。
func narration_path(narration_id: String) -> String:
	return str(NARRATION.get(narration_id, ""))


## 全部旁白 id（按常量顺序）。
func narration_ids() -> Array[String]:
	var ids: Array[String] = []
	for key in NARRATION:
		ids.append(str(key))
	return ids


## 播放旁白：独立播放器（SFX 总线），先停掉上一条；未知 id 或资源缺失告警并返回 false。
func play_narration(narration_id: String) -> bool:
	var path := narration_path(narration_id)
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("旁白资源不存在：%s" % narration_id)
		return false
	var stream := load(path) as AudioStream
	if stream == null or _narration == null:
		return false
	stop_narration()
	_narration.stream = stream
	_narration.play()
	_narration_id = narration_id
	_last_narration_id = narration_id
	return true


## 停止当前旁白（没有在播时也清空当前 id）。
func stop_narration() -> void:
	if _narration != null and _narration.playing:
		_narration.stop()
	_narration_id = ""


## 当前是否在播旁白（供界面判断/测试）。
func is_narration_playing() -> bool:
	return _narration != null and _narration.playing


## 当前正在播的旁白 id；没有则为空串。
func current_narration_id() -> String:
	return _narration_id


## 最近一次开始播放的旁白 id（即使已播完/停止也保留）。
func last_narration_id() -> String:
	return _last_narration_id


## 旁白音频时长（秒）；资源缺失返回 0。
func narration_length(narration_id: String) -> float:
	var path := narration_path(narration_id)
	if path.is_empty() or not ResourceLoader.exists(path):
		return 0.0
	var stream := load(path) as AudioStream
	return stream.get_length() if stream != null else 0.0


## 按钮在按下时该播哪个音效：
## - `sfx_id` 元数据优先（空串表示显式静音）；
## - 其余按钮在界面里默认播 `menu_button`；
## - `InGame` 内的战斗操作按钮静默，但事件 / 选卡 / 牌组查看 / 教学浮层算菜单。
func button_sfx_id(button: BaseButton) -> String:
	if not is_instance_valid(button):
		return ""
	if button.has_meta("sfx_id"):
		return str(button.get_meta("sfx_id"))
	var inside_in_game := false
	var inside_menu_overlay := false
	var node: Node = button
	while node != null:
		if node is InGame:
			inside_in_game = true
		if node is EventPopup or node is CardChoiceOverlay \
				or node is CardCollectionViewer or node is TutorialPopup \
				or node is TutorialOverlay:
			inside_menu_overlay = true
		node = node.get_parent()
	if inside_in_game and not inside_menu_overlay:
		return ""
	return "menu_button"


func _on_node_added(node: Node) -> void:
	if not node is BaseButton:
		return
	var button := node as BaseButton
	if button.has_meta("_audio_button_hooked"):
		return
	button.set_meta("_audio_button_hooked", true)
	button.pressed.connect(_on_button_pressed.bind(button))


func _on_button_pressed(button: BaseButton) -> void:
	if not is_instance_valid(button):
		return
	var sfx_id := button_sfx_id(button)
	if not sfx_id.is_empty():
		play_sfx(sfx_id)


# ---------------------------------------------------------------- 环境音乐队列

## 环境音乐曲目数量（16）。
func ambient_track_count() -> int:
	return AMBIENT_TRACK_IDS.size()


## 第 index 首环境音乐的完整资源路径。
func ambient_track_path(index: int) -> String:
	if index < 0 or index >= AMBIENT_TRACK_IDS.size():
		return ""
	return AMBIENT_DIR + str(AMBIENT_TRACK_IDS[index]) + ".ogg"


## 全部环境音乐路径（供测试核对 16 首都已接入）。
func ambient_track_paths() -> Array[String]:
	var paths: Array[String] = []
	for index in AMBIENT_TRACK_IDS.size():
		paths.append(ambient_track_path(index))
	return paths


## **开始环境音乐队列**：普通 / 精英战斗、奇遇都调这个。
## 已经在播时**不重新开始**（切换场景继续播当前曲，决策 #240）。
func play_ambient_queue() -> void:
	if _ambient == null:
		return
	if _ambient_active and _ambient.playing:
		return
	# 局内音乐接管之前先淡出界面曲。
	if _music != null and _music.playing:
		stop_music()
	_ambient_active = true
	_shuffle_ambient_queue()
	_play_next_ambient(true)


## 停止环境音乐队列（淡出）。
func stop_ambient_queue() -> void:
	_ambient_active = false
	_ambient_track = ""
	if _ambient == null or not _ambient.playing:
		return
	_fade_ambient(-40.0, FADE_SECONDS, true)


## 队列是否在播（不只开着，还要当前曲目真的在出声）。
func is_ambient_playing() -> bool:
	return _ambient_active and _ambient != null and _ambient.playing


## 当前环境曲目 id；没在播时为空串。
func current_ambient_track() -> String:
	return _ambient_track


## 立刻切到队列中的下一首并返回曲目 id（自动播完与测试都用它）。
func advance_ambient_queue() -> String:
	if not _ambient_active:
		play_ambient_queue()
		return _ambient_track
	_play_next_ambient(false)
	return _ambient_track


## 换一轮新洗牌：16 首各出现一次。
func _shuffle_ambient_queue() -> void:
	_ambient_order.clear()
	for index in AMBIENT_TRACK_IDS.size():
		_ambient_order.append(index)
	_ambient_order.shuffle()
	# 洗牌边界防重复：新队列的第一首不能是上一首。
	if _ambient_order.size() > 1 and _ambient_order[0] == _ambient_last_index:
		var swap_at := _ambient_order.size() - 1
		var head := _ambient_order[0]
		_ambient_order[0] = _ambient_order[swap_at]
		_ambient_order[swap_at] = head
	_ambient_cursor = -1


## 播队列里的下一首；队列播完自动重新洗牌，因此不会连续两次播同一首。
func _play_next_ambient(fade_in: bool) -> void:
	if _ambient_order.is_empty():
		_shuffle_ambient_queue()
	_ambient_cursor += 1
	if _ambient_cursor >= _ambient_order.size():
		_shuffle_ambient_queue()
		_ambient_cursor = 0
	var index: int = _ambient_order[_ambient_cursor]
	var path := ambient_track_path(index)
	if not ResourceLoader.exists(path):
		push_warning("环境音乐资源不存在：%s" % path)
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	# 队列自己负责「播完换下一首」，所以单曲不循环（循环会让 finished 不再触发）。
	_set_stream_loop(stream, false)
	_ambient_last_index = index
	_ambient_track = str(AMBIENT_TRACK_IDS[index])
	_ambient.stream = stream
	_apply_bus_volumes()
	if fade_in:
		_ambient.volume_db = -40.0
		_ambient.play()
		_fade_ambient(0.0, FADE_SECONDS)
	else:
		_ambient.volume_db = 0.0
		_ambient.play()


## 一首播完：无缝接下一首（不静音空档）。
func _on_ambient_finished() -> void:
	if not _ambient_active:
		return
	_play_next_ambient(false)


func _fade_ambient(target_db: float, duration: float, stop_after: bool = false) -> void:
	if _ambient_fade != null and _ambient_fade.is_valid():
		_ambient_fade.kill()
	_ambient_fade = create_tween()
	_ambient_fade.tween_property(_ambient, "volume_db", target_db, duration)
	if stop_after:
		_ambient_fade.tween_callback(_ambient.stop)


# ---------------------------------------------------------------- Boss 音乐

## Boss 音乐是否已接入素材。
func is_boss_available() -> bool:
	return ResourceLoader.exists(BOSS_TRACK)


## **进入 Boss 战**：淡出环境队列并切到 Boss 曲。
## 素材缺失时降级：只告警并保持环境队列继续播放，不静音。
func play_boss_music() -> void:
	if not is_boss_available():
		# TODO: 补入 res://assets/audio/music/boss_battle.ogg 后本降级分支不再触发。
		push_warning("Boss 音乐缺失（%s），保持环境音乐继续播放。" % BOSS_TRACK)
		if not is_ambient_playing():
			play_ambient_queue()
		return
	var stream := load(BOSS_TRACK) as AudioStream
	if stream == null:
		push_warning("Boss 音乐加载失败：%s" % BOSS_TRACK)
		if not is_ambient_playing():
			play_ambient_queue()
		return
	_set_stream_loop(stream, true)
	stop_ambient_queue()
	_boss.stream = stream
	_apply_bus_volumes()
	_boss.volume_db = -40.0
	_boss.play()
	_fade_boss(0.0, FADE_SECONDS)


## **离开 Boss**：停 Boss 曲并恢复环境队列（重新洗牌，从新的随机曲开始）。
func stop_boss_music(restore_ambient: bool = true) -> void:
	if _boss != null and _boss.playing:
		_fade_boss(-40.0, FADE_SECONDS, true)
	if restore_ambient:
		play_ambient_queue()


func is_boss_playing() -> bool:
	return _boss != null and _boss.playing


func _fade_boss(target_db: float, duration: float, stop_after: bool = false) -> void:
	if _boss_fade != null and _boss_fade.is_valid():
		_boss_fade.kill()
	_boss_fade = create_tween()
	_boss_fade.tween_property(_boss, "volume_db", target_db, duration)
	if stop_after:
		_boss_fade.tween_callback(_boss.stop)


## 单曲是否循环（队列曲目必须关循环，否则 finished 不触发）。
func _set_stream_loop(stream: AudioStream, loop: bool) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop


## 音量来自「设置 · 音效设置」写入的总线音量，这里负责启动时让三条总线都遵循存档。
func _apply_bus_volumes() -> void:
	var store := get_node_or_null("/root/SaveManager")
	if store == null:
		return
	var config: ConfigFile = store.load_settings()
	for key in VOLUME_BUSES:
		var index := AudioServer.get_bus_index(str(VOLUME_BUSES[key]))
		if index < 0:
			continue
		var percent := float(config.get_value(store.SECTION_AUDIO, str(key), 100.0))
		var linear := clampf(percent / 100.0, 0.0, 1.0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
		AudioServer.set_bus_mute(index, linear <= 0.001)


## 供测试：界面音乐当前是否在播。
func is_playing() -> bool:
	return _music != null and _music.playing