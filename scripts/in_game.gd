extends Control

## 战斗场景（局内界面）：背景 + 地面 + 左侧玩家 + 右侧敌群 + 底部手牌区 + HUD。
##
## **只搭静态布局与占位元素**：回合的阶段循环（01_core_loop.md）、出牌、结算、牌堆计数
## 都还没有接——手牌是占位卡槽，能量 / 奥义 / 回合结束只是按钮。
## 布局规则见 05_ui_hud.md 的「战斗场景约定」，坐标、尺寸、贴图全部来自
## `data/in_game_settings.tres`，脚本里不写死（不变量 2）。
##
## 节点结构（名字固定，见 08_naming.md）：
##   Background / Ground
##   Battlefield/Player、Battlefield/Enemies/Enemy0…N
##   HUD/HUDTopLeft/PollutionBadge、HUD/HUDTopRight/<按钮>
##   HUD/CardPiles/<牌堆>、HUD/HandArea/<手牌槽与能量 / 奥义 / 回合结束>
##
## 绘制顺序自下而上：背景 → 地面 → 战场（人物）→ HUD。手牌压在敌人脚部之上，
## 是为了保证卡牌可读、可点（设计文档的层级说明按"视觉优先级"理解，见 05_ui_hud.md）。

@export var in_game_settings: InGameSettings

const PLAYER_NODE := "Battlefield/Player"
const ENEMIES_NODE := "Battlefield/Enemies"
const HUD_NODE := "HUD"
## 把方形图案裁成圆形的遮罩（见 `assets/shaders/circular_mask.gdshader`）。
const CIRCULAR_MASK_SHADER := "res://assets/shaders/circular_mask.gdshader"

var _player: StandingSprite
var _enemies: Control
var _badge: Control
var _badge_value: Label
## 按 `slot_id` 索引的 HUD 按钮，用于按角色换图案（能量 / 奥义）。
var _hud_buttons: Dictionary = {}
## 圆形遮罩材质（能量 / 奥义显示方形图案时用），两个按钮共用一份。
var _icon_mask_material: ShaderMaterial


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if in_game_settings == null:
		push_error("InGame requires an InGameSettings resource.")
		return
	_build_background()
	_build_ground()
	_build_battlefield()
	_build_hud()
	_show_default_enemies()


## 显示指定角色的局内形象：取该角色的 `ingame_texture`（见 14_roles.md）。
## 这是**预留的接线口**——「角色选择界面的结果」传入局内后就调用它；
## 角色为 null 或该角色还没有局内贴图时，角色区域留空。
## 同时把能量 / 奥义按钮换成**该角色自己的图案**（见 05_ui_hud.md 的「战斗场景约定」）。
func show_role(role: RoleDefinition) -> void:
	if _player == null:
		return
	_player.set_sprite(role.ingame_texture if role != null else null)
	_apply_role_icons(role)


## 放置敌群：按传入的贴图数量自动排布（见 `InGameSettings.enemy_layout()`）。
## 传空数组时敌群清空。**这就是"多个敌人同时出现"的入口**——数量由调用方决定，
## 布局（并排 + 前后错位 + 自动压缩列宽）由配置参数决定，不写死在脚本里。
func set_enemies(textures: Array[Texture2D]) -> void:
	if _enemies == null:
		return
	for child in _enemies.get_children():
		_enemies.remove_child(child)
		child.queue_free()
	var layout := in_game_settings.enemy_layout(textures.size())
	for index in textures.size():
		var slot := layout[index]
		var sprite := StandingSprite.new()
		sprite.name = "Enemy%d" % index
		sprite.foot_center = slot["foot"]
		sprite.max_size = slot["max_size"]
		_enemies.add_child(sprite)
		sprite.set_sprite(textures[index])


## 当前在场的敌人数量（调试 / 测试用）。
func enemy_count() -> int:
	return _enemies.get_child_count() if _enemies != null else 0


func _show_default_enemies() -> void:
	var textures: Array[Texture2D] = []
	for _index in in_game_settings.enemy_default_count:
		textures.append(in_game_settings.enemy_texture)
	set_enemies(textures)


func _build_background() -> void:
	var background := TextureRect.new()
	background.name = "Background"
	background.texture = in_game_settings.background_texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)


func _build_ground() -> void:
	var rect := in_game_settings.ground_rect
	var ground := TextureRect.new()
	ground.name = "Ground"
	ground.texture = in_game_settings.ground_texture
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 地面贴图的画布尺寸就是显示尺寸，所以直接拉伸不产生额外变形
	ground.stretch_mode = TextureRect.STRETCH_SCALE
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.position = rect.position
	ground.size = rect.size
	add_child(ground)


