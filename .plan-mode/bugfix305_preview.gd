extends SceneTree

## P1 验收探针（非 headless，决策 #305）：
## T1 道化菩提打出后 HUD 消耗牌堆计数 = 1（真实 InGame）。
## T2 往生溯回把自己选出来打 → 再次进入「选择一张牌打出」三选一（而非基础现世本我）。
## 运行：godot --path <工程> --script res://.plan-mode/bugfix305_preview.gd

const OUT_DIR := "res://.plan-mode/screenshots"
const WANGSHENG := "res://data/cards/yinian_wangsheng.tres"
const DAOHUA_PUTI := "res://data/cards/yinian_daohua_puti.tres"
const CHANXIN := "res://data/cards/yinian_chanxin.tres"
const LUOCHA := "res://data/cards/yinian_passive_luocha.tres"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var role_settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	var yinian: RoleDefinition
	for role in role_settings.roles:
		if role != null and role.role_id == "yinian":
			yinian = role
	assert(yinian != null, "角色列表里应有一念")
	var session := root.get_node("RunSession") as GameSession
	assert(session != null, "应注册 RunSession")
	session.select_role(yinian)
	var scene := load("res://scenes/InGame.tscn") as PackedScene
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame

	# ---------- T1 道化菩提：打出后进消耗牌堆 ----------
	var deck1 := _filler_deck(yinian, 8)
	assert(session.save_deck_for_role(yinian, deck1))
	# 神路线默认秘技即可：本探针不验证秘技，只要求 battle 能启动。
	screen.start_battle(yinian, PackedStringArray())
	await process_frame
	await process_frame
	var battle: Battle = screen.battle()
	var daohua := load(DAOHUA_PUTI) as CardDefinition
	battle.piles.hand.add_card(daohua)
	battle.hand_changed.emit()
	await process_frame
	assert(battle.play_card(daohua), "道化菩提应能作为首牌打出")
	screen.call("_refresh_battle_hud")
	await process_frame
	await process_frame
	var sizes: Dictionary = battle.piles.get_sizes()
	print("T1 sizes=%s exhaust_has_daohua=%s discard_has=%s" % [
		str(sizes), str(battle.piles.exhaust_pile.has_card(daohua)),
		str(battle.piles.discard_pile.has_card(daohua))])
	var exhaust_label := _slot_label(screen, "ExhaustPile")
	print("T1 ExhaustPile label=%s" % exhaust_label.text)
	assert(battle.piles.exhaust_pile.has_card(daohua), "道化菩提应进消耗牌堆")
	assert(not battle.piles.discard_pile.has_card(daohua), "道化菩提不应留在弃牌堆")
	assert(exhaust_label.text == "1", "消耗牌堆计数应为 1（实际 %s）" % exhaust_label.text)
	await _save_full("fix_daohua_exhaust_full.png")
	# 基础禅心悟道守卫：照常进弃牌堆、不进消耗堆
	var chanxin := load(CHANXIN) as CardDefinition
	if battle.phase == battle.Phase.PLAYER_PLAY:
		battle.piles.hand.add_card(chanxin)
		if battle.play_card(chanxin):
			print("T1 base chanxin discard=%s exhaust=%s" % [
				str(battle.piles.discard_pile.has_card(chanxin)),
				str(battle.piles.exhaust_pile.has_card(chanxin))])
	await _save_crop("fix_daohua_exhaust_hud.png", Rect2i(1200, 760, 720, 300))

	# ---------- T2 往生溯回自选：再入三选一 ----------
	var deck2 := _filler_deck(yinian, 8)
	deck2.passive_card = load(LUOCHA) as CardDefinition
	assert(deck2.passive_card != null)
	assert(session.save_deck_for_role(yinian, deck2))
	# 本探针不验证秘技；selected_ultimate_for 会按路线回退到默认项。
	screen.start_battle(yinian, PackedStringArray())
	await process_frame
	await process_frame
	battle = screen.battle()
	var wangsheng := load(WANGSHENG) as CardDefinition
	battle.piles.hand.add_card(wangsheng)
	for seed_index in 2:
		var seed_card := CardDefinition.new()
		seed_card.card_id = "probe_seed_%d" % seed_index
		seed_card.role_id = yinian.role_id
		seed_card.display_name = "弃牌种子%d" % seed_index
		seed_card.description = "无效果。"
		battle.piles.discard_pile.add_card(seed_card)
	assert(battle.begin_aim(wangsheng) and battle.release_aim(null, 0))
	await process_frame
	await process_frame
	var overlay := screen.get_node_or_null("CardChoiceLayer") as Control
	assert(overlay != null, "往生溯回应打开三选一覆盖层")
	print("T2 overlay#1 title=%s cards=%d awaiting=%s" % [
		_title_text(overlay), _overlay_cards(overlay), str(battle.awaiting_play_choice)])
	await _save_crop("fix_wangsheng_selfpick_first.png", Rect2i(360, 240, 1200, 620))
	# 选中往生溯回自己再打出
	var offered: Array = battle.get("_play_choice_cards").duplicate()
	var self_index := -1
	for index in offered.size():
		if offered[index] == wangsheng:
			self_index = index
			break
	assert(self_index >= 0, "候选应包含往生溯回自己")
	assert(battle.resolve_play_choice(self_index) and battle.release_aim(null, 0))
	await process_frame
	await process_frame
	print("T2 after self-pick awaiting_play_choice=%s awaiting_xianshi=%s" % [
		str(battle.awaiting_play_choice), str(battle.awaiting_xianshi)])
	assert(battle.awaiting_play_choice and not battle.awaiting_xianshi,
		"选中的往生溯回应按其真实效果再次进入三选一")
	var overlay2 := screen.get_node_or_null("CardChoiceLayer") as Control
	assert(overlay2 != null, "再次三选一应打开覆盖层")
	print("T2 overlay#2 title=%s cards=%d" % [
		_title_text(overlay2), _overlay_cards(overlay2)])
	assert(_title_text(overlay2) != "现世本我：选择一张弃掉",
		"不应再显示基础现世本我标题")
	await _save_crop("fix_wangsheng_selfpick_again.png", Rect2i(360, 240, 1200, 620))
	print("P1 DONE")
	quit(0)


