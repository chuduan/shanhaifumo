extends Control

## 战斗场景（局内界面）：背景 + 地面 + 左侧玩家 + 右侧敌群 + 底部手牌区 + HUD。
##
## 场景负责布局、卡牌交互与动画；回合规则由 Battle 维护，布局和动画参数来自配置资源。
## 布局规则见 05_ui_hud.md 的「战斗场景约定」，坐标、尺寸、贴图全部来自
## `data/in_game_settings.tres`，脚本里不写死（不变量 2）。
##
## 节点结构（名字固定，见 08_naming.md）：
##   Background / Ground
##   Battlefield/Player、Battlefield/Enemies/Enemy0…N
##   HUD/HUDTopLeft/PollutionBadge、HUD/HUDTopRight/<按钮>
##   HUD/CardPiles/<牌堆>、HUD/HandArea/<手牌槽与能量 / 奥义 / 回合结束>
##
## 绘制顺序自下而上：背景 → 地面 → 战场（人物）→ HUD → 瞄准层 → 炁图标层。
## 手牌压在敌人脚部之上，是为了保证卡牌可读、可点（见 05_ui_hud.md）。

@export var in_game_settings: InGameSettings

const PLAYER_NODE := "Battlefield/Player"
const ENEMIES_NODE := "Battlefield/Enemies"
const HUD_NODE := "HUD"
## 「回合结束」按钮的 `slot_id`（驱动阶段机）。
const END_TURN_SLOT_ID := "EndTurnButton"
## 能量圆圈的 `slot_id`（每次点击提取 1 点炁）。
const ENERGY_SLOT_ID := "EnergyButton"
## 战斗结束后回到的场景（用户定的：胜、败都回角色选择界面）。
const RETURN_SCENE := "res://scenes/RoleSelect.tscn"
## 把方形图案裁成圆形的遮罩（见 `assets/shaders/circular_mask.gdshader`）。
const CIRCULAR_MASK_SHADER := "res://assets/shaders/circular_mask.gdshader"
## 卡面场景（提前放到手牌里的那张卡）。
const CARD_SCENE := "res://scenes/Card.tscn"

var _player: StandingSprite
var _enemies: Control
var _badge: Control
var _badge_value: Label
## 按 `slot_id` 索引的 HUD 按钮，用于按角色换图案（能量 / 奥义）与刷新数字。
var _hud_buttons: Dictionary = {}
## 圆形遮罩材质（能量 / 奥义显示方形图案时用），两个按钮共用一份。
var _icon_mask_material: ShaderMaterial
## 手牌区的容器（卡面按手牌张数重建）。
var _hand_area: Control
## 显示中的手牌：[{card, node, home}]，`home` 是未上浮时的原位。
var _hand_cards: Array[Dictionary] = []
## 瞄准时置于屏幕中央的卡牌层。
var _selected_card_layer: Control
## 提取炁的图标覆盖层；显示在准星与选中卡牌之上。
var _extracted_energy_layer: Control
## 当前绕鼠标或屏幕中心旋转的炁图标。
var _extracted_energy_views: Array[TextureRect] = []
## 正飞向已使用卡牌目标的炁图标。
var _flying_energy_views: Array[TextureRect] = []
## 正在移动的炁图标，避免轨道刷新覆盖补间动画。
var _energy_icon_tweens: Dictionary = {}
## 炁图标的动态节点名序号。
var _energy_icon_serial: int = 0
## 炁图标的当前轨道角度。
var _energy_orbit_angle: float = 0.0
## 释放卡牌时避免 `hand_changed` 刷新提前销毁飞行动画图标。
var _preserve_energy_views_during_release: bool = false
## 当前瞄准的卡面节点及其在手牌中的原始索引。
var _aimed_card_view: CardView
var _aimed_card_index: int = -1
## 卡牌取消瞄准后正在飞回手牌。
var _returning_aimed_card: bool = false
## 当前鼠标悬浮的手牌。
var _hovered_card_view: CardView
## 选中卡牌与手牌间的移动补间。
var _aimed_card_tween: Tween
## 战斗模块（逻辑与界面分离，见 `scripts/battle.gd`）。
var _battle: Battle
## 战斗是否已经启动（没启动时界面保持纯布局状态）。
var _battle_started: bool = false
## 当前角色（卡面外框等按角色统一的东西取自它）。
var _current_role: RoleDefinition
## 瞄准覆盖层：准星 + 预计伤害文字。
var _aim_layer: Control
var _crosshair: TextureRect
var _aim_preview: Label
## 准星当前吸附到的敌人（没有则为 null）。
var _snapped_enemy: Control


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
	_setup_aim_layer()
	_setup_battle()