func _build_battlefield() -> void:
	var battlefield := _create_layer("Battlefield")

	_player = StandingSprite.new()
	_player.name = "Player"
	_player.foot_center = in_game_settings.character_foot
	_player.max_size = in_game_settings.character_max_size
	battlefield.add_child(_player)
	_player.set_sprite(in_game_settings.character_texture)

	_enemies = _create_group(battlefield, "Enemies")


func _build_hud() -> void:
	var hud := _create_layer(HUD_NODE)
	var top_left := _create_group(hud, "HUDTopLeft")
	var top_right := _create_group(hud, "HUDTopRight")
	var piles := _create_group(hud, "CardPiles")
	var hand := _create_group(hud, "HandArea")

	_build_pollution_badge(top_left)
	_build_hand_slots(hand)

	var groups := {
		"HUDTopLeft": top_left,
		"HUDTopRight": top_right,
		"CardPiles": piles,
		"HandArea": hand,
	}
	for definition in in_game_settings.hud_slots:
		if definition == null:
			continue
		var parent: Node = groups.get(definition.group, hud)
		var button := _create_hud_button(definition)
		_hud_buttons[definition.slot_id] = button
		parent.add_child(button)
	# 还没传入角色时，能量 / 奥义用配置里的占位圆圈（见 `_apply_role_icons`）
	_apply_role_icons(null)


## 左上角的污染值面板：角色剪影 + 污染值标识，**鼠标悬浮才显示具体数值**。
## 它与人物完全分离（不贴在人物头顶），也不显示敌人血条。
func _build_pollution_badge(parent: Node) -> void:
	_badge = Control.new()
	_badge.name = "PollutionBadge"
	_badge.position = in_game_settings.pollution_badge_position
	_badge.size = in_game_settings.pollution_badge_size
	# 面板本身要收鼠标，才能做「悬浮显示数值」
	_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(_badge)

	var silhouette := TextureRect.new()
	silhouette.name = "Silhouette"
	silhouette.texture = in_game_settings.pollution_silhouette_texture
	silhouette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	silhouette.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	silhouette.size = in_game_settings.pollution_silhouette_size
	_badge.add_child(silhouette)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = in_game_settings.pollution_icon_texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = in_game_settings.pollution_icon_offset
	icon.size = in_game_settings.pollution_icon_size
	_badge.add_child(icon)

	# 数值文案：**当前是占位**（局内还没有污染值状态），默认隐藏，悬浮才显示
	_badge_value = _create_label("Value", in_game_settings.pollution_value_text,
		Rect2(in_game_settings.pollution_value_offset, Vector2(160, 32)),
		in_game_settings.pollution_value_font_size, in_game_settings.pollution_value_color)
	_badge_value.visible = false
	_badge.add_child(_badge_value)

	_badge.mouse_entered.connect(_on_badge_hover.bind(true))
	_badge.mouse_exited.connect(_on_badge_hover.bind(false))


func _on_badge_hover(hovered: bool) -> void:
	if _badge_value != null:
		_badge_value.visible = hovered


## 手牌区：现在只摆**占位卡槽**。真正的卡面（`Card.tscn` / `CardView`）与手牌排列
## 属下一阶段（见 05_ui_hud.md），这里不接任何出牌逻辑。
func _build_hand_slots(parent: Node) -> void:
	var positions := in_game_settings.hand_slot_positions(in_game_settings.hand_slot_count)
	for index in positions.size():
		var slot := TextureRect.new()
		slot.name = "Slot%d" % index
		slot.texture = in_game_settings.hand_slot_texture
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_SCALE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.position = positions[index]
		slot.size = in_game_settings.hand_slot_size
		parent.add_child(slot)


## HUD 元素：三态贴图 + 内部文字 + 下方短标签。**不接战斗逻辑**，
## 唯一例外是 `opens_esc_menu`（复用已有的 ESC 菜单，不新造暂停系统）。
func _create_hud_button(definition: HudSlotDefinition) -> TextureButton:
	var button := TextureButton.new()
	button.name = definition.slot_id
	button.texture_normal = definition.texture_normal
	button.texture_hover = definition.texture_hover
	button.texture_pressed = definition.texture_pressed
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.position = definition.position
	button.size = definition.size
	button.custom_minimum_size = definition.size
	if definition.dimmed:
		button.modulate = in_game_settings.disabled_modulate
		button.disabled = true
	if definition.opens_esc_menu:
		button.pressed.connect(_open_esc_menu)
	if definition.role_icon != HudSlotDefinition.RoleIcon.NONE:
		# 角色图案是单态贴图：悬停 / 按下的反馈靠明暗变化（与角色选择界面的奥义按钮同一套）
		if not definition.dimmed:
			button.mouse_entered.connect(_refresh_icon_modulate.bind(button))
			button.mouse_exited.connect(_refresh_icon_modulate.bind(button))
			button.button_down.connect(_refresh_icon_modulate.bind(button))
			button.button_up.connect(_refresh_icon_modulate.bind(button))
	if not definition.label_text.is_empty():
		button.add_child(_create_label("Label", definition.label_text, definition.label_rect,
			definition.label_font_size, definition.label_color))
	if not definition.caption_text.is_empty():
		button.add_child(_create_label("Caption", definition.caption_text,
			definition.caption_rect, definition.caption_font_size, definition.caption_color))
	return button


