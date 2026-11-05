extends Resource
class_name MapSettings

## 地图界面：卷轴开合与阴阳鱼的参数、关卡按钮外观，以及地图列表。
## 仅供项目配置/Inspector 调整，不提供游戏内玩家设置。

@export_group("卷轴")
## 轴体贴图（左侧亮色轴杆）。宽度即轴杆宽度；左右两侧共用这一张，左侧使用时水平镜像。
@export var scroll_axle_texture: Texture2D
## 桌面贴图（右侧深色纸面）。与轴体横向拼接成一条卷轴，左侧使用时同样水平镜像。
@export var scroll_desk_texture: Texture2D
## 卷轴开合一次的时长，单位：秒。
@export var scroll_slide_duration: float = 0.45

@export_group("阴阳鱼")
## 阴阳鱼是三态贴图（普通/悬停/按下），三张画布尺寸必须相同：几何尺寸统一按普通态贴图计算。
## 颜色已烘焙进 PNG（见 11_assets.md），换美术素材时替换 PNG 即可，不需要改代码或配置。
## 阴鱼普通态贴图。
@export var dark_fish_texture_normal: Texture2D
## 阴鱼悬停态贴图。
@export var dark_fish_texture_hover: Texture2D
## 阴鱼按下态贴图。
@export var dark_fish_texture_pressed: Texture2D
## 阳鱼普通态贴图。
@export var light_fish_texture_normal: Texture2D
## 阳鱼悬停态贴图。
@export var light_fish_texture_hover: Texture2D
## 阳鱼按下态贴图。
@export var light_fish_texture_pressed: Texture2D
## 两条鱼拼成完整阴阳鱼时的整体尺寸，单位：像素。
@export var symbol_size: Vector2 = Vector2(400, 395)
## 阴鱼相对「拼合整体左上角」的位置，单位：像素。
@export var dark_fish_offset_in_symbol: Vector2 = Vector2(112, 0)
## 阳鱼相对「拼合整体左上角」的位置，单位：像素。
## 源图两半面积差 16%、形状不全等，纯平移无法拼合；两张贴图已按「补缝」重做（见 11_assets.md），
## 这两个偏移是把补好缝的两张图拼成完整圆的位置，改动前请先跑 tests/map_screen_smoke.gd。
@export var light_fish_offset_in_symbol: Vector2 = Vector2(0, 0)
## 闭卷时阴阳鱼拼合的中心，默认为屏幕正中心。
@export var symbol_center: Vector2 = Vector2(960, 540)
## 开卷时两条鱼的外沿与屏幕边缘的间距，单位：像素。0 表示外沿正好贴住屏幕边缘。
## 屏幕宽度按 `symbol_center.x × 2` 推定（设计分辨率 1920×1080、中心在正中），与卷轴的绝对定位同一口径。
@export var fish_open_edge_margin: float = 0.0
## 阴阳鱼整体旋转 180° 的时长，单位：秒。
@export var fish_rotation_duration: float = 0.5

@export_group("按钮外观")
## 关卡按钮普通态贴图（正方形画布、圆形图形）。
@export var button_texture_normal: Texture2D
## 关卡按钮悬停态贴图。
@export var button_texture_hover: Texture2D
## 关卡按钮按下态贴图。
@export var button_texture_pressed: Texture2D
## 关卡按钮尺寸，单位：像素。画布是正方形，宽高必须相等，否则圆形会被拉成椭圆。
@export var button_size: Vector2 = Vector2(128, 128)
## 关卡按钮上数字的字号。
@export var number_font_size: int = 40
## 关卡按钮上数字的颜色。
@export var number_text_color: Color = Color.WHITE

@export_group("地图列表")
## 地图界面的全部地图；第一张是首次进入的默认地图（下层先铺上它，开卷时露出的就是它）。
@export var maps: Array[MapDefinition] = []


## 轴体尺寸，单位：像素。未配置贴图时为 0。
func get_axle_size() -> Vector2:
	if scroll_axle_texture == null:
		return Vector2.ZERO
	return scroll_axle_texture.get_size()


## 桌面尺寸，单位：像素。未配置贴图时为 0。
func get_desk_size() -> Vector2:
	if scroll_desk_texture == null:
		return Vector2.ZERO
	return scroll_desk_texture.get_size()


## 单侧卷轴的整体尺寸 = 轴体 + 桌面（横向拼接）。闭卷时左右两条正好拼满 1920 宽的视口。
func get_scroll_size() -> Vector2:
	var axle := get_axle_size()
	var desk := get_desk_size()
	return Vector2(axle.x + desk.x, maxf(axle.y, desk.y))


## 开卷时向外滑动的距离 = 桌面宽度：滑完轴体正好停在屏幕边缘。
func get_scroll_slide_distance() -> float:
	return get_desk_size().x
