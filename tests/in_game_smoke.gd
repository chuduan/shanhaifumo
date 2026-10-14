extends SceneTree

## 局内界面冒烟测试：配置结构、场景节点、背景铺满、角色在左 / 敌人在右的落位。
## 运行：godot --headless --script res://tests/in_game_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const VIEWPORT := Vector2(1920, 1080)


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null)

	# 背景是**关卡阶段背景**（7 关 × 5 阶段，命名 level{关卡号}_{阶段号}_background.png）
	assert(settings.background_texture != null, "局内缺少阶段背景")
	assert(settings.background_texture.get_size() == VIEWPORT)
	assert(settings.background_texture.resource_path.begins_with(
		"res://assets/textures/levels/level"), "背景应取自关卡阶段背景")

	# ---- 角色在屏幕左半边、敌人在右半边，两区关于竖直中线对称 ----
	assert(settings.character_position.x < VIEWPORT.x / 2.0, "角色区域应在屏幕左半边")
	assert(settings.enemy_position.x > VIEWPORT.x / 2.0, "敌人区域应在屏幕右半边")
	assert(settings.character_position.y == settings.enemy_position.y, "两区的顶边应对齐")
	assert(settings.character_size == settings.enemy_size, "两区尺寸应一致")
	var left_center := settings.character_position.x + settings.character_size.x / 2.0
	var right_center := settings.enemy_position.x + settings.enemy_size.x / 2.0
	assert(is_equal_approx(VIEWPORT.x / 2.0 - left_center, right_center - VIEWPORT.x / 2.0),
		"角色区与敌人区应对称于屏幕中线")
	assert(settings.character_position.x + settings.character_size.x < settings.enemy_position.x,
		"两区不应横向重叠")
	# 两块区域都不该贴到屏幕边或底，给以后的 HUD / 手牌留位置
	assert(settings.character_position.x > 0.0 and settings.enemy_position.y > 0.0)
	assert(settings.character_position.y + settings.character_size.y < VIEWPORT.y)

	# ---- 角色贴图：必须与角色的 `ingame_texture` 是同一张（唯一来源在角色定义里） ----
	assert(settings.character_texture != null, "角色区域缺少贴图")
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(role_settings != null)
	var yunlan := role_settings.roles[0]
	assert(yunlan.role_id == "yunlan")
	assert(yunlan.ingame_texture != null, "云岚缺少局内形象贴图")
	assert(settings.character_texture == yunlan.ingame_texture,
		"局内角色贴图应与云岚的 ingame_texture 指向同一张")

	# ---- 敌人尚未制作：右侧留空 ----
	assert(settings.enemy_texture == null, "敌人还没做，右侧应留空")

	# ---- 场景 ----
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	assert(screen.name == "InGame")
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame

	assert(screen.size == VIEWPORT)

	var background := screen.get_node_or_null("Background") as TextureRect
	var character := screen.get_node_or_null("Character") as TextureRect
	var enemy := screen.get_node_or_null("Enemy") as TextureRect
	assert(background != null, "局内缺少背景节点")
	assert(character != null, "局内缺少角色节点")
	assert(enemy != null, "局内缺少敌人节点")

	assert(background.texture == settings.background_texture)
	assert(background.size == VIEWPORT, "背景应铺满整屏")
	assert(character.texture == settings.character_texture)
	assert(character.position == settings.character_position, "角色坐标与配置不符")
	assert(character.size == settings.character_size, "角色尺寸与配置不符")
	assert(character.position.x < VIEWPORT.x / 2.0, "角色应落在屏幕左侧")
	assert(enemy.texture == null, "敌人尚未制作，右侧应为空")
	assert(enemy.position == settings.enemy_position, "敌人坐标与配置不符")
	assert(enemy.size == settings.enemy_size, "敌人尺寸与配置不符")
	assert(enemy.position.x > VIEWPORT.x / 2.0, "敌人应落在屏幕右侧")

	# 立绘按比例居中缩放：以后换成任何画布的立绘都不会被拉变形
	assert(character.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	assert(enemy.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	# 这三个都是纯显示区域，必须忽略鼠标（以后 HUD 叠上来时才不会被吃掉点击）
	for area in [background, character, enemy]:
		assert(area.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s 不应吃鼠标" % area.name)

	# ---- show_role()：给「角色选择结果传进局内」预留的接线口 ----
	screen.show_role(yunlan)
	assert(character.texture == yunlan.ingame_texture)
	screen.show_role(null)
	assert(character.texture == null, "传入 null 时角色区域应留空")
	screen.show_role(yunlan)
	assert(character.texture == yunlan.ingame_texture)

	print("In game smoke test passed.")
	quit()