## 显示指定角色的局内形象：取该角色的 `ingame_texture`（见 14_roles.md）。
## 这是**预留的接线口**——「角色选择界面的结果」传入局内后就调用它；
## 角色为 null 或该角色还没有局内贴图时，角色区域留空。
## 同时把能量 / 奥义按钮换成**该角色自己的图案**（见 05_ui_hud.md 的「战斗场景约定」）。
## **它不启动战斗**——战斗由 `start_battle()` 开始，两者分开，免得只是换图就重开一局。
func show_role(role: RoleDefinition) -> void:
	if _player == null:
		return
	_current_role = role
	_player.set_sprite(role.ingame_texture if role != null else null)
	_apply_role_icons(role)
	_refresh_hand_area()


## **开始一局战斗**：卡组进抽牌堆、取开局能量、进入第一轮玩家回合（逻辑见 `scripts/battle.gd`）。
## 重复调用会用新角色重新开一局。
func start_battle(role: RoleDefinition) -> void:
	if _battle == null:
		return
	_clear_extracted_energy_views()
	_battle_started = true
	_battle.start(role)
	_refresh_battle_hud()


## 战斗模块（只读用途：测试与以后的结果面板取状态）。未启动时也存在，但阶段是"未开始"。
func battle() -> Battle:
	return _battle


## 玩家回合结束后回哪个场景（用户定的：**胜、败都回角色选择界面**，见 `Priority_Backlog.md`）。
## **目前没有任何地方调用它**——胜负判定还是占位（`Battle.is_victory()` 恒为 false）。
func finish_battle() -> void:
	_battle_started = false
	get_tree().change_scene_to_file(RETURN_SCENE)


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
	_connect_end_turn_button()
	_connect_energy_button()


## 能量圆圈：点一次提取 1 点，之后点有目标的卡时全部注入（见 `05_ui_hud.md` 的「手牌与瞄准」）。
func _connect_energy_button() -> void:
	var button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if button == null:
		push_warning("战斗场景缺少能量圆圈（slot_id = %s）。" % ENERGY_SLOT_ID)
		return
	button.pressed.connect(_on_energy_pressed)


## 「回合结束」是这一轮唯一接战斗逻辑的按钮（它要驱动阶段机，见 `Battle.end_turn()`）。
## 按 `slot_id` 认它是实现细节：以后 HUD 上要接逻辑的按钮变多时，改为在 `HudSlotDefinition`
## 上加一个动作枚举，而不是在脚本里按名字写分支。
func _connect_end_turn_button() -> void:
	var button := _hud_buttons.get(END_TURN_SLOT_ID) as TextureButton
	if button == null:
		push_warning("战斗场景缺少「回合结束」按钮（slot_id = %s）。" % END_TURN_SLOT_ID)
		return
	button.pressed.connect(_on_end_turn_pressed)


func _on_end_turn_pressed() -> void:
	if _battle == null or not _battle.is_playable():
		push_warning("现在不是出牌阶段，「回合结束」不生效。")
		return
	_battle.end_turn()
	_refresh_battle_hud()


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


## 手牌区：摆**真实卡面**（`Card.tscn`）——鼠标悬浮上浮、左键使用、右键取消，
## 有目标的卡会进入准星瞄准（见 [`05_ui_hud.md`] 的「手牌与瞄准」）。
## 战斗没启动时退回占位卡槽，纯粹用于看布局。
func _build_hand_slots(parent: Node) -> void:
	_hand_area = parent
	_refresh_hand_area()


