extends SceneTree

## 敌人美术接入冒烟测试：领主立绘按约定路径解析、多形态变体键随阶段 / 形态 / 场地变化、
## 战斗场景按「关-阶段-变体」候选顺序取到真实图、网瘾少年的贴图槽位齐全。
## 运行：godot --headless --path . --script res://tests/enemy_art_smoke.gd

const ENEMY_TEXTURE_DIR := "res://assets/textures/enemies/"
const ROLE_PATH := "res://data/roles/wangyinshaonian.tres"


func _initialize() -> void:
	_check_lord_variants()
	_check_lord_textures()
	_check_scene_candidates()
	_check_wangyin_role()
	print("Enemy art smoke test passed.")
	quit()


func _behavior(enemy_id: String) -> EnemyBehavior:
	var script := load("res://enemies/%s.gd" % enemy_id) as Script
	assert(script != null, "应能加载敌人行为 %s" % enemy_id)
	return script.new() as EnemyBehavior


## 变体键随阶段（九尾狐）、形态（马腹）、场地（蜚）变化。
func _check_lord_variants() -> void:
	var fox := _behavior("jiuweihu")
	fox.on_combat_start(null)
	assert(fox.art_variant_key() == "three_tail",
		"九尾狐第一阶段应是三尾（实际「%s」）" % fox.art_variant_key())
	fox.on_stage_changed(1)
	assert(fox.art_variant_key() == "six_tail",
		"九尾狐第二阶段应换成六尾（实际「%s」）" % fox.art_variant_key())
	fox.on_stage_changed(2)
	assert(fox.art_variant_key() == "nine_tail",
		"九尾狐第三阶段应换成九尾（实际「%s」）" % fox.art_variant_key())

	var mafu := _behavior("mafu")
	mafu.on_combat_start(null)
	assert(mafu.art_variant_key() == "human",
		"马腹起手应是人形态（实际「%s」）" % mafu.art_variant_key())
	mafu.on_status_reached_zero("mafu_omen")
	assert(mafu.art_variant_key() == "tiger",
		"马腹征兆归零应切成虎形态（实际「%s」）" % mafu.art_variant_key())

	var fei := _behavior("fei")
	assert(fei.art_variant_key() == "",
		"蜚换场前不应有场地变体（实际「%s」）" % fei.art_variant_key())
	fei.set_visual_field(2)
	assert(fei.art_variant_key() == "field2",
		"蜚的场地二应收敛为 field2（实际「%s」）" % fei.art_variant_key())


## 领主立绘按「显式路径 → 变体图 → texture.png」解析，且文件真实存在。
func _check_lord_textures() -> void:
	var lords := {
		"jiuweihu": "three_tail.png",
		"fei": "texture.png",
		"mafu": "human.png",
		"zhuhuai": "texture.png",
		"zhulong": "texture.png",
		"gu": "texture.png",
		"qinpei": "texture.png",
	}
	for enemy_id in lords:
		var behavior := _behavior(enemy_id)
		behavior.on_combat_start(null)
		var expected: String = ENEMY_TEXTURE_DIR + enemy_id + "/" + lords[enemy_id]
		assert(behavior.art_texture_candidates().has(expected),
			"%s 的候选路径应包含 %s" % [enemy_id, expected])
		assert(ResourceLoader.exists(expected), "%s 的立绘应存在：%s" % [enemy_id, expected])
		assert(behavior.get_texture() != null, "%s 应能取到立绘" % enemy_id)

	for variant in ["three_tail", "six_tail", "nine_tail"]:
		var path: String = ENEMY_TEXTURE_DIR + "jiuweihu/" + variant + ".png"
		assert(ResourceLoader.exists(path), "九尾狐的 %s 立绘应存在：%s" % [variant, path])
	assert(ResourceLoader.exists(ENEMY_TEXTURE_DIR + "mafu/tiger.png"),
		"马腹的虎形态立绘应存在")


func _first_existing(paths: PackedStringArray) -> String:
	for path in paths:
		if ResourceLoader.exists(path):
			return path
	return ""


