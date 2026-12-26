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
## 游戏设置：难度等（全局，所有存档共用）。
const SECTION_GAME := "game"
const KEY_DIFFICULTY := "difficulty"
## 四档难度配置（简单 / 普通 / 困难 / 地狱）。
const DIFFICULTY_SETTINGS: DifficultySettings = preload("res://data/difficulty_settings.tres")
## 关卡名单（求最大关卡编号 / 解锁判定）。
const MAP_SETTINGS: MapSettings = preload("res://data/map_settings.tres")
## 多存档数据（独立于 settings.cfg；含每档的名称与通关关卡）。
const SAVE_SLOTS_PATH := "user://save/saves.json"
const SAVE_SLOTS_VERSION := 1
const SAVE_ID_PREFIX := "save_"
const DEFAULT_SAVE_NAME_PREFIX := "存档"
const SAVE_NAME_MAX_LENGTH := 16
## **进度**类标记（不是玩家设置，但同样存在 settings.cfg 里）。
const SECTION_PROGRESS := "progress"
## 新手教程是否已经看过：看过之后第 0 关不再播教程（决策见 99_decisions）。
const KEY_TUTORIAL_SEEN := "tutorial_seen"
## 开场演出是否已经看过：看过之后主菜单「开始游戏」不再自动播放开场。
const KEY_OPENING_SEEN := "opening_seen"
## 设置里的「播放下次开场」一次性待播标记（下次点开始游戏播放，播完清掉）。
const KEY_OPENING_REPLAY_PENDING := "opening_replay_pending"
## 角色选择界面的新手教程是否已看过（决策 #306）。
const KEY_ROLE_SELECT_TUTORIAL_SEEN := "role_select_tutorial_seen"
## 山海录当前页码（左页的 0 基偶数索引，决策 #269）。
const SECTION_SANHAI_LU := "shanhai_lu"
const KEY_SANHAI_LU_PAGE := "current_page"

## 「教程已看过」的**内存覆盖**：`null` = 读存档；`true`/`false` = 只认这个值且不落盘。
## 仅供测试与调试使用，玩家侧的重置入口是 `reset_tutorial_seen()`。
var _tutorial_seen_override: Variant = null

## 开场演出标记的内存覆盖（`null` = 读存档；测试/调试用，不碰真实存档）。
var _opening_seen_override: Variant = null
var _opening_replay_override: Variant = null

## 角色选择界面教程标记的内存覆盖（`null` = 读存档；测试/调试用）。
var _role_select_tutorial_seen_override: Variant = null

## 山海录页码的**内存覆盖**：`null` = 读存档；其它值 = 只认这个值且不落盘（测试/调试用）。
var _shanhai_lu_page_override: Variant = null

## 难度的**内存覆盖**：`null` = 读存档；其它值 = 只认这个值且不落盘（测试/调试用）。
var _difficulty_override: Variant = null

## 多存档文档的内存覆盖（测试/调试用）：null = 读写真实 `saves.json`。
var _save_slots_override: Variant = null
## 多存档文件路径覆盖（测试用临时文件）；空串 = 默认 `SAVE_SLOTS_PATH`。
var _save_slots_path_override: String = ""

## 当前存档、存档列表或通关进度变化时发出。
signal save_slots_changed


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
## 同时重置角色选择界面的新手教程标记（决策 #306）。
func reset_tutorial_seen() -> void:
	_tutorial_seen_override = null
	_role_select_tutorial_seen_override = null
	set_setting(SECTION_PROGRESS, KEY_TUTORIAL_SEEN, false)
	set_setting(SECTION_PROGRESS, KEY_ROLE_SELECT_TUTORIAL_SEEN, false)


## 开场演出是否已经看过（看过之后「开始游戏」不再自动播放）。
func is_opening_seen() -> bool:
	if _opening_seen_override != null:
		return bool(_opening_seen_override)
	return bool(get_setting(SECTION_PROGRESS, KEY_OPENING_SEEN, false))


## 记录开场演出已看过（播放结束或按 Esc 跳过都会调用）。
func mark_opening_seen() -> void:
	if _opening_seen_override != null:
		_opening_seen_override = true
		return
	set_setting(SECTION_PROGRESS, KEY_OPENING_SEEN, true)


## 只在内存里改「开场已看过」（测试/调试用）；传 `null` 清除覆盖、回到读存档。
func set_opening_seen(value: Variant) -> void:
	_opening_seen_override = value


