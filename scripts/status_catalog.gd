extends Resource
class_name StatusCatalog

## **状态词条表**：整份状态定义的唯一入口（决策 #161）。
## 玩家与敌人共用同一份词条；特殊状态也在表里，但 `is_special = true`。

@export var statuses: Array[StatusDefinition] = []


## 按 id 取词条；找不到时返回 null。
func find(status_id: String) -> StatusDefinition:
	for status in statuses:
		if status != null and status.status_id == status_id:
			return status
	return null


## 所有非特殊状态（玩家与敌人共用词条的部分）。
func shared_statuses() -> Array[StatusDefinition]:
	var result: Array[StatusDefinition] = []
	for status in statuses:
		if status != null and not status.is_special:
			result.append(status)
	return result


## 所有特殊状态。
func special_statuses() -> Array[StatusDefinition]:
	var result: Array[StatusDefinition] = []
	for status in statuses:
		if status != null and status.is_special:
			result.append(status)
	return result