## 复用已有的 ESC 菜单（它本身就是「暂停/设置」菜单，见 05_ui_hud.md 的「ESC 菜单约定」）。
func _open_esc_menu() -> void:
	var menu := get_node_or_null("/root/EscMenu")
	if menu == null:
		push_warning("设置按钮找不到 ESC 菜单（Autoload），已忽略。")
		return
	menu.open()


## 把能量 / 奥义按钮换成**角色图案**：优先取传入角色的
## `ultimate_texture` / `energy_texture`（见 [`14_roles.md`]）；
## 角色为 null 或该角色还没有对应图案时，用配置里的**暂定值**
## （`character_ultimate_texture` / `character_energy_texture`）；
## 再没有就回落到该元素自己的三态贴图（占位圆圈）。
func _apply_role_icons(role: RoleDefinition) -> void:
	for definition in in_game_settings.hud_slots:
		if definition == null or definition.role_icon == HudSlotDefinition.RoleIcon.NONE:
			continue
		var button := _hud_buttons.get(definition.slot_id) as TextureButton
		if button == null:
			continue
		var icon := _role_icon_texture(role, definition.role_icon)
		if icon == null:
			icon = _placeholder_icon_texture(definition.role_icon)
		if icon == null:
			button.texture_normal = definition.texture_normal
			button.texture_hover = definition.texture_hover
			button.texture_pressed = definition.texture_pressed
			# 占位圆圈本身就是圆的，不需要遮罩
			button.material = null
		else:
			# 角色图案是单态贴图，三态指向同一张，状态差异交给 modulate
			button.texture_normal = icon
			button.texture_hover = icon
			button.texture_pressed = icon
			# 图案是白底方图：套圆形遮罩，别在界面上盖出一个白方块
			button.material = _icon_mask()
		_refresh_icon_modulate(button)


## 角色身上的图案；没有角色或该角色没配这个图案时返回 null。
func _role_icon_texture(role: RoleDefinition, kind: HudSlotDefinition.RoleIcon) -> Texture2D:
	if role == null:
		return null
	match kind:
		HudSlotDefinition.RoleIcon.ULTIMATE:
			return role.ultimate_texture
		HudSlotDefinition.RoleIcon.ENERGY:
			return role.energy_texture
		_:
			return null


## 配置里的暂定图案（角色还没传入时用，见 `InGameSettings`）。
func _placeholder_icon_texture(kind: HudSlotDefinition.RoleIcon) -> Texture2D:
	match kind:
		HudSlotDefinition.RoleIcon.ULTIMATE:
			return in_game_settings.character_ultimate_texture
		HudSlotDefinition.RoleIcon.ENERGY:
			return in_game_settings.character_energy_texture
		_:
			return null


## 圆形遮罩材质：把方形的角色图案裁成圆（见 `assets/shaders/circular_mask.gdshader`）。
func _icon_mask() -> ShaderMaterial:
	if _icon_mask_material == null:
		var shader := load(CIRCULAR_MASK_SHADER) as Shader
		if shader == null:
			push_warning("找不到圆形遮罩 %s，能量 / 奥义图案会显示为方块。" % CIRCULAR_MASK_SHADER)
			return null
		_icon_mask_material = ShaderMaterial.new()
		_icon_mask_material.shader = shader
	return _icon_mask_material


## 按按钮当前的绘制状态（普通 / 悬停 / 按下）设置明暗。
func _refresh_icon_modulate(button: TextureButton) -> void:
	match button.get_draw_mode():
		BaseButton.DRAW_HOVER:
			button.modulate = in_game_settings.hud_icon_hover_modulate
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED:
			button.modulate = in_game_settings.hud_icon_pressed_modulate
		_:
			button.modulate = Color.WHITE


## 组织用的整屏容器：自身忽略鼠标，不影响子控件的点击。
func _create_layer(node_name: String) -> Control:
	var layer := Control.new()
	layer.name = node_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	return layer


## 容器**内部**的分组节点（HUD 分区、敌群）。同样只负责层级，坐标仍是设计空间绝对值。
func _create_group(parent: Node, node_name: String) -> Control:
	var group := Control.new()
	group.name = node_name
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(group)
	return group


func _create_label(node_name: String, text: String, rect: Rect2, font_size: int,
		color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
