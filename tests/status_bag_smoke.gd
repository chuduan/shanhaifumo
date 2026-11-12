extends SceneTree

## 状态栏（StatusBag）冒烟测试（决策 #162）：
## 可叠加状态合并数值、不可叠加状态保留多条、按 id 取值/扣减/清空。
## 运行：godot --headless --path . --script res://tests/status_bag_smoke.gd


func _initialize() -> void:
	var stackable := _definition("bleed", true)
	var unstackable := _definition("thunder_dormancy", false)

	# ---- 可叠加：两条合成一条、数值相加 ----
	var bag := StatusBag.new()
	assert(bag.entries.is_empty(), "新状态栏应为空")
	bag.add(stackable, 2)
	bag.add(stackable, 3)
	assert(bag.entries.size() == 1, "可叠加状态应合并为一条（实际 %d）" % bag.entries.size())
	assert(bag.value_of("bleed") == 5, "可叠加状态数值应相加（实际 %d）" % bag.value_of("bleed"))

	# ---- 不可叠加：保留两条、各显示各的数字 ----
	bag.add(unstackable, 3)
	bag.add(unstackable, 2)
	assert(bag.count_of("thunder_dormancy") == 2, "不可叠加状态应保留两条")
	assert(bag.value_of("thunder_dormancy") == 5, "总量是两条数值之和")

	# ---- 扣减：不可叠加从最早一条扣 ----
	assert(bag.remove("thunder_dormancy", 3) == 3, "应扣掉 3 点")
	assert(bag.count_of("thunder_dormancy") == 1, "一条被扣空后应移除")
	assert(bag.value_of("bleed") == 5, "扣别的状态不影响流血")

	# ---- 负值加 = 扣减 ----
	bag.add(stackable, -2)
	assert(bag.value_of("bleed") == 3, "给负数即扣减（实际 %d）" % bag.value_of("bleed"))

	# ---- 清空 ----
	bag.clear()
	assert(bag.entries.is_empty(), "clear 后应为空")
	assert(not bag.has("bleed"), "清空后不应再有状态")

	print("Status bag smoke test passed.")
	quit()


func _definition(status_id: String, stackable: bool) -> StatusDefinition:
	var definition := StatusDefinition.new()
	definition.status_id = status_id
	definition.display_name = status_id
	definition.stackable = stackable
	return definition