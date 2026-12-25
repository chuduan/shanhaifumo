extends SceneTree

## New playable roles: registration and confirmed base stats.
## Run: powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_smoke_tests.ps1 -Only new_roles

const ROLE_SELECT_SETTINGS := preload("res://data/role_select_settings.tres")
const WANGYIN_CARD_SCRIPT := preload("res://scripts/wangyin_card_definition.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var teen := _role_by_id("wangyinshaonian")
	assert(teen != null, "网瘾少年应注册在角色选择列表")
	assert(teen.pollution_max == 100)
	assert(teen.draw_count == 5)
	assert(teen.max_cards_per_turn == 0, "网瘾少年应可无限出牌")
	assert(teen.intro_text == "山海误入者", "网瘾少年应使用文档中的称号")
	assert(teen.tagline_text == "“鼠起墨鸢，键开剑匣，屏悬妖镜”",
		"网瘾少年应使用文档中的称号短句")
	assert(teen.description_text.contains("山海无存档，步步皆因果"),
		"网瘾少年应使用文档中的新角色介绍")
	assert(teen.required_active_card_count == 13, "三套网瘾牌组应各含 13 张主动卡")
	assert(teen.ability_text == "电量掌控：出牌不限次数，优先消耗回合电量；总电量低于 20 时，主动与持续伤害减半（最低 1）。三套卡组分别绑定电子包浆、断网重连、弹幕护体。",
		"网瘾少年应显示主人确认的能力文案")
	assert(teen.deck_options.size() == 3, "网瘾少年应提供三套绑定被动的固定卡组")
	for deck in teen.deck_options:
		assert(deck.total_count() == 13, "每套网瘾少年卡组应有 13 张")
		assert(deck.passive_card != null and deck.passive_card.is_passive)

	var yinian := _role_by_id("yinian")
	assert(yinian != null, "一念应注册在角色选择列表")
	assert(yinian.fixed_active_cards, "一念的十张基础卡应固定进入卡池")
	assert(yinian.card_pool.size() == 12, "一念应有10张基础卡和2个路线被动")
	var yinian_active_count := 0
	var yinian_passive_count := 0
	for card in yinian.card_pool:
		if card.is_passive:
			yinian_passive_count += 1
		else:
			yinian_active_count += 1
			assert(card.divine_evolution != null and card.demon_evolution != null,
				"每张一念基础卡都应配置神魔进化映射")
	assert(yinian_active_count == 10 and yinian_passive_count == 2)

	_test_teen_battery_spend_and_low_energy_damage(teen)

	print("new_roles_smoke: test passed")
	quit()


func _role_by_id(role_id: String) -> RoleDefinition:
	for role in ROLE_SELECT_SETTINGS.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _test_teen_battery_spend_and_low_energy_damage(role: RoleDefinition) -> void:
	var card := WANGYIN_CARD_SCRIPT.new() as CardDefinition
	card.card_id = "new_roles_smoke_battery_attack"
	card.role_id = role.role_id
	card.display_name = "测试电量攻击"
	card.set("battery_cost", 85)
	card.target = CardDefinition.Target.ENEMY
	var damage := CardEffectDefinition.new()
	damage.kind = CardEffectDefinition.Kind.DAMAGE
	damage.amount = 10
	card.effects = [damage]
	var entry := DeckEntryDefinition.new()
	entry.card = card
	entry.count = 1
	var deck := DeckDefinition.new()
	deck.deck_id = role.role_id
	deck.entries = [entry]

	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray(["changyou"]), -1, deck))
	assert(battle.energy == 80, "开局玩家回合应给常规电量 +20")
	assert(battle.secondary_energy == 20, "开局玩家回合应给回合电量 +20")
	var enemy_health := battle.enemy_states[0].health
	battle.piles.hand.add_card(card)
	assert(battle.piles.hand.has_card(card))
	assert(battle.begin_aim(card))
	assert(battle.release_aim(null, 0))
	assert(battle.energy == 15 and battle.secondary_energy == 0,
		"支付费用时应先耗尽回合电量，再扣常规电量")
	assert(battle.enemy_states[0].health == enemy_health - 5,
		"支付后总电量低于20时，攻击伤害应减半向下取整")
