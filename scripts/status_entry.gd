extends RefCounted
class_name StatusEntry

## 状态栏里的**一条状态实例**（决策 #162）。
## 不可叠加（`stackable = false`）的状态可以同时存在多条，靠 `instance_id` 区分。

var definition: StatusDefinition
var value: int = 0
## 剩余回合（0 = 不按回合衰减；只有需要「持续 X 回合」的状态才用）。
var turns: int = 0
var instance_id: int = 0


static func create(status_definition: StatusDefinition, amount: int, id: int, duration: int = 0) -> StatusEntry:
	var entry := StatusEntry.new()
	entry.definition = status_definition
	entry.value = amount
	entry.instance_id = id
	entry.turns = duration
	return entry


func status_id() -> String:
	return definition.status_id if definition != null else ""


func display_name() -> String:
	return definition.display_name if definition != null else ""


func is_special() -> bool:
	return definition != null and definition.is_special