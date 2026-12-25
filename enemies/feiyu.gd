extends EnemyBehavior

## 飞鱼（`feiyu`，枯山荒谷·小怪）：蓄势反击型小怪。
## 被动「赤文蓄雷」由状态「蓄雷」驱动：开局获得 X = `passive_value` 层；
## 玩家每打出一张牌，飞鱼获得 X 点**临时力量**（Battle 结算），攻击时不显示数字，
## 行动结算完毕后临时力量清零（Battle 结算）。

func _init() -> void:
	texture_path = "res://assets/textures/enemies/feiyu/texture.png"
	display_name = "飞鱼"
	idle_profile = "float"
	intent_names = ["fin_surge", "boar_charge", "dive_beneath", "red_pattern_discharge"]


func on_combat_start(definition: EnemyCombatDefinition = null) -> void:
	super(definition)


## 开局获得「蓄雷」X 层（X = 每次出牌获得的临时力量）。
func starting_statuses() -> Dictionary:
	if combat_definition == null:
		return {}
	return {"xulei": maxi(combat_definition.passive_value, 0)}