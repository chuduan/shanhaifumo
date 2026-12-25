extends EnemyBehavior

## 朱獳：被动「自詨」由状态驱动。
## 玩家回合结束的判定阶段：本回合玩家未被恐惧 → 给予「自詨·呼名」并加力量；
## 被恐惧过 → 给予「自詨·恐鸣」并回血。状态保持到玩家回合开始（由 Battle 清除）。

const SELF_HEAL_ON_FEARED := 6
const SELF_STRENGTH_ON_CALM := 1
const STATUS_HUMING := "zhuru_huming"
const STATUS_KONGMING := "zhuru_kongming"


func _init() -> void:
	idle_profile = "beast"
	texture_path = "res://assets/textures/enemies/zhuru/texture.png"
	display_name = "朱獳"
	intent_names = PackedStringArray([
		"self_call", "fox_pounce", "fish_wing_guard", "fear_screech"])


## Battle 在玩家回合结束判定阶段读取。
func self_status_effects(feared_last_turn: bool) -> Dictionary:
	if feared_last_turn:
		return {"status_id": STATUS_KONGMING, "value": SELF_HEAL_ON_FEARED, "heal": SELF_HEAL_ON_FEARED}
	return {"status_id": STATUS_HUMING, "value": SELF_STRENGTH_ON_CALM, "strength": SELF_STRENGTH_ON_CALM}
