extends SceneTree

## 探针（决策 #306 证据）：敌人攻击意图伤害归 0 后的显示与图层关系。
## 1. 长右「悲鸣」意图基线：Value 应为 "8"。
## 2. 给敌人挂 100% 属性降低 → 刷新 → Value 应为 ""（用户报告显示 "0"）。
## 3. 多段「四耳兴浪」1*9 → 0 伤害 → Value 应为 ""。
## 4. 层级：Intent z_index / mouse_filter / 树序 vs 其他层。

const TEST_DECK := preload("res://tests/test_deck.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var role_settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	var yunlan: RoleDefinition
	for role in role_settings.roles:
		if role != null and role.role_id == "yunlan":
			yunlan = role
	assert(yunlan != null)
	var session := root.get_node("RunSession") as GameSession
	session.select_role(yunlan)
	var scene := load("res://scenes/InGame.tscn") as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	var deck := TEST_DECK.thunder_deck(10)
	assert(session.save_deck_for_role(yunlan, deck))
	screen.start_battle(yunlan, PackedStringArray(["changyou"]))
	await process_frame
	await process_frame
	var battle: Battle = screen.battle()
	var enemy := screen.get_node("Battlefield/Enemies").get_child(0) as Control
	var intent := enemy.get_node("Intent") as Control
	var value := intent.get_node("Value") as Label
	print("P1 baseline value='%s' visible=%s" % [value.text, str(intent.visible)])

	# 100% 属性降低 → 意图伤害应归 0
	var enemy_state: BattleEnemyState = battle.enemy_state(0)
	enemy_state.stat_reduction_percent = 100
	battle.enemy_states_changed.emit()
	await process_frame
	await process_frame
	print("P2 reduced100 value='%s' preview='%s' per_hit=%s" % [
		value.text, battle.enemy_intent_display_value(0),
		str(battle.enemy_intent_damage_per_hit(0))])

	# 多段路径：四耳兴浪（1 伤害 × 9 段），同样 100% 降低 → 0
	enemy_state.behavior.override_intent("four_ear_surge")
	battle.enemy_states_changed.emit()
	await process_frame
	await process_frame
	print("P3 multi-hit-0 value='%s' display='%s'" % [
		value.text, battle.enemy_intent_display_value(0)])

	# 层级关系
	var selected_layer := screen.get_node_or_null("SelectedCardLayer") as Control
	var battlefield := enemy.get_parent().get_parent()
	print("P4 intent z=%d filter=%d parent_z=%d battlefield=%s z=%d" % [
		intent.z_index, intent.mouse_filter, enemy.z_index, str(battlefield != null),
		battlefield.z_index if battlefield is Control else -1])
	print("P4 selected_layer=%s z=%d order=%d" % [
		str(selected_layer != null),
		selected_layer.z_index if selected_layer != null else -1,
		selected_layer.get_index() if selected_layer != null else -1])
	print("PROBE DONE")
	quit(0)
