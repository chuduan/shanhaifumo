extends SceneTree

## 卡面冒烟测试：把 05_ui_hud.md 的「卡面约定」钉成断言。
## 运行：godot --headless --script res://tests/card_view_smoke.gd


const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const CARD_RESOURCE := "res://data/cards/hand_thunder.tres"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _make_card(card_id: String) -> CardDefinition:
	var card := CardDefinition.new()
	card.card_id = card_id
	card.display_name = "测试卡"
	card.description = "测试描述"
	return card


func _rect_of(control: Control) -> Rect2:
	return Rect2(control.position, control.size)


func _run_test() -> void:
	var settings: CardSettings = load(CARD_SETTINGS)
	assert(settings != null, "应有 data/card_settings.tres")
	assert(settings.card_size == Vector2(220, 320), "卡面尺寸应为 220×320（草图比例 0.692）")
	# 插画贴图 = 插画框内缩框线宽，尺寸必须正好是它
	assert(settings.get_illustration_rect() == Rect2(12, 38, 196, 119),
		"插画区应为 196×119（插画框 204×127 内缩 4）")
	var deck_editor_settings := load("res://data/deck_editor_settings.tres") as DeckEditorSettings
	assert(deck_editor_settings != null, "应有卡组编辑器卡池配置")
	for definition in deck_editor_settings.cards:
		assert(definition.illustration_texture != null,
			"卡池中的每张卡都应配置插画：%s" % definition.card_id)
		assert(definition.illustration_texture.get_size() == settings.get_illustration_rect().size,
			"卡牌插画尺寸应与插画区一致：%s" % definition.card_id)
		assert(definition.illustration_texture.resource_path.ends_with(
			"/%s.png" % definition.card_id),
			"卡牌插画路径应按 card_id 命名：%s" % definition.card_id)

	var scene: PackedScene = load(CARD_SCENE)
	assert(scene != null, "应有 scenes/Card.tscn")
	var card: CardView = scene.instantiate()
	assert(card != null and card.card_settings == settings, "Card.tscn 应带上 card_settings")
	root.add_child(card)

	var frame := card.get_node_or_null("Frame") as TextureRect
	var title := card.get_node_or_null("Title") as Label
	var illustration := card.get_node_or_null("Illustration") as TextureRect
	var description := card.get_node_or_null("Description") as Label
	assert(frame != null and title != null and illustration != null and description != null,
		"卡面应有 Frame / Title / Illustration / Description 四层")

	# 分层顺序：外框在插画下面，插画在文字下面（后加的在上面）
	var order: Array[String] = []
	for child in card.get_children():
		order.append(child.name)
	assert(order == ["Frame", "Illustration", "Title", "Description"],
		"四层顺序应为 外框 → 插画 → 名称 → 描述（实际 %s）" % [order])

	# 空卡：名称与描述为空，但外框与插画用占位
	card.show_card(null)
	assert(card.size == settings.card_size, "卡面尺寸应来自 CardSettings")
	assert(title.text.is_empty() and description.text.is_empty(), "空卡不该有文案")
	assert(frame.texture == settings.default_frame_texture, "空卡应用共用外框")
	assert(illustration.texture == settings.illustration_placeholder_texture, "空卡应用插画占位块")

	# 有内容的卡：名称与描述来自 CardDefinition
	var sample := _make_card("sample")
	card.show_card(sample)
	assert(title.text == "测试卡" and description.text == "测试描述", "卡面文字应来自卡的定义")
	# 没有角色外框时退回共用外框
	assert(frame.texture == settings.default_frame_texture, "角色没有外框时应退回共用外框")

	# 每个区的位置与尺寸都来自配置
	assert(frame.position == Vector2.ZERO and frame.size == settings.card_size, "外框应铺满整张卡面")
	assert(_rect_of(title) == settings.title_rect, "名称区应按配置摆放")
	assert(_rect_of(illustration) == settings.get_illustration_rect(), "插画应填在插画框内")
	assert(_rect_of(description) == settings.description_rect, "描述区应按配置摆放")

	# 按角色统一的外框：传进来就用它（这里用插画占位贴图冒充"角色自己的外框"）
	var role_frame: Texture2D = settings.illustration_placeholder_texture
	assert(role_frame != settings.default_frame_texture, "测试用的两张贴图要不同，否则断言没意义")
	card.show_card(sample, role_frame)
	assert(frame.texture == role_frame, "传入角色外框时应优先用它")
	card.show_card(sample)
	assert(frame.texture == settings.default_frame_texture, "不传时应退回共用外框")

	# 卡自己的插画：有就用卡自己的
	sample.illustration_texture = role_frame
	card.show_card(sample)
	assert(illustration.texture == role_frame, "卡有自己的插画时应优先用它")
	assert(not sample.is_placeholder(), "有插画的卡不再是占位卡")

	# 角色侧的外框字段：外框按角色统一，字段可读可写
	var role_settings = load(ROLE_SETTINGS)
	assert(role_settings != null and role_settings.roles.size() > 0, "应有 data/role_select_settings.tres 与角色")
	var probe_role := RoleDefinition.new()
	assert(probe_role.card_frame_texture == null, "新建角色的外框字段默认为空")
	assert(probe_role.is_placeholder(), "全空的角色是占位角色")
	probe_role.card_frame_texture = role_frame
	assert(probe_role.card_frame_texture == role_frame and not probe_role.is_placeholder(),
		"给角色配好外框后它就不再是占位角色")

	# ---- 首张卡牌（data/cards/）与它所属角色（云岚）的数据 ----
	var card_resource: CardDefinition = load(CARD_RESOURCE)
	assert(card_resource != null, "应有 data/cards/hand_thunder.tres")
	assert(card_resource.card_id == "hand_thunder" and card_resource.display_name == "掌心雷",
		"卡牌资源应写清 card_id 与卡名")
	assert(not card_resource.description.is_empty(), "卡面描述不该为空")
	assert(not card_resource.is_placeholder(), "配好文案与插画的卡不再是占位卡")
	assert(card_resource.illustration_texture != null, "这张卡应配好插画")
	assert(card_resource.illustration_texture.get_size() == settings.get_illustration_rect().size,
		"插画贴图尺寸应正好等于插画区 196×119（画布尺寸 = 显示尺寸）")

	var yunlan: RoleDefinition = null
	for role in role_settings.roles:
		if role.role_id == "yunlan":
			yunlan = role
	assert(yunlan != null, "角色列表里应有云岚")
	assert(yunlan.energy_name == "炁" and yunlan.progress_name == "进度", "云岚的能量与进度有自己的叫法")
	assert(yunlan.starting_energy == 3 and yunlan.energy_per_turn == 1, "云岚开局 3 点炁、每回合回复 1 点")
	assert(yunlan.progress_per_damage == 1 and yunlan.progress_per_energy == 10,
		"云岚每 1 点伤害得 1 点进度、每 10 点进度换 1 点炁")
	assert(yunlan.card_frame_texture != null, "云岚应配好自己的卡牌外框")
	assert(yunlan.card_frame_texture.get_size() == settings.card_size,
		"外框贴图尺寸应正好等于卡面尺寸 220×320（画布尺寸 = 显示尺寸）")

	# 真实卡 + 角色外框过一遍卡面：两个来源都不该再回落到占位
	card.show_card(card_resource, yunlan.card_frame_texture)
	assert(title.text == "掌心雷", "卡面名称应取自卡牌资源")
	assert(illustration.texture == card_resource.illustration_texture, "卡面应用这张卡自己的插画")
	assert(frame.texture == yunlan.card_frame_texture, "卡面应用云岚的外框")

	# 卡面在进入场景树前配置时，_ready() 不应将它重置为空卡。
	var preconfigured_card := scene.instantiate() as CardView
	preconfigured_card.show_card(card_resource, yunlan.card_frame_texture)
	root.add_child(preconfigured_card)
	assert(preconfigured_card.get_node("Title").text == "掌心雷",
		"卡面进入场景树时应保留预设的卡牌名称")
	assert(preconfigured_card.get_node("Illustration").texture == card_resource.illustration_texture,
		"卡面进入场景树时应保留预设的插画")
	assert(preconfigured_card.get_node("Frame").texture == yunlan.card_frame_texture,
		"卡面进入场景树时应保留预设的外框")

	print("Card view smoke test passed.")
	quit()
