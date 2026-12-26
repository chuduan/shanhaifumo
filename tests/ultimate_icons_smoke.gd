extends SceneTree

## 秘技图标接入冒烟：8 项秘技各有 512×512 圆形透明图标、路径映射正确且互不相同。
## 运行：godot --headless --path . --script res://tests/ultimate_icons_smoke.gd

const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"

func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应能加载角色选择配置")
	var roles := {}
	for role in settings.roles:
		if role != null:
			roles[role.role_id] = role

	var expected := {
		"yunlan_ultimate": "res://assets/textures/roles/yunlan_ultimate.png",
		"yunliu_jueqi": "res://assets/textures/roles/yunliu_jueqi.png",
		"baguaguidao": "res://assets/textures/roles/baguaguidao.png",
		"yinyang_daozhuan": "res://assets/textures/roles/yinyang_daozhuan.png",
		"wangyin_duanwang": "res://assets/textures/roles/wangyin_duanwang.png",
		"yinian_luocha": "res://assets/textures/roles/yinian_luocha.png",
		"yinian_jiushi": "res://assets/textures/roles/yinian_jiushi.png",
		"yinian_jingshi_wuliangjie":
			"res://assets/textures/roles/yinian_jingshi_wuliangjie.png",
	}
	var seen_textures := {}
	for ultimate_id in expected:
		var ultimate := _find_ultimate(roles, ultimate_id)
		assert(ultimate != null, "缺少秘技 %s" % ultimate_id)
		var path: String = expected[ultimate_id]
		var texture := load(path) as Texture2D
		assert(texture != null, "缺少图标文件 %s" % path)
		assert(ultimate.ultimate_texture == texture,
			"%s 的 ultimate_texture 应指向 %s" % [ultimate_id, path])
		assert(not seen_textures.has(texture),
			"%s 与其它秘技共用了同一张图标" % ultimate_id)
		seen_textures[texture] = true
		var image := texture.get_image()
		assert(image != null, "%s 的图标应可读取图像" % ultimate_id)
		assert(image.get_width() == 512 and image.get_height() == 512,
			"%s 的图标应为 512×512（实际 %s）" % [ultimate_id, image.get_size()])
		for corner in [Vector2i(0, 0), Vector2i(511, 0), Vector2i(0, 511),
				Vector2i(511, 511)]:
			assert(image.get_pixelv(corner).a <= 0.02,
				"%s 的图标四角应透明（%s 的 alpha=%.2f）" % [
					ultimate_id, corner, image.get_pixelv(corner).a])
		assert(image.get_pixel(256, 256).a >= 0.95,
			"%s 的图标中心应不透明" % ultimate_id)

	assert(seen_textures.size() == 8, "8 项秘技应各用一张不同图标")
	print("Ultimate icons smoke test passed.")
	quit()


func _find_ultimate(roles: Dictionary, ultimate_id: String) -> UltimateDefinition:
	for role in roles.values():
		for ultimate in role.ultimates:
			if ultimate != null and ultimate.ultimate_id == ultimate_id:
				return ultimate
	return null