func _check_scene_candidates() -> void:
	var game_script := load("res://scripts/in_game.gd") as Script
	assert(game_script != null, "应能加载 in_game.gd 以取场景候选路径")
	var game = game_script.new()
	assert(game != null, "应能实例化 in_game.gd")

	var with_variant: PackedStringArray = game.scene_background_candidates(0, 5, "nine_tail")
	assert(with_variant.size() == 4,
		"带变体时应有 4 档候选（实际 %d）" % with_variant.size())
	assert(with_variant[0].ends_with("level0_5_nine_tail_background.png"),
		"首选应是「关_阶段_变体」，实际 %s" % with_variant[0])
	assert(with_variant[3].ends_with("level0_background.png"),
		"最后一档应是「关」通用图，实际 %s" % with_variant[3])

	var plain: PackedStringArray = game.scene_background_candidates(3, 2, "")
	assert(plain.size() == 2, "无变体时应只有 2 档候选（实际 %d）" % plain.size())
	assert(plain[1].ends_with("level3_background.png"),
		"无变体时最后应是通用图，实际 %s" % plain[1])

	_expect_background(game, 0, 1, "", "level0_background.png")
	_expect_background(game, 0, 5, "three_tail", "level0_5_three_tail_background.png")
	_expect_background(game, 1, 5, "field2", "level1_5_field2_background.png")
	_expect_background(game, 2, 5, "tiger", "level2_5_tiger_background.png")
	_expect_background(game, 3, 5, "", "level3_background.png")
	_expect_background(game, 4, 5, "", "level4_5_background.png")
	_expect_background(game, 5, 3, "", "level5_background.png")

	_expect_ground(game, 0, 1, "", "battle_ground_0.png")
	_expect_ground(game, 0, 5, "six_tail", "battle_ground_0_5_six_tail.png")
	_expect_ground(game, 1, 5, "field3", "battle_ground_1_5_field3.png")
	_expect_ground(game, 2, 5, "human", "battle_ground_2_5_human.png")
	_expect_ground(game, 4, 5, "", "battle_ground_4_5.png")

	game.free()


func _expect_background(game, level_number: int, stage_number: int, variant: String,
		expected_file: String) -> void:
	var hit: String = _first_existing(
		game.scene_background_candidates(level_number, stage_number, variant))
	assert(hit.ends_with(expected_file),
		"关卡 %d 阶段 %d（变体「%s」）应取到 %s，实际「%s」" % [
			level_number, stage_number, variant, expected_file, hit])


func _expect_ground(game, level_number: int, stage_number: int, variant: String,
		expected_file: String) -> void:
	var hit: String = _first_existing(
		game.scene_ground_candidates(level_number, stage_number, variant))
	assert(hit.ends_with(expected_file),
		"关卡 %d 阶段 %d（变体「%s」）的地面应取到 %s，实际「%s」" % [
			level_number, stage_number, variant, expected_file, hit])


## 网瘾少年的贴图槽位换成了终稿美术，电量图标已挂到 energy_texture。
func _check_wangyin_role() -> void:
	var role := load(ROLE_PATH) as RoleDefinition
	assert(role != null, "网瘾少年的角色资源应能加载")
	assert(role.energy_texture != null, "网瘾少年的电量图标应挂到 energy_texture")
	assert(role.energy_texture.get_size().x == 128.0,
		"电量图标长边应是 128（实际 %s）" % role.energy_texture.get_size())
	assert(role.ingame_texture != null, "网瘾少年要有局内形象")
	assert(role.ingame_texture.get_size().y == 640.0,
		"局内形象高度应是 640（实际 %s）" % role.ingame_texture.get_size())
	assert(role.ingame_texture.get_size().x <= 480.0,
		"局内形象宽度不该超过 480（实际 %s）" % role.ingame_texture.get_size())
	assert(role.silhouette_texture != null, "网瘾少年要有剪影")
	assert(role.silhouette_texture.get_size() == Vector2(1024, 1024),
		"剪影应是 1024×1024（实际 %s）" % role.silhouette_texture.get_size())
	# 局内形象必须带透明通道，否则战斗里会是一整块方底图（其他三个角色都是透明的）
	var image := role.ingame_texture.get_image()
	assert(image != null and image.detect_alpha(),
		"局内形象要有 alpha 通道（不该是不透明方图）")