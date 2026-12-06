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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_music = _create_player("MusicPlayer")
	_ambient = _create_player("AmbientMusicPlayer")
	_boss = _create_player("BossMusicPlayer")
	_ambient.finished.connect(_on_ambient_finished)
	_apply_bus_volumes()


func _create_player(node_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = MUSIC_BUS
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


## 音量来自「设置 · 音效设置」写入的总线音量，这里只负责让总线遵循存档。
func _apply_bus_volumes() -> void:
	var store := get_node_or_null("/root/SaveManager")
	if store == null:
		return
	var config: ConfigFile = store.load_settings()
	var music_percent := float(config.get_value(store.SECTION_AUDIO, "music", 100.0))
	var index := AudioServer.get_bus_index(MUSIC_BUS)
	if index < 0:
		return
	var linear := clampf(music_percent / 100.0, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.001)


## 供测试：界面音乐当前是否在播。
func is_playing() -> bool:
	return _music != null and _music.playing