extends Resource
class_name EventBranchDefinition

@export var branch_id: String = ""
@export var display_name: String = ""
@export_multiline var result_text: String = ""
@export var result_texture: Texture2D
@export var options: Array[EventOptionDefinition] = []
