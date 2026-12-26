extends Resource
class_name DifficultyLevelDefinition

## 一档难度：显示名 + 敌人伤害 / 生命倍率。
## 倍率由 `data/difficulty_settings.tres` 统一配置，战斗在开战时读取并应用。

@export var difficulty_id: String = ""
@export var display_name: String = ""
## 敌人每段伤害的倍率。
@export_range(0.1, 5.0, 0.05) var enemy_damage_multiplier: float = 1.0
## 敌人最大生命值的倍率。
@export_range(0.1, 5.0, 0.05) var enemy_health_multiplier: float = 1.0
