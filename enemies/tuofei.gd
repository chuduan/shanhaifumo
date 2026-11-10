extends EnemyBehavior

## 橐蜚：风岩石林 · 小怪（设计见 `docs/bible/10_enemy.md`）。
## 被动「冬见夏蛰」：见 2 回合 → 蛰 1 回合，循环。
## 蛰伏回合不推进意图循环，恢复生命与护盾由 `dormancy` 行动配置结算。

const DORMANCY_INTENT := "dormancy"
## 连续「见」多少回合之后进入蛰伏。
const SEE_TURNS_BEFORE_DORMANCY := 2

var _see_turns: int = 0


func _init() -> void:
	display_name = "橐蜚"
	intent_names = ["owl_shadow", "human_face_cry", "one_foot_crush", DORMANCY_INTENT]


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_see_turns = 0


func prepare_enemy_intent(_turn_index: int) -> void:
	if _see_turns >= SEE_TURNS_BEFORE_DORMANCY:
		_current_intent = DORMANCY_INTENT
		return
	_current_intent = intent_names[_intent_cursor % intent_names.size()]
	_intent_cursor += 1


func on_enemy_act() -> String:
	var acted_intent := get_intent()
	if acted_intent == DORMANCY_INTENT:
		_see_turns = 0
		return "%s 缩入独足之下蛰伏" % get_display_name()
	_see_turns += 1
	return super()