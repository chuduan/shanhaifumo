extends SceneTree

## 网瘾少年的两张「硬控 / 退退退」卡：打出后不卡死，且按卡面描述生效。
## 这两张卡只配了 `role_action_id` + `role_action_values`，实现在 `Battle._apply_effects` 里
## （决策 #257）；此前没有任何分支处理，打出后只剩「没有任何效果」。
## Run: powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -Only wangyin_hard_control

const ROLE_SELECT_SETTINGS := preload("res://data/role_select_settings.tres")
const XIANG_LIU := "res://data/cards/wangyin_xiang_liu.tres"
const QIE_SHA := "res://data/cards/wangyin_tui_tui_tui.tres"
const ENEMY := "changyou"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role := _role_by_id("wangyinshaonian")
	assert(role != null, "网瘾少年应注册在角色选择列表")

	_test_xiangliu_bind(role)
	_test_exorcism_step(role)

	print("wangyin_hard_control_smoke: test passed")
	quit()


func _role_by_id(role_id: String) -> RoleDefinition:
	for role in ROLE_SELECT_SETTINGS.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


## 拼一份只含一张主动卡的卡组（被动留空，避免受别的影响）。
func _battle_with(role: RoleDefinition, card_path: String) -> Battle:
	var card: CardDefinition = load(card_path)
	assert(card != null, "找不到卡牌：%s" % card_path)
	var entry := DeckEntryDefinition.new()
	entry.card = card
	entry.count = 1
	var deck := DeckDefinition.new()
	deck.deck_id = "wangyin_hard_control"
	deck.entries = [entry]
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray([ENEMY]), -1, deck))
	return battle


func _hand_card(battle: Battle, card_path: String) -> CardDefinition:
	var card: CardDefinition = load(card_path)
	battle.piles.hand.add_card(card)
	return card


## 打出后必须回到可继续出牌的状态（不能卡在「正在结算」或瞄准态）。
func _assert_playable(battle: Battle, label: String) -> void:
	assert(battle.aimed_card() == null, "%s：不应残留瞄准态" % label)
	assert(battle.get("_is_settling") == false, "%s：结算闸门应已关闭" % label)
	assert(battle.phase == Battle.Phase.PLAYER_PLAY,
		"%s：应仍处于出牌阶段（实际 %d）" % [label, battle.phase])


func _test_xiangliu_bind(role: RoleDefinition) -> void:
	var battle := _battle_with(role, XIANG_LIU)
	var enemy := battle.enemy_states[0]
	var health_before := enemy.health
	var card := _hand_card(battle, XIANG_LIU)
	assert(battle.begin_aim(card), "相柳缠身应能拿起")
	assert(battle.release_aim(null, 0), "相柳缠身应能释放")
	_assert_playable(battle, "相柳缠身")
	assert(enemy.health == health_before - 3,
		"相柳缠身应造成 3 点伤害（实际 %d → %d）" % [health_before, enemy.health])
	assert(enemy.status_bag.value_of("paralysis") == 1,
		"相柳缠身应施加 1 层麻痹（实际 %d）" % enemy.status_bag.value_of("paralysis"))


func _test_exorcism_step(role: RoleDefinition) -> void:
	var battle := _battle_with(role, QIE_SHA)
	var enemy := battle.enemy_states[0]
	var health_before := enemy.health
	for cast_index in 3:
		var card := _hand_card(battle, QIE_SHA)
		assert(battle.begin_aim(card), "却邪步第 %d 次应能拿起" % (cast_index + 1))
		assert(battle.release_aim(null, 0), "却邪步第 %d 次应能释放" % (cast_index + 1))
		_assert_playable(battle, "却邪步第 %d 次" % (cast_index + 1))
		assert(enemy.health == health_before - 3 * (cast_index + 1),
			"却邪步每张应造成 3 点伤害")
	assert(enemy.stat_reduction_percent >= 15,
		"却邪步应叠加伤害降低（实际 %d%%）" % enemy.stat_reduction_percent)
	assert(enemy.status_bag.value_of("silence") > 0,
		"叠到 3 层应附加沉默（实际 %d）" % enemy.status_bag.value_of("silence"))