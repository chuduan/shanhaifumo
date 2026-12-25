extends EnemyBehavior

## 犨（`chou`，枯山荒谷·小怪）：诱骗型蛮力小怪。
## 被动「啼声伪弱」由状态「啼声伪弱」驱动：**仅当本回合意图为「婴啼诱敌」**时，
## 玩家对它造成的实际伤害累计进该状态；玩家回合结束时按 [X/10]*2 获得力量，然后清空。
## 累计与结算由 Battle 统一处理，行为脚本只负责意图与「是否处于可累计状态」。

const BAIT_INTENT := "baby_cry_bait"
const ACCUMULATE_STATUS := "tisheng_weiruo"

var _in_player_turn: bool = false


func _init() -> void:
	idle_profile = "heavy"
	display_name = "犨"
	intent_names = ["baby_cry_bait", "bull_charge", "gray_body_stomp", "crouch_breathe"]


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_in_player_turn = false


func prepare_enemy_intent(turn_index: int) -> void:
	super(turn_index)
	_in_player_turn = true


## 只有「婴啼诱敌」意图生效的玩家回合里才累计伤害。
func damage_accumulates_status() -> String:
	if _in_player_turn and _current_intent == BAIT_INTENT:
		return ACCUMULATE_STATUS
	return ""


## 玩家回合结束时结算该状态（Battle 会按 [X/10]*2 给力量并清空）。
func player_turn_end_status() -> String:
	return ACCUMULATE_STATUS


func on_player_turn_end() -> void:
	_in_player_turn = false