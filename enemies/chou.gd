extends EnemyBehavior

## 犨（`chou`，枯山荒谷·小怪）：诱骗型蛮力小怪。
##
## 被动「啼声伪弱」：**仅当本回合意图为「婴啼诱敌」**时，累计该玩家回合内犨
## 实际损失的生命值（护盾吸收部分不计）；累计达到阈值立即获得一次力量，
## 本次玩家回合内不再重复触发。玩家回合结束时清零。
##
## 数值来自 `data/enemies/chou.tres` 的 `passive_threshold` / `passive_value`。

const BAIT_INTENT := "baby_cry_bait"

var _damage_accumulated: int = 0
var _triggered_this_turn: bool = false
var _in_player_turn: bool = false


func _init() -> void:
	display_name = "犨"
	intent_names = ["baby_cry_bait", "bull_charge", "gray_body_stomp", "crouch_breathe"]


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	_damage_accumulated = 0
	_triggered_this_turn = false
	_in_player_turn = false


func prepare_enemy_intent(turn_index: int) -> void:
	super(turn_index)
	_in_player_turn = true
	_damage_accumulated = 0
	_triggered_this_turn = false


func on_enemy_damaged(amount: int) -> int:
	if not _in_player_turn or _triggered_this_turn:
		return 0
	if amount <= 0 or _current_intent != BAIT_INTENT:
		return 0
	if combat_definition == null:
		return 0
	_damage_accumulated += amount
	if _damage_accumulated < combat_definition.passive_threshold:
		return 0
	_triggered_this_turn = true
	return combat_definition.passive_value


func on_player_turn_end() -> void:
	_in_player_turn = false
	_damage_accumulated = 0
	_triggered_this_turn = false