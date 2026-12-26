extends SceneTree

## 探针（只读，不改游戏数据）：复现「真实进化链路」与「禅心悟道去向」。
## 1. 一念 + 法天象地（神）：开局手牌里有现世本我 → 觉醒拉到 50 → 触发进化
##    → 手牌里的现世本我应替换为「来生预取」→ 打出后应进入三选一（awaiting_play_choice）。
## 2. 一念 + 伏魔罗刹（魔）：同样流程，现世本我应替换为「往生溯回」（从弃牌堆三选一）。
## 3. 禅心悟道去向：打出「道化菩提」（chanxin_skip）后应进消耗牌堆（预期当前在弃牌堆=BUG）；
##    打出基础「禅心悟道」（chanxin_awaken）后记录实际去向。

const ROLE_SELECT_SETTINGS := preload("res://data/role_select_settings.tres")
const XIANSHI := preload("res://data/cards/yinian_xianshi.tres")
const CHANXIN := preload("res://data/cards/yinian_chanxin.tres")
const DAOHUA_PUTI := preload("res://data/cards/yinian_daohua_puti.tres")
const FATI := preload("res://data/cards/yinian_passive_fati.tres")
const LUOCHA := preload("res://data/cards/yinian_passive_luocha.tres")
const ENEMY := "changyou"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var role := _role_by_id("yinian")
	if role == null:
		print("[PROBE][FATAL] yinian not found")
		quit(1)
		return
	_test_evolve_god(role)
	_test_evolve_demon(role)
	_test_chanxin_piles(role)
	print("[PROBE][DONE]")
	quit()


func _role_by_id(role_id: String) -> RoleDefinition:
	for role in ROLE_SELECT_SETTINGS.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _make_battle(role: RoleDefinition, passive: CardDefinition) -> Battle:
	var deck := DeckDefinition.new()
	deck.deck_id = "probe_evolve"
	deck.passive_card = passive
	for index in 12:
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
	return battle


func _pile_names(battle: Battle) -> String:
	var parts := []
	for pile in battle.piles.all_piles():
		var names := []
		for card in pile.get_cards():
			names.append(card.display_name)
		parts.append("%s=[%s]" % [pile.get_cards(), "|".join(names)])
	return " ".join(PackedStringArray(parts))


func _count_in(pile: CardPile, display_name: String) -> int:
	var count := 0
	for card in pile.get_cards():
		if card.display_name == display_name:
			count += 1
	return count


func _test_evolve_god(role: RoleDefinition) -> void:
	print("[PROBE] ---- 神路线：现世本我 → 来生预取 ----")
	var battle := _make_battle(role, FATI)
	battle.piles.hand.add_card(XIANSHI)
	print("[EVOLVE-GOD] 进化前 hand 含现世本我=%s" % [battle.piles.hand.has_card(XIANSHI)])
	battle.set("_yinian_awaken", 50)
	battle.set("_yinian_stage_given", 0)
	battle._yinian_apply_stage()
	var replaced := false
	for card in battle.piles.hand.get_cards():
		if card == XIANSHI:
			replaced = true
	print("[EVOLVE-GOD] 进化后手牌仍引用旧现世本我=%s（应为 false）" % [replaced])
	print("[EVOLVE-GOD] 手牌里的进化卡名=%s" % [
		_laisheng_or_wangsheng(battle.piles.hand)])
	# 打出进化卡（真实 UI 路径：拿起 → 释放）
	var evolved: CardDefinition = null
	for card in battle.piles.hand.get_cards():
		if card.card_id == "laisheng" or card.card_id == "wangsheng":
			evolved = card
			break
	if evolved == null:
		print("[EVOLVE-GOD][BUG?] 手牌里没有进化卡，无法继续")
		return
	var ok := battle.begin_aim(evolved)
	print("[EVOLVE-GOD] begin_aim=%s" % [ok])
	if not ok:
		return
	var released := battle.release_aim(null, -1)
	print("[EVOLVE-GOD] release_aim=%s awaiting_play_choice=%s awaiting_xianshi=%s" % [
		released, battle.awaiting_play_choice, battle.awaiting_xianshi])
	print("[EVOLVE-GOD] 三选一来源=%s 候选数=%d" % [
		battle.get("_play_choice_source"),
		(battle.get("_play_choice_cards") as Array).size()])
	if battle.awaiting_play_choice:
		var chosen_ok := battle.resolve_play_choice(0)
		print("[EVOLVE-GOD] resolve_play_choice(0)=%s 选择后到手=%s" % [
			chosen_ok, battle.piles.hand.has_card((battle.get("_play_choice_chosen") as CardDefinition)
				if battle.get("_play_choice_chosen") != null else evolved)])
	# 基础现世本我还剩一张时打出（若弃牌堆里被替换成来生/往生则跳过）
	var still_xianshi := _count_in(battle.piles.draw_pile, "现世本我") \
		+ _count_in(battle.piles.discard_pile, "现世本我")
	print("[EVOLVE-GOD] 其余牌堆剩余现世本我引用=%d" % [still_xianshi])


