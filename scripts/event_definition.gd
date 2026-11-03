extends Resource
class_name EventDefinition

@export var event_id: String = ""
@export var display_name: String = ""
@export_multiline var event_text: String = ""
@export var branch_selection_texture: Texture2D
@export var effect_selection_texture: Texture2D
@export var branches: Array[EventBranchDefinition] = []
