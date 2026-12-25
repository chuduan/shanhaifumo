extends EnemyBehavior

## 马腹：枯山荒谷 · 领主（设计见 `docs/bible/10_enemy.md`）。
## 「人面虎身」：人面与虎身各有一套 4 意图循环，各自独立推进。
## **变身由状态「马腹征兆」驱动**：战斗开始时为 2，敌人回合结束时 -1；
## 归零时在**回合结束时**切换形态，同时把征兆重置为 2。力量、护盾等状态全部保留。

const FORM_HUMAN := 0
const FORM_TIGER := 1

const FORM_INTENTS := [
	["infant_cry", "human_face_gather", "light_laugh", "human_face_guard"],
	["tiger_pounce", "tiger_roar", "tiger_tail_sweep", "throat_bite"],
]

var _form: int = FORM_HUMAN
var _form_cursors: Array[int] = [0, 0]
var _omen_value: int = 2


func _init() -> void:
	idle_profile = "humanoid"
	display_name = "马腹"
	intent_names = PackedStringArray(FORM_INTENTS[FORM_HUMAN])


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_form = FORM_HUMAN
	_form_cursors = [0, 0]
	_omen_value = 2
	intent_names = PackedStringArray(FORM_INTENTS[_form])


## 战斗开始时自带「马腹征兆」2 层（Battle 会写进状态栏）。
func starting_statuses() -> Dictionary:
	return {"mafu_omen": 2}


## 「马腹征兆」归零：在回合结束时切换形态（Battle 负责把征兆重置为 2）。
func on_status_reached_zero(status_id: String) -> void:
	if status_id != "mafu_omen":
		return
	_form = FORM_TIGER if _form == FORM_HUMAN else FORM_HUMAN
	intent_names = PackedStringArray(FORM_INTENTS[_form])
	_omen_value = 2


## 立绘跟着形态走：人形态 `human.png`、虎形态 `tiger.png`。
func art_variant_key() -> String:
	return "tiger" if _form == FORM_TIGER else "human"


func prepare_enemy_intent(_turn_index: int) -> void:
	var intents: PackedStringArray = PackedStringArray(FORM_INTENTS[_form])
	var cursor := _form_cursors[_form]
	_current_intent = intents[cursor % intents.size()]
	_form_cursors[_form] = cursor + 1


func status_marks(enemy_state: BattleEnemyState) -> Array:
	if enemy_state == null:
		return []
	var value := enemy_state.status_bag.value_of("mafu_omen")
	_omen_value = value
	if value <= 0:
		return []
	return [{"id": "mafu_omen", "count": value}]


func intent_suffix() -> String:
	if _omen_value == 1:
		return "回合结束：褪面现虎" if _form == FORM_HUMAN else "回合结束：披面藏形"
	return ""