func _test_evolve_demon(role: RoleDefinition) -> void:
	print("[PROBE] ---- 魔路线：现世本我 → 往生溯回 ----")
	var battle := _make_battle(role, LUOCHA)
	battle.piles.hand.add_card(XIANSHI)
	for index in 3:
		var seed_card := CardDefinition.new()
		seed_card.card_id = "probe_seed_%d" % index
		seed_card.role_id = role.role_id
		seed_card.display_name = "弃牌种子%d" % index
		seed_card.description = "无效果。"
		battle.piles.discard_pile.add_card(seed_card)
	battle.set("_yinian_awaken", 50)
	battle.set("_yinian_stage_given", 0)
	battle._yinian_apply_stage()
	var evolved: CardDefinition = null
	for card in battle.piles.hand.get_cards():
		if card.card_id == "laisheng" or card.card_id == "wangsheng":
			evolved = card
			break
	print("[EVOLVE-DEMON] 手牌进化卡=%s" % [evolved.display_name if evolved != null else "无"])
	if evolved == null:
		return
	if battle.begin_aim(evolved) and battle.release_aim(null, -1):
		print("[EVOLVE-DEMON] awaiting_play_choice=%s 来源=%s 候选数=%d" % [
			battle.awaiting_play_choice, battle.get("_play_choice_source"),
			(battle.get("_play_choice_cards") as Array).size()])


func _test_chanxin_piles(role: RoleDefinition) -> void:
	print("[PROBE] ---- 禅心悟道去向 ----")
	# 进化版：道化菩提（chanxin_skip，仅首牌可打 → 先打它）
	var battle := _make_battle(role, FATI)
	battle.piles.hand.add_card(DAOHUA_PUTI)
	var played_skip := battle.play_card(DAOHUA_PUTI)
	print("[CHANXIN-SKIP] played=%s 道化菩提在手牌=%s 弃牌堆=%d 消耗堆=%d" % [
		played_skip, battle.piles.hand.has_card(DAOHUA_PUTI),
		_count_in(battle.piles.discard_pile, "道化菩提"),
		_count_in(battle.piles.exhaust_pile, "道化菩提")])
	# 基础版：禅心悟道（chanxin_awaken）。注意 skip 已触发 end_turn，先推回出牌阶段。
	battle.piles.hand.add_card(CHANXIN)
	if battle.phase != battle.Phase.PLAYER_PLAY:
		battle.start_player_turn()
	print("[CHANXIN-BASE] phase=%d（PLAYER_PLAY=%d）" % [
		battle.phase, battle.Phase.PLAYER_PLAY])
	var played_base := false
	if battle.phase == battle.Phase.PLAYER_PLAY:
		played_base = battle.play_card(CHANXIN)
	print("[CHANXIN-BASE] played=%s 禅心悟道在手牌=%s 弃牌堆=%d 消耗堆=%d" % [
		played_base, battle.piles.hand.has_card(CHANXIN),
		_count_in(battle.piles.discard_pile, "禅心悟道"),
		_count_in(battle.piles.exhaust_pile, "禅心悟道")])


func _laisheng_or_wangsheng(pile: CardPile) -> String:
	for card in pile.get_cards():
		if card.card_id == "laisheng":
			return "来生预取"
		if card.card_id == "wangsheng":
			return "往生溯回"
	return "（无）"
