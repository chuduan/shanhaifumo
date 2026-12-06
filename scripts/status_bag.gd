extends RefCounted
class_name StatusBag

## 一个实体的**状态栏**（决策 #162）：空数组 = 没有状态；
## 获得状态时塞一条 `StatusEntry`，失去时删除；可叠加（`stackable`）的同名词条合并数值，
## 不可叠加的则保留多条、各显示各的数字。

var entries: Array[StatusEntry] = []

var _next_instance_id: int = 1


## 获得状态：可叠加 → 合并到已有条目；不可叠加 → 追加一条新条目。
## 返回实际生效后的条目。
func add(status_definition: StatusDefinition, amount: int = 1, duration: int = 0) -> StatusEntry:
	if status_definition == null or amount == 0:
		return null
	if status_definition.stackable:
		var existing := _first(status_definition.status_id)
		if existing != null:
			existing.value = maxi(existing.value + amount, 0)
			if duration > 0:
				existing.turns = maxi(existing.turns, duration)
			if existing.value == 0:
				entries.erase(existing)
				return null
			return existing
	if amount < 0:
		remove(status_definition.status_id, -amount)
		return null
	var entry := StatusEntry.create(status_definition, amount, _next_instance_id, duration)
	_next_instance_id += 1
	entries.append(entry)
	return entry


## 减少 / 移除状态（按 id）：可叠加的减数值；不可叠加的从最早一条开始扣。
## 返回实际扣掉的数值。
func remove(status_id: String, amount: int = 1) -> int:
	if amount <= 0:
		return 0
	var removed := 0
	var index := entries.size() - 1
	while index >= 0 and removed < amount:
		var entry := entries[index]
		if entry.status_id() == status_id:
			var take: int = mini(entry.value, amount - removed)
			entry.value -= take
			removed += take
			if entry.value <= 0:
				entries.remove_at(index)
		index -= 1
	return removed


## 直接把某个状态设成指定数值（旧字段别名写入用）：先清掉所有同 id 条目，>0 时只留一条。
func set_value(status_id: String, value: int, duration: int = 0,
		definition: StatusDefinition = null) -> void:
	remove(status_id, 1 << 20)
	if value <= 0:
		return
	var use_definition := definition
	if use_definition == null:
		use_definition = StatusDefinition.new()
		use_definition.status_id = status_id
		use_definition.stackable = true
		use_definition.display_name = status_id
	add(use_definition, value, duration)


## 设置某个状态的剩余回合（0 = 不按回合衰减）。
func set_turns(status_id: String, turns: int) -> void:
	for entry in entries:
		if entry.status_id() == status_id:
			entry.turns = maxi(turns, 0)


## 某个状态的剩余回合（多条取最大）。
func turns_of(status_id: String) -> int:
	var best := 0
	for entry in entries:
		if entry.status_id() == status_id:
			best = maxi(best, entry.turns)
	return best


## 把带回合的状态每回合递减 1，归零时移除。
func tick_turns_except(excluded: PackedStringArray) -> void:
	var index := entries.size() - 1
	while index >= 0:
		var entry := entries[index]
		if entry.turns > 0 and (entry.definition == null
				or not excluded.has(entry.definition.status_id)):
			entry.turns -= 1
			if entry.turns == 0:
				entries.remove_at(index)
		index -= 1


func tick_turns() -> void:
	var index := entries.size() - 1
	while index >= 0:
		var entry := entries[index]
		if entry.turns > 0:
			entry.turns -= 1
			if entry.turns == 0:
				entries.remove_at(index)
		index -= 1


## 清空所有状态。
func clear() -> void:
	entries.clear()
	_next_instance_id = 1


## 某个 id 的总数值（可叠加只有一条；不可叠加会累加所有条目）。
func value_of(status_id: String) -> int:
	var total := 0
	for entry in entries:
		if entry.status_id() == status_id:
			total += entry.value
	return total


## 某种状态是否存在（数值 > 0）。
func has(status_id: String) -> bool:
	return value_of(status_id) > 0


## 某个 id 的条目数（不可叠加时可能 > 1）。
func count_of(status_id: String) -> int:
	var total := 0
	for entry in entries:
		if entry.status_id() == status_id:
			total += 1
	return total


## 按 id 取第一条条目（没有则 null）。
func first_entry(status_id: String) -> StatusEntry:
	return _first(status_id)


func _first(status_id: String) -> StatusEntry:
	for entry in entries:
		if entry.status_id() == status_id:
			return entry
	return null