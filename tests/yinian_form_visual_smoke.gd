extends SceneTree

## 一念三态外观与能量2 轨道冒烟测试。
## 覆盖：三态数据、49/50/100 形态判定、真实 InGame 在 50% 时的立绘 / 能量主图 /
## 三个能量2 轨道 / 神魔标签 / 卡框切换、悬停暂停、普通态与换角色时清理。
## 运行：godot --headless --script res://tests/yinian_form_visual_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"
const PASSIVE_GOD := "res://data/cards/yinian_passive_fati.tres"
const PASSIVE_DEMON := "res://data/cards/yinian_passive_luocha.tres"
const ROLE_ENERGY := "res://assets/textures/roles/yinian_energy.png"
const ENERGY_GOD := "res://assets/textures/roles/yinian_energy_god.png"
const ENERGY_DEMON := "res://assets/textures/roles/yinian_energy_demon.png"
const ORBIT_GOD := "res://assets/textures/roles/yinian_energy_god_orbit.png"
const ORBIT_DEMON := "res://assets/textures/roles/yinian_energy_demon_orbit.png"
const INGAME_GOD := "res://assets/textures/roles/yinian_ingame_god.png"
const INGAME_DEMON := "res://assets/textures/roles/yinian_ingame_demon.png"
const YINIAN_FRAME_DEFAULT := "res://assets/textures/cards/yinian_cardframe_default.png"
const YINIAN_FRAME_GOD := "res://assets/textures/cards/yinian_cardframe_god.png"
const YINIAN_FRAME_DEMON := "res://assets/textures/cards/yinian_cardframe_demon.png"
const YUNLAN_FRAME_DEFAULT := "res://assets/textures/cards/yunlan_cardframe_default.png"
const SAMPLE_CARD := "res://data/cards/yinian_jinzhongzhao.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _role_by_id(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SETTINGS) as RoleSelectSettings
	if settings == null:
		return null
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _open_screen(session: GameSession, role: RoleDefinition,
		passive: CardDefinition) -> Control:
	session.clear_level()
	session.select_role(role)
	session.select_passive_card(role, passive)
	var scene := load(IN_GAME_SCENE) as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame
	screen.call("start_battle", role, PackedStringArray(["changyou"]))
	await process_frame
	return screen


func _close_screen(screen: Control) -> void:
	root.remove_child(screen)
	# 立即释放，避免进程 quit 时 queue_free 尚未处理而遗留对象。
	screen.free()
	current_scene = null
	await process_frame


func _has_status(player: Node, indicator_id: String) -> bool:
	return player.get_node_or_null("StatusIcons/Status_%s" % indicator_id) != null


func _energy_button(screen: Control) -> TextureButton:
	return screen.get_node_or_null("HUD/HandArea/EnergyButton") as TextureButton


func _orbit_centers(button: TextureButton) -> Array[Vector2]:
	var centers: Array[Vector2] = []
	var layer := button.get_node_or_null("EnergyFormOrbit") as Control
	if layer == null:
		return centers
	for child in layer.get_children():
		var icon := child as TextureRect
		if icon != null:
			centers.append(icon.position + icon.size / 2.0)
	return centers


