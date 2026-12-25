extends EnemyBehavior
class_name ZhulongBehavior

## 烛龙：钟山极境终章 Boss（规则见 `docs/bible/10_enemy.md`）。

enum DayNightAxis {
	DAY,
	NIGHT,
}

enum SeasonAxis {
	SUMMER,
	WINTER,
}

const SUMMER_BREATH_INTENT := "summer_breath"
const NIGHT_EYES_INTENT := "night_eyes"
const WINTER_BREATH_INTENT := "winter_breath"
const DAY_EYES_INTENT := "day_eyes"

var day_night_axis: DayNightAxis = DayNightAxis.DAY
var season_axis: SeasonAxis = SeasonAxis.WINTER
var last_environment_transition: String = ""


func _init() -> void:
	display_name = "烛龙"
	idle_profile = "float"
	intent_names = PackedStringArray([
		SUMMER_BREATH_INTENT,
		NIGHT_EYES_INTENT,
		WINTER_BREATH_INTENT,
		DAY_EYES_INTENT,
	])


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)
	day_night_axis = DayNightAxis.DAY
	season_axis = SeasonAxis.WINTER
	last_environment_transition = ""


func environment_key() -> String:
	var time_name := "day" if day_night_axis == DayNightAxis.DAY else "night"
	var season_name := "summer" if season_axis == SeasonAxis.SUMMER else "winter"
	return "%s_%s" % [time_name, season_name]


func on_enemy_action_resolved() -> void:
	last_environment_transition = get_intent()
	match get_intent():
		SUMMER_BREATH_INTENT:
			season_axis = SeasonAxis.SUMMER
		NIGHT_EYES_INTENT:
			day_night_axis = DayNightAxis.NIGHT
		WINTER_BREATH_INTENT:
			season_axis = SeasonAxis.WINTER
		DAY_EYES_INTENT:
			day_night_axis = DayNightAxis.DAY
