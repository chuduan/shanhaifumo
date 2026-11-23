extends Resource
class_name UltimateDefinition

## 一个角色可选择的一项秘技。
@export var ultimate_id: String = ""
@export var ultimate_name: String = ""
@export var ultimate_texture: Texture2D
@export_multiline var ultimate_description: String = ""
@export_multiline var unlock_description: String = ""
@export var ultimate_effects: Array[CardEffectDefinition] = []
@export var ultimate_temporary_energy_multiplier: int = 0
@export var ultimate_cooldown_rounds: int = 0
