extends EnemyBehavior

## 橐蜚：风岩石林 · 小怪（设计见 `docs/bible/10_enemy.md`）。
## 被动「冬见夏蛰」由状态「冬见夏蛰」驱动：开局 2 回合「见」，敌人回合结束 -1；
## 归零时进入蛰伏 1 回合（蛰伏回合暂停递减），蛰伏回合结束后重置为 2。
## 蛰伏回合不推进意图循环，恢复生命与护盾由 `dormancy` 行动配置结算。

const DORMANCY_INTENT := "dormancy"

var _dormant: bool = false


func _init() -> void:
	idle_profile = "bird"
	display_name = "橐蜚"
	intent_names = ["owl_shadow", "human_face_cry", "one_foot_crush", DORMANCY_INTENT]


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_dormant = false


## 开局获得「冬见夏蛰」2 层。
func starting_statuses() -> Dictionary:
	return {"winter_hide": 2}


func on_status_reached_zero(status_id: String) -> void:
	if status_id == "winter_hide":
		_dormant = true


## 蛰伏行动本身结束后，把「冬见夏蛰」重置回 2。
func resets_status_after_action() -> Dictionary:
	if get_intent() == DORMANCY_INTENT:
		return {"winter_hide": 2}
	return {}


## 蛰伏回合不递减「冬见夏蛰」（否则蛰伏结束就只剩 1 回合「见」）。
func blocks_status_tick() -> bool:
	return _dormant


func prepare_enemy_intent(_turn_index: int) -> void:
	if _dormant:
		_current_intent = DORMANCY_INTENT
		_dormant = false
		return
	_current_intent = intent_names[_intent_cursor % intent_names.size()]
	_intent_cursor += 1


func on_enemy_act() -> String:
	if get_intent() == DORMANCY_INTENT:
		return "%s 缩入独足之下蛰伏" % get_display_name()
	return super()