## 设置里是否请求「下一次点击开始游戏时播放开场」。
func is_opening_replay_pending() -> bool:
	if _opening_replay_override != null:
		return bool(_opening_replay_override)
	return bool(get_setting(SECTION_PROGRESS, KEY_OPENING_REPLAY_PENDING, false))


## 设置里的「播放下次开场」：只置一次性待播标记，不动「已看过」。
func request_opening_replay() -> void:
	if _opening_replay_override != null:
		_opening_replay_override = true
		return
	set_setting(SECTION_PROGRESS, KEY_OPENING_REPLAY_PENDING, true)


## 消费待播标记（开场真正播放后调用）。
func clear_opening_replay() -> void:
	if _opening_replay_override != null:
		_opening_replay_override = false
		return
	set_setting(SECTION_PROGRESS, KEY_OPENING_REPLAY_PENDING, false)


## 只在内存里改待播标记（测试/调试用）；传 `null` 清除覆盖、回到读存档。
func set_opening_replay_pending(value: Variant) -> void:
	_opening_replay_override = value


## 角色选择界面新手教程是否已看过。
func is_role_select_tutorial_seen() -> bool:
	if _role_select_tutorial_seen_override != null:
		return bool(_role_select_tutorial_seen_override)
	return bool(get_setting(SECTION_PROGRESS, KEY_ROLE_SELECT_TUTORIAL_SEEN, false))


## 记录角色选择界面新手教程已看过（走完或跳过时调用）。
func mark_role_select_tutorial_seen() -> void:
	if _role_select_tutorial_seen_override != null:
		_role_select_tutorial_seen_override = true
		return
	set_setting(SECTION_PROGRESS, KEY_ROLE_SELECT_TUTORIAL_SEEN, true)


## 只在内存里改角色选择教程标记（测试/调试用）；传 `null` 清除覆盖。
func set_role_select_tutorial_seen(value: Variant) -> void:
	_role_select_tutorial_seen_override = value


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


## 当前难度 id；未设置 / 存档值无效时回落默认档（普通）。有内存覆盖时只认覆盖值。
func get_difficulty_id() -> String:
	var stored := DIFFICULTY_SETTINGS.default_difficulty_id
	if _difficulty_override != null:
		stored = str(_difficulty_override)
	else:
		stored = str(get_setting(SECTION_GAME, KEY_DIFFICULTY,
			DIFFICULTY_SETTINGS.default_difficulty_id))
	if DIFFICULTY_SETTINGS.level_for(stored) == null:
		return DIFFICULTY_SETTINGS.default_difficulty_id
	return stored


## 记录难度 id；无效 id 拒绝并返回 false，不写存档。
func set_difficulty_id(difficulty_id: String) -> bool:
	if DIFFICULTY_SETTINGS.level_for(difficulty_id) == null:
		return false
	if _difficulty_override != null:
		_difficulty_override = difficulty_id
		return true
	set_setting(SECTION_GAME, KEY_DIFFICULTY, difficulty_id)
	return true


## 当前难度档资源（含敌人伤害 / 生命倍率）；无效时回落默认档。
func get_difficulty() -> DifficultyLevelDefinition:
	return DIFFICULTY_SETTINGS.resolve(get_difficulty_id())


## 只在内存里改难度覆盖（测试/调试用）；传 null 清除覆盖、回到读存档。
func set_difficulty_override(value: Variant) -> void:
	_difficulty_override = value


# ---------- 多存档与闯关进度 ----------

func save_slots_path() -> String:
	return _save_slots_path_override if not _save_slots_path_override.is_empty() else SAVE_SLOTS_PATH


## 测试用：改存档文件路径（例如临时文件），避免污染玩家真实存档；传空串恢复默认。
func set_save_slots_path_override(path: String) -> void:
	_save_slots_path_override = path


## 测试/调试用：传 Dictionary 作为内存中的存档文档（不读写真实文件）；传 null 清除。
func set_save_slots_override(value: Variant) -> void:
	_save_slots_override = value


## 当前全部存档（深拷贝）；至少有一个，`current` 一定指向其中一项。
func get_save_slots() -> Array:
	var document := _load_slots_document()
	return (document.get("saves", []) as Array).duplicate(true)


func get_current_save_id() -> String:
	return str(_load_slots_document().get("current", ""))


func get_current_save() -> Dictionary:
	var document := _load_slots_document()
	return _find_save(document, str(document.get("current", ""))).duplicate(true)


