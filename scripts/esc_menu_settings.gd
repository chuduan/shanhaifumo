extends Resource
class_name EscMenuSettings

## ESC 菜单（任何场景下按 Esc 打开的全局覆盖层）的外观与按钮列表。
## 仅供项目配置/Inspector 调整，不提供游戏内玩家设置。
##
## 坐标口径与其他界面一致：**设计分辨率 1920×1080 的左上角为原点**（见 05_ui_hud.md），
## 位置一律指节点的左上角；菜单面板按屏幕居中，偏移为 0 时正好居中。

@export_group("遮罩")
## 覆盖整屏的压暗色，把当前场景压暗：前三个分量是颜色、第四个是透明度。
@export var dim_color: Color = Color(0, 0, 0, 0.5)

@export_group("菜单面板")
## 面板贴图。**不铺满屏幕**；面板按**九宫格**拉伸，四边与边角保持原样。
@export var panel_texture: Texture2D
## 面板**最小**尺寸，单位：像素。按钮列比它高时，面板自动向下长高
## （见 `panel_content_padding` 与 `panel_max_height_ratio`）。
@export var panel_size: Vector2 = Vector2(720, 560)
## 九宫格边距，单位：像素。面板长高时只有中间区被拉伸，边框不会被拉变形。
@export var panel_patch_margin: int = 28
## 按钮列与面板上下边缘之间至少留出的空白，单位：像素。
@export var panel_content_padding: float = 56
## 面板高度上限，按**屏幕可视高度的比例**计。按钮再多也不会顶出屏幕。
@export var panel_max_height_ratio: float = 0.8
## 面板相对**屏幕正中**的偏移，单位：像素；默认居中。
@export var panel_center_offset: Vector2 = Vector2.ZERO

@export_group("按钮外观")
## 按钮三态贴图。**沿用主界面的 `menu_button_*`**（同一组 PNG）。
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
@export var button_text_color: Color = Color(0.929412, 0.901961, 0.839216, 1.0)
## 按钮之间的垂直间距，单位：像素。
@export var button_separation: int = 28

@export_group("按钮列表")
## 菜单里的按钮，自上而下排列；增删条目即可增删按钮，不需要改脚本。
@export var buttons: Array[MenuButtonDefinition] = []
