extends EnemyBehavior

## 九尾狐（`jiuweihu`）：青丘之山 BOSS，三个阶段的独立血条与独立意图循环。
##
## 阶段切换由战斗的「倒地 → 重生」推进：重生时战斗调用 `on_stage_changed()`，
## 这里换上该阶段的意图序列并把游标归零。阶段血量写在
## `data/enemies/jiuweihu.tres` 的 `stage_healths`（60 / 80 / 100）。

const STAGE_INTENTS := [
	["infant_cry", "tail_sweep", "fox_step", "three_tail_sweep"],
	["six_tail_sweep", "strangle", "wailing_cry", "fox_step_high"],
	["nine_tail_sweep", "devour_bite", "roar", "tail_guard"],
]


func _init() -> void:
	display_name = "九尾狐"
	intent_names = PackedStringArray(STAGE_INTENTS[0])


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	intent_names = PackedStringArray(STAGE_INTENTS[0])


func on_stage_changed(stage: int) -> void:
	var index := clampi(stage, 0, STAGE_INTENTS.size() - 1)
	intent_names = PackedStringArray(STAGE_INTENTS[index])
	_intent_cursor = 0
	_current_intent = ""


## 三个阶段的意图都要在数值配置里有对应项，否则是配置错误。
func required_action_names() -> PackedStringArray:
	var names := PackedStringArray()
	for stage_intents in STAGE_INTENTS:
		names.append_array(PackedStringArray(stage_intents))
	return names