## 选中某档为当前存档。
func select_save(slot_id: String) -> bool:
	var document := _load_slots_document()
	if _find_save(document, slot_id).is_empty():
		return false
	document["current"] = slot_id
	_store_slots_document(document)
	save_slots_changed.emit()
	return true


## 新建一档并自动设为当前存档；名称取未占用的最小「存档N」。
func create_save() -> Dictionary:
	var document := _load_slots_document()
	var saves: Array = document["saves"]
	var new_save := {
		"id": _next_save_id(saves),
		"name": _next_default_save_name(saves),
		"cleared_levels": [],
	}
	saves.append(new_save)
	document["current"] = new_save["id"]
	_store_slots_document(document)
	save_slots_changed.emit()
	return new_save.duplicate(true)


## 重命名；去掉首尾空白后不能为空，长度不超过 16 个字符。
func rename_save(slot_id: String, new_name: String) -> bool:
	var trimmed := new_name.strip_edges()
	if trimmed.is_empty() or trimmed.length() > SAVE_NAME_MAX_LENGTH:
		return false
	var document := _load_slots_document()
	var target := _find_save(document, slot_id)
	if target.is_empty():
		return false
	target["name"] = trimmed
	_store_slots_document(document)
	save_slots_changed.emit()
	return true


## 删除某档；若删的是当前档，切到第一个剩余档；删空自动新建全新「存档1」。
func delete_save(slot_id: String) -> bool:
	var document := _load_slots_document()
	var saves: Array = document["saves"]
	var index := -1
	for i in saves.size():
		if str((saves[i] as Dictionary).get("id", "")) == slot_id:
			index = i
			break
	if index < 0:
		return false
	saves.remove_at(index)
	if saves.is_empty():
		var replacement := _new_default_save()
		saves.append(replacement)
		document["current"] = replacement["id"]
	elif str(document.get("current", "")) == slot_id \
			or _find_save(document, str(document.get("current", ""))).is_empty():
		document["current"] = str((saves[0] as Dictionary).get("id", ""))
	_store_slots_document(document)
	save_slots_changed.emit()
	return true


## 把当前存档的某关记为已通关；重复记录无效且不写文件。
func mark_level_cleared(level_number: int) -> bool:
	if level_number < 0:
		return false
	var document := _load_slots_document()
	var current := _find_save(document, str(document.get("current", "")))
	if current.is_empty():
		return false
	var normalized: Array[int] = []
	var raw_cleared: Variant = current.get("cleared_levels", [])
	if raw_cleared is Array:
		for value in raw_cleared:
			var number := int(value)
			if number >= 0 and not normalized.has(number):
				normalized.append(number)
	if normalized.has(level_number):
		return true
	normalized.append(level_number)
	normalized.sort()
	current["cleared_levels"] = normalized
	_store_slots_document(document)
	save_slots_changed.emit()
	return true


## 当前存档的关卡是否已解锁：第 0 关总是解锁；之后必须打过前一关。
func is_level_unlocked(level_number: int) -> bool:
	if level_number <= 0:
		return true
	var current := get_current_save()
	var cleared: Variant = current.get("cleared_levels", [])
	return cleared is Array and (cleared as Array).has(level_number - 1)


## 存档行显示文本：下一个可挑战关卡（1 基）；全通关显示「已通关」。
func save_progress_text(save_slot: Dictionary) -> String:
	var next := next_level_number(save_slot)
	if next < 0:
		return "已通关"
	return "关卡%d" % (next + 1)


## 下一个尚未通关的关卡编号（0 基）；全通关返回 -1。
func next_level_number(save_slot: Dictionary) -> int:
	var cleared: Variant = save_slot.get("cleared_levels", [])
	for number in range(max_level_number() + 1):
		if not (cleared is Array and (cleared as Array).has(number)):
			return number
	return -1


## 关卡最大编号（当前 0–5），来自 `data/map_settings.tres`。
func max_level_number() -> int:
	var maximum := 0
	for map_definition in MAP_SETTINGS.maps:
		if map_definition == null:
			continue
		for level in map_definition.level_buttons:
			if level != null:
				maximum = maxi(maximum, level.level_number)
	return maximum


func _load_slots_document() -> Dictionary:
	if _save_slots_override != null and typeof(_save_slots_override) == TYPE_DICTIONARY:
		return _ensure_valid_slots_document(
			_normalize_slots_document(_save_slots_override as Dictionary))
	var path := save_slots_path()
	if not FileAccess.file_exists(path):
		return _new_slots_document()
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_backup_corrupt_slots(path)
		return _new_slots_document()
	return _ensure_valid_slots_document(_normalize_slots_document(parsed as Dictionary))


