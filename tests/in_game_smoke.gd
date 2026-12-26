extends SceneTree

## 战斗场景冒烟测试：**静态布局与默认场景**是否符合设计文档（05_ui_hud.md 的「战斗场景约定」）。
## 运行：godot --headless --script res://tests/in_game_smoke.gd
##
## 覆盖：16:9 画布、背景铺满、地面存在且脚底贴地、玩家在左 / 敌群在右、
## 多个敌人时互不重叠且不越界、中央战场没有常驻 UI、HUD 位置与三态、
## 手牌槽在能量与秘技之间、污染值悬浮显示，以及默认占位战斗布局。

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const IN_GAME_SETTINGS := "res://data/in_game_settings.tres"
const TEST_DECK := preload("res://tests/test_deck.gd")
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const VIEWPORT := Vector2(1920, 1080)
## 中央战场（设计文档 2 节）：这里不放常驻 UI。
const CENTER_FIELD := Rect2(400, 180, 1100, 500)
## 设计文档 2 节给的脚底范围。
const FOOT_MIN_Y := 700.0
const FOOT_MAX_Y := 820.0
## 屏幕边缘安全边距下限（设计文档 1 节：16–28 px）。
const MIN_MARGIN := 16.0


func _initialize() -> void:
	call_deferred("_run_test")


func _rect_of(control: Control) -> Rect2:
	return Rect2(control.global_position, control.size)


## 控件**在屏幕上占的矩形**：把 `scale` 也算进去（手牌里的卡面是缩放显示的）。
func _visual_rect(control: Control) -> Rect2:
	var scale := control.get_global_transform().get_scale()
	return Rect2(control.global_position, control.size * scale)


func _assert_on_ground(rect: Rect2, ground: Rect2, label: String) -> void:
	var foot_y := rect.position.y + rect.size.y
	assert(foot_y >= FOOT_MIN_Y and foot_y <= FOOT_MAX_Y,
		"%s 的脚底 y=%.1f 应落在设计文档的 %.0f–%.0f" % [label, foot_y, FOOT_MIN_Y, FOOT_MAX_Y])
	assert(foot_y <= ground.position.y + ground.size.y, "%s 的脚底不该掉到地面带下方" % label)
	assert(rect.position.y < ground.position.y + ground.size.y,
		"%s 应站在地面上（与地面带有交集）" % label)


