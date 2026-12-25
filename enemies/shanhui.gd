extends EnemyBehavior

## 山挥：泑泽水渊 · 精英怪（设计见 `docs/bible/10_enemy.md`）。
## 「风压」由各意图的 `wind_pressure_to` 字段交给 Battle 结算，
## 行为脚本本身只负责意图循环。

func _init() -> void:
	idle_profile = "beast"
	texture_path = "res://assets/textures/enemies/shanhui/texture.png"
	display_name = "山挥"
	intent_names = ["wind_gather", "stone_volley", "grin_hurl", "wind_lull"]


## 开局获得「风压·微风」，之后由意图切换档位。
func starting_statuses() -> Dictionary:
	return {"wind_breeze": 1}
