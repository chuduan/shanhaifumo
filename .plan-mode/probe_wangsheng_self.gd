extends SceneTree

## 探针 2（只读）：魔路线往生溯回——从弃牌堆三选一选中「往生溯回自己」再打出，
## 验证 chosen-card 结算路径是否因缺 _current_cast_card 落回基础分支。

const ROLE_SELECT_SETTINGS := preload("res://data/role_select_settings.tres")
const WANGSHENG := preload("res://data/cards/yinian_wangsheng.tres")
const LUOCHA := preload("res://data/cards/yinian_passive_luocha.tres")
const ENEMY := "changyou"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var role := _role_by_id("yinian")
	if role == null:
		print("[PROBE2][FATAL] yinian not found")
		quit(1)
		return
	var deck := DeckDefinition.new()
	deck.deck_id = "probe_wangsheng"
	deck.passive_card = LUOCHA
	for index in 10:
		var filler := CardDefinition.new()
		filler.card_id = "probe_filler_%d" % index
		filler.role_id = role.role_id
		filler.display_name = "填充%d" % index
		filler.description = "无效果。"
		var entry := DeckEntryDefinition.new()
		entry.card = filler
		entry.count = 1
		deck.entries.append(entry)
	var battle := Battle.new()
	assert(battle.start(role, PackedStringArray([ENEMY]), -1, deck))
	# 弃牌堆只放 2 张种子；打出的往生溯回自己会成为第 3 张候选。
	for index in 2:
		var seed_card := CardDefinition.new()
		seed_card.card_id = "probe_seed_%d" % index
		seed_card.role_id = role.role_id
		seed_card.display_name = "弃牌种子%d" % index
		seed_card.description = "无效果。"
		battle.piles.discard_pile.add_card(seed_card)
	battle.piles.hand.add_card(WANGSHENG)
	assert(battle.begin_aim(WANGSHENG), "应能拿起往生溯回")
	assert(battle.release_aim(null, -1), "应能释放往生溯回")
	print("[WS] awaiting_play_choice=%s 候选=%s" % [
		battle.awaiting_play_choice,
		_names(battle.get("_play_choice_cards"))])
	# 选中最新的往生溯回自己（候选里找 card_id == wangsheng）
	var cards: Array = battle.get("_play_choice_cards")
	var self_index := -1
	for index in cards.size():
		if (cards[index] as CardDefinition).card_id == "wangsheng":
			self_index = index
			break
	print("[WS] 往生溯回自己在候选中的下标=%d" % [self_index])
	if self_index < 0:
		print("[WS][INFO] 自己不在候选里，无法复现该场景")
		quit()
		return
	assert(battle.resolve_play_choice(self_index), "应能选定")
	# 选定后进入瞄准态；无目标卡直接再释放
	print("[WS] 选定后 has_choice_aim=%s" % [battle.has_choice_aim()])
	var released := battle.release_aim(null, -1)
	print("[WS] 二次释放=%s awaiting_xianshi=%s awaiting_play_choice=%s" % [
		released, battle.awaiting_xianshi, battle.awaiting_play_choice])
	print("[WS] _current_cast_card=%s" % [
		"null" if battle.get("_current_cast_card") == null else "非null"])
	if battle.awaiting_xianshi:
		print("[WS][BUG 实锤] 选中的往生溯回被按基础现世本我结算（抽2选1弃）")
	print("[PROBE2][DONE]")
	quit()


func _role_by_id(role_id: String) -> RoleDefinition:
	for role in ROLE_SELECT_SETTINGS.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _names(cards: Array) -> String:
	var names := []
	for card in cards:
		names.append((card as CardDefinition).display_name)
	return "|".join(PackedStringArray(names))
