extends SceneTree

## 临时诊断：打印无极打出卦卡后的完成卦数与条件提示。

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var wuji := load("res://data/roles/wuji.tres") as RoleDefinition
	var session := root.get_node("RunSession") as GameSession
	assert(wuji != null and session != null)
	session.select_level("probe_wuji", LevelButtonDefinition.new())
	session.select_role(wuji)
	assert(session.select_ultimate(wuji, "baguaguidao"))
	var ultimate := wuji.ultimate_for("baguaguidao")

	var battle := _make_battle(wuji)
	_play_form(battle, "qian", 0)
	print("AFTER_YIN completed=%d missing=%s rows=%s hint=%s" % [
		session.wuji_secret_technique_completed_count(),
		str(session.wuji_secret_technique_missing_names()),
		str(battle.ultimate_condition_rows(ultimate)),
		battle.ultimate_availability_hint(ultimate)])
	_play_form(battle, "qian", 1)
	print("AFTER_YANG completed=%d used=%d missing=%s rows=%s hint=%s" % [
		session.wuji_secret_technique_completed_count(),
		session.wuji_secret_technique_used_form_count(),
		str(session.wuji_secret_technique_missing_names()),
		str(battle.ultimate_condition_rows(ultimate)),
		battle.ultimate_availability_hint(ultimate)])

	session.select_level("probe_wuji_both", LevelButtonDefinition.new())
	var both_battle := _make_battle(wuji)
	_play_form(both_battle, "qian", 2)
	print("AFTER_BOTH completed=%d used=%d missing=%s rows=%s" % [
		session.wuji_secret_technique_completed_count(),
		session.wuji_secret_technique_used_form_count(),
		str(session.wuji_secret_technique_missing_names()),
		str(both_battle.ultimate_condition_rows(ultimate))])
	quit(0)


func _make_battle(wuji: RoleDefinition) -> Battle:
	var battle := Battle.new()
	var deck := DeckDefinition.new()
	deck.passive_card = load("res://data/cards/yinyangwuji.tres") as CardDefinition
	assert(battle.start(wuji, PackedStringArray(), -1, deck))
	battle.energy = 100
	battle.secondary_energy = 100
	return battle


func _play_form(battle: Battle, card_id: String, energy_kind: int) -> bool:
	var card := load("res://data/cards/%s.tres" % card_id) as CardDefinition
	battle.piles.hand.add_card(card)
	match energy_kind:
		0, 1:
			if not battle.extract_point(energy_kind):
				return false
		2:
			if not battle.extract_point(0) or not battle.extract_point(1):
				return false
		_:
			return false
	if not battle.begin_aim(card):
		return false
	return battle.release_aim(null)