func _assert_orbit(screen: Control, button: TextureButton, role: RoleDefinition,
		form_id: String, orbit_path: String) -> void:
	var layer := button.get_node_or_null("EnergyFormOrbit") as Control
	assert(layer != null, "%s 形态应显示三个能量2 轨道" % form_id)
	assert(layer.get_child_count() == 3, "轨道应正好有 3 个能量2（实际 %d）" %
		layer.get_child_count())
	assert(layer.mouse_filter == Control.MOUSE_FILTER_IGNORE, "轨道层不应拦截鼠标")
	assert(layer.get_index() == 0, "轨道层应在计数文字下方，避免挡住觉醒百分比")
	assert(layer.get_node_or_null("EnergyFormOrbitIcon0") is TextureRect)
	var orbit_texture := load(orbit_path) as Texture2D
	for child in layer.get_children():
		var icon := child as TextureRect
		assert(icon != null, "轨道子节点应是 TextureRect")
		assert(icon.texture == orbit_texture, "轨道图标应取当前形态的能量2 图")
		assert(icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, "卫星图标不应吃鼠标")
		assert(icon.size.is_equal_approx(screen.in_game_settings.energy_form_orbit_icon_size),
			"卫星图标大小应取配置")
		assert(is_zero_approx(icon.rotation), "卫星图标自身应保持正向（不跟着公转自转）")
	var settings := screen.in_game_settings as InGameSettings
	var center := button.size / 2.0
	for point in _orbit_centers(button):
		# 图标位置每帧取整到整数像素，半径误差最大约 sqrt(2)/2 px。
		assert(absf(point.distance_to(center) - settings.energy_form_orbit_radius) <= 1.0,
			"卫星中心应在配置半径的圆上")
	var before := _orbit_centers(button)
	screen.call("_tick_energy_form_orbit", 0.25)
	var moved := false
	var after := _orbit_centers(button)
	for index in before.size():
		if not before[index].is_equal_approx(after[index]):
			moved = true
	assert(moved, "卫星应随时间绕中心旋转")
	screen.call("_on_energy_form_orbit_enter")
	var paused_before := _orbit_centers(button)
	screen.call("_tick_energy_form_orbit", 0.25)
	assert(paused_before == _orbit_centers(button), "悬停在能量按钮上时轨道应暂停")
	screen.call("_on_energy_form_orbit_exit")
	screen.call("_tick_energy_form_orbit", 0.25)
	assert(paused_before != _orbit_centers(button), "移出后轨道应继续旋转")
	assert(role.energy_orbit_texture_for_form(form_id) != null)