func _run_test() -> void:
	var settings := load(IN_GAME_SETTINGS) as InGameSettings
	assert(settings != null, "应有 data/in_game_settings.tres")

	# ---- 16:9 画布 ----
	assert(is_equal_approx(VIEWPORT.x / VIEWPORT.y, 16.0 / 9.0), "设计空间应是 16:9")
	assert(ProjectSettings.get_setting("display/window/size/viewport_width") == int(VIEWPORT.x))
	assert(ProjectSettings.get_setting("display/window/size/viewport_height") == int(VIEWPORT.y))
	assert(ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items",
		"拉伸模式应让整块画布按比例缩放（16:9 之外只是加黑边，不会错位）")

	# ---- 背景与地面 ----
	# 美术画布不必等于显示尺寸：背景与地面都按显示矩形拉伸，所以这里校验**宽高比一致**
	# （比例不同才会变形错位），不再要求像素尺寸相同。
	assert(settings.background_texture != null, "缺少阶段背景")
	assert(_aspect_matches(settings.background_texture.get_size(), VIEWPORT),
		"背景宽高比应与 16:9 设计空间一致（实际 %s）" % settings.background_texture.get_size())
	assert(settings.background_texture.resource_path.begins_with(
		"res://assets/textures/levels/level"), "背景应取自关卡背景")

	assert(settings.ground_texture != null, "缺少战斗地面")
	assert(_aspect_matches(settings.ground_texture.get_size(), settings.ground_rect.size),
		"地面贴图宽高比应与显示区域一致（实际 %s，显示 %s）" % [
			settings.ground_texture.get_size(), settings.ground_rect.size])
	# 每关一张通用地面：battle_ground_{关卡号}.png（领主变体另见 enemy_art 测试）
	assert(settings.ground_texture.resource_path ==
		"res://assets/textures/battle/battle_ground_0.png",
		"地面贴图应沿用关卡编号（实际 %s）" % settings.ground_texture.resource_path)
	for level in range(7):
		var ground_path := "res://assets/textures/battle/battle_ground_%d.png" % level
		assert(FileAccess.file_exists(ground_path), "缺少地面贴图 %s" % ground_path)
		var ground_texture := load(ground_path) as Texture2D
		assert(ground_texture != null and
			_aspect_matches(ground_texture.get_size(), settings.ground_rect.size),
			"%s 的宽高比应与显示区域一致（站立线必须画在同一位置）" % ground_path)
		var level_bg_path := "res://assets/textures/levels/level%d_background.png" % level
		assert(FileAccess.file_exists(level_bg_path), "缺少关卡背景 %s" % level_bg_path)
	assert(settings.ground_rect.position.y > 0.0 and settings.ground_rect.end.y <= VIEWPORT.y)
	assert(settings.ground_rect.size.x == VIEWPORT.x, "地面应横贯整屏")

	# ---- 玩家：左半边、脚底贴地 ----
	assert(settings.character_texture != null, "缺少玩家贴图")
	assert(settings.character_foot.x < VIEWPORT.x / 2.0, "玩家应在屏幕左半边")
	assert(settings.character_foot.y >= FOOT_MIN_Y and settings.character_foot.y <= FOOT_MAX_Y,
		"玩家的脚底线应在设计范围内")
	assert(settings.character_max_size.x > 0.0 and settings.character_max_size.y > 0.0)

	# ---- 敌群：右半边、支持多个、互不重叠、不越界 ----
	assert(settings.enemy_texture != null, "缺少敌人占位贴图")
	assert(settings.enemy_area_rect.position.x > VIEWPORT.x / 2.0, "敌群应在屏幕右半边")
	assert(settings.enemy_area_rect.end.x <= VIEWPORT.x - MIN_MARGIN, "敌群不该贴到屏幕右边缘")
	assert(settings.enemy_default_count >= 2, "默认应有多个敌人（验证多敌人布局）")
	assert(settings.enemy_max_size == Vector2(264, 396),
		"敌人整体放大 20%：落位框应为 264×396（实际 %s）" % str(settings.enemy_max_size))
	assert(settings.enemy_health_bar_size.x > 0.0 and settings.enemy_health_bar_size.y > 0.0,
		"敌人血条尺寸应为正数")
	assert(settings.enemy_health_bar_gap >= 0.0, "敌人血条与贴图间隔不能为负")
	assert(settings.enemy_two_left_rise > 0.0, "两只敌人时左侧应有一个上移量")
	for count in [1, 2, 3, 5, 7]:
		var layout := settings.enemy_layout(count)
		assert(layout.size() == count, "敌群落位数量应等于请求数量")
		var previous_right := -INF
		for index in count:
			var slot: Dictionary = layout[index]
			var foot: Vector2 = slot["foot"]
			var max_size: Vector2 = slot["max_size"]
			assert(foot.x > VIEWPORT.x / 2.0, "%d 个敌人时第 %d 个应在右半边" % [count, index])
			# 两只敌人时左侧（index 0）允许低于旧的 700 下限：为避开手牌区故意上移。
			var min_foot_y := FOOT_MIN_Y
			if count == 2 and index == 0:
				min_foot_y = settings.enemy_area_rect.end.y - settings.enemy_two_left_rise
				var status_bottom := foot.y + settings.enemy_health_bar_gap \
					+ settings.enemy_health_bar_size.y \
					+ settings.enemy_status_vertical_gap \
					+ settings.status_icon_size.y
				assert(status_bottom <= settings.hand_area_rect.position.y,
					"两只敌人时左侧敌人的名 / 血条 / 状态图标不应压进手牌区（底 %.1f > 顶 %.1f）"
					% [status_bottom, settings.hand_area_rect.position.y])
			assert(foot.y >= min_foot_y and foot.y <= FOOT_MAX_Y,
				"%d 个敌人时第 %d 个脚底 y=%.1f 超出设计范围" % [count, index, foot.y])
			assert(foot.y <= settings.enemy_area_rect.end.y, "脚底不该低于敌群区域底边")
			# 用真实贴图算出显示尺寸，验证横向不重叠、不越界
			var shown: Vector2 = _fitted_size(settings.enemy_texture, max_size)
			var left := foot.x - shown.x / 2.0
			assert(left > previous_right, "%d 个敌人时第 %d 个与上一个横向重叠" % [count, index])
			previous_right = foot.x + shown.x / 2.0
			assert(previous_right <= settings.enemy_area_rect.end.x + MIN_MARGIN,
				"%d 个敌人时第 %d 个越出敌群区域" % [count, index])

	# ---- 手牌区：居中、在能量与秘技之间、不越出屏幕 ----
	var hand_positions := settings.hand_slot_positions(settings.hand_slot_count)
	assert(hand_positions.size() == settings.hand_slot_count)
	var hand_rect := settings.hand_area_rect
	for index in hand_positions.size():
		var slot_rect := Rect2(hand_positions[index], settings.hand_slot_size)
		assert(hand_rect.encloses(slot_rect), "手牌槽 %d 应在手牌区之内" % index)
		assert(slot_rect.end.y <= VIEWPORT.y - 12.0, "手牌槽 %d 底边应离屏幕底部留边" % index)
		if index > 0:
			assert(slot_rect.position.x >= hand_positions[index - 1].x, "手牌槽应从左到右排列")
	# 手牌多到放不下时自动收紧，不越界
	var crowded := settings.hand_slot_positions(12)
	assert(hand_rect.encloses(Rect2(crowded[crowded.size() - 1], settings.hand_slot_size)),
		"手牌很多时也该留在手牌区内")
	# 手牌变多（无极 8 张）时不能盖住两侧的能量 / 秘技圆圈（决策 #123）
	var energy_slot: HudSlotDefinition = null
	var ultimate_slot: HudSlotDefinition = null
	for definition in settings.hud_slots:
		if definition.slot_id == "EnergyButton":
			energy_slot = definition
		elif definition.slot_id == "UltimateButton":
			ultimate_slot = definition
	assert(energy_slot != null and ultimate_slot != null, "应有能量与秘技 HUD 定义")
	for count in [4, 8, 12]:
		for position in settings.hand_slot_positions(count):
			var slot_rect := Rect2(position, settings.hand_slot_size)
			assert(not slot_rect.intersects(
				Rect2(energy_slot.position, energy_slot.size)),
				"%d 张手牌时不能盖住能量圆圈" % count)
			assert(not slot_rect.intersects(
				Rect2(ultimate_slot.position, ultimate_slot.size)),
				"%d 张手牌时不能盖住秘技圆圈" % count)

	# ---- HUD 元素定义 ----
	var hud_ids: Array[String] = []
	for definition in settings.hud_slots:
		assert(definition != null)
		hud_ids.append(definition.slot_id)
		assert(definition.texture_normal != null, "%s 缺少普通态贴图" % definition.slot_id)
		assert(definition.size.x > 0.0 and definition.size.y > 0.0)
		var slot_rect := Rect2(definition.position, definition.size)
		assert(not slot_rect.intersects(CENTER_FIELD),
			"%s 不该占在中央战场里（设计文档要求中间留白）" % definition.slot_id)
		assert(slot_rect.position.x >= 0.0 and slot_rect.end.x <= VIEWPORT.x,
			"%s 横向越出画布" % definition.slot_id)
		assert(slot_rect.position.y >= 0.0 and slot_rect.end.y <= VIEWPORT.y,
			"%s 纵向越出画布" % definition.slot_id)
	for required in ["DeckButton", "SettingsButton", "EnemyHealthBarButton",
			"DrawPile", "DiscardPile", "ExhaustPile", "EnergyButton", "UltimateButton",
			"EndTurnButton"]:
		assert(required in hud_ids, "缺少 HUD 元素 %s" % required)

	# 卡组与设置：右上角、尺寸接近
	var deck := settings.find_hud_slot("DeckButton")
	var gear := settings.find_hud_slot("SettingsButton")
	var health_bar_slot := settings.find_hud_slot("EnemyHealthBarButton")
	assert(deck.position.y == gear.position.y, "卡组与设置应在同一水平线")
	assert(deck.position.x < gear.position.x, "卡组在设置左侧")
	assert(gear.position.y == health_bar_slot.position.y, "血条按钮应与其他右上角按钮同高")
	assert(gear.position.x < health_bar_slot.position.x, "血条按钮应位于设置按钮右侧")
	assert(deck.position.y <= 40.0, "右上角按钮应贴近顶部")
	assert(deck.size == gear.size, "卡组与设置应尺寸一致")
	assert(gear.size == health_bar_slot.size, "右上角按钮应尺寸一致")
	assert(deck.size.x <= 80.0 and deck.size.x >= 48.0, "右上角按钮应紧凑（约 64×64）")
	assert(Rect2(health_bar_slot.position, health_bar_slot.size).end.x
		<= VIEWPORT.x - MIN_MARGIN, "血条按钮应留出屏幕右边距")
	assert(health_bar_slot.caption_text == "血条", "血条按钮应有明确标签")
	assert(gear.texture_normal != null
		and gear.texture_normal.resource_path.ends_with("hud_settings_button.png"),
		"设置按钮应使用新的齿轮图标贴图（实际 %s）" % str(gear.texture_normal.resource_path if gear.texture_normal != null else null))

	# 牌堆：抽牌 / 弃牌在**左下角**、消耗牌堆在**右下角**，三个都贴屏幕底部
	var draw_pile := settings.find_hud_slot("DrawPile")
	var discard_pile := settings.find_hud_slot("DiscardPile")
	var exhaust_pile := settings.find_hud_slot("ExhaustPile")
	for pile in [draw_pile, discard_pile, exhaust_pile]:
		assert(pile.size == draw_pile.size, "三个牌堆应同尺寸")
		var pile_rect := Rect2(pile.position, pile.size)
		# 「放在底部」：底边离屏幕底不超过 40px（原来悬在半空，太靠上）
		assert(pile_rect.end.y >= VIEWPORT.y - 40.0,
			"%s 应贴屏幕底部（底边 y=%.1f）" % [pile.slot_id, pile_rect.end.y])
		assert(pile_rect.end.y <= VIEWPORT.y, "%s 不该被屏幕裁掉" % pile.slot_id)
		assert(pile_rect.position.y > VIEWPORT.y / 2.0, "%s 应在屏幕下半部" % pile.slot_id)
		# 短标签画在图标**上方**：放下面会被屏幕边缘裁掉
		assert(pile.caption_rect.position.y < 0.0,
			"%s 的短标签应画在图标上方（放到下面会被裁掉）" % pile.slot_id)
		assert(not pile.caption_text.is_empty(), "%s 需要短标签" % pile.slot_id)
	# 抽牌 + 弃牌：都贴左边、彼此紧凑相邻
	assert(draw_pile.position.x <= 24.0, "抽牌堆应贴左边")
	assert(draw_pile.position.y == discard_pile.position.y, "抽牌与弃牌应同高")
	assert(discard_pile.position.x - draw_pile.position.x == draw_pile.size.x + 12.0,
		"抽牌与弃牌应紧凑相邻（间距 12px）")
	assert(Rect2(draw_pile.position, draw_pile.size).end.x < hand_rect.position.x,
		"左下角的牌堆应在手牌区左侧")
	# 消耗牌堆：贴右边
	var exhaust_rect := Rect2(exhaust_pile.position, exhaust_pile.size)
	assert(exhaust_rect.position.x > hand_rect.end.x, "消耗牌堆应移出手牌区、落在右侧")
	assert(exhaust_rect.end.x >= VIEWPORT.x - 24.0, "消耗牌堆应贴右边")
	assert(exhaust_rect.end.x <= VIEWPORT.x, "消耗牌堆不该越出屏幕")
	# 不能和同一角的回合结束按钮 / 秘技圆圈相撞
	var end_turn := settings.find_hud_slot("EndTurnButton")
	assert(end_turn.texture_normal != null
		and end_turn.texture_normal.resource_path.ends_with("hud_end_turn_normal.png"),
		"回合结束按钮应使用新的木板按钮贴图")
	var end_turn_rect := Rect2(end_turn.position, end_turn.size)
	assert(not exhaust_rect.intersects(end_turn_rect), "消耗牌堆不该压住回合结束按钮")
	var ultimate_for_pile := settings.find_hud_slot("UltimateButton")
	assert(not exhaust_rect.intersects(Rect2(ultimate_for_pile.position, ultimate_for_pile.size)),
		"消耗牌堆不该压住秘技圆圈")

	# 能量在左下角、秘技在右下角：都在手牌区**内侧**、紧贴手牌块，且关于屏幕中线对称
	var energy := settings.find_hud_slot("EnergyButton")
	var ultimate := settings.find_hud_slot("UltimateButton")
	var energy_rect := Rect2(energy.position, energy.size)
	var ultimate_rect := Rect2(ultimate.position, ultimate.size)
	assert(hand_rect.encloses(energy_rect), "能量圆圈应在手牌区内（左下角）")
	assert(hand_rect.encloses(ultimate_rect), "秘技圆圈应在手牌区内（右下角）")
	assert(energy.size == ultimate.size, "能量与秘技应同尺寸（都是小圆圈）")
	assert(energy.size.x == energy.size.y, "能量图标应是正方形画布上的圆")
	assert(energy.size == Vector2(118, 118), "能量圆圈应放大到 118×118")
	assert(not energy_rect.intersects(ultimate_rect))
	for slot_rect in [energy_rect, ultimate_rect]:
		for index in hand_positions.size():
			assert(not slot_rect.intersects(Rect2(hand_positions[index], settings.hand_slot_size)),
				"手牌不该盖住能量 / 秘技圆圈")
	# 两个圆圈都靠向中间：与手牌块两端的间距要小且相等
	var first_slot := Rect2(hand_positions[0], settings.hand_slot_size)
	var last_slot := Rect2(hand_positions[hand_positions.size() - 1], settings.hand_slot_size)
	var left_gap := first_slot.position.x - energy_rect.end.x
	var right_gap := ultimate_rect.position.x - last_slot.end.x
	assert(left_gap > 0.0 and left_gap <= 32.0, "能量圆圈应紧贴手牌块左端（实际间距 %.1f）" % left_gap)
	assert(right_gap > 0.0 and right_gap <= 32.0, "秘技圆圈应紧贴手牌块右端（实际间距 %.1f）" % right_gap)
	assert(is_equal_approx(left_gap, right_gap), "两侧间距应相等，两个圆圈对称")
	var energy_center := energy_rect.position.x + energy_rect.size.x / 2.0
	var ultimate_center := ultimate_rect.position.x + ultimate_rect.size.x / 2.0
	assert(is_equal_approx(VIEWPORT.x / 2.0 - energy_center, ultimate_center - VIEWPORT.x / 2.0),
		"能量与秘技应关于屏幕中线对称")
	# 秘技圆圈的贴图来自角色（`role_icon`），占位阶段不做禁用观感——否则图案会被压暗看不清
	assert(energy.role_icon == HudSlotDefinition.RoleIcon.ENERGY, "能量圆圈应显示角色的能量图案")
	assert(ultimate.role_icon == HudSlotDefinition.RoleIcon.ULTIMATE, "秘技圆圈应显示角色的秘技图案")
	assert(not energy.dimmed and not ultimate.dimmed, "占位阶段不该把图案压暗")
	assert(settings.hud_icon_hover_modulate.v > 1.0, "悬停应更亮（单态贴图靠明暗表态）")
	assert(settings.hud_icon_pressed_modulate.v < 1.0, "按下应更暗")

	# 回合结束：右下角、在手牌区右侧、**在消耗牌堆上方**（两者都在右下角，不能相撞）
	assert(end_turn_rect.position.x > hand_rect.end.x - 40.0, "回合结束应在右侧")
	assert(end_turn_rect.position.y > VIEWPORT.y / 2.0, "回合结束应在屏幕下半部")
	assert(end_turn_rect.end.x <= VIEWPORT.x - 16.0, "回合结束不该贴屏幕右边")
	assert(not end_turn_rect.intersects(ultimate_rect), "回合结束不该覆盖秘技圆圈")
	assert(end_turn_rect.end.y <= exhaust_rect.position.y, "回合结束应完全在消耗牌堆上方")
	# 还要让开消耗牌堆**上方那行短标签**，否则标签会被按钮压住
	assert(end_turn_rect.end.y <= exhaust_pile.position.y + exhaust_pile.caption_rect.position.y,
		"回合结束不该压住消耗牌堆的短标签")
	assert(not end_turn.label_text.is_empty(), "回合结束按钮需要文字")

	# 默认卡组是空的（决策 #95）：走界面的测试要先把一份完整卡组存进 RunSession
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null, "项目应注册 RunSession 单例")
	assert(session.save_deck_for_role(settings.character_role, TEST_DECK.thunder_deck(10)),
		"应能把一份掌心雷卡组存进本次运行（断言的是掌心雷的具体数值）")

	# ---- 场景：节点结构、落位、绘制顺序 ----
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null, "应有 scenes/InGame.tscn")
	var screen := scene.instantiate() as Control
	assert(screen.name == "InGame")
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame

	assert(screen.size == VIEWPORT, "战斗场景应铺满 1920×1080")
	var background := screen.get_node_or_null("Background") as TextureRect
	var ground := screen.get_node_or_null("Ground") as TextureRect
	var battlefield := screen.get_node_or_null("Battlefield") as Control
	var player := screen.get_node_or_null("Battlefield/Player") as TextureRect
	var enemies := screen.get_node_or_null("Battlefield/Enemies") as Control
	assert(background != null and ground != null and battlefield != null)
	assert(player != null and enemies != null)
	assert(background.texture == settings.background_texture and background.size == VIEWPORT)
	assert(ground.texture == settings.ground_texture)
	assert(ground.position == settings.ground_rect.position and ground.size == settings.ground_rect.size)
	# 前景羽化：Ground 必须挂上 shader 材质，高度按配置像素换算成 UV 比例。
	var ground_material := ground.material as ShaderMaterial
	assert(ground_material != null and ground_material.shader != null,
		"地面应挂羽化材质（前景与背景接缝不做硬边）")
	var feather_ratio: float = ground_material.get_shader_parameter("feather_height")
	assert(absf(feather_ratio - settings.ground_feather_height / settings.ground_rect.size.y) <= 0.001,
		"羽化高度应按 ground_rect 高度换算（实际 %s）" % feather_ratio)
	for area in [background, ground, battlefield, player, enemies]:
		assert((area as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"%s 是纯显示区域，不该吃鼠标" % area.name)

	# 绘制顺序：背景 → 地面 → 战场 → 环境特效 → HUD → 瞄准层 → 提取炁图标层 → 弃牌层 → 卡牌打出特效层 → 飞行层
	var order: Array[String] = []
	for child in screen.get_children():
		order.append(child.name)
	assert(order == [
		"Background", "Ground", "Battlefield", "EnvironmentOverlay", "Snowfall",
		"HUD", "AimLayer", "ExtractedEnergyLayer",
		"DiscardLayer", "CardPlayFxLayer", "UltimatePlayFxLayer", "CardFlightLayer",
	],
		"绘制顺序不对：%s" % [order])

	# 玩家：脚底贴地、横向居中、在左半边
	assert(player.texture == settings.character_texture)
	_assert_on_ground(_rect_of(player), settings.ground_rect, "玩家")
	assert(is_equal_approx(player.global_position.y + player.size.y, settings.character_foot.y),
		"玩家脚底应正好压在地面线上")
	assert(is_equal_approx(player.global_position.x + player.size.x / 2.0, settings.character_foot.x),
		"玩家应横向居中于脚底中心")
	assert(player.global_position.x < VIEWPORT.x / 2.0, "玩家应在屏幕左侧")
	var player_rect := _rect_of(player)
	for index in hand_positions.size():
		assert(not player_rect.intersects(Rect2(hand_positions[index], settings.hand_slot_size)),
			"手牌不该盖住玩家")

	# 敌群：默认多个、都站在地面上、彼此不重叠，血条默认隐藏
	assert(screen.enemy_count() == settings.enemy_default_count,
		"默认敌人数应为 %d（实际 %d）" % [settings.enemy_default_count, screen.enemy_count()])
	assert(screen.enemy_count() >= 2, "应有多个敌人")
	var enemy_rects: Array[Rect2] = []
	for index in screen.enemy_count():
		var enemy := enemies.get_child(index) as TextureRect
		assert(enemy != null and enemy.name == "Enemy%d" % index)
		assert(enemy.texture == settings.enemy_texture, "敌人应使用占位贴图")
		var enemy_rect := _rect_of(enemy)
		_assert_on_ground(enemy_rect, settings.ground_rect, "敌人 %d" % index)
		assert(enemy_rect.position.x > VIEWPORT.x / 2.0, "敌人在屏幕右侧")
		for other in enemy_rects:
			assert(not enemy_rect.intersects(other), "敌人 %d 与相邻敌人重叠" % index)
		enemy_rects.append(enemy_rect)
		var health_bar := enemy.get_node_or_null("HealthBar") as Control
		assert(health_bar != null, "每个敌人都应有独立血条")
		assert(not health_bar.visible, "敌人血条默认隐藏")
		assert(is_equal_approx(health_bar.position.x + health_bar.size.x / 2.0,
			enemy.size.x / 2.0), "敌人血条应横向居中")
		assert(health_bar.position.y >= enemy.size.y, "敌人血条应位于敌人贴图下方")
	assert(settings.enemy_depth_rise > 0.0, "多个敌人应有前后错位（脚底不都在同一条线上）")

	# 多个敌人时布局仍然可用：换成 5 个也不重叠、不越界
	var five: Array[Texture2D] = []
	for _index in 5:
		five.append(settings.enemy_texture)
	screen.set_enemies(five)
	await process_frame
	assert(screen.enemy_count() == 5, "set_enemies(5) 后应有 5 个敌人")
	var five_rects: Array[Rect2] = []
	for index in screen.enemy_count():
		var enemy := enemies.get_child(index) as TextureRect
		var enemy_rect := _rect_of(enemy)
		_assert_on_ground(enemy_rect, settings.ground_rect, "5 个敌人中的第 %d 个" % index)
		assert(enemy_rect.end.x <= VIEWPORT.x, "5 个敌人时不该越出屏幕右边")
		for other in five_rects:
			assert(not enemy_rect.intersects(other), "5 个敌人时出现了重叠")
		five_rects.append(enemy_rect)
	var none: Array[Texture2D] = []
	screen.set_enemies(none)
	await process_frame
	assert(screen.enemy_count() == 0, "传空数组应清空敌群")

	# 恢复默认敌群，顺手核对"手牌不压住敌人脚部"这条在 5 个敌人时是否依然成立
	var three: Array[Texture2D] = []
	for _index in settings.enemy_default_count:
		three.append(settings.enemy_texture)
	screen.set_enemies(three)
	await process_frame

	# ---- HUD：污染值面板 ----
	var badge := screen.get_node_or_null("HUD/HUDTopLeft/PollutionBadge") as Control
	assert(badge != null, "左上角应有污染值面板")
	assert(badge.position == settings.pollution_badge_position, "污染值面板位置与配置不符")
	assert(badge.global_position.y + badge.size.y < VIEWPORT.y / 2.0, "污染值面板应在左上角")
	assert(badge.global_position.x < VIEWPORT.x / 2.0, "污染值面板应在左侧")
	var badge_rect := _rect_of(badge)
	assert(not badge_rect.intersects(player_rect), "污染值面板应与人物分离")
	assert(badge.size == settings.pollution_badge_size, "污染值面板尺寸与配置不符")
	assert(badge.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"面板改成常显后不再需要悬浮，应该放行鼠标")
	assert(badge.get_node_or_null("Silhouette") != null, "面板里应有角色剪影")
	var sinan := badge.get_node_or_null("Sinan") as SinanCompass
	assert(sinan != null, "面板里应有污染值司南")
	assert(sinan.size == settings.pollution_sinan_size,
		"司南尺寸应与配置一致")
	assert(badge.get_node_or_null("IconBackdrop") != null,
		"局内污染值图标应带高对比度背景蒙版")
	sinan.set_pollution(25, 100)
	assert(is_equal_approx(sinan.handle_angle_degrees(), -90.0 + 90.0),
		"司南柄应随污染值百分比旋转（25%% 时从基准 -90° 转 90°）")
	sinan.set_pollution(0, 100)
	assert(is_equal_approx(sinan.handle_angle_degrees(), -90.0),
		"污染 0 时司南柄指回基准方向")
	var value_label := badge.get_node_or_null("Value") as Label
	assert(value_label != null, "面板里应有具体数值文案")
	assert(value_label.visible, "数值应常显（教程让玩家看左上角的数字）")

	# ---- HUD：按钮 / 牌堆 / 圆圈 ----
	var audio_manager := root.get_node_or_null("AudioManager")
	for definition in settings.hud_slots:
		var parent_path := "HUD/%s/%s" % [definition.group, definition.slot_id]
		var button := screen.get_node_or_null(parent_path) as TextureButton
		assert(button != null, "缺少 HUD 节点 %s" % parent_path)
		assert(button.position == definition.position, "%s 位置与配置不符" % definition.slot_id)
		assert(button.size == definition.size, "%s 尺寸与配置不符" % definition.slot_id)
		# 全部 HUD 元素都改成单贴图 SmartButton：悬停 / 按下由组件程序化表态（单贴图按钮改造）。
		assert(button is SmartButton, "%s 应改成单贴图 SmartButton" % definition.slot_id)
		assert(button.texture_hover == null and button.texture_pressed == null,
			"%s 不该再设悬停 / 按下态贴图" % definition.slot_id)
		if definition.role_icon == HudSlotDefinition.RoleIcon.NONE:
			# 普通元素只给一张普通态贴图
			assert(button.texture_normal == definition.texture_normal,
				"%s 普通态贴图不符" % definition.slot_id)
		else:
			# 显示角色图案的元素同样只给一张贴图：有图案时用图案，没图案回落到占位圆圈
			var has_role_art := button.texture_normal != definition.texture_normal
			if not has_role_art:
				assert(button.texture_normal == definition.texture_normal,
					"%s 没有角色图案时应回落到占位圆圈" % definition.slot_id)
		assert(not _rect_of(button).intersects(CENTER_FIELD),
			"%s 落在了中央战场" % definition.slot_id)
		# 除了设置按钮复用 ESC 菜单、能量 / 秘技接明暗表态、「回合结束」驱动阶段机、
		# 「卡组」与三个牌堆打开只读查看弹层（决策 #265），其余按钮都没有接任何逻辑
		var handlers := button.pressed.get_connections()
		# 统一按钮音效监听会给每个按钮挂一条 pressed 连接；它不是战斗逻辑，计数时排除。
		var logic_handlers := 0
		for connection in handlers:
			var listener: Callable = connection.callable
			if audio_manager != null and listener.get_object() == audio_manager \
					and listener.get_method() == "_on_button_pressed":
				continue
			logic_handlers += 1
		if definition.opens_esc_menu:
			assert(logic_handlers == 1, "%s 应只连着 ESC 菜单" % definition.slot_id)
		elif definition.slot_id == "EndTurnButton":
			# 「回合结束」驱动阶段机（见 `Battle.end_turn()`）
			assert(logic_handlers == 1, "「回合结束」应连着战斗模块")
		elif definition.slot_id == "EnergyButton":
			# 能量圆圈不用 pressed 信号，改由 gui_input 收手势（单击 / 按住 / 双击）
			assert(logic_handlers == 0, "能量圆圈不该再连 pressed 信号")
			assert(button.gui_input.get_connections().size() == 1,
				"能量圆圈应连着提取 / 放回的手势处理")
		elif definition.slot_id == "UltimateButton":
			assert(logic_handlers == 1, "秘技圆圈应连接角色秘技")
		elif definition.slot_id == "EnemyHealthBarButton":
			assert(logic_handlers == 1, "血条按钮应连接显示切换")
			assert(button.toggle_mode, "血条按钮应能保持开关状态")
		elif definition.slot_id in ["DeckButton", "DrawPile", "DiscardPile", "ExhaustPile"]:
			assert(logic_handlers == 1,
				"%s 应连接卡牌查看弹层（决策 #265）" % definition.slot_id)
		else:
			assert(logic_handlers == 0,
				"%s 还不该接任何战斗逻辑（占位阶段）" % definition.slot_id)
		if definition.slot_id == "EndTurnButton":
			# 「回合结束」的悬停 / 按下由 SmartButton 表态，另外挂一条悬浮提示
			# （后续阶段没配置时它是灰的，悬浮说明为什么点不了）。
			var hint := button.get_node_or_null(ButtonHint.HINT_NODE_NAME) as Label
			assert(hint != null, "「回合结束」应挂悬浮提示")
			assert(not hint.visible, "可点时不该显示悬浮提示")
			assert(button.mouse_entered.get_connections().size() == 2,
				"「回合结束」应连着悬浮提示（另有 SmartButton 自己那条悬停连接）")
		elif definition.role_icon == HudSlotDefinition.RoleIcon.NONE or definition.dimmed:
			# 外观交给 SmartButton：它自己接了悬停 / 离开 / 按下 / 抬起各一条；
			# 能量 / 第二能量按钮额外挂了一条悬浮圆角提示（决策 #155）。
			var plain_expected := 1
			if definition.slot_id in ["EnergyButton", "SecondaryEnergyButton"]:
				plain_expected += 1
			assert(button.mouse_entered.get_connections().size() == plain_expected,
				"%s 的悬停连接数应为 %d" % [definition.slot_id, plain_expected])
			assert(button.mouse_exited.get_connections().size() == plain_expected,
				"%s 的离开连接数应为 %d" % [definition.slot_id, plain_expected])
		else:
			# 角色图案是单态贴图：SmartButton 负责缩放，另有一条 modulate 明暗表态；
			# 能量按钮再额外挂一条悬浮圆角提示。
			var icon_expected := 2
			if definition.slot_id in ["EnergyButton", "SecondaryEnergyButton"]:
				icon_expected += 1
			assert(button.mouse_entered.get_connections().size() == icon_expected,
				"%s 的悬停连接数应为 %d" % [definition.slot_id, icon_expected])
			assert(button.mouse_exited.get_connections().size() == icon_expected,
				"%s 的离开连接数应为 %d" % [definition.slot_id, icon_expected])
			assert(button.button_down.get_connections().size() == 2,
				"%s 应有 SmartButton + 明暗两条按下连接" % definition.slot_id)
			assert(button.button_up.get_connections().size() == 2,
				"%s 应有 SmartButton + 明暗两条抬起连接" % definition.slot_id)

	# 第二种能量圆圈只在角色**有两种能量**时出现（无极）；云岚只有炁，它必须隐藏
	var secondary := screen.get_node_or_null(
		"HUD/HandArea/SecondaryEnergyButton") as TextureButton
	assert(secondary != null, "HUD 里应有第二种能量圆圈（默认隐藏）")
	assert(not secondary.visible, "云岚只有一种能量，第二个圆圈应隐藏")
	assert(secondary.gui_input.get_connections().size() == 1,
		"第二种能量圆圈应连着提取 / 放回的手势处理")
	var secondary_definition := settings.find_hud_slot("SecondaryEnergyButton")
	var energy_definition := settings.find_hud_slot("EnergyButton")
	assert(secondary_definition != null and energy_definition != null)
	assert(secondary_definition.size == energy_definition.size,
		"两个能量圆圈应同尺寸")
	assert(secondary_definition.position.x + secondary_definition.size.x
		<= energy_definition.position.x, "第二种能量圆圈应排在主能量圆圈左边")

	# 设置按钮：复用已有的 ESC 菜单（不新造暂停系统）
	var settings_button := screen.get_node_or_null("HUD/HUDTopRight/SettingsButton") as TextureButton
	var esc_menu := root.get_node_or_null("EscMenu")
	if esc_menu != null:
		settings_button.pressed.emit()
		assert(esc_menu.is_open(), "点设置应打开 ESC 菜单")
		esc_menu.close()
		assert(not paused, "关掉菜单后不该继续暂停")
		assert(not esc_menu.is_open())

	# ---- 手牌：真实卡面（可以悬停 / 点击），张数跟手牌一致 ----
	var hand_node := screen.get_node_or_null("HUD/HandArea")
	assert(hand_node != null)
	var card_count := 0
	for child in hand_node.get_children():
		if not child.name.begins_with("HandCard"):
			continue
		card_count += 1
		var card_view := child as CardView
		assert(card_view != null, "手牌应是卡面（CardView），实际 %s" % child.name)
		assert(card_view.mouse_filter != Control.MOUSE_FILTER_IGNORE,
			"手牌要能接鼠标（悬停上浮、点击使用）")
		var card_rect := _visual_rect(card_view)
		assert(settings.hand_area_rect.encloses(card_rect),
			"卡面应在手牌区内（%s）" % card_rect)
		# 卡面 242×372 缩到 0.8 = 193.6×297.6，正好是 hand_slot_size
		assert(card_rect.size.is_equal_approx(settings.hand_slot_size),
			"手牌里的卡面显示尺寸应等于 hand_slot_size（实际 %s）" % card_rect.size)
	assert(card_count == screen.battle().hand_size(),
		"手牌卡面数量应等于手牌张数（实际 %d，手牌 %d）" % [card_count, screen.battle().hand_size()])
	assert(screen.hand_card_count() == card_count)

	# ---- 手牌交互：提取、悬浮吸附、卡牌往返动画与逐点退款 ----
	screen.start_battle(settings.character_role, PackedStringArray(["changyou", "huaihuai"]))
	await process_frame
	var battle: Battle = screen.battle()
	assert(battle.is_playable(), "战斗应在出牌阶段")
	var energy_before := battle.energy
	var energy_btn := screen.get_node_or_null("HUD/HandArea/EnergyButton") as TextureButton
	var energy_button_center := energy_btn.get_global_rect().get_center()
	_click_energy(energy_btn)
	_click_energy(energy_btn)
	assert(battle.energy == energy_before - 2, "每次点击能量圆圈应提取 1 点")
	assert(battle.extracted_points() == 2, "两次点击应累计两点待注入炁")
	var extracted_layer := screen.get_node("ExtractedEnergyLayer") as Control
	await process_frame
	assert(extracted_layer.visible and extracted_layer.get_child_count() == 2,
		"每点已提取的炁都应显示一个环绕图标")
	var first_energy_icon := extracted_layer.get_child(0) as TextureRect
	assert(first_energy_icon.texture == energy_btn.texture_normal,
		"炁动画应复制能量按钮当前图标")
	# 偶发：`canvas_items` 拉伸下控件尺寸会带浮点误差（实测 31.99998），
	# 所以这里用近似比较；只有真的不等于配置值才打诊断。
	if not first_energy_icon.size.is_equal_approx(settings.extracted_energy_icon_size):
		for child in extracted_layer.get_children():
			var child_control := child as Control
			print("[diag] 炁图层子节点 %s size=%s pos=%s visible=%s" % [
				child.name, str(child_control.size), str(child_control.position),
				str(child_control.visible)])
		print("[diag] 期望 %s，当前 battle 提取点数 %d" % [
			str(settings.extracted_energy_icon_size), battle.extracted_points()])
	assert(first_energy_icon.size.is_equal_approx(settings.extracted_energy_icon_size),
		"炁图标应采用配置的缩小尺寸（实际 %s，期望 %s）" % [
			str(first_energy_icon.size), str(settings.extracted_energy_icon_size)])
	var extraction_target := screen.get_global_mouse_position()
	var initial_energy_distance := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	).distance_to(extraction_target)
	await create_timer(settings.extracted_energy_transition_duration * 0.5).timeout
	await process_frame
	var moving_energy_distance := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	).distance_to(extraction_target)
	assert(moving_energy_distance < initial_energy_distance,
		"提取炁后图标应从能量按钮飞向鼠标轨道")
	await create_timer(settings.extracted_energy_transition_duration).timeout
	await process_frame
	var mouse_center := screen.get_global_mouse_position()
	var mouse_orbit_distance := (first_energy_icon.global_position
		+ first_energy_icon.size / 2.0).distance_to(mouse_center)
	assert(absf(mouse_orbit_distance - settings.extracted_energy_orbit_radius) < 1.0,
		"提取的炁应以配置半径围绕鼠标旋转")
	var first_card := _first_hand_card(hand_node)
	assert(first_card != null, "手牌里应有卡面")
	var first_card_home := first_card.position
	var first_card_center := (
		first_card.get_global_transform() * (first_card.size / 2.0)
	)
	var initial_hover_distance := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	).distance_to(first_card_center)
	first_card.mouse_entered.emit()
	await create_timer(settings.extracted_energy_transition_duration * 0.5).timeout
	await process_frame
	var moving_hover_distance := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	).distance_to(first_card_center)
	assert(moving_hover_distance < initial_hover_distance,
		"鼠标悬停卡牌后，炁图标应飞向并吸附卡牌")
	await create_timer(settings.extracted_energy_transition_duration).timeout
	await process_frame
	first_card_center = first_card.get_global_transform() * (first_card.size / 2.0)
	var attached_orbit_distance := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	).distance_to(first_card_center)
	assert(absf(attached_orbit_distance - settings.extracted_energy_orbit_radius) < 1.0,
		"悬停时炁图标应围绕卡牌旋转")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	first_card.gui_input.emit(click)
	assert(battle.aimed_card() != null, "点手牌应进入瞄准")
	assert(battle.extracted_points() == 2,
		"点击卡牌不应立即注入或消耗已提取的炁")
	await process_frame
	assert(screen.get_node("AimLayer").visible, "瞄准时应显示准星层")
	assert(screen.hand_card_count() == card_count - 1, "瞄准中的卡应从手牌区移出")
	var selected_card_layer := screen.get_node("AimLayer/SelectedCardLayer") as Control
	assert(selected_card_layer.get_child_count() == 1, "瞄准中的卡应浮在选中卡牌层")
	var selected_card := selected_card_layer.get_child(0) as CardView
	assert(selected_card != null, "浮动卡牌仍应是 CardView")
	assert(is_equal_approx(selected_card.modulate.a, settings.aimed_card_opacity),
		"选中卡牌透明度应采用配置值 %.2f" % settings.aimed_card_opacity)
	assert(battle.pile_sizes()["hand"] == card_count, "瞄准不改变手牌张数")
	var card_center_before_flight := selected_card.get_global_transform() * (
		selected_card.size / 2.0
	)
	assert(not card_center_before_flight.is_equal_approx(VIEWPORT / 2.0),
		"选中卡牌应从手牌原位开始飞向屏幕中心")
	await create_timer(settings.aimed_card_transition_duration * 0.5).timeout
	await process_frame
	var card_center_during_flight := selected_card.get_global_transform() * (
		selected_card.size / 2.0
	)
	assert(card_center_during_flight.distance_to(VIEWPORT / 2.0)
		< card_center_before_flight.distance_to(VIEWPORT / 2.0),
		"左键点击卡牌后卡面应飞向屏幕中心")
	await create_timer(settings.aimed_card_transition_duration).timeout
	await process_frame
	assert(_visual_rect(selected_card).get_center().is_equal_approx(VIEWPORT / 2.0),
		"瞄准中的卡牌应飞抵屏幕正中央")
	var center_orbit_distance := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	).distance_to(selected_card.get_global_transform() * (selected_card.size / 2.0))
	assert(absf(center_orbit_distance - settings.extracted_energy_orbit_radius) < 1.0,
		"选中卡牌后炁应附着在卡牌上并随卡牌飞到屏幕中心")

	# 瞄准中点能量圆圈不再提取
	_click_energy(energy_btn)
	assert(battle.energy == energy_before - 2, "瞄准中点能量圆圈不应提取")
	assert(battle.extracted_points() == 2)
	# 掌心雷：4 点基础伤害，每注入 1 点炁 +3
	assert(battle.aimed_damage() == 10,
		"使用时注入 2 点后预计伤害 10（4 + 3×2，实际 %d）" % battle.aimed_damage())

	# 右键取消使用：卡牌飞回手牌，炁飞回鼠标轨道
	var card_home_global: Vector2 = hand_node.get_global_transform() * first_card_home
	card_home_global += selected_card.size * selected_card.scale / 2.0
	var card_center_before_return := selected_card.get_global_transform() * (
		selected_card.size / 2.0
	)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	screen._input(right)
	assert(battle.aimed_card() == null, "右键应取消瞄准")
	assert(battle.energy == energy_before - 2 and battle.extracted_points() == 2,
		"取消使用应保留已提取炁且不退还")
	await process_frame
	assert(not screen.get_node("AimLayer").visible, "取消后准星层应隐藏")
	assert(selected_card_layer.get_child_count() == 1, "取消后卡牌应保留并飞回手牌")
	assert(extracted_layer.visible and extracted_layer.get_child_count() == 2,
		"取消使用后炁图标应继续存在")
	var energy_center_before_return := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	)
	await create_timer(settings.aimed_card_transition_duration * 0.5).timeout
	await process_frame
	var card_center_during_return := selected_card.get_global_transform() * (
		selected_card.size / 2.0
	)
	assert(card_center_during_return.distance_to(card_home_global)
		< card_center_before_return.distance_to(card_home_global),
		"右键取消后卡牌应朝手牌原位飞回")
	var energy_center_during_return := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	)
	assert(energy_center_during_return.distance_to(screen.get_global_mouse_position())
		< energy_center_before_return.distance_to(screen.get_global_mouse_position()),
		"右键取消后卡牌上的炁应飞回鼠标轨道")
	await create_timer(settings.aimed_card_transition_duration).timeout
	await process_frame
	assert(selected_card_layer.get_child_count() == 0, "卡牌飞回后中央选中卡面应移除")
	assert(_hand_card_view_count(hand_node) == card_count,
		"取消后手牌区只能有原来的卡面数量，不能残留重复贴图")
	assert(_first_hand_card(hand_node).position.is_equal_approx(first_card_home),
		"取消后卡牌应回到原来的手牌位置")
	var cancelled_orbit_distance := (
		first_energy_icon.global_position + first_energy_icon.size / 2.0
	).distance_to(screen.get_global_mouse_position())
	assert(absf(cancelled_orbit_distance - settings.extracted_energy_orbit_radius) < 1.0,
		"取消使用后炁图标应回到鼠标轨道")

	# 未瞄准时右键：**把已提取的能量全部退回**（决策 #137）
	var active_energy_icons: Array = screen.get("_extracted_energy_views")
	var refund_icon := active_energy_icons.back() as TextureRect
	var refund_start_distance := (
		refund_icon.global_position + refund_icon.size / 2.0
	).distance_to(energy_button_center)
	screen._input(right)
	assert(battle.energy == energy_before and battle.extracted_points() == 0,
		"未瞄准时右键应一次性退回全部已提取能量")
	await create_timer(settings.extracted_energy_transition_duration * 0.5).timeout
	await process_frame
	assert((refund_icon.global_position + refund_icon.size / 2.0).distance_to(energy_button_center)
		< refund_start_distance, "退款图标应飞回能量按钮")
	await create_timer(settings.extracted_energy_transition_duration).timeout
	await process_frame
	await process_frame
	assert(not extracted_layer.visible and extracted_layer.get_child_count() == 0,
		"右键退回后应清除所有环绕与返还图标")

	# 敌人可被吸附（可释放目标），再走一次完整的瞄准 → 注入 → 释放
	var enemies_node := screen.get_node_or_null("Battlefield/Enemies")
	var first_enemy := enemies_node.get_child(0) as Control
	var enemy_box := first_enemy.get_global_rect()
	var center := enemy_box.get_center()
	var health_bar_button := screen.get_node("HUD/HUDTopRight/EnemyHealthBarButton") \
		as TextureButton
	var first_health_bar := first_enemy.get_node("HealthBar") as Control
	var health_label := first_health_bar.get_node("Value") as Label
	var fill := first_health_bar.get_node("Fill") as ColorRect
	var first_state := battle.enemy_state(0)
	assert(health_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
		and health_label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER, "生命值文案应居中")
	assert(fill.color == settings.enemy_health_bar_fill_color, "当前生命填充应使用配置的红色")
	assert(health_label.text == "%d/%d" % [
		first_state.health, first_state.definition.max_health], "血条应显示当前/最大生命值")
	health_bar_button.set_pressed_no_signal(true)
	health_bar_button.pressed.emit()
	for enemy in enemies_node.get_children():
		assert(enemy.get_node("HealthBar").visible, "打开血条按钮后应显示所有存活敌人的血条")
	health_bar_button.set_pressed_no_signal(false)
	health_bar_button.pressed.emit()
	screen._refresh_enemy_health_bar_visibility(center)
	assert(first_health_bar.visible, "鼠标位于敌人身上时应显示其血条")
	for index in range(1, enemies_node.get_child_count()):
		assert(not enemies_node.get_child(index).get_node("HealthBar").visible,
			"悬停单个敌人时不应显示其他敌人的血条")
	screen._refresh_enemy_health_bar_visibility(Vector2(-1, -1))
	assert(not first_health_bar.visible, "鼠标移出敌人后血条应隐藏")
	var full_health_fill_position := fill.position
	var full_health_fill_width := fill.size.x
	assert(screen.enemy_at(center) == first_enemy, "敌人中心应能吸附准星")
	# **吸附范围 = 人物方框**：方框内靠近边角也吸；方框外只要 8px 就不吸
	# （旧的"离中心 140px"两处都会误判：边角在 140 之外、框外 8px 在 140 之内）
	assert(screen.enemy_at(enemy_box.position + Vector2(6, 6)) == first_enemy,
		"人物方框内靠近边角也应吸附")
	assert(screen.enemy_at(Vector2(enemy_box.position.x - 8, center.y)) == null,
		"人物方框外 8px 不该吸附（吸附范围已经缩到方框）")
	assert(screen.enemy_at(center + Vector2(4000, 0)) == null, "远处不该吸附")
	var second_card := _first_hand_card(hand_node)
	_click_energy(energy_btn)
	second_card.mouse_entered.emit()
	await create_timer(settings.extracted_energy_transition_duration).timeout
	second_card.gui_input.emit(click)
	assert(battle.aimed_card() != null and battle.extracted_points() == 1)
	await create_timer(settings.aimed_card_transition_duration).timeout
	await process_frame
	assert(screen.release_aim_on(first_enemy), "吸附到目标后应能释放")
	assert(battle.aimed_card() == null, "释放后不再瞄准")
	assert(selected_card_layer.get_child_count() == 0, "使用后浮动卡牌应消失")
	assert(battle.last_damage == 7,
		"注入 1 点应造成 7 点伤害（4 + 3×1，实际 %d）" % battle.last_damage)
	assert(health_label.text == "%d/%d" % [
		first_state.health, first_state.definition.max_health], "受伤后血条数值应同步")
	assert(fill.position == full_health_fill_position, "血量减少时填充的左边缘应保持不动")
	assert(fill.size.x < full_health_fill_width, "生命值降低时红色填充应从右侧缩短")
	assert(screen.hand_card_count() == card_count - 1, "释放后手牌少一张")
	assert(extracted_layer.get_child_count() == 1,
		"使用卡牌时中心炁应开始同时飞向目标")
	var flying_icon := extracted_layer.get_child(0) as TextureRect
	var flight_origin_distance := (
		flying_icon.global_position + flying_icon.size / 2.0
	).distance_to(VIEWPORT / 2.0)
	assert(absf(flight_origin_distance - settings.extracted_energy_orbit_radius) < 1.0,
		"炁图标应从屏幕中心轨道开始飞行")
	var initial_target_distance := (
		flying_icon.global_position + flying_icon.size / 2.0
	).distance_to(center)
	await create_timer(settings.extracted_energy_flight_duration * 0.5).timeout
	await process_frame
	var moving_target_distance := (
		flying_icon.global_position + flying_icon.size / 2.0
	).distance_to(center)
	assert(moving_target_distance < initial_target_distance,
		"使用卡牌后炁图标应朝目标飞行")
	await create_timer(settings.extracted_energy_flight_duration).timeout
	await process_frame
	assert(extracted_layer.get_child_count() == 0,
		"炁飞抵目标后应清除飞行图标")

	# ---- show_role()：给「角色选择结果传进局内」预留的接线口 ----
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(role_settings != null)
	var yunlan := role_settings.roles[0]
	assert(yunlan.role_id == "yunlan")
	assert(yunlan.ingame_texture != null)
	# 还没传入角色时，能量 / 秘技显示配置里的占位圆圈
	var energy_button := screen.get_node_or_null("HUD/HandArea/EnergyButton") as TextureButton
	var ultimate_button := screen.get_node_or_null("HUD/HandArea/UltimateButton") as TextureButton
	assert(energy_button != null and ultimate_button != null)
	var deck_button := screen.get_node_or_null("HUD/HUDTopRight/DeckButton") as TextureButton
	assert(deck_button != null, "缺少局内右上角卡组按钮")
	assert(deck_button.texture_normal != null
			and deck_button.texture_normal.resource_path.ends_with("hud_deck_button.png"),
		"局内卡组按钮应使用新卡牌图标贴图")
	# 能量 / 第二能量 / 秘技角标：暖金高对比 + 深色描边。
	var ultimate_caption := ultimate_button.get_node_or_null("Caption") as Label
	var energy_caption := energy_button.get_node_or_null("Caption") as Label
	var hud_ultimate_slot := settings.find_hud_slot("UltimateButton")
	var hud_energy_slot := settings.find_hud_slot("EnergyButton")
	var hud_secondary_slot := settings.find_hud_slot("SecondaryEnergyButton")
	assert(ultimate_caption != null and energy_caption != null)
	assert(hud_ultimate_slot != null and hud_energy_slot != null and hud_secondary_slot != null)
	assert(ultimate_caption.get_theme_color("font_color") == hud_ultimate_slot.caption_color,
		"秘技计数应使用配置的高对比颜色")
	assert(energy_caption.get_theme_color("font_color") == hud_energy_slot.caption_color,
		"能量角标应使用配置的高对比颜色")
	assert(ultimate_caption.get_theme_constant("outline_size")
		== hud_ultimate_slot.caption_outline_size, "秘技计数的描边应来自配置")
	assert(hud_energy_slot.caption_outline_size >= 3 and hud_secondary_slot.caption_outline_size >= 3
		and hud_ultimate_slot.caption_outline_size >= 3,
		"能量 / 第二能量 / 秘技角标描边都应至少 3")
	assert(hud_ultimate_slot.caption_color.get_luminance() > 0.6,
		"秘技计数颜色应是高亮度颜色")
	assert(hud_energy_slot.caption_color.get_luminance() > 0.6,
		"能量计数颜色应是高亮度颜色")
	# 还没传入角色时，用配置里的暂定图案（角色的 `energy_texture` / `ultimate_texture`）
	assert(settings.character_energy_texture != null and settings.character_ultimate_texture != null,
		"配置里应有能量 / 秘技图案的暂定值")
	assert(energy_button.texture_normal == settings.character_energy_texture,
		"没有角色时能量应显示配置里的暂定能量图案")
	assert(ultimate_button.texture_normal == settings.character_ultimate_texture,
		"没有角色时秘技应显示配置里的暂定秘技图案")

	screen.show_role(yunlan)
	assert(player.texture == yunlan.ingame_texture)
	assert(is_equal_approx(player.global_position.y + player.size.y, settings.character_foot.y),
		"换角色后仍应脚底贴地")
	# 能量 / 秘技换成**该角色自己的图案**（见 05_ui_hud.md 的「战斗场景约定」）
	var yunlan_ultimate := yunlan.ultimate_for("yunlan_ultimate")
	assert(yunlan.energy_texture != null and yunlan_ultimate.ultimate_texture != null)
	assert(energy_button.texture_normal == yunlan.energy_texture, "能量圆圈应显示角色的能量图案")
	assert(ultimate_button.texture_normal == yunlan_ultimate.ultimate_texture,
		"秘技圆圈应显示角色的秘技图案")
	var run_session := root.get_node_or_null("RunSession") as GameSession
	assert(run_session != null and run_session.has_method("select_ultimate"),
		"RunSession 应支持记住每个角色选择的秘技")
	var alternate_ultimate := UltimateDefinition.new()
	alternate_ultimate.ultimate_id = "in_game_smoke_ultimate"
	alternate_ultimate.ultimate_name = "局内测试秘技"
	alternate_ultimate.ultimate_texture = load("res://assets/textures/roles/yunlan_energy.png")
	alternate_ultimate.ultimate_description = "测试局内说明。"
	alternate_ultimate.unlock_description = "测试解封条件"
	yunlan.ultimates.append(alternate_ultimate)
	assert(run_session.select_ultimate(yunlan, alternate_ultimate.ultimate_id))
	screen.show_role(yunlan)
	assert(ultimate_button.texture_normal == alternate_ultimate.ultimate_texture,
		"局内秘技图标应与角色当前选择一致")
	assert(ultimate_button.tooltip_text.contains("解封条件：测试解封条件"),
		"局内秘技悬浮说明应包含独立的解封条件行")
	yunlan.ultimates.erase(alternate_ultimate)
	assert(run_session.select_ultimate(yunlan, "yunlan_ultimate"))
	screen.show_role(yunlan)
	for icon_button in [energy_button, ultimate_button]:
		assert(icon_button is SmartButton, "能量 / 秘技圆圈应改成单贴图 SmartButton")
		assert(icon_button.texture_hover == null and icon_button.texture_pressed == null,
			"角色图案只设普通态贴图，悬停 / 按下由 SmartButton 表态")
		assert(not icon_button.disabled, "占位阶段不该禁用")

	# 角色没有该图案时（占位角色）应回落到配置里的暂定图案，而不是显示上一个角色的图案
	screen.show_role(RoleDefinition.new())
	assert(energy_button.texture_normal == settings.character_energy_texture,
		"角色没有能量图案时应回落暂定图案")
	assert(ultimate_button.texture_normal == settings.character_ultimate_texture,
		"角色没有秘技图案时应回落暂定图案")

	screen.show_role(null)
	assert(player.texture == null, "传入 null 时角色区域应留空")
	assert(energy_button.texture_normal == settings.character_energy_texture,
		"角色清空后能量应回落暂定图案")
	assert(ultimate_button.texture_normal == settings.character_ultimate_texture,
		"角色清空后秘技应回落暂定图案")
	screen.show_role(yunlan)
	assert(player.texture == yunlan.ingame_texture)
	assert(energy_button.texture_normal == yunlan.energy_texture)

	# 去掉暂定图案后，才回落到元素自己的三态占位圆圈
	settings.character_energy_texture = null
	settings.character_ultimate_texture = null
	screen.show_role(null)
	assert(energy_button.texture_normal == energy.texture_normal, "没有图案时应回落到占位圆圈")
	assert(ultimate_button.texture_normal == ultimate.texture_normal, "没有图案时应回落到占位圆圈")
	assert(energy_button.material == null, "占位圆圈是圆的，不该套遮罩")
	assert(ultimate_button.material == null, "占位圆圈是圆的，不该套遮罩")
	# 显示图案时要套圆形遮罩：图案是白底方图，不裁就是一个白方块
	settings.character_energy_texture = load("res://assets/textures/roles/yunlan_energy.png")
	settings.character_ultimate_texture = load("res://assets/textures/roles/yunlan_ultimate.png")
	screen.show_role(null)
	assert(energy_button.material is ShaderMaterial, "显示方形图案时应套圆形遮罩")
	assert(ultimate_button.material is ShaderMaterial, "显示方形图案时应套圆形遮罩")

	# ---- 能量圆圈手势：按住连续、双击全部（决策 #97） ----
	screen.start_battle(settings.character_role, PackedStringArray())
	await process_frame
	var gesture_btn := screen.get_node("HUD/HandArea/EnergyButton") as TextureButton
	var gesture_battle: Battle = screen.battle()
	assert(gesture_battle.is_playable(), "重开一局后应回到出牌阶段")
	assert(gesture_battle.extracted_points() == 0)
	# 直接给足炁，让"全部提取"与"连续提取"都有东西可拿
	gesture_battle.energy = 10
	var gesture_energy_before := 10

	# 双击左键：一次提取全部
	var double_click := InputEventMouseButton.new()
	double_click.button_index = MOUSE_BUTTON_LEFT
	double_click.pressed = true
	double_click.double_click = true
	gesture_btn.gui_input.emit(double_click)
	assert(gesture_battle.energy == 0,
		"双击应提取全部炁（实际剩 %d）" % gesture_battle.energy)
	assert(gesture_battle.extracted_points() == gesture_energy_before,
		"双击后全部炁都应处于待注入状态")

	# 双击右键：一次放回全部
	var double_return := InputEventMouseButton.new()
	double_return.button_index = MOUSE_BUTTON_RIGHT
	double_return.pressed = true
	double_return.double_click = true
	gesture_btn.gui_input.emit(double_return)
	assert(gesture_battle.energy == gesture_energy_before,
		"右键双击应放回全部炁（实际 %d）" % gesture_battle.energy)
	assert(gesture_battle.extracted_points() == 0, "放回后不该还有待注入炁")

	# 按住 300ms 后开始连续提取，每 100ms 一次
	var hold := InputEventMouseButton.new()
	hold.button_index = MOUSE_BUTTON_LEFT
	hold.pressed = true
	gesture_btn.gui_input.emit(hold)
	screen.call("_tick_energy_gesture", settings.energy_hold_delay_ms / 1000.0 * 0.5)
	assert(gesture_battle.extracted_points() == 0, "还没到 300ms 不该提取")
	screen.call("_tick_energy_gesture", settings.energy_hold_delay_ms / 1000.0 * 0.5)
	assert(gesture_battle.extracted_points() == 1, "满 300ms 应开始连续提取（先走 1 点）")
	screen.call("_tick_energy_gesture", settings.energy_repeat_interval_ms / 1000.0)
	assert(gesture_battle.extracted_points() == 2, "之后每 100ms 再提取 1 点")
	screen.call("_tick_energy_gesture", settings.energy_repeat_interval_ms / 1000.0)
	assert(gesture_battle.extracted_points() == 3, "连续提取应一直持续到炁用光")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	gesture_btn.gui_input.emit(release)
	assert(gesture_battle.extracted_points() == 3, "连续提取松手后不该多走一步")
	screen.call("_tick_energy_gesture", 1.0)
	assert(gesture_battle.extracted_points() == 3, "松手后不该继续提取")

	# 单击左键：只走 1 点；单击右键：只放回 1 点
	_click_energy(gesture_btn)
	assert(gesture_battle.extracted_points() == 4, "单击应只提取 1 点（实际 %d）"
		% gesture_battle.extracted_points())
	_click_energy(gesture_btn, MOUSE_BUTTON_RIGHT)
	assert(gesture_battle.extracted_points() == 3, "右键单击应只放回 1 点（实际 %d）"
		% gesture_battle.extracted_points())

	# 收起这段状态，后面的用例从干净状态继续
	while gesture_battle.cancel_extraction():
		pass
	screen.start_battle(settings.character_role, PackedStringArray())
	await process_frame

	# ---- 不需要目标的卡也要「单击拿起 → 再单击释放」（决策 #93） ----
	var deck_settings := load("res://data/deck_editor_settings.tres") as DeckEditorSettings
	assert(deck_settings != null)
	var lift_deck := DeckDefinition.new()
	lift_deck.deck_id = "yunlan"
	lift_deck.entries = []
	var lift_entry := DeckEntryDefinition.new()
	lift_entry.card = _card_by_id(deck_settings, "breathing_technique")
	lift_entry.count = 2
	lift_deck.entries.append(lift_entry)
	session.clear_level()
	assert(session.save_deck_for_role(yunlan, lift_deck))
	screen.start_battle(yunlan, PackedStringArray())
	await process_frame
	var lift_battle: Battle = screen.battle()
	assert(lift_battle.is_playable(), "重开一局后应回到出牌阶段")
	var lift_hand := screen.get_node("HUD/HandArea")
	var lift_card := _first_hand_card(lift_hand)
	assert(lift_card != null and lift_battle.hand_size() == 2)
	lift_card.gui_input.emit(click)
	await process_frame
	assert(lift_battle.aimed_card() != null, "单击不需要目标的卡应把它拿起来")
	assert(not lift_battle.aimed_card_needs_target(), "这张卡不需要指定目标")
	assert(screen.get_node("AimLayer").visible, "拿起后应显示瞄准层")
	var lift_crosshair := screen.get_node("AimLayer/Crosshair") as TextureRect
	assert(lift_crosshair != null and not lift_crosshair.visible,
		"不需要目标的卡不显示准星")
	var lift_selected := screen.get_node("AimLayer/SelectedCardLayer") as Control
	assert(lift_selected.get_child_count() == 1, "拿起的卡应浮在屏幕中央")
	assert(lift_battle.hand_size() == 2, "拿起时牌仍在手牌堆里（四堆守恒）")
	var release_click := InputEventMouseButton.new()
	release_click.button_index = MOUSE_BUTTON_LEFT
	release_click.pressed = true
	screen._input(release_click)
	await process_frame
	assert(lift_battle.aimed_card() == null, "在空中再单击一次应释放这张卡")
	assert(lift_battle.hand_size() == 1, "释放后手牌少一张")
	assert(lift_selected.get_child_count() == 0, "释放后浮动卡面应消失")
	session.clear_level()

	# ---- 「进度」HUD：云岚显示「进度 X/10」，阈值 0 的角色隐藏（03_rules.md）----
	assert(session.save_deck_for_role(yunlan, TEST_DECK.thunder_deck(10)))
	screen.start_battle(yunlan, PackedStringArray(["changyou"]))
	await process_frame
	var progress_battle: Battle = screen.battle()
	assert(progress_battle != null and progress_battle.is_playable(),
		"进度用例的战斗应能开始")
	assert(screen.get_node_or_null("HUD/ProgressLabel") == null,
		"独立进度文字已移除，进度改由状态栏图标显示")
	progress_battle._gain_progress(3)
	await process_frame
	assert(progress_battle.progress == 3, "造成 / 受到 3 点伤害应攒 3 点进度")
	var player_status_icons := screen.get_node_or_null(
		"Battlefield/Player/StatusIcons") as Control
	assert(player_status_icons != null, "玩家状态栏应存在")
	var progress_icon: Control = null
	for child in player_status_icons.get_children():
		if (child as Control).name == "Status_progress":
			progress_icon = child
	assert(progress_icon != null, "进度应显示为状态栏图标")
	assert((progress_icon.get_node("Count") as Label).text == "3",
		"进度图标应显示当前进度层数")
	# 阈值 0 的角色：没有进度图标
	screen.start_battle(RoleDefinition.new(), PackedStringArray())
	await process_frame
	assert(screen.get_node_or_null("HUD/ProgressLabel") == null, "仍不应有独立进度文字")
	session.clear_level()

	# ---- 网瘾少年 · 断网重连：缓存层数与攒电进度要看得见（决策 #257）----
	var wangyin_role: RoleDefinition = null
	for role in role_settings.roles:
		if role != null and role.role_id == "wangyinshaonian":
			wangyin_role = role
	assert(wangyin_role != null, "角色列表里应有网瘾少年")
	assert(wangyin_role.deck_options.size() >= 2, "网瘾少年应有三套固定卡组")
	var cache_deck: DeckDefinition = wangyin_role.deck_options[1]
	assert(cache_deck.passive_card != null
		and cache_deck.passive_card.card_id == "wangyin_passive_duanwang",
		"第二套卡组应带「断网重连」被动")
	assert(session.save_deck_for_role(wangyin_role, cache_deck))
	screen.start_battle(wangyin_role, PackedStringArray())
	await process_frame
	var cache_battle: Battle = screen.battle()
	assert(cache_battle != null and cache_battle.has_wangyin_cache_passive())
	# 左下角的被动卡槽（决策 #259）：缩略卡 + 短状态行
	var passive_slot := screen.get_node_or_null("HUD/PassiveSlot") as Control
	assert(passive_slot != null and passive_slot.visible,
		"带被动卡时应显示左下角的被动卡槽")
	assert(passive_slot.position == settings.passive_slot_rect.position \
		and passive_slot.size == settings.passive_slot_rect.size,
		"被动卡槽应按 passive_slot_rect 摆放（实际 %s）" % str(_rect_of(passive_slot)))
	assert(not CENTER_FIELD.intersects(Rect2(passive_slot.position, passive_slot.size)),
		"被动卡槽是常驻 UI，不得与中央战场相交")
	var passive_card_view := passive_slot.get_node_or_null("Card") as CardView
	assert(passive_card_view != null, "被动卡槽里应有一张缩略卡")
	assert(passive_card_view.role_id() == "wangyinshaonian",
		"缩略卡应画的是当前卡组的被动卡（角色 id = %s）" % passive_card_view.role_id())
	var passive_visual_size := passive_card_view.size * passive_card_view.scale
	assert(passive_visual_size.x <= settings.passive_slot_rect.size.x + 0.5 \
		and passive_visual_size.y <= settings.passive_slot_rect.size.y + 0.5,
		"卡面基准放大后，被动缩略图仍应落在 92×134 被动槽内（实际 %s）"
		% str(passive_visual_size))
	var passive_state := screen.get_node_or_null("HUD/PassiveState") as Label
	assert(passive_state != null and passive_state.visible,
		"带断网重连被动时应显示层数")
	assert(passive_state.text == "0/3",
		"初始应显示「0/3」（实际 %s）" % passive_state.text)
	assert(cache_battle.passive_state_text() == "0/3",
		"短状态文本应取自 Battle.passive_state_text()")
	assert(cache_battle.passive_detail_text().contains("缓存"),
		"悬停说明应写明缓存层数与攒电进度（实际 %s）" % cache_battle.passive_detail_text())
	# 悬停：弹出 1:1 卡面（headless 没有真实鼠标，直接调处理函数）
	screen._on_passive_hover(true)
	await process_frame
	var passive_detail := screen.get_node_or_null("HUD/PassiveDetail") as CardView
	assert(passive_detail != null and passive_detail.visible,
		"悬停被动卡槽应弹出 1:1 卡面")
	assert(passive_detail.role_id() == "wangyinshaonian",
		"1:1 卡面也应按角色取网瘾卡面（实际 %s）" % passive_detail.role_id())
	assert(passive_detail.size == settings.passive_detail_rect.size,
		"1:1 被动详情应按新的 242×372 卡面尺寸显示（实际 %s）"
		% str(passive_detail.size))
	screen._on_passive_hover(false)
	await process_frame
	assert(not passive_detail.visible, "移开鼠标应收起被动卡详情")
	# 换回别的被动的卡组时：槽位还在（被动卡换了），状态行要隐藏
	assert(session.save_deck_for_role(wangyin_role, wangyin_role.deck_options[0]))
	screen.start_battle(wangyin_role, PackedStringArray())
	await process_frame
	var slot_after := screen.get_node_or_null("HUD/PassiveSlot") as Control
	assert(slot_after != null and slot_after.visible, "换了被动卡也不该把槽位整个藏起来")
	assert(not passive_state.visible, "电子包浆的层数走状态图标，不该再占状态行")

	# ---- 网瘾少年：电量按钮不旋转，电量 / 回合电量按普通双能量显示；提示框居中 ----
	var wangyin_ui_battle: Battle = screen.battle()
	assert(wangyin_ui_battle != null)
	var wangyin_energy := screen.get_node("HUD/HandArea/EnergyButton") as TextureButton
	var wangyin_secondary := screen.get_node(
		"HUD/HandArea/SecondaryEnergyButton") as TextureButton
	assert(wangyin_energy != null and wangyin_secondary != null)
	assert(not bool(screen.get("_energy_spin_ready")),
		"网瘾少年的能量按钮不应进入无极的旋转模式")
	assert(wangyin_secondary.visible, "网瘾少年应显示回合电量按钮")
	var wangyin_energy_caption := wangyin_energy.get_node("Caption") as Label
	var wangyin_secondary_caption := wangyin_secondary.get_node("Caption") as Label
	assert(wangyin_energy_caption.visible, "网瘾少年应显示电量数字角标")
	assert(wangyin_secondary_caption.visible, "网瘾少年应显示回合电量角标")
	assert(wangyin_energy_caption.text == str(wangyin_ui_battle.energy))
	assert(wangyin_secondary_caption.text == str(wangyin_ui_battle.secondary_energy))
	assert(wangyin_energy.get_node_or_null("EnergyDots") == null,
		"网瘾少年不应显示无极的 5+5 圆点")
	assert(is_zero_approx(wangyin_energy.rotation), "网瘾少年能量按钮角度应为 0")
	await create_timer(0.25).timeout
	assert(is_zero_approx(wangyin_energy.rotation), "网瘾少年能量按钮不应旋转")
	assert(wangyin_energy.tooltip_text.contains("临时电量"),
		"电量 tooltip 应显示临时电量")
	screen.call("_show_energy_tip", wangyin_energy)
	var energy_tip := screen.get_node_or_null("EnergyTip") as PanelContainer
	assert(energy_tip != null and energy_tip.visible, "悬浮应显示电量提示框")
	var energy_tip_label := energy_tip.get_child(0) as Label
	assert(energy_tip_label != null)
	assert(energy_tip_label.text.contains("电量：") and energy_tip_label.text.contains("回合电量："),
		"电量提示框应同时显示电量与回合电量")
	var wangyin_tip_center_x := energy_tip.global_position.x + energy_tip.size.x / 2.0
	var wangyin_energy_center_x := wangyin_energy.global_position.x + wangyin_energy.size.x / 2.0
	assert(absf(wangyin_tip_center_x - wangyin_energy_center_x) <= 0.5,
		"电量提示框应水平居中在能量按钮下方")
	screen.call("_hide_energy_tip")

	# ---- 无极：一整条缓慢旋转的阴阳鱼，点红区=阳、点深色区=阴（决策 #151）----
	var wuji: RoleDefinition = null
	for role in role_settings.roles:
		if role != null and role.role_id == "wuji":
			wuji = role
	assert(wuji != null, "角色列表里应有无极")
	assert(wuji.energy_texture != null, "无极应有整条阴阳鱼贴图")
	assert(wuji.energy_kind_textures.size() >= 2, "无极应有阴 / 阳两张提取图标")
	# 2026-12-26：能量图标统一可见大小——裁掉透明边后漩涡应填满贴图画布，
	# 否则在 118×118 按钮里会比其他角色的能量图标小一圈。
	var wuji_energy_image := wuji.energy_texture.get_image()
	assert(wuji_energy_image != null, "无极能量贴图应可读取图像")
	var wuji_energy_used := wuji_energy_image.get_used_rect()
	assert(wuji_energy_used.size.x >= int(wuji_energy_image.get_width() * 0.98) \
		and wuji_energy_used.size.y >= int(wuji_energy_image.get_height() * 0.98),
		"无极能量图案应填满画布（实际可见 %s / %s）" % [
			wuji_energy_used.size,
			Vector2i(wuji_energy_image.get_width(), wuji_energy_image.get_height())])
	var wuji_ui_deck := TEST_DECK.thunder_deck(10)
	wuji_ui_deck.passive_card = load("res://data/cards/yinyangwuji.tres") as CardDefinition
	assert(wuji_ui_deck.passive_card != null, "测试卡组应带「阴阳无极」被动")
	assert(session.save_deck_for_role(wuji, wuji_ui_deck))
	screen.start_battle(wuji, PackedStringArray())
	await process_frame
	var wuji_battle: Battle = screen.battle()
	assert(wuji_battle != null and wuji_battle.is_playable(), "无极的战斗应能进入出牌阶段")
	var wuji_ultimate_button := screen.get_node("HUD/HandArea/UltimateButton") as TextureButton
	assert(wuji_ultimate_button != null and wuji_ultimate_button.disabled,
		"八卦归道未解封时秘技按钮应禁用")
	# 系统 tooltip 不自动换行：无极解封条件要按标点切成短行（Bug7）。
	assert(wuji_ultimate_button.tooltip_text.contains("解封条件："),
		"封印中的无极秘技提示应显示解封条件")
	for tooltip_line in wuji_ultimate_button.tooltip_text.split("\n"):
		assert(tooltip_line.length() <= screen.ULTIMATE_TOOLTIP_LINE_CHARS,
			"秘技提示单行过长会在屏幕边缘被截断：%s" % tooltip_line)
	var ultimate_disabled_mask := wuji_ultimate_button.get_node_or_null("DisabledMask") as TextureRect
	assert(ultimate_disabled_mask != null and ultimate_disabled_mask.visible,
		"禁用的秘技按钮应只盖住图标区域")
	assert(wuji_ultimate_button.modulate == Color.WHITE,
		"禁用时按钮整体不应被压暗，计数器才能保持高对比")
	assert(screen.get_node_or_null("HUD/ProgressLabel") == null,
		"无极同样不再使用独立进度文字（进度走状态栏）")
	var wuji_energy_button := screen.get_node("HUD/HandArea/EnergyButton") as TextureButton
	var wuji_secondary_button := screen.get_node(
		"HUD/HandArea/SecondaryEnergyButton") as TextureButton
	assert(wuji_energy_button != null and wuji_secondary_button != null)
	assert(wuji_energy_button.visible, "无极的整鱼能量按钮应显示")
	assert(not wuji_secondary_button.visible, "无极只显示一个能量按钮（阴阳鱼）")
	assert(wuji_energy_button.texture_normal == wuji.energy_texture,
		"能量按钮应显示整条阴阳鱼")
	assert(wuji_energy_button.material == null, "整鱼贴图自带透明底，不该套圆形遮罩")
	assert(wuji_energy_button.size == Vector2(118, 118),
		"能量按钮应放大到 118×118（实际 %s）" % wuji_energy_button.size)
	assert(screen.has_method("_energy_pair_kind_at"),
		"应按点击位置的红 / 黑分区判定阴 / 阳")
	var angle_before := wuji_energy_button.rotation
	await create_timer(0.25).timeout
	assert(not is_equal_approx(wuji_energy_button.rotation, angle_before),
		"阴阳鱼应缓慢旋转")
	wuji_energy_button.mouse_entered.emit()
	await process_frame
	var angle_hover := wuji_energy_button.rotation
	await create_timer(0.25).timeout
	assert(is_equal_approx(wuji_energy_button.rotation, angle_hover),
		"鼠标悬停时阴阳鱼应暂停旋转")
	wuji_energy_button.mouse_exited.emit()
	await process_frame
	screen.set("_energy_spin_paused", true)
	wuji_energy_button.rotation = 0.0
	var energy_size := wuji_energy_button.size
	var yang_point := Vector2(0.335 * energy_size.x, 0.565 * energy_size.y)
	var yin_point := Vector2(0.648 * energy_size.x, 0.455 * energy_size.y)
	assert(screen.call("_energy_pair_kind_at", yang_point) == 1,
		"点红色区域应判定为阳")
	assert(screen.call("_energy_pair_kind_at", yin_point) == 0,
		"点深色区域应判定为阴")
	# 无极不显示数字角标：改用绕图标一圈的 5+5 圆点（决策 #154）
	var wuji_caption := wuji_energy_button.get_node_or_null("Caption") as Label
	assert(wuji_caption != null and not wuji_caption.visible, "无极不该显示数字角标")
	var dot_layer := wuji_energy_button.get_node_or_null("EnergyDots")
	assert(dot_layer != null and dot_layer.get_child_count() == 10,
		"能量图标周围应有 5+5 共 10 个圆点")
	var filled := 0
	for dot in dot_layer.get_children():
		var style := (dot as Panel).get_theme_stylebox("panel") as StyleBoxFlat
		if style != null and style.bg_color == settings.energy_dot_filled_color:
			filled += 1
	assert(filled == wuji_battle.energy + wuji_battle.secondary_energy,
		"亮色圆点数应等于阴 + 阳（实际 %d）" % filled)

	# 透明角不应提取（旧实现会默认提阴）；中心白/金高光也必须落成有效的阴或阳。
	assert(screen.call("_energy_pair_kind_at", Vector2(0.02, 0.02)) == -1,
		"阴阳鱼透明角应判为无效点击")
	var center_kind := int(screen.call("_energy_pair_kind_at", energy_size * 0.5))
	assert(center_kind == 0 or center_kind == 1,
		"中心白/金高光应仍能判定为有效的阴或阳")

	# 空白处右键：两池一次全部退回（不是只各退 1 点）。
	wuji_battle.energy = 1
	wuji_battle.secondary_energy = 1
	assert(wuji_battle.extract_point(0) and wuji_battle.extract_point(1),
		"带阴阳无极时应能同时提取两池")
	var blank_right := InputEventMouseButton.new()
	blank_right.button_index = MOUSE_BUTTON_RIGHT
	blank_right.pressed = true
	screen._input(blank_right)
	assert(wuji_battle.extracted_points() == 0, "空白处右键应退光两池待注入能量")
	assert(wuji_battle.energy == 1 and wuji_battle.secondary_energy == 1,
		"空白处右键应把两池全部退回")

	# 单击阴阳鱼的阳半区：只退阳，阴保持不变。
	wuji_battle.energy = 1
	wuji_battle.secondary_energy = 1
	assert(wuji_battle.extract_point(0) and wuji_battle.extract_point(1))
	_click_energy_at(wuji_energy_button, yang_point, MOUSE_BUTTON_RIGHT)
	assert(wuji_battle.extracted_points_of_kind(0) == 1,
		"右键阳半区不应退阴")
	assert(wuji_battle.extracted_points_of_kind(1) == 0,
		"右键阳半区应退阳")
	assert(wuji_battle.energy == 0 and wuji_battle.secondary_energy == 1,
		"只应退回阳池 1 点")

	# 按下阳半区、松开阴半区：仍按按下时的阳池退，不能吞掉整次点击。
	wuji_battle.cancel_all_extractions()
	wuji_battle.energy = 1
	wuji_battle.secondary_energy = 1
	assert(wuji_battle.extract_point(0) and wuji_battle.extract_point(1))
	_drag_energy_between(wuji_energy_button, yang_point, yin_point, MOUSE_BUTTON_RIGHT)
	assert(wuji_battle.extracted_points_of_kind(0) == 1,
		"跨半区松手不应动阴池")
	assert(wuji_battle.extracted_points_of_kind(1) == 0,
		"跨半区松手仍应退按下时的阳池")
	assert(wuji_battle.energy == 0 and wuji_battle.secondary_energy == 1,
		"跨半区松手也只应退回阳池 1 点")
	wuji_battle.cancel_all_extractions()

	# ---- 阴阳倒转：提取 1 点能量后按钮应直接点亮（不需要举手牌再取消） ----
	assert(session.select_ultimate(wuji, "yinyang_daozhuan"),
		"无极应能选择阴阳倒转")
	screen.start_battle(wuji, PackedStringArray())
	await process_frame
	var reverse_battle: Battle = screen.battle()
	var reverse_button := screen.get_node("HUD/HandArea/UltimateButton") as TextureButton
	assert(reverse_button.disabled, "尚未提取能量时阴阳倒转应禁用")
	reverse_battle.energy = 1
	reverse_battle.secondary_energy = 1
	screen.call("_refresh_battle_hud")
	assert(reverse_button.disabled, "只有可提取能量、尚未提取时阴阳倒转仍应禁用")
	_click_energy_at(wuji_energy_button, yin_point, MOUSE_BUTTON_LEFT)
	assert(reverse_battle.extracted_points() == 1, "单击阴半区应提取 1 点阴")
	assert(not reverse_button.disabled,
		"提取能量后阴阳倒转按钮应直接点亮，不需要先举手牌再取消")

	# ---- 风像残影：巽·阴阳 生成立绘 + 血条，受击后数字更新，归零隐藏 ----
	screen.start_battle(wuji, PackedStringArray())
	await process_frame
	var clone_battle: Battle = screen.battle()
	var clone_node := screen.get_node_or_null("Battlefield/PlayerClone") as StandingSprite
	assert(clone_node != null, "战场应有 PlayerClone 残影节点")
	assert(not clone_node.visible, "没有残影时 PlayerClone 应隐藏")
	var xun := load("res://data/cards/xun.tres") as CardDefinition
	assert(xun != null, "应能加载巽")
	clone_battle.piles.hand.add_card(xun)
	clone_battle.energy = 5
	clone_battle.secondary_energy = 5
	assert(clone_battle.extract_point(0) and clone_battle.extract_point(1),
		"带阴阳无极时应能同时提取阴与阳")
	assert(clone_battle.begin_aim(xun), "巽应能拿起")
	assert(clone_battle.release_aim(null, 0), "巽·阴阳应能释放")
	await process_frame
	assert(clone_battle.clone_health > 0
		and clone_battle.clone_max_health == clone_battle.clone_health,
		"巽·阴阳应生成一个满血残影")
	assert(clone_node.visible, "召唤残影后 PlayerClone 应可见")
	var clone_bar := clone_node.get_node_or_null("HealthBar") as Control
	assert(clone_bar != null, "残影应带血条")
	var clone_name := clone_bar.get_node_or_null("Name") as Label
	var clone_value := clone_bar.get_node_or_null("Value") as Label
	assert(clone_name != null and clone_name.text == "风像残影",
		"残影名称应为「风像残影」（实际 %s）" % (
			clone_name.text if clone_name != null else "null"))
	var clone_max_hp := clone_battle.clone_max_health
	assert(clone_value != null
		and clone_value.text == "生命 %d/%d" % [clone_max_hp, clone_max_hp],
		"残影血条应显示「生命 X/Y」（实际 %s）" % (
			clone_value.text if clone_value != null else "null"))
	clone_battle.clone_health = clone_max_hp - 3
	clone_battle.player_status_changed.emit()
	assert(clone_value.text == "生命 %d/%d" % [clone_max_hp - 3, clone_max_hp],
		"残影受击后血条数字应更新（实际 %s）" % clone_value.text)
	clone_battle.clone_health = 0
	clone_battle.player_status_changed.emit()
	assert(not clone_node.visible, "残影生命归零后应隐藏")
	# 恢复默认秘技与干净战斗，后面的用例继续用
	session.select_ultimate(wuji, "baguaguidao")
	screen.start_battle(wuji, PackedStringArray())
	await process_frame
	session.clear_level()

	# 关卡背景：选了关就按「关_阶段_变体 → 关_变体 → 关_阶段 → 关」取，未选关回退到设置里的默认图。
	var stage_level := LevelButtonDefinition.new()
	stage_level.level_number = 1
	var stage_encounter := LevelEncounterDefinition.new()
	stage_encounter.stage_number = 1
	stage_encounter.enemy_ids = PackedStringArray(["changyou"])
	stage_level.encounters.append(stage_encounter)
	session.selected_level = stage_level
	session.encounter_index = 0
	var stage_texture: Texture2D = screen._stage_background_texture()
	assert(stage_texture != null, "选关后应能取到阶段背景")
	if stage_texture != null:
		assert(stage_texture.resource_path.ends_with("level1_background.png"),
			"关卡背景应按关卡号取（该阶段无专属变体，实际 %s）" % stage_texture.resource_path)
	var stage_ground: Texture2D = screen._stage_ground_texture()
	assert(stage_ground != null, "选关后应能取到阶段地面")
	if stage_ground != null:
		assert(stage_ground.resource_path.ends_with("battle_ground_1.png"),
			"关卡地面应按关卡号取（该阶段无专属变体，实际 %s）" % stage_ground.resource_path)
	session.clear_level()
	var fallback_texture: Texture2D = screen._stage_background_texture()
	assert(fallback_texture == settings.background_texture, "未选关时应回退到设置里的默认背景")
	var fallback_ground: Texture2D = screen._stage_ground_texture()
	assert(fallback_ground == settings.ground_texture, "未选关时地面应回退到设置里的默认图")

	# ---- 音效接线：HUD 按钮分类、Battle 新信号与局内播放 ----
	var audio := root.get_node_or_null("AudioManager")
	assert(audio != null, "项目应注册 AudioManager 单例")
	assert(audio.button_sfx_id(ultimate_button) == "ultimate_click",
		"局内奥义按钮应播 ultimate_click（实际 %s）" % audio.button_sfx_id(ultimate_button))
	assert(audio.button_sfx_id(energy_button) == "",
		"能量按钮是战斗操作，不应播菜单音（实际 %s）" % audio.button_sfx_id(energy_button))
	assert(audio.button_sfx_id(settings_button) == "menu_button",
		"打开 ESC 菜单的设置按钮应播菜单音（实际 %s）" % audio.button_sfx_id(settings_button))
	assert(audio.button_sfx_id(deck_button) == "menu_button",
		"打开卡组查看的按钮应播菜单音（实际 %s）" % audio.button_sfx_id(deck_button))
	var audio_battle: Battle = screen.battle()
	assert(audio_battle != null, "局内应有战斗实例")
	assert(audio_battle.player_shield_gained.is_connected(
		Callable(screen, "_on_player_shield_gained")),
		"局内应监听 player_shield_gained")
	assert(audio_battle.player_hit_visual.is_connected(
		Callable(screen, "_on_player_hit_visual")),
		"局内应监听 player_hit_visual")
	audio_battle._gain_card_shield(1)
	assert(audio.last_sfx_id() == "gain_shield",
		"获得护盾应播放 gain_shield（实际 %s）" % audio.last_sfx_id())
	screen._on_enemy_hit_visual(999, 1, 0, 1, 1, 1)
	assert(audio.last_sfx_id() == "attack_hit",
		"玩家攻击命中应播放 attack_hit（实际 %s）" % audio.last_sfx_id())
	screen._on_player_hit_visual(999, 1, 0, 1, 1, 1)
	assert(audio.last_sfx_id() == "attack_hit",
		"敌人攻击命中应播放 attack_hit（实际 %s）" % audio.last_sfx_id())

	print("In game smoke test passed.")
	quit()


