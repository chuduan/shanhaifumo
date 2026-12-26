extends Resource
class_name DifficultySettings

## 全部难度档位与默认档位。由 SaveManager 读取当前选择、战斗与设置界面共用。

@export var levels: Array[DifficultyLevelDefinition] = []
@export var default_difficulty_id: String = "normal"


## 按 id 找难度档；找不到返回 null。
func level_for(difficulty_id: String) -> DifficultyLevelDefinition:
	for level in levels:
		if level != null and level.difficulty_id == difficulty_id:
			return level
	return null


## 默认难度档；配置异常时回落到第一档。
func default_level() -> DifficultyLevelDefinition:
	if not default_difficulty_id.is_empty():
		var configured := level_for(default_difficulty_id)
		if configured != null:
			return configured
	return levels[0] if not levels.is_empty() else null


## 把存档里的 id 解析成难度档；为空或无效时回落默认档。
func resolve(difficulty_id: String) -> DifficultyLevelDefinition:
	if not difficulty_id.is_empty():
		var configured := level_for(difficulty_id)
		if configured != null:
			return configured
	return default_level()


## 与 levels 顺序一致的显示名列表（供下拉框使用）。
func labels() -> Array[String]:
	var result: Array[String] = []
	for level in levels:
		result.append(level.display_name if level != null else "")
	return result


## 某 id 在 levels 中的下标；找不到返回 -1。
func index_of(difficulty_id: String) -> int:
	for index in levels.size():
		var level := levels[index]
		if level != null and level.difficulty_id == difficulty_id:
			return index
	return -1
