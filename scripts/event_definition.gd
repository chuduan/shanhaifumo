extends Resource
class_name EventDefinition

@export var event_id: String = ""
@export var display_name: String = ""
@export_multiline var event_text: String = ""
## 全屏奇遇底图：整场奇遇共用一张，铺满屏幕且不随 UI 缩放。
## 留空时按步骤回退到下面三张，仍为空则用配置的深色兜底底色。
@export var background_texture: Texture2D
@export var branch_selection_texture: Texture2D
@export var effect_selection_texture: Texture2D
@export var branches: Array[EventBranchDefinition] = []
