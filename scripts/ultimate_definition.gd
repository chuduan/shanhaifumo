extends Resource
class_name UltimateDefinition

## 一个角色可选择的一项秘技。
@export var ultimate_id: String = ""
@export var ultimate_name: String = ""
@export var ultimate_texture: Texture2D
## 释放时全屏特写插画；为空时不播放特写。与圆形按钮图标 `ultimate_texture` 相互独立。
@export var ultimate_art: Texture2D
## 仅允许对应路线选择；空串表示不限路线（如云岚、无极与网瘾少年的秘技）。
@export var route_id: String = ""
@export_multiline var ultimate_description: String = ""
@export_multiline var unlock_description: String = ""
@export var ultimate_effects: Array[CardEffectDefinition] = []
## 解封条件；冷却由 `ultimate_cooldown_rounds` 单独驱动。
@export var release_conditions: Array[UltimateConditionDefinition] = []
@export var ultimate_temporary_energy_multiplier: int = 0
@export var ultimate_cooldown_rounds: int = 0
## 是否要求至少 1 点非临时能量；网瘾少年的无电量消耗秘技设为 false。
@export var requires_energy: bool = true
## 使用后立即结束当前玩家回合（随后仍按正常的跳过敌方 / 新回合流程推进）。
@export var ends_turn_after_use: bool = false
## 每场战斗只能使用一次；使用后本场不可再用，新战斗（Battle.start）重置。
@export var once_per_battle: bool = false


## 当前路线是否可以选这项秘技（空路线限制表示任何路线都可用）。
func matches_route(route: String) -> bool:
	return route_id.is_empty() or route_id == route