## 重建手牌：每张手牌一个 `Card.tscn` 实例。
##
## 瞄准中的卡从手牌区移到屏幕中央；规则上仍属于手牌，四堆守恒不变。
func _refresh_hand_area() -> void:
	if _hand_area == null or in_game_settings == null:
		return
	if _returning_aimed_card:
		return
	if _battle != null and _battle.aimed_card() == null and _aimed_card_view != null:
		_remove_aimed_card_view()
	for child in _hand_area.get_children():
		if child.name.begins_with("Slot") or child.name.begins_with("HandCard"):
			_hand_area.remove_child(child)
			child.queue_free()
	_hand_cards.clear()
	if not _battle_started or _battle == null:
		_build_placeholder_slots(in_game_settings.hand_slot_count)
		return
	var cards := _battle.piles.hand.get_cards()
	var aimed_card_index := _aimed_card_index if _battle.aimed_card() != null else -1
	var count := cards.size()
	if aimed_card_index >= 0 and aimed_card_index < cards.size():
		count -= 1
	if count <= 0:
		return
	var positions := in_game_settings.hand_slot_positions(count)
	var scene := load(CARD_SCENE) as PackedScene
	if scene == null:
		push_error("找不到卡面场景 %s，手牌退回占位卡槽。" % CARD_SCENE)
		_build_placeholder_slots(count)
		return
	var display_index := 0
	for card_index in cards.size():
		if card_index == aimed_card_index:
			continue
		if display_index >= positions.size():
			break
		var card := scene.instantiate() as CardView
		if card == null:
			continue
		card.name = "HandCard%d" % display_index
		# 卡面 220×320，缩到 hand_slot_size（176×256）正好放进手牌区
		card.scale = Vector2.ONE * in_game_settings.hand_card_scale
		card.position = positions[display_index]
		_hand_area.add_child(card)
		var definition: CardDefinition = cards[card_index]
		card.show_card(definition, _frame_for_definition(definition))
		var entry := {"card": definition, "node": card, "home": card.position}
		_hand_cards.append(entry)
		card.mouse_entered.connect(_on_hand_card_hover.bind(entry, true))
		card.mouse_exited.connect(_on_hand_card_hover.bind(entry, false))
		card.gui_input.connect(_on_hand_card_input.bind(entry))
		display_index += 1


## 战斗没启动时的占位卡槽。
func _build_placeholder_slots(count: int) -> void:
	var positions := in_game_settings.hand_slot_positions(count)
	for index in positions.size():
		var slot := TextureRect.new()
		slot.name = "Slot%d" % index
		slot.texture = in_game_settings.hand_slot_texture
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_SCALE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.position = positions[index]
		slot.size = in_game_settings.hand_slot_size
		_hand_area.add_child(slot)


## 卡面外框：按角色统一（见 [`14_roles.md`]）。角色没配时返回 null，由卡面自己回落共用外框。
func _frame_for_definition(_definition: CardDefinition) -> Texture2D:
	if _current_role != null:
		return _current_role.card_frame_texture
	return null


## 鼠标悬浮：卡牌上浮并吸附已提取的炁；移出后卡牌与炁回到原位轨道。
func _on_hand_card_hover(entry: Dictionary, hovered: bool) -> void:
	var node := entry.get("node") as CardView
	if node == null:
		return
	if node == _aimed_card_view or (_battle != null and _battle.aimed_card() != null):
		return
	var home: Vector2 = entry.get("home", Vector2.ZERO)
	node.position = home - Vector2(0, in_game_settings.hand_hover_lift) if hovered else home
	if hovered:
		_hovered_card_view = node
	else:
		if _hovered_card_view == node:
			_hovered_card_view = null
	_animate_extracted_energy_views_to_orbit()


## 手牌被点击：无目标的卡直接结算；有目标的卡进入瞄准（左键）。
func _on_hand_card_input(event: InputEvent, entry: Dictionary) -> void:
	if _battle == null or _returning_aimed_card:
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_aim()
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	var card := entry.get("card") as CardDefinition
	if card == null:
		return
	if not _battle.is_playable():
		push_warning("现在不是出牌阶段。")
		return
	if card.needs_target():
		if _battle.aimed_card() != null:
			_cancel_aim()
			return
		_hovered_card_view = entry.get("node") as CardView
		if not _move_card_to_selected_layer(entry):
			return
		if not _battle.begin_aim(card):
			_remove_aimed_card_view()
	else:
		_battle.play_card(card)
	_refresh_battle_hud()


