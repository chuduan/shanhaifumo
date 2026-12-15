extends Node

## 统一的存档入口（决策 #230）。
## 所有游戏持久化内容都放在 `user://save/` 下；设置存 `user://save/settings.cfg`。
## 用 Control 之外的空 Node 作为 autoload，只提供路径与读写工具。

const SAVE_DIR := "user://save"
const SETTINGS_PATH := "user://save/settings.cfg"

## 旧版本分散在根目录的配置文件，首次启动时迁移进 save/。
const LEGACY_FILES := ["user://audio_settings.cfg", "user://video_settings.cfg"]

const SECTION_AUDIO := "audio"
const SECTION_VIDEO := "video"
## **进度**类标记（不是玩家设置，但同样存在 settings.cfg 里）。
const SECTION_PROGRESS := "progress"
## 新手教程是否已经看过：看过之后第 0 关不再播教程（决策见 99_decisions）。
const KEY_TUTORIAL_SEEN := "tutorial_seen"
## 山海录当前页码（左页的 0 基偶数索引，决策 #269）。
const SECTION_SANHAI_LU := "shanhai_lu"
const KEY_SANHAI_LU_PAGE := "current_page"

## 「教程已看过」的**内存覆盖**：`null` = 读存档；`true`/`false` = 只认这个值且不落盘。
## 仅供测试与调试使用，玩家侧的重置入口是 `reset_tutorial_seen()`。
var _tutorial_seen_override: Variant = null

## 山海录页码的**内存覆盖**：`null` = 读存档；其它值 = 只认这个值且不落盘（测试/调试用）。
var _shanhai_lu_page_override: Variant = null


func _ready() -> void:
	ensure_save_dir()
	_migrate_legacy()


## 确保存档目录存在（Godot 不会自动创建子目录）。
func ensure_save_dir() -> void:
	if DirAccess.dir_exists_absolute(SAVE_DIR):
		return
	var error := DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	if error != OK:
		push_error("无法创建存档目录 %s（错误 %d）。" % [SAVE_DIR, error])


func save_dir() -> String:
	return SAVE_DIR


func settings_path() -> String:
	return SETTINGS_PATH


## 读取设置文件；不存在时返回空 ConfigFile。
func load_settings() -> ConfigFile:
	ensure_save_dir()
	var config := ConfigFile.new()
	if FileAccess.file_exists(SETTINGS_PATH):
		config.load(SETTINGS_PATH)
	return config


func save_settings(config: ConfigFile) -> Error:
	ensure_save_dir()
	return config.save(SETTINGS_PATH)


func get_setting(section: String, key: String, default_value: Variant) -> Variant:
	return load_settings().get_value(section, key, default_value)


func set_setting(section: String, key: String, value: Variant) -> void:
	var config := load_settings()
	config.set_value(section, key, value)
	save_settings(config)


## 新手教程是否**已经看过**。看过之后山经第 0 关不再播教程提示。
## 优先看内存覆盖（`set_tutorial_seen()`），没有覆盖才读存档。
##
## 玩家要重看教程走设置里的「重新观看新手教程」→ `reset_tutorial_seen()`；
## 测试与调试用 `set_tutorial_seen()` 只在内存里改，**不碰真实存档**
## （决策 #244：测试曾经写脏玩家的 `[progress] tutorial_seen`）。
func is_tutorial_seen() -> bool:
	if _tutorial_seen_override != null:
		return bool(_tutorial_seen_override)
	return bool(get_setting(SECTION_PROGRESS, KEY_TUTORIAL_SEEN, false))


## 记录「教程已看过」。教程走完、玩家中途关掉、或第 0 关正常打完时都会调用。
## 内存覆盖生效期间只改内存：测试不能污染玩家的真实进度。
func mark_tutorial_seen() -> void:
	if _tutorial_seen_override != null:
		_tutorial_seen_override = true
		return
	set_setting(SECTION_PROGRESS, KEY_TUTORIAL_SEEN, true)


## 只在**内存**里改「教程已看过」（测试/调试用）；传 `null` 清除覆盖、回到读存档。
func set_tutorial_seen(value: Variant) -> void:
	_tutorial_seen_override = value


## 玩家主动「重新观看教程」：把存档里的标记置回 `false`，下次进第 0 关重新播放。
func reset_tutorial_seen() -> void:
	_tutorial_seen_override = null
	set_setting(SECTION_PROGRESS, KEY_TUTORIAL_SEEN, false)


## 读取山海录上次停留的页码（左页 0 基索引）；没有记录时返回 default_value。
func get_shanhai_lu_page(default_value: int = 0) -> int:
	if _shanhai_lu_page_override != null:
		return int(_shanhai_lu_page_override)
	return int(get_setting(SECTION_SANHAI_LU, KEY_SANHAI_LU_PAGE, default_value))


## 记录山海录当前页码；有内存覆盖时只改内存，不写真实 settings.cfg。
func set_shanhai_lu_page(page: int) -> void:
	if _shanhai_lu_page_override != null:
		_shanhai_lu_page_override = page
		return
	set_setting(SECTION_SANHAI_LU, KEY_SANHAI_LU_PAGE, page)


## 只在内存里改山海录页码覆盖（测试/调试用）；传 null 清除覆盖、回到读存档。
func set_shanhai_lu_page_override(value: Variant) -> void:
	_shanhai_lu_page_override = value


## 把旧的分散配置文件合并进 save/settings.cfg，然后删除旧文件。
func _migrate_legacy() -> void:
	var migrated := false
	var config := load_settings()
	for legacy_path in LEGACY_FILES:
		if not FileAccess.file_exists(legacy_path):
			continue
		var legacy := ConfigFile.new()
		if legacy.load(legacy_path) != OK:
			continue
		for section in legacy.get_sections():
			for key in legacy.get_section_keys(section):
				if not config.has_section_key(section, key):
					config.set_value(section, key, legacy.get_value(section, key))
		migrated = true
		DirAccess.remove_absolute(legacy_path)
	if migrated:
		save_settings(config)