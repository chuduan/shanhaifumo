extends SceneTree

## 卡牌飞行与角色平移冒烟：抽牌入、出牌入弃牌堆、受击 / 出牌平移。
## 运行：godot --headless --path . --script res://tests/card_motion_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const CARD_SCENE := "res://scenes/Card.tscn"
const TEST_DECK := preload("res://tests/test_deck.gd")
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	await _test_flight_layer_geometry()
	await _test_in_game_motion()
	print("card_motion_smoke: test passed")
	quit()


func _test_flight_layer_geometry() -> void:
	var layer := CardFlightLayer.new()
	root.add_child(layer)
	await process_frame
	var ghost := (load(CARD_SCENE) as PackedScene).instantiate() as CardView
	assert(ghost != null)
	var from_rect := Rect2(48, 64, 72, 100)
	var to_rect := Rect2(620, 260, 176, 256)
	var result := {"done": false, "rect": Rect2()}
	var on_done := func(_card_id: String) -> void:
		result["done"] = true
		result["rect"] = Rect2(ghost.global_position, ghost.size * ghost.scale)
	layer.launch(ghost, from_rect, to_rect, 0.06, 0.0, on_done, "probe")
	assert(layer.active_count() == 1, "飞行层应记录一次飞行")
	assert(Rect2(ghost.global_position, ghost.size * ghost.scale).is_equal_approx(from_rect),
		"幽灵应从源矩形开始，而不是在目标处凭空出现")
	await create_timer(0.16).timeout
	assert(result["done"] == true, "飞行结束时必须调用回调")
	assert((result["rect"] as Rect2).is_equal_approx(to_rect),
		"幽灵应缩放到目标矩形并落到目标位置")
	assert(layer.active_count() == 0, "飞行结束后应清理活动记录")
	layer.queue_free()


func _test_in_game_motion() -> void:
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	var yunlan: RoleDefinition
	for role in role_settings.roles:
		if role.role_id == "yunlan":
			yunlan = role
	assert(yunlan != null)
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null)
	session.clear_level()
	session.select_role(yunlan)
	var motion_card := CardDefinition.new()
	motion_card.card_id = "card_motion_test_card"
	motion_card.role_id = "yunlan"
	motion_card.display_name = "动画测试牌"
	assert(session.save_deck_for_role(yunlan, TEST_DECK.single_card_deck(motion_card, 10)))

	var screen := (load(IN_GAME_SCENE) as PackedScene).instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	# InGame _ready 会自动开一局；先等它收干净，避免旧幽灵干扰本次抽牌断言。
	await _wait_motion_idle(screen)
	await process_frame
	screen.call("start_battle", yunlan, PackedStringArray(["changyou"]))
	var battle: Battle = screen.call("battle")
	var layer := screen.get_node("CardFlightLayer") as CardFlightLayer
	assert(battle != null and layer != null)
	assert(layer.active_count() > 0, "开战抽牌应创建幽灵卡面")
	assert(not bool(screen.call("is_motion_idle")), "抽牌飞行期间整局不应显示为空闲")

	var draw_button := screen.get_node("HUD/CardPiles/DrawPile") as Control
	var draw_rect := draw_button.get_global_rect()
	var hand_cards: Array = screen.get("_hand_cards")
	assert(not hand_cards.is_empty())
	var first_hand := hand_cards[0].get("node") as CardView
	assert(first_hand != null and not first_hand.visible,
		"抽牌飞行结束前真实手牌应隐藏")
	var active_draws: Array = layer.get("_active")
	assert(not active_draws.is_empty())
	var draw_ghost := active_draws[0].get("ghost") as CardView
	assert(draw_ghost != null)
	assert(Rect2(draw_ghost.global_position, draw_ghost.size * draw_ghost.scale) \
		.is_equal_approx(draw_rect), "抽牌幽灵应从抽牌堆的矩形起飞")
	await _wait_motion_idle(screen)
	await process_frame
	assert(layer.active_count() == 0 and layer.get_child_count() == 0,
		"抽牌结束后应清空幽灵")
	assert((screen.get("_pending_draw_ids") as Dictionary).is_empty())
	for entry in hand_cards:
		var node := entry.get("node") as CardView
		assert(node != null and node.visible and not node.has_meta("card_flight_pending"),
			"抽牌落位后真实手牌应恢复显示")

	# 出一张无目标牌：从瞄准卡面飞向弃牌堆，角色同时平移。
	var play_entries: Array = screen.get("_hand_cards")
	var play_entry: Dictionary = play_entries[0]
	var player := screen.get_node("Battlefield/Player") as StandingSprite
	var base_x := player.position.x
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	screen.call("_on_hand_card_input", press, play_entry)
	assert(battle.aimed_card() != null, "点击手牌应拿起卡牌")
	await process_frame
	var aimed_view := screen.get("_aimed_card_view") as CardView
	assert(aimed_view != null)
	var aim_rect := aimed_view.get_global_rect()
	var discard_before := battle.piles.discard_pile.size()
	assert(battle.release_aim(), "无目标牌应能释放")
	assert(layer.active_count() == 1, "打出后应有一张牌正在飞向弃牌堆")
	var active_discards: Array = layer.get("_active")
	var discard_ghost := active_discards[0].get("ghost") as CardView
	assert(discard_ghost != null)
	assert(Rect2(discard_ghost.global_position, discard_ghost.size * discard_ghost.scale) \
		.is_equal_approx(aim_rect), "弃牌幽灵应从被拿起的卡面位置起飞")
	assert(battle.piles.discard_pile.size() == discard_before + 1)
	await create_timer(0.05).timeout
	assert(not is_equal_approx(player.position.x, base_x), "出牌时角色应有出牌平移")
	await _wait_motion_idle(screen)
	await process_frame
	assert(layer.active_count() == 0 and layer.get_child_count() == 0)
	assert(is_equal_approx(player.position.x, base_x), "出牌平移结束后角色应回到原位")

	# 受伤同样触发平移，且结束后回位。
	base_x = player.position.x
	battle._player_take_damage(5)
	await create_timer(0.05).timeout
	assert(not is_equal_approx(player.position.x, base_x), "角色受伤时应有受击平移")
	await _wait_motion_idle(screen)
	assert(is_equal_approx(player.position.x, base_x), "受击平移结束后角色应回到原位")


func _wait_motion_idle(screen: Control, timeout_msec: int = 6000) -> void:
	var deadline := Time.get_ticks_msec() + timeout_msec
	while not bool(screen.call("is_motion_idle")):
		if Time.get_ticks_msec() >= deadline:
			assert(false, "卡牌 / 角色动画未在 %d 毫秒内结束" % timeout_msec)
			return
		await process_frame