## 把被选中的手牌移到屏幕正中央，等待玩家瞄准并释放或取消。
func _move_card_to_selected_layer(entry: Dictionary) -> bool:
	var card_view := entry.get("node") as CardView
	if card_view == null or _selected_card_layer == null:
		push_error("无法显示选中的卡牌：手牌节点或 SelectedCardLayer 不存在。")
		return false
	_aimed_card_index = -1
	for index in _hand_cards.size():
		if _hand_cards[index].get("node") == card_view:
			_aimed_card_index = index
			break
	if _aimed_card_index < 0:
		push_error("无法显示选中的卡牌：该卡不在当前手牌视图中。")
		return false

	_aimed_card_view = card_view
	if _aimed_card_tween != null and _aimed_card_tween.is_running():
		_aimed_card_tween.kill()
	_aimed_card_tween = null
	var global_origin := card_view.get_global_transform() * Vector2.ZERO
	_hand_area.remove_child(card_view)
	_selected_card_layer.add_child(card_view)
	card_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hovered_card_view = card_view
	card_view.modulate = Color(1.0, 1.0, 1.0, in_game_settings.aimed_card_opacity)
	var displayed_size := card_view.size * card_view.scale
	card_view.position = _selected_card_layer.get_global_transform().affine_inverse() * global_origin
	var target_global := get_global_rect().get_center() - displayed_size / 2.0
	var target_local := (
		_selected_card_layer.get_global_transform().affine_inverse() * target_global
	)
	_aimed_card_tween = card_view.create_tween()
	_aimed_card_tween.set_parallel(true)
	_aimed_card_tween.tween_property(
		card_view, "position", target_local, in_game_settings.aimed_card_transition_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_aimed_card_tween.finished.connect(_on_aimed_card_transition_finished.bind(_aimed_card_tween))
	_stop_energy_icon_tweens()
	_update_extracted_energy_orbit()
	return true


func _on_aimed_card_transition_finished(tween: Tween) -> void:
	if _aimed_card_tween == tween:
		_aimed_card_tween = null


## 取消瞄准后让卡牌回到它在手牌中的槽位。
func _return_aimed_card_to_hand() -> void:
	if _aimed_card_view == null or not is_instance_valid(_aimed_card_view):
		_refresh_battle_hud()
		return
	var positions := in_game_settings.hand_slot_positions(_battle.piles.hand.size())
	if _aimed_card_index < 0 or _aimed_card_index >= positions.size():
		push_error("无法将选中卡牌放回手牌：原手牌位置无效。")
		_remove_aimed_card_view()
		_refresh_battle_hud()
		return
	_returning_aimed_card = true
	if _aimed_card_tween != null and _aimed_card_tween.is_running():
		_aimed_card_tween.kill()
	var target_global := _hand_area.get_global_transform() * positions[_aimed_card_index]
	var target_local := (
		_selected_card_layer.get_global_transform().affine_inverse() * target_global
	)
	_aimed_card_tween = _aimed_card_view.create_tween()
	_aimed_card_tween.set_parallel(true)
	_aimed_card_tween.tween_property(
		_aimed_card_view, "position", target_local,
		in_game_settings.aimed_card_transition_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_aimed_card_tween.tween_property(
		_aimed_card_view, "modulate:a", 1.0,
		in_game_settings.aimed_card_transition_duration
	)
	_aimed_card_tween.finished.connect(_on_aimed_card_return_finished)


func _on_aimed_card_return_finished() -> void:
	_aimed_card_tween = null
	_returning_aimed_card = false
	_remove_aimed_card_view()
	_refresh_battle_hud()


## 瞄准结束后移除中央卡面；手牌刷新会按牌堆状态重新创建剩余卡面。
func _remove_aimed_card_view() -> void:
	if _aimed_card_tween != null and _aimed_card_tween.is_running():
		_aimed_card_tween.kill()
	_aimed_card_tween = null
	if _aimed_card_view != null and is_instance_valid(_aimed_card_view):
		var parent := _aimed_card_view.get_parent()
		if parent != null:
			parent.remove_child(_aimed_card_view)
		_aimed_card_view.queue_free()
	_aimed_card_view = null
	_aimed_card_index = -1


## 当前显示的卡面张数（测试与调试用；瞄准中的卡不算）。
func hand_card_count() -> int:
	return _hand_cards.size()


## 把战斗模块的状态显示到 HUD 上：三个牌堆的张数、能量、回合数、手牌张数。
## **只读**——界面从不改战斗状态，按钮触发 `Battle` 的方法，再由信号回灌到这里。
func _refresh_battle_hud() -> void:
	_refresh_hand_area()
	if _battle == null:
		return
	_sync_extracted_energy_views()
	var sizes := _battle.pile_sizes()
	_set_slot_label("DrawPile", str(sizes["draw"]))
	_set_slot_label("DiscardPile", str(sizes["discard"]))
	_set_slot_label("ExhaustPile", str(sizes["exhaust"]))
	_set_slot_caption("EnergyButton", str(_battle.energy))
	_set_slot_label(END_TURN_SLOT_ID, "第 %d 回合结束" % _battle.round_number)


## 改某个 HUD 元素**内部**的文字（`Label`）。
func _set_slot_label(slot_id: String, text: String) -> void:
	var button := _hud_buttons.get(slot_id) as TextureButton
	if button == null:
		return
	var label := button.get_node_or_null("Label") as Label
	if label != null:
		label.text = text


## 改某个 HUD 元素**下方短标签**的文字（`Caption`）。
func _set_slot_caption(slot_id: String, text: String) -> void:
	var button := _hud_buttons.get(slot_id) as TextureButton
	if button == null:
		return
	var label := button.get_node_or_null("Caption") as Label
	if label != null:
		label.text = text


## HUD 元素：三态贴图 + 内部文字 + 下方短标签。**不接战斗逻辑**，
## 例外有三个：`opens_esc_menu`（复用已有的 ESC 菜单）、「回合结束」（驱动阶段机）、
## 「能量」（每次点击提取 1 点炁，见 `_on_energy_pressed`）。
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


## 建立战斗模块并（配置里有暂定角色时）立刻开一局。
## 逻辑与界面分离：`Battle` 只管规则，界面靠信号与只读状态刷新。
func _setup_battle() -> void:
	_battle = Battle.new()
	_battle.hand_changed.connect(_refresh_battle_hud)
	_battle.phase_changed.connect(_on_phase_changed)
	if in_game_settings.character_role != null:
		show_role(in_game_settings.character_role)
		start_battle(in_game_settings.character_role)
	else:
		_refresh_battle_hud()


## 阶段变化只用来刷新 HUD（手牌可点性、回合结束按钮等都由 `Battle` 的当前阶段决定）。
func _on_phase_changed(_phase: int) -> void:
	_refresh_battle_hud()


## 瞄准覆盖层：准星 + 预计伤害。放在 HUD 之上，只在瞄准时可见。
## 炁图标层置于最上层，图标全部忽略鼠标输入。
func _setup_aim_layer() -> void:
	_aim_layer = Control.new()
	_aim_layer.name = "AimLayer"
	_aim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_aim_layer.visible = false
	add_child(_aim_layer)
	_selected_card_layer = _create_group(_aim_layer, "SelectedCardLayer")

	_crosshair = TextureRect.new()
	_crosshair.name = "Crosshair"
	_crosshair.texture = in_game_settings.crosshair_texture
	_crosshair.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crosshair.stretch_mode = TextureRect.STRETCH_SCALE
	_crosshair.size = in_game_settings.crosshair_size
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_layer.add_child(_crosshair)

	_aim_preview = Label.new()
	_aim_preview.name = "DamagePreview"
	_aim_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_preview.add_theme_font_size_override("font_size", in_game_settings.aim_preview_font_size)
	_aim_preview.add_theme_color_override("font_color", in_game_settings.aim_preview_color)
	_aim_layer.add_child(_aim_preview)

	_extracted_energy_layer = _create_layer("ExtractedEnergyLayer")


## 每帧刷新准星、吸附状态、伤害预览与炁图标轨道。
func _process(delta: float) -> void:
	if _battle == null:
		return
	var aiming := _battle.aimed_card() != null
	if _aim_layer.visible != aiming:
		_aim_layer.visible = aiming
		if not aiming:
			_snapped_enemy = null
		else:
			# 刚进入瞄准：卡牌要从手牌里消失一张
			_refresh_hand_area()
	if not _extracted_energy_views.is_empty():
		_energy_orbit_angle = fposmod(
			_energy_orbit_angle + delta * in_game_settings.extracted_energy_orbit_speed,
			TAU
		)
		_update_extracted_energy_orbit()
	_update_extracted_energy_layer_visibility()
	if not aiming:
		return
	_update_aim()


## 让每点已提取的炁各自显示一个能量图标。
func _sync_extracted_energy_views() -> void:
	if _battle == null or _extracted_energy_layer == null or _preserve_energy_views_during_release:
		return
	var point_count := _battle.extracted_points()
	var changed := false
	while _extracted_energy_views.size() < point_count:
		var icon := _create_extracted_energy_view()
		if icon == null:
			return
		_extracted_energy_views.append(icon)
		changed = true
	while _extracted_energy_views.size() > point_count:
		var icon: TextureRect = _extracted_energy_views.pop_back()
		_flying_energy_views.append(icon)
		_tween_energy_icon_to(
			icon, _energy_button_center_global(),
			in_game_settings.extracted_energy_transition_duration
		)
		changed = true
	if changed:
		_animate_extracted_energy_views_to_orbit()
	_update_extracted_energy_layer_visibility()


func _create_extracted_energy_view() -> TextureRect:
	var energy_button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if energy_button == null or energy_button.texture_normal == null:
		push_warning("无法显示提取的炁：能量按钮或其图标不存在。")
		return null
	var icon := TextureRect.new()
	icon.name = "ExtractedEnergyIcon%d" % _energy_icon_serial
	_energy_icon_serial += 1
	icon.texture = energy_button.texture_normal
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.size = in_game_settings.extracted_energy_icon_size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.material = _icon_mask()
	_extracted_energy_layer.add_child(icon)
	icon.position = _energy_layer_position(_energy_button_center_global()) - icon.size / 2.0
	return icon


## 炁图标吸附到悬浮卡或选中卡；没有卡牌锚点时围绕鼠标。
func _energy_orbit_center_global() -> Vector2:
	if _battle != null and _battle.aimed_card() != null and is_instance_valid(_aimed_card_view):
		return _aimed_card_view.get_global_transform() * (_aimed_card_view.size / 2.0)
	if is_instance_valid(_hovered_card_view):
		return _hovered_card_view.get_global_transform() * (_hovered_card_view.size / 2.0)
	return get_global_mouse_position()


func _energy_orbit_position_global(index: int, point_count: int, center: Vector2) -> Vector2:
	var angle := _energy_orbit_angle + TAU * float(index) / point_count
	var offset := Vector2(cos(angle), sin(angle)) * in_game_settings.extracted_energy_orbit_radius
	return center + offset


func _energy_layer_position(global_position: Vector2) -> Vector2:
	return _extracted_energy_layer.get_global_transform().affine_inverse() * global_position


func _energy_button_center_global() -> Vector2:
	var button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	return button.get_global_rect().get_center()


## 炁图标切换卡牌或鼠标锚点时飞向新的轨道位置。
func _animate_extracted_energy_views_to_orbit() -> void:
	var point_count := _extracted_energy_views.size()
	if point_count == 0:
		return
	var center := _energy_orbit_center_global()
	for index in point_count:
		var icon := _extracted_energy_views[index]
		var target := _energy_orbit_position_global(index, point_count, center)
		_tween_energy_icon_to(
			icon, target, in_game_settings.extracted_energy_transition_duration
		)


func _tween_energy_icon_to(icon: TextureRect, target_global: Vector2, duration: float) -> void:
	if not is_instance_valid(icon):
		return
	var previous := _energy_icon_tweens.get(icon) as Tween
	if previous != null and previous.is_running():
		previous.kill()
	_energy_icon_tweens.erase(icon)
	var tween := icon.create_tween()
	_energy_icon_tweens[icon] = tween
	tween.tween_property(
		icon, "position", _energy_layer_position(target_global) - icon.size / 2.0, duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.finished.connect(_on_energy_icon_transition_finished.bind(icon, tween))


func _on_energy_icon_transition_finished(icon: TextureRect, tween: Tween) -> void:
	if _energy_icon_tweens.get(icon) != tween:
		return
	_energy_icon_tweens.erase(icon)
	if _flying_energy_views.has(icon):
		_flying_energy_views.erase(icon)
		if is_instance_valid(icon):
			icon.queue_free()
		_update_extracted_energy_layer_visibility()


## 围绕鼠标或卡牌布置炁图标；所有锚点共用同一轨道半径。
func _update_extracted_energy_orbit() -> void:
	var point_count := _extracted_energy_views.size()
	if point_count == 0:
		return
	var center := _energy_orbit_center_global()
	for index in point_count:
		var icon := _extracted_energy_views[index]
		if _energy_icon_tweens.has(icon):
			continue
		icon.position = _energy_layer_position(
			_energy_orbit_position_global(index, point_count, center)
		) - icon.size / 2.0


## 使用卡牌时，所有代表已提取炁的图标同时飞向目标。
func _start_extracted_energy_flight(target: Control) -> void:
	if _extracted_energy_views.is_empty():
		return
	var icons := _extracted_energy_views.duplicate()
	_extracted_energy_views.clear()
	for icon in icons:
		_flying_energy_views.append(icon)
		_tween_energy_icon_to(
			icon, _enemy_center(target), in_game_settings.extracted_energy_flight_duration
		)
	_update_extracted_energy_layer_visibility()


func _update_extracted_energy_layer_visibility() -> void:
	if _extracted_energy_layer != null:
		_extracted_energy_layer.visible = (
			not _extracted_energy_views.is_empty() or not _flying_energy_views.is_empty()
		)


func _clear_extracted_energy_views() -> void:
	_stop_energy_icon_tweens()
	for icon in _extracted_energy_views:
		if is_instance_valid(icon):
			icon.queue_free()
	for icon in _flying_energy_views:
		if is_instance_valid(icon):
			icon.queue_free()
	_extracted_energy_views.clear()
	_flying_energy_views.clear()
	_update_extracted_energy_layer_visibility()


func _stop_energy_icon_tweens() -> void:
	for tween in _energy_icon_tweens.values():
		var energy_tween := tween as Tween
		if energy_tween != null and energy_tween.is_running():
			energy_tween.kill()
	_energy_icon_tweens.clear()


## 准星跟随鼠标；鼠标**在敌人的人物方框内**就**吸附**，出框立刻重新跟随。
## 吸附与脱离默认用**同一个方框**（`aim_snap_margin` / `aim_release_margin` 都是 0）；
## 想加一圈滞后只调 `aim_release_margin` 即可。
func _update_aim() -> void:
	var mouse := get_global_mouse_position()
	if _snapped_enemy != null and not is_instance_valid(_snapped_enemy):
		_snapped_enemy = null
	if _snapped_enemy != null:
		var release_box := _enemy_rect(_snapped_enemy).grow(in_game_settings.aim_release_margin)
		if not release_box.has_point(mouse):
			_snapped_enemy = null
	if _snapped_enemy == null:
		_snapped_enemy = _find_snap_target(mouse)

	var half := in_game_settings.crosshair_size / 2.0
	if _snapped_enemy != null:
		_crosshair.texture = in_game_settings.crosshair_snap_texture
		_crosshair.position = (_enemy_center(_snapped_enemy) - half).round()
	else:
		_crosshair.texture = in_game_settings.crosshair_texture
		_crosshair.position = (mouse - half).round()

	var damage := _battle.aimed_damage()
	var injected := _battle.extracted_points()
	var text := "预计伤害 %d" % damage
	if injected > 0:
		text += "（使用时注入 %d 点）" % injected
	if _snapped_enemy == null:
		text += "\n右键取消"
	_aim_preview.text = text
	_aim_preview.position = _crosshair.position + in_game_settings.aim_preview_offset
	_aim_preview.reset_size()


## 找出鼠标**所在方框**的敌人（可释放目标 = 右侧敌群里的任意一个）。
## **吸附范围就是人物方框**——不是"离中心多少像素"，所以鼠标在人物轮廓之外的空地上不会吸附。
## 公开是为了可测试：无窗口测试没法真的移动鼠标。
func enemy_at(position: Vector2) -> Control:
	return _find_snap_target(position)


func _find_snap_target(mouse: Vector2) -> Control:
	if _enemies == null:
		return null
	var snap_margin := in_game_settings.aim_snap_margin
	var best: Control = null
	var best_distance := INF
	for child in _enemies.get_children():
		var enemy := child as Control
		if enemy == null:
			continue
		if not _enemy_rect(enemy).grow(snap_margin).has_point(mouse):
			continue
		# 方框重叠（前后错位时可能发生）由"离中心最近"决定，保证结果唯一、可重复
		var distance := mouse.distance_to(_enemy_center(enemy))
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


## 敌人的**人物方框**：贴图按比例缩进落位框后的显示矩形（`StandingSprite.size`）。
## `get_global_rect()` 不含 scale，所以按全局缩放把尺寸补回来（`StandingSprite` 目前不用 scale，留作保险）。
func _enemy_rect(enemy: Control) -> Rect2:
	var rect := enemy.get_global_rect()
	var sprite_scale := enemy.get_global_transform().get_scale()
	if sprite_scale != Vector2.ONE:
		rect.size *= sprite_scale
	return rect


func _enemy_center(enemy: Control) -> Vector2:
	return _enemy_rect(enemy).get_center()


## 右键取消瞄准时卡牌飞回手牌、炁飞回鼠标；未瞄准时只退还 1 点炁。
func _cancel_aim() -> void:
	if _battle == null:
		return
	if _battle.aimed_card() != null:
		_battle.cancel_aim()
		_hovered_card_view = null
		_return_aimed_card_to_hand()
		_animate_extracted_energy_views_to_orbit()
	else:
		if not _battle.cancel_extraction():
			return
		_sync_extracted_energy_views()
	_snapped_enemy = null
	_refresh_battle_hud()


## 瞄准状态下按鼠标：右键取消；左键只有在**吸附到目标**时才释放。
func _input(event: InputEvent) -> void:
	if _battle == null:
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		if _battle.aimed_card() != null or _battle.extracted_points() > 0:
			_cancel_aim()
			get_viewport().set_input_as_handled()
	elif button.button_index == MOUSE_BUTTON_LEFT:
		if _battle.aimed_card() == null:
			return
		if _snapped_enemy == null:
			# 没吸附到目标：不释放、也不取消（只有右键能取消）
			return
		release_aim_on(_snapped_enemy)
		get_viewport().set_input_as_handled()


## 对某个目标释放正在瞄准的卡（准星吸附到目标后左键走这里）。
## 敌人这一轮**不掉血、不行动**——只把伤害记进日志与 `Battle.total_damage`。
func release_aim_on(target: Control) -> bool:
	if _battle == null:
		return false
	var extracted_points := _battle.extracted_points()
	_preserve_energy_views_during_release = true
	var released := _battle.release_aim(target)
	_preserve_energy_views_during_release = false
	if not released:
		_sync_extracted_energy_views()
		return false
	_snapped_enemy = null
	if extracted_points > 0:
		_start_extracted_energy_flight(target)
	else:
		_sync_extracted_energy_views()
	_refresh_battle_hud()
	return true


## 点能量圆圈：每次提取 1 点炁，成功使用有目标的卡时一次性注入。
func _on_energy_pressed() -> void:
	if _battle == null:
		return
	if _battle.aimed_card() != null:
		return
	if _battle.extract_point():
		_sync_extracted_energy_views()
	_set_slot_caption(ENERGY_SLOT_ID, str(_battle.energy))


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
