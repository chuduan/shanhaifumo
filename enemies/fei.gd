extends EnemyBehavior

## 蜚：龙隐竹林 · 领主（设计见 `docs/bible/10_enemy.md`）。
## 「三重绝境」的场地切换由各意图的 `field_shift` 字段交给 Battle 结算，
## 每回合 1 层的场地状态也由 Battle 在敌人回合开始时统一施加，行为脚本只负责意图循环。

func _init() -> void:
	idle_profile = "heavy"
	display_name = "蜚"
	intent_names = ["white_head_charge", "eye_shift", "drought_stomp", "snake_tail_coil"]


## 当前绝境场地（1 / 2 / 3，0 = 还没换场）。**只用于美术**：
## 数值侧的场地由 Battle 的 `fei_field` 结算，这里只同步一个编号给取图用。
var _visual_field: int = 0


## 由 Battle 在换场 / 场地消散时调用，保证立绘与背景跟着场地走。
func set_visual_field(index: int) -> void:
	_visual_field = index


## 场地一 / 二 / 三各一套背景、地面与立绘：`field1` / `field2` / `field3`。
func art_variant_key() -> String:
	if _visual_field <= 0:
		return ""
	return "field%d" % clampi(_visual_field, 1, 3)