## 从卡组编辑配置里按 card_id 取一张卡。
func _card_by_id(settings: DeckEditorSettings, card_id: String) -> CardDefinition:
	for card in settings.cards:
		if card != null and card.card_id == card_id:
			return card
	assert(false, "缺少卡牌资源：%s" % card_id)
	return null


## 模拟在能量圆圈上"单击"某个鼠标键：按下 + 松开（走 `gui_input` 手势处理）。
func _click_energy(button: TextureButton, mouse_button: int = MOUSE_BUTTON_LEFT) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = mouse_button
	press.pressed = true
	button.gui_input.emit(press)
	var release := InputEventMouseButton.new()
	release.button_index = mouse_button
	release.pressed = false
	button.gui_input.emit(release)


## 构造带视口位置的鼠标事件；Wuji 的阴阳鱼按点击位置判定落点。
func _energy_mouse_event(button: TextureButton, local_point: Vector2,
		mouse_button: int, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = mouse_button
	event.pressed = pressed
	var point := button.get_global_rect().position + local_point
	event.position = point
	event.global_position = point
	return event


func _click_energy_at(button: TextureButton, local_point: Vector2,
		mouse_button: int) -> void:
	button.gui_input.emit(
		_energy_mouse_event(button, local_point, mouse_button, true))
	button.gui_input.emit(
		_energy_mouse_event(button, local_point, mouse_button, false))


func _drag_energy_between(button: TextureButton, press_point: Vector2,
		release_point: Vector2, mouse_button: int) -> void:
	button.gui_input.emit(
		_energy_mouse_event(button, press_point, mouse_button, true))
	button.gui_input.emit(
		_energy_mouse_event(button, release_point, mouse_button, false))


## 手牌区里的第一张卡面（`HandArea` 里还混着能量 / 秘技 / 回合结束按钮）。
func _first_hand_card(hand_node: Node) -> CardView:
	for child in hand_node.get_children():
		if child.name.begins_with("HandCard"):
			return child as CardView
	return null


func _hand_card_view_count(hand_node: Node) -> int:
	var count := 0
	for child in hand_node.get_children():
		if child.name.begins_with("HandCard"):
			count += 1
	return count


## 与 `StandingSprite.displayed_size()` 同一套算法：贴图按比例缩进落位框。
func _fitted_size(texture: Texture2D, max_size: Vector2) -> Vector2:
	if texture == null:
		return Vector2.ZERO
	var texture_size := texture.get_size()
	var factor := minf(max_size.x / texture_size.x, max_size.y / texture_size.y)
	return (texture_size * factor).round()


## 两张画布的**宽高比**是否一致（容差 2%）。
## 美术画布与显示区域尺寸不同没关系，比例不同才会把站立线拉歪。
func _aspect_matches(a: Vector2, b: Vector2) -> bool:
	if a.x <= 0.0 or a.y <= 0.0 or b.x <= 0.0 or b.y <= 0.0:
		return false
	var target := b.x / b.y
	return absf((a.x / a.y) - target) <= target * 0.02