func _store_slots_document(document: Dictionary) -> void:
	document = _ensure_valid_slots_document(document)
	if _save_slots_override != null:
		_save_slots_override = document.duplicate(true)
		return
	var path := save_slots_path()
	var directory := path.get_base_dir()
	if not directory.is_empty() and not DirAccess.dir_exists_absolute(directory):
		DirAccess.make_dir_recursive_absolute(directory)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("无法写入多存档文件 %s（错误 %d）。" % [path, FileAccess.get_open_error()])
		return
	file.store_string(JSON.stringify(document, "\t"))
	file.close()


func _normalize_slots_document(data: Dictionary) -> Dictionary:
	var saves: Array = []
	var raw_saves: Variant = data.get("saves", [])
	if raw_saves is Array:
		for raw in raw_saves:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var entry := raw as Dictionary
			var slot_id := str(entry.get("id", "")).strip_edges()
			if slot_id.is_empty():
				continue
			var duplicate := false
			for existing in saves:
				if str((existing as Dictionary).get("id", "")) == slot_id:
					duplicate = true
					break
			if duplicate:
				continue
			var slot_name := str(entry.get("name", "")).strip_edges()
			if slot_name.is_empty():
				slot_name = "%s%d" % [DEFAULT_SAVE_NAME_PREFIX, saves.size() + 1]
			if slot_name.length() > SAVE_NAME_MAX_LENGTH:
				slot_name = slot_name.substr(0, SAVE_NAME_MAX_LENGTH)
			var cleared: Array[int] = []
			var raw_cleared: Variant = entry.get("cleared_levels", [])
			if raw_cleared is Array:
				for value in raw_cleared:
					var number := int(value)
					if number >= 0 and not cleared.has(number):
						cleared.append(number)
			cleared.sort()
			saves.append({"id": slot_id, "name": slot_name, "cleared_levels": cleared})
	return {
		"version": SAVE_SLOTS_VERSION,
		"current": str(data.get("current", "")),
		"saves": saves,
	}


func _ensure_valid_slots_document(document: Dictionary) -> Dictionary:
	var saves: Array = document.get("saves", [])
	if saves.is_empty():
		var fresh := _new_default_save()
		saves.append(fresh)
		document["saves"] = saves
		document["current"] = fresh["id"]
		return document
	var current := str(document.get("current", ""))
	if _find_save(document, current).is_empty():
		document["current"] = str((saves[0] as Dictionary).get("id", ""))
	return document


func _new_slots_document() -> Dictionary:
	return {
		"version": SAVE_SLOTS_VERSION,
		"current": "save_1",
		"saves": [_new_default_save()],
	}


func _new_default_save() -> Dictionary:
	return {"id": "save_1", "name": "存档1", "cleared_levels": []}


func _find_save(document: Dictionary, slot_id: String) -> Dictionary:
	var saves: Variant = document.get("saves", [])
	if saves is Array:
		for raw in saves:
			if typeof(raw) == TYPE_DICTIONARY \
					and str((raw as Dictionary).get("id", "")) == slot_id:
				return raw
	return {}


func _next_save_id(saves: Array) -> String:
	var highest := 0
	for raw in saves:
		var slot_id := str((raw as Dictionary).get("id", ""))
		if slot_id.begins_with(SAVE_ID_PREFIX):
			var suffix := slot_id.substr(SAVE_ID_PREFIX.length())
			if suffix.is_valid_int():
				highest = maxi(highest, int(suffix))
	return "%s%d" % [SAVE_ID_PREFIX, highest + 1]


func _next_default_save_name(saves: Array) -> String:
	var used := {}
	for raw in saves:
		used[str((raw as Dictionary).get("name", ""))] = true
	var index := 1
	while used.has("%s%d" % [DEFAULT_SAVE_NAME_PREFIX, index]):
		index += 1
	return "%s%d" % [DEFAULT_SAVE_NAME_PREFIX, index]


func _backup_corrupt_slots(path: String) -> void:
	var backup := path + ".corrupt"
	if FileAccess.file_exists(backup):
		DirAccess.remove_absolute(backup)
	var error := DirAccess.rename_absolute(path, backup)
	if error != OK:
		push_warning("多存档文件损坏且无法备份（错误 %d）：%s" % [error, path])
		DirAccess.remove_absolute(path)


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