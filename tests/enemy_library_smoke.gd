extends SceneTree

## 敌人交付机制的冒烟测试：目录扫描、按名取用、声明式行为、钩子重写，
## 以及最关键的交付承诺——**把新文件放进 `res://enemies/` 就能按名字直接用**。
## 运行：godot --headless --script res://tests/enemy_library_smoke.gd

const PROBE_ENEMY_ID := "zz_probe_enemy"
const PROBE_BAD_ID := "zz_probe_bad"

## 模拟「第三方交付的文件」：重写钩子的一只敌人。
const PROBE_ENEMY_SOURCE := """extends EnemyBehavior

var act_count: int = 0


func _init() -> void:
	display_name = "探针敌人"
	intent_names = PackedStringArray(["probe_step"])


func on_enemy_act() -> String:
	act_count += 1
	return "probe act %d" % act_count
"""

## 模拟「对方写错了」：没有继承 EnemyBehavior。
const PROBE_BAD_SOURCE := """extends Resource


func _init() -> void:
	pass
"""


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	assert(EnemyBehavior.ENEMY_DIR == "res://enemies/")

	# ---- 目录里的示例敌人：文件名即敌人名 ----
	assert(EnemyBehavior.has_enemy("example"), "enemies/example.gd 应被识别为敌人 example")
	assert(EnemyBehavior.get_enemy_ids().has("example"))

	var example := EnemyBehavior.load_enemy("example")
	assert(example != null)
	assert(example.get_enemy_id() == "example", "敌人名应取自文件名")
	assert(example.display_name == "示例山魈")
	assert(not example.intent_names.is_empty())
	assert(example.get_texture() == null, "美术留空时应返回 null 而不是报错")
	example.texture_path = "res://assets/textures/enemies/__not_exist__.png"
	assert(example.get_texture() == null, "美术路径写错时也只返回 null")
	example.texture_path = ""

	# ---- 声明式行为：意图按序列循环，每个敌人回合推进一步 ----
	example.on_combat_start()
	var names := example.intent_names
	for step in 2 * names.size() + 1:
		var turn := step + 1
		example.prepare_enemy_intent(turn)
		assert(example.get_intent() == names[step % names.size()],
			"第 %d 回合的意图应是循环序列里对应的那一个" % turn)
		assert(example.on_enemy_act().contains(names[step % names.size()]),
			"行动描述里应带上意图名")
		example.on_enemy_turn_end(turn)

	# 每个敌人都是新实例：状态不互相串
	var first := EnemyBehavior.load_enemy("example")
	var second := EnemyBehavior.load_enemy("example")
	first.on_combat_start()
	second.on_combat_start()
	first.prepare_enemy_intent(1)
	assert(first.get_intent() == names[0])
	assert(second.get_intent().is_empty(), "新实例在回合开始前不该带着别的实例的意图")

	# ---- 没有的敌人 / 空名字：返回 null，不崩 ----
	assert(EnemyBehavior.load_enemy("no_such_enemy") == null)
	assert(not EnemyBehavior.has_enemy("no_such_enemy"))
	assert(EnemyBehavior.load_enemy("") == null)

	# ---- load_all 拿到全部，且都是 EnemyBehavior ----
	var all := EnemyBehavior.load_all()
	assert(all.has("example"))
	for enemy_id in all:
		assert(all[enemy_id] is EnemyBehavior)

	# ---- 交付承诺：现场新建一个敌人文件，立刻就能按名字取用 ----
	assert(_write_enemy_file(PROBE_ENEMY_ID, PROBE_ENEMY_SOURCE), "探针敌人文件写入失败")
	assert(EnemyBehavior.has_enemy(PROBE_ENEMY_ID), "新放进来的敌人应立刻可用")
	assert(EnemyBehavior.get_enemy_ids().has(PROBE_ENEMY_ID))
	var probe: Variant = EnemyBehavior.load_enemy(PROBE_ENEMY_ID)
	assert(probe != null, "新放进来的敌人应能按名字取到")
	assert(probe.get_enemy_id() == PROBE_ENEMY_ID)
	assert(probe.get_display_name() == "探针敌人")
	# 重写的钩子确实生效
	probe.on_combat_start()
	probe.prepare_enemy_intent(1)
	probe.on_enemy_act()
	probe.on_enemy_act()
	assert(probe.act_count == 2, "重写的钩子应被真的调用")
	assert(EnemyBehavior.load_all().has(PROBE_ENEMY_ID))

	# ---- 对方忘了 extends：跳过它，但不影响别的敌人、也不留泄漏 ----
	assert(_write_enemy_file(PROBE_BAD_ID, PROBE_BAD_SOURCE))
	assert(EnemyBehavior.load_enemy(PROBE_BAD_ID) == null, "没继承 EnemyBehavior 应被拒绝")
	var all_with_bad := EnemyBehavior.load_all()
	assert(not all_with_bad.has(PROBE_BAD_ID))
	assert(all_with_bad.has("example"), "一个坏文件不该影响其它敌人")

	# ---- 清理探针文件 ----
	assert(_remove_enemy_file(PROBE_ENEMY_ID))
	assert(_remove_enemy_file(PROBE_BAD_ID))
	assert(not EnemyBehavior.has_enemy(PROBE_ENEMY_ID), "探针文件应已删掉")

	print("Enemy library smoke test passed.")
	quit()


## 在 enemies/ 下写一个敌人文件（模拟第三方交付）。
func _write_enemy_file(enemy_id: String, source: String) -> bool:
	var file := FileAccess.open(EnemyBehavior.ENEMY_DIR + enemy_id + ".gd", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(source)
	file.close()
	return true


func _remove_enemy_file(enemy_id: String) -> bool:
	var path := ProjectSettings.globalize_path(EnemyBehavior.ENEMY_DIR + enemy_id + ".gd")
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(path) == OK
