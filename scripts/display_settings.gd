extends Node

## 画面设置的应用入口（决策 #232）。
## 启动时按 `user://save/settings.cfg` 的 video 分区应用窗口模式 / 分辨率 / 垂直同步 / 帧数上限，
## 菜单里改动后同样走这里，保证「改了立刻生效、重启也保持」。

const MODE_WINDOWED := 0
const MODE_BORDERLESS := 1
const MODE_FULLSCREEN := 2

const RESOLUTION_PRESETS := [Vector2i(1280, 720), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const FPS_CAP_OPTIONS := [30, 60, 120, 500, 0]

var window_mode_index: int = MODE_WINDOWED
var resolution_index: int = 2
var fps_cap_index: int = 1
var vsync_enabled: bool = true


func _ready() -> void:
	load_saved()
	# 启动瞬间窗口仍在校准尺寸，延后两帧应用，避免设置被引擎覆盖。
	call_deferred("_apply_after_startup")


func _apply_after_startup() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	apply_all()


func load_saved() -> void:
	var store := get_node_or_null("/root/SaveManager")
	if store == null:
		return
	var config: ConfigFile = store.load_settings()
	window_mode_index = int(config.get_value(store.SECTION_VIDEO, "window_mode", window_mode_index))
	resolution_index = int(config.get_value(store.SECTION_VIDEO, "resolution", resolution_index))
	fps_cap_index = int(config.get_value(store.SECTION_VIDEO, "fps_cap", fps_cap_index))
	vsync_enabled = bool(config.get_value(store.SECTION_VIDEO, "vsync", vsync_enabled))


func save() -> void:
	var store := get_node_or_null("/root/SaveManager")
	if store == null:
		return
	var config: ConfigFile = store.load_settings()
	config.set_value(store.SECTION_VIDEO, "window_mode", window_mode_index)
	config.set_value(store.SECTION_VIDEO, "resolution", resolution_index)
	config.set_value(store.SECTION_VIDEO, "fps_cap", fps_cap_index)
	config.set_value(store.SECTION_VIDEO, "vsync", vsync_enabled)
	store.save_settings(config)


func apply_all() -> void:
	apply_window_mode()
	apply_resolution()
	apply_fps_cap()
	apply_vsync()


func apply_window_mode() -> void:
	# 用 DisplayServer 直接设置：给 `Window.mode` 赋值在本项目（默认全屏启动）下会停在独占全屏。
	match clampi(window_mode_index, 0, 2):
		MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		MODE_BORDERLESS:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## 分辨率：按当前选择直接设置窗口大小并居中；全屏模式下只记录不套用。
func apply_resolution() -> void:
	if window_mode_index == MODE_FULLSCREEN:
		return
	var preset: Vector2i = RESOLUTION_PRESETS[
		clampi(resolution_index, 0, RESOLUTION_PRESETS.size() - 1)]
	# 目标分辨率可能大于显示器：按当前显示器可用尺寸夹住，避免窗口超出屏幕。
	var screen := Vector2i(DisplayServer.screen_get_size())
	var target := Vector2i(mini(preset.x, screen.x), mini(preset.y, screen.y))
	DisplayServer.window_set_size(target)
	var origin := Vector2i(DisplayServer.screen_get_position())
	var centered := origin + (screen - target) / 2
	DisplayServer.window_set_position(Vector2i(centered.x, maxi(centered.y, origin.y)))
	if target != preset:
		push_warning("分辨率 %d×%d 超过显示器 %d×%d，已按显示器尺寸调整。" % [
			preset.x, preset.y, screen.x, screen.y])


func apply_fps_cap() -> void:
	Engine.max_fps = FPS_CAP_OPTIONS[clampi(fps_cap_index, 0, FPS_CAP_OPTIONS.size() - 1)]


func apply_vsync() -> void:
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)


func set_window_mode(index: int) -> void:
	window_mode_index = clampi(index, 0, 2)
	save()
	apply_window_mode()
	# 退出全屏需要一个额外帧才生效，延后一帧再套分辨率。
	if window_mode_index != MODE_FULLSCREEN:
		await get_tree().process_frame
		apply_resolution()


func set_resolution(index: int) -> void:
	resolution_index = clampi(index, 0, RESOLUTION_PRESETS.size() - 1)
	save()
	apply_resolution()


func set_fps_cap(index: int) -> void:
	fps_cap_index = clampi(index, 0, FPS_CAP_OPTIONS.size() - 1)
	save()
	apply_fps_cap()


func set_vsync(enabled: bool) -> void:
	vsync_enabled = enabled
	save()
	apply_vsync()


func current_resolution() -> Vector2i:
	return RESOLUTION_PRESETS[clampi(resolution_index, 0, RESOLUTION_PRESETS.size() - 1)]


## 当前显示器下该预设的实际可用尺寸（供 UI 提示）。
func effective_resolution(index: int) -> Vector2i:
	var preset: Vector2i = RESOLUTION_PRESETS[
		clampi(index, 0, RESOLUTION_PRESETS.size() - 1)]
	var screen := Vector2i(DisplayServer.screen_get_size())
	return Vector2i(mini(preset.x, screen.x), mini(preset.y, screen.y))
