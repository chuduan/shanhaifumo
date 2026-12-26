class_name SinanCompassSettings
extends Resource

## 污染司南（`SinanCompass`）的可调参数（`data/sinan_compass_settings.tres`）。
##
## 颜色、几何比例、贴图与自动转速都集中在这里；脚本里不写死数值。

@export_group("贴图")
## 司南圆盘（外圈 + 中心圆盘；镂空部分在贴图里是透明的，由控件画出白底与黑色扫过区）。
@export var disc_texture: Texture2D
## 司南柄（勺形；转轴在贴图中心）。
@export var handle_texture: Texture2D

@export_group("颜色")
## 圆盘镂空处的底色（白色，决策 #308）。
@export var hollow_color: Color = Color(1, 1, 1, 1)
## 柄扫过区域的颜色（黑色，决策 #308）。
@export var swept_color: Color = Color(0, 0, 0, 1)

@export_group("几何")
## 镂空环的外半径（相对图标半宽）：白底与黑色扫过区都画到这个半径，外圈由圆盘贴图盖住。
@export_range(0.3, 0.95) var hollow_outer_ratio: float = 0.62
## 柄的基准朝向（度）：贴图柄指向右（0°），-90 表示污染 0 时指向正上方。
@export var handle_base_angle_degrees: float = -90.0

@export_group("自动旋转（局外）")
## 角色选择界面等局外位置的缓慢自转速度（度/秒）。
@export_range(0.0, 180.0) var auto_spin_degrees_per_second: float = 18.0