func _run_test() -> void:
	var role_settings := load(ROLE_SETTINGS) as RoleSelectSettings
	var yinian := _role_by_id("yinian")
	var yunlan := _role_by_id("yunlan")
	assert(yinian != null and yunlan != null, "角色列表应有一念与云岚")
	assert(yinian.has_form_visuals(), "一念应配置三态外观")
	assert(yinian.form_awakening_percent == 50, "一念应在觉醒 50% 切换神 / 魔形态")
	assert(yinian.energy_texture == load(ROLE_ENERGY), "普通态能量图应接入")
	assert(yinian.energy_texture_for_form("god") == load(ENERGY_GOD),
		"神化能量主图应接入")
	assert(yinian.energy_texture_for_form("demon") == load(ENERGY_DEMON),
		"魔化能量主图应接入")
	assert(yinian.ingame_texture_for_form("god") == load(INGAME_GOD),
		"神化局内立绘应接入")
	assert(yinian.ingame_texture_for_form("demon") == load(INGAME_DEMON),
		"魔化局内立绘应接入")
	assert(yinian.energy_orbit_texture_for_form("god") == load(ORBIT_GOD),
		"神化能量2 应接入")
	assert(yinian.energy_orbit_texture_for_form("demon") == load(ORBIT_DEMON),
		"魔化能量2 应接入")
	assert(yinian.energy_orbit_texture_for_form("default") == null,
		"普通态不应有环绕能量2")
	assert(yinian.energy_orbit_count == 3, "每个神 / 魔形态应环绕 3 个能量2")
	assert(yinian.card_frame_texture_for("default") == load(YINIAN_FRAME_DEFAULT),
		"一念普通态应接到新的默认卡框")
	assert(yinian.card_frame_texture_for("god") == load(YINIAN_FRAME_GOD),
		"一念神化卡框应接入")
	assert(yinian.card_frame_texture_for("demon") == load(YINIAN_FRAME_DEMON),
		"一念魔化卡框应接入")
	assert(yunlan.card_frame_texture_for("default") == load(YUNLAN_FRAME_DEFAULT),
		"云岚应接到新的默认卡框")
	for resource_path in [YINIAN_FRAME_DEFAULT, YINIAN_FRAME_GOD,
			YINIAN_FRAME_DEMON, YUNLAN_FRAME_DEFAULT]:
		var frame_texture := load(resource_path) as Texture2D
		assert(frame_texture != null, "卡框应存在：%s" % resource_path)
		assert(frame_texture.get_size() == Vector2(242, 372),
			"卡框应为 242×372：%s" % resource_path)

	for resource_path in [ROLE_ENERGY, ENERGY_GOD, ENERGY_DEMON, ORBIT_GOD, ORBIT_DEMON]:
		var texture := load(resource_path) as Texture2D
		assert(texture != null, "能量图应存在：%s" % resource_path)
		assert(texture.get_image().get_pixel(0, 0).a < 0.05,
			"能量图应去掉外部白底：%s" % resource_path)
	for resource_path in [INGAME_GOD, INGAME_DEMON]:
		var texture := load(resource_path) as Texture2D
		assert(texture != null, "形态立绘应存在：%s" % resource_path)
		assert(texture.get_size() == Vector2(600, 1000), "形态立绘应为 600×1000")
		assert(texture.get_image().get_pixel(0, 0).a < 0.05,
			"形态立绘应去掉白底：%s" % resource_path)
	for state in ["yin", "yang", "neutral"]:
		var texture := load("res://assets/textures/cards/wuji_cardframe_%s.png" % state) \
			as Texture2D
		assert(texture != null and texture.get_size() == Vector2(242, 372),
			"无极 %s 卡面应为 242×372" % state)
		assert(texture.get_image().get_pixel(0, 0).a < 0.05,
			"无极 %s 卡框外侧白底应透明" % state)

	# 纯逻辑：49% 普通，50% 起进入路线形态，100% 保持；非一念恒为 default。
	var logical := Battle.new()
	logical.role = yinian
	logical._yinian_route = "god"
	logical._yinian_awaken = 0
	assert(logical.current_form_id() == "default")
	logical._yinian_awaken = 49
	assert(logical.current_form_id() == "default", "49% 仍应是普通形态")
	logical._yinian_awaken = 50
	assert(logical.current_form_id() == "god", "50% 应切到神化")
	logical._yinian_awaken = 100
	assert(logical.current_form_id() == "god", "100% 应保持神化")
	logical._yinian_route = "demon"
	logical._yinian_awaken = 50
	assert(logical.current_form_id() == "demon", "50% 应切到魔化")
	logical.role = yunlan
	logical._yinian_route = ""
	logical._yinian_awaken = 100
	assert(logical.current_form_id() == "default", "非一念角色不应有神 / 魔形态")

	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "应有 RunSession")
	var passive_god := load(PASSIVE_GOD) as CardDefinition
	var passive_demon := load(PASSIVE_DEMON) as CardDefinition
	assert(passive_god != null and passive_demon != null)
	var sample_card := load(SAMPLE_CARD) as CardDefinition
	assert(sample_card != null, "应有用于卡框检查的一念卡牌")

	# ---- 神化：普通态 -> 45% -> 50% ----
	var screen := await _open_screen(session, yinian, passive_god)
	var battle := screen.call("battle") as Battle
	assert(battle.current_form_id() == "default", "开局应为普通形态")
	assert(screen.call("_frame_for_definition", sample_card) == load(YINIAN_FRAME_DEFAULT),
		"普通形态应显示一念默认卡框")
	assert(battle.yinian_route() == "god", "法天象地应选为神路线")
	var player := screen.get_node_or_null("Battlefield/Player") as StandingSprite
	var button := _energy_button(screen)
	assert(player != null and button != null)
	assert(not yinian.uses_energy, "一念应为不使用能量的角色")
	assert(battle.energy == 0 and battle.temporary_energy == 0
		and battle.secondary_energy == 0, "一念开局不应带入任何能量")
	assert(button.tooltip_text.contains("觉醒程度")
		and not button.tooltip_text.contains("当前可用"),
		"一念能量按钮提示应显示觉醒程度，而不是可用能量")
	battle.energy = 1
	assert(not battle.extract_point(), "一念不能提取能量")
	var energy_press := InputEventMouseButton.new()
	energy_press.button_index = MOUSE_BUTTON_LEFT
	energy_press.pressed = true
	screen.call("_on_energy_button_input", energy_press, 0)
	var energy_release := InputEventMouseButton.new()
	energy_release.button_index = MOUSE_BUTTON_LEFT
	energy_release.pressed = false
	screen.call("_on_energy_button_input", energy_release, 0)
	assert(battle.energy == 1 and int(battle.get("_extracted_points")) == 0,
		"点击能量按钮不应让一念提取或扣除能量")
	battle.energy = 0
	assert(player.texture == yinian.ingame_texture, "普通形态应使用现有局内立绘")
	assert(button.texture_normal == yinian.energy_texture, "普通形态应使用普通能量图")
	assert(button.get_node_or_null("EnergyFormOrbit") == null, "普通形态不应有能量2 轨道")
	assert(not _has_status(player, "shenhua") and not _has_status(player, "mohua"),
		"普通形态不应显示神 / 魔标签")
	battle._yinian_add(150)
	screen.call("_refresh_battle_hud")
	assert(battle.current_form_id() == "default", "45% 时仍应是普通形态")
	assert(screen.call("_frame_for_definition", sample_card) == load(YINIAN_FRAME_DEFAULT),
		"45% 时仍应使用默认卡框")
	assert(player.texture == yinian.ingame_texture, "45% 时仍用普通立绘")
	battle._yinian_add(20)
	await process_frame
	assert(battle.current_form_id() == "god", "50% 应进入神化形态")
	assert(screen.call("_frame_for_definition", sample_card) == load(YINIAN_FRAME_GOD),
		"神化应切到 god 卡框")
	assert(player.texture == load(INGAME_GOD), "神化应换神化立绘")
	assert(button.texture_normal == load(ENERGY_GOD), "神化应换能量主图")
	assert(_has_status(player, "shenhua"), "50% 后应显示神化标签")
	assert(not _has_status(player, "mohua"), "神路线不应显示魔化标签")
	var energy_caption := button.get_node_or_null("Caption") as Label
	assert(energy_caption != null and energy_caption.text == "51%",
		"形态切换不应丢掉觉醒百分比角标")
	var screen_settings := screen.in_game_settings as InGameSettings
	assert(energy_caption.position.y >= button.size.y / 2.0
		+ screen_settings.energy_form_orbit_radius
		+ screen_settings.energy_form_orbit_icon_size.y / 2.0,
		"觉醒百分比应放在能量2 轨道下方，不能被卫星覆盖")
	_assert_orbit(screen, button, yinian, "god", ORBIT_GOD)
	# 换角色（含置空）应清掉轨道与神魔标签。
	screen.call("show_role", null)
	await process_frame
	assert(button.get_node_or_null("EnergyFormOrbit") == null, "换角色应清掉轨道层")
	assert(not _has_status(player, "shenhua"), "换角色后不应残留神化标签")
	await _close_screen(screen)

	# ---- 魔化：直达 50%，验证魔化立绘 / 能量主图 / 能量2 / 标签 ----
	screen = await _open_screen(session, yinian, passive_demon)
	battle = screen.call("battle") as Battle
	player = screen.get_node_or_null("Battlefield/Player") as StandingSprite
	button = _energy_button(screen)
	assert(battle.yinian_route() == "demon", "伏魔罗刹应选为魔路线")
	battle._yinian_add(170)
	await process_frame
	assert(battle.current_form_id() == "demon", "魔路线 50% 应进入魔化形态")
	assert(screen.call("_frame_for_definition", sample_card) == load(YINIAN_FRAME_DEMON),
		"魔化应切到 demon 卡框")
	assert(player.texture == load(INGAME_DEMON), "魔化应换魔化立绘")
	assert(button.texture_normal == load(ENERGY_DEMON), "魔化应换能量主图")
	assert(_has_status(player, "mohua") and not _has_status(player, "shenhua"),
		"魔化只应显示魔化标签")
	_assert_orbit(screen, button, yinian, "demon", ORBIT_DEMON)
	await _close_screen(screen)

	print("yinian_form_visual_smoke: test passed")
	quit()
