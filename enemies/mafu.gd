extends EnemyBehavior

## 马腹：枯山荒谷 · 领主（设计见 `docs/bible/10_enemy.md`）。
## 「人面虎身」：人面与虎身各有一套 4 意图循环，各自独立推进；
## 每个形态执行 2 个意图后，在**下一个回合开始时**切换形态（不占独立意图），
## 力量、护盾等状态全部保留。执行到形态第 2 个意图时给出切换预告。

const FORM_HUMAN := 0
const FORM_TIGER := 1

const FORM_INTENTS := [
	["infant_cry", "human_face_gather", "light_laugh", "human_face_guard"],
	["tiger_pounce", "tiger_roar", "tiger_tail_sweep", "throat_bite"],
]

var _form: int = FORM_HUMAN
var _form_cursors: Array[int] = [0, 0]
var _switch_pending: bool = false
var _warning_active: bool = false


func _init() -> void:
	display_name = "马腹"
	intent_names = PackedStringArray(FORM_INTENTS[FORM_HUMAN])


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_form = FORM_HUMAN
	_form_cursors = [0, 0]
	_switch_pending = false
	_warning_active = false
	intent_names = PackedStringArray(FORM_INTENTS[_form])


## 玩家回合开始时预选意图：上一形态执行满 2 个意图后，在这里完成切换再取新形态的意图。
func prepare_enemy_intent(_turn_index: int) -> void:
	if _switch_pending:
		_form = FORM_TIGER if _form == FORM_HUMAN else FORM_HUMAN
		_switch_pending = false
		_warning_active = false
		intent_names = PackedStringArray(FORM_INTENTS[_form])
	var intents: PackedStringArray = PackedStringArray(FORM_INTENTS[_form])
	var cursor := _form_cursors[_form]
	_current_intent = intents[cursor % intents.size()]
	_form_cursors[_form] = cursor + 1
	# 形态内第 2 个意图：预告下回合切换。
	if _form_cursors[_form] % 2 == 0:
		_warning_active = true
		_switch_pending = true
	else:
		_warning_active = false


func status_marks(_enemy_state: BattleEnemyState) -> Array:
	if _warning_active:
		return [{"id": "mafu_omen", "count": 1}]
	return []


func intent_suffix() -> String:
	if _warning_active:
		return "下回合：褪面现虎" if _form == FORM_HUMAN else "下回合：披面藏形"
	return ""