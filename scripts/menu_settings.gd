extends Resource
class_name MenuSettings

## 主界面外观与按钮列表。仅供项目配置/Inspector 调整，不提供游戏内玩家设置。

@export_group("背景")
## 覆盖整个视口的背景贴图。
@export var background_texture: Texture2D

@export_group("按钮外观")
## 按钮普通态贴图。
@export var button_texture_normal: Texture2D
## 按钮悬停态贴图。
@export var button_texture_hover: Texture2D
## 按钮按下态贴图。
@export var button_texture_pressed: Texture2D
## 按钮尺寸，单位：像素。
@export var button_size: Vector2 = Vector2(400, 110)
## 按钮文字字号。
@export var button_font_size: int = 32
## 按钮文字颜色。
@export var button_text_color: Color = Color.WHITE
## 按钮之间的垂直间距，单位：像素。
@export var button_separation: int = 28

@export_group("按钮列表")
## 主界面按顺序自上而下排列的按钮；增删条目即可增删按钮，不需要改脚本。
@export var buttons: Array[MenuButtonDefinition] = []

@export_group("按钮位置")
## 按钮区域（设计空间 1920×1080 的坐标）：主界面背景图下方中央预留的那条带子。
## 单个按钮在这个区域内**居中**；配多个按钮时在区域内**竖排居中**。
## 换背景图后只需调这一行，不用改脚本。
@export var button_area_rect: Rect2 = Rect2(680, 827, 560, 90)
