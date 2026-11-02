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
