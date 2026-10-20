extends TextureRect
class_name StandingSprite

## 一个**站在地面上**的战斗单位贴图：按比例缩进落位框，**底边对齐脚底线**、横向居中。
## 角色与敌人共用它，保证「脚底贴地」（见 05_ui_hud.md 的「战斗场景约定」）。
##
## 为什么不用 `STRETCH_KEEP_ASPECT_CENTERED`：那是把贴图**居中**放进落位框，
## 脚底位置取决于画布内部的留白——换一张立绘就会"飘"起来。这里按贴图比例算出
## 显示尺寸，再把底边压到 `foot_center.y` 上，所以任何画布都能正确贴地。
##
## 它**只管画**：不持有战斗数值、不做动画、不吃鼠标。

## 脚底中心点（设计空间 1920×1080 的绝对坐标）。
var foot_center: Vector2 = Vector2.ZERO
## 落位框最大尺寸：贴图按比例缩到不超过它。
var max_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	# 纯显示：让点击穿透到以后的 HUD，也免得盖住人物时抢鼠标
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 显示尺寸已经是按贴图比例算出来的，所以直接拉伸不会变形
	stretch_mode = TextureRect.STRETCH_SCALE
	apply_layout()


## 换贴图并重新贴地。传 null 时贴图清空、显示尺寸归零。
func set_sprite(texture: Texture2D) -> void:
	self.texture = texture
	apply_layout()


## 按当前贴图与落位参数重新摆放。
func apply_layout() -> void:
	var shown := displayed_size()
	size = shown
	position = (foot_center - Vector2(shown.x / 2.0, shown.y)).round()


## 贴图按比例缩进 `max_size` 后的显示尺寸。没有贴图（或落位框未配置）时返回零尺寸。
func displayed_size() -> Vector2:
	if texture == null:
		return Vector2.ZERO
	var texture_size := texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return Vector2.ZERO
	if max_size.x <= 0.0 or max_size.y <= 0.0:
		return texture_size.round()
	var factor := minf(max_size.x / texture_size.x, max_size.y / texture_size.y)
	return (texture_size * factor).round()
