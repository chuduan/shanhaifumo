extends SceneTree

## 状态词条表冒烟测试（决策 #161）：词条表能加载、id 唯一、特殊/普通划分正确、
## 非特殊状态都有计量与简介、引用的图标 id 都能在 HUD 状态图标表里找到。
## 运行：godot --headless --path . --script res://tests/status_catalog_smoke.gd

const CATALOG_PATH := "res://data/status_catalog.tres"
const SETTINGS_PATH := "res://data/in_game_settings.tres"
const EXPECTED_TOTAL := 112
const EXPECTED_SPECIAL := 32
const EVENT_STATUS_IDS := [
	"fengrao", "baoshi", "jieyan", "yuxiong", "bumi", "dimeng",
	"yuhuo", "qingdan", "danqi", "shiyi_huifeng", "yilin_fanhuo",
]


func _initialize() -> void:
	var catalog := load(CATALOG_PATH) as StatusCatalog
	assert(catalog != null, "状态词条表应能加载")
	assert(catalog.statuses.size() == EXPECTED_TOTAL,
		"词条数应为 %d（实际 %d）" % [EXPECTED_TOTAL, catalog.statuses.size()])
	assert(catalog.special_statuses().size() == EXPECTED_SPECIAL,
		"特殊状态数应为 %d（实际 %d）" % [EXPECTED_SPECIAL, catalog.special_statuses().size()])
	assert(catalog.shared_statuses().size() == EXPECTED_TOTAL - EXPECTED_SPECIAL,
		"非特殊（共用）状态数应等于总数减特殊")

	for status_id in EVENT_STATUS_IDS:
		var status := catalog.find(status_id)
		assert(status != null, "奇遇状态应存在：%s" % status_id)
		assert(status.description != "", "奇遇状态应有局内简介：%s" % status_id)

	var settings := load(SETTINGS_PATH)
	assert(settings != null, "局内设置应能加载")
	var icon_ids := {}
	for definition in settings.status_icon_definitions:
		if definition != null:
			icon_ids[definition.indicator_id] = true

	var seen := {}
	for status in catalog.statuses:
		assert(status != null, "词条不能为空")
		assert(status.status_id != "", "词条要有 status_id")
		assert(status.display_name != "", "%s 要有显示名" % status.status_id)
		assert(not seen.has(status.status_id), "status_id 不能重复：%s" % status.status_id)
		seen[status.status_id] = true
		assert(status.description_specific != "",
			"%s 要有「具体」描述" % status.status_id)
		assert(status.description != "", "%s 要有「局内」简介" % status.status_id)
		assert(status.description_out_battle != "",
			"%s 要有「局外」简介" % status.status_id)
		if not status.is_special:
			assert(status.metric != "", "%s（非特殊）要有计量方式" % status.status_id)
			assert(status.description != "", "%s（非特殊）要有局内简介" % status.status_id)
		if status.icon_id != "":
			assert(icon_ids.has(status.icon_id),
				"%s 的图标 id「%s」应存在于 HUD 状态图标表" % [status.status_id, status.icon_id])

	assert(catalog.find("shield") != null, "应能按 id 取到「护盾」")
	assert(catalog.find("eternal_shield") != null, "应能按 id 取到「永恒护盾」")
	assert(catalog.find("eternal_shield").is_special == false, "永恒护盾不是特殊状态")
	assert(catalog.find("downed").is_special, "倒地是特殊状态")
	assert(catalog.find("mafu_omen").is_special, "马腹征兆是特殊状态")
	assert(catalog.find("shield").is_special == false, "护盾不是特殊状态")
	assert(catalog.find("not_exists") == null, "找不到的 id 应返回 null")

	print("Status catalog smoke test passed.")
	quit()