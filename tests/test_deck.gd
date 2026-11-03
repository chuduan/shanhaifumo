extends RefCounted

## **测试用的卡组夹具**（不是用例，不会被 `*_smoke.gd` 的收集规则选中）。
##
## 默认卡组 `data/decks/yunlan.tres` 现在是**空**的（决策 #95）：玩家必须先在卡组编辑里组好
## 「1 张被动 + 10 种非被动」才能开打。所以需要出牌 / 需要非空卡组的测试，都从这里现造一份。
##
## 用法：
## ```gdscript
## const TEST_DECK := preload("res://tests/test_deck.gd")
## battle.start(role, enemies, -1, TEST_DECK.thunder_deck())
## ```

const DECK_EDITOR_SETTINGS := "res://data/deck_editor_settings.tres"
const HAND_THUNDER := "res://data/cards/hand_thunder.tres"


## 一张卡 × `count` 份的卡组（默认掌心雷 × 10）。
static func single_card_deck(card: CardDefinition, count: int = 10) -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = "test"
	deck.entries = []
	if card == null:
		return deck
	var entry := DeckEntryDefinition.new()
	entry.card = card
	entry.count = count
	deck.entries.append(entry)
	return deck


## 掌心雷 × `count` 的卡组：出牌测试用它当"有牌可打"的最简卡组。
static func thunder_deck(count: int = 10) -> DeckDefinition:
	return single_card_deck(load(HAND_THUNDER) as CardDefinition, count)


## 符合卡组编辑要求的完整卡组：第一张被动卡 + 卡池前 10 种非被动卡，每种 1 张。
## 用于「走角色选择 → 局内」这条真实流程的测试（它们读 `RunSession` 里的运行期卡组）。
static func complete_deck() -> DeckDefinition:
	var settings := load(DECK_EDITOR_SETTINGS) as DeckEditorSettings
	assert(settings != null, "缺少 data/deck_editor_settings.tres")
	var deck := DeckDefinition.new()
	deck.deck_id = "yunlan"
	deck.entries = []
	var active_count := 0
	for card in settings.cards:
		if card == null:
			continue
		if card.is_passive:
			if deck.passive_card == null:
				deck.passive_card = card
			continue
		if active_count >= settings.target_active_card_count:
			continue
		var entry := DeckEntryDefinition.new()
		entry.card = card
		entry.count = 1
		deck.entries.append(entry)
		active_count += 1
	assert(active_count == settings.target_active_card_count,
		"卡池里的非被动卡不够 %d 种" % settings.target_active_card_count)
	assert(deck.passive_card != null, "卡池里应至少有一张被动卡")
	return deck
