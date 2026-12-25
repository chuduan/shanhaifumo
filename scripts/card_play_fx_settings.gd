extends Resource
class_name CardPlayFxSettings

## 卡牌打出特效配置：卡名 → 书法贴图，以及所有可调观感参数。

@export var enabled: bool = true
## 键为卡牌 display_name；值为对应的透明书法贴图。
@export var card_textures: Dictionary = {}

@export_group("布局")
@export var image_size: Vector2 = Vector2(620, 620)
@export var center_offset: Vector2 = Vector2(0, -10)

@export_group("动画")
## 从出现到完全消失的总时长（秒）。
@export_range(0.1, 5.0, 0.01) var duration: float = 0.95
@export_range(0.0, 1.0, 0.01) var fade_in_duration: float = 0.12
@export_range(0.0, 2.0, 0.01) var fade_out_duration: float = 0.30
@export var start_scale: float = 0.82
@export var end_scale: float = 1.06
@export var start_rotation_degrees: float = -4.0
@export var rise_distance: float = 28.0
## 同屏最多保留几个书法特效；新特效会替换最旧的。
@export_range(1, 4, 1) var max_active: int = 1


func texture_for(display_name: String) -> Texture2D:
	var value = card_textures.get(display_name)
	return value as Texture2D if value is Texture2D else null
