extends SceneTree

## 临时测量：无极各文案源在当前 242×352 安全框内的真实内容高度。
const CARD_SCENE := "res://scenes/Card.tscn"
const CARD_SETTINGS := "res://data/card_settings.tres"
const ROLE_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var settings := load(CARD_SETTINGS) as CardSettings
	var role_settings := load(ROLE_SETTINGS) as RoleSelectSettings
	var wuji: RoleDefinition = null
	for role in role_settings.roles:
		if role != null and role.role_id == "wuji":
			wuji = role
	var view := (load(CARD_SCENE) as PackedScene).instantiate() as CardView
	root.add_child(view)
	await process_frame
	var dir := DirAccess.open("res://data/cards")
	var cards: Array[CardDefinition] = []
	for file_name in dir.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var card := load("res://data/cards/%s" % file_name) as CardDefinition
		if card != null and card.role_id == "wuji":
			cards.append(card)
	cards.sort_custom(func(a: CardDefinition, b: CardDefinition) -> bool:
		return a.card_id < b.card_id)
	print("DESC_SIZE ", settings.role_description_rects["wuji"].size)
	for card in cards:
		var sources := {
			"yang": card.description_yang,
			"yin": card.description_yin,
			"both": card.description_both,
			"short": card.description_short if not card.description_short.is_empty() else card.description,
			"full": card.description,
		}
		for key in sources:
			var text: String = sources[key]
			if text.is_empty():
				continue
			view.show_card(card, wuji.card_frame_texture_for("neutral"), text)
			await process_frame
			await process_frame
			var description := view.get_node("Description") as RichTextLabel
			print("HEIGHT %s %s %.1f" % [card.card_id, key,
				description.get_content_height()])
	quit()
