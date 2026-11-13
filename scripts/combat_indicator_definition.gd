extends Resource
class_name CombatIndicatorDefinition

enum Category {
	POSITIVE,
	NEGATIVE,
	SPECIAL,
}

@export var indicator_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = " "
@export var icon_texture: Texture2D
@export var category: Category = Category.SPECIAL
## 数值为 0 时替换的简介（留空 = 用 description）。
@export var description_at_zero: String = ""