func _filler_deck(role: RoleDefinition, count: int) -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = "probe_305"
	for index in count:
		var filler := CardDefinition.new()
		filler.card_id = "probe_filler_%d" % index
		filler.role_id = role.role_id
		filler.display_name = "填充%d" % index
		filler.description = "无效果。"
		var entry := DeckEntryDefinition.new()
		entry.card = filler
		entry.count = 1
		deck.entries.append(entry)
	return deck


func _slot_label(screen: Control, slot_id: String) -> Label:
	var buttons: Dictionary = screen.get("_hud_buttons")
	var button := buttons.get(slot_id) as TextureButton
	assert(button != null, "HUD 应有 %s 槽位" % slot_id)
	var label := button.get_node("Label") as Label
	assert(label != null)
	return label


func _title_text(overlay: Control) -> String:
	var title := overlay.get_node_or_null("Title") as Label
	return title.text if title != null else ""


func _overlay_cards(overlay: Control) -> int:
	var row := overlay.get_node_or_null("Cards") as Control
	return row.get_child_count() if row != null else 0


func _save_full(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := image.save_png(path)
	print("SHOT %s %dx%d err=%d" % [file_name, image.get_width(), image.get_height(), error])


func _save_crop(file_name: String, design_rect: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1920.0
	var region := Rect2i(
		Vector2i(roundi(design_rect.position.x * scale),
			roundi(design_rect.position.y * scale)),
		Vector2i(roundi(design_rect.size.x * scale),
			roundi(design_rect.size.y * scale)))
	var cropped := image.get_region(region)
	var path := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, file_name])
	var error := cropped.save_png(path)
	print("CROP %s %dx%d err=%d" % [file_name, cropped.get_width(), cropped.get_height(), error])
