class_name PollutionOrbSettings
extends Resource

## 污染值灵核的可调参数（`data/pollution_orb_settings.tres`）。
##
## 所有视觉参数集中在这里：shader uniform、粒子颜色/数量/速度、崩坏时长与
## 尺寸。脚本里不写死颜色与时长，调参只改这份资源。

@export_group("Layout")
## 灵核显示尺寸（正方形）。96 是 1080p 下的可读尺寸；太小会读不出内部结构。
@export var orb_size: Vector2 = Vector2(96, 96)

@export_group("Shader")
## 灵炁流动速度倍率。
@export_range(0.0, 3.0) var flow_speed: float = 1.0
## 外圈光晕强度。GL Compatibility 下没有 2D Glow，靠这层柔光代替 Bloom。
@export_range(0.0, 2.0) var halo_strength: float = 0.55
## 珠子在画布内的半径比例（给外光晕与封印环留边）。
@export_range(0.3, 0.95) var orb_radius: float = 0.78
## 封印金环断成几段。
@export_range(4.0, 24.0) var seal_segments: float = 8.0
## 污染值变化时视觉平滑速度（数值/秒）。
@export_range(1.0, 20.0) var corruption_lerp_speed: float = 5.0

@export_group("Collapse")
## 0→100 那一瞬间的崩坏动画时长（秒）。0 表示不播、立即刷新。
@export_range(0.0, 2.0) var collapse_duration: float = 0.55

@export_group("Colors")
@export var jade_deep: Color = Color(0.05, 0.24, 0.24, 1.0)
@export var jade_mid: Color = Color(0.13, 0.52, 0.46, 1.0)
@export var jade_light: Color = Color(0.45, 0.86, 0.74, 1.0)
@export var jade_hi: Color = Color(0.82, 1.0, 0.94, 1.0)
@export var core_color: Color = Color(1.0, 0.97, 0.86, 1.0)
@export var cor_dark: Color = Color(0.10, 0.03, 0.14, 1.0)
@export var cor_mid: Color = Color(0.34, 0.06, 0.30, 1.0)
@export var cor_hot: Color = Color(0.78, 0.13, 0.36, 1.0)
@export var seal_color: Color = Color(0.93, 0.74, 0.38, 1.0)

@export_group("Particles")
## 四种粒子的贴图（一个柔光圆点，Add 混合即可当火花/尘埃）。
@export var particle_texture: Texture2D
## 青玉灵光粒子：沿边缘缓慢升起。
@export_range(0, 64) var jade_particle_amount: int = 14
@export var jade_particle_color: Color = Color(0.55, 0.95, 0.82, 0.85)
@export_range(0.0, 32.0) var jade_particle_speed: float = 6.0

## 污染尘埃：从球体一侧脱落，污染越高越多。
@export_range(0, 64) var corruption_particle_amount: int = 18
@export var corruption_particle_color: Color = Color(0.70, 0.16, 0.46, 0.9)
@export_range(0.0, 32.0) var corruption_particle_speed: float = 10.0

## 封印金环碎光：沿环缓慢旋转的细小光点。
@export_range(0, 48) var seal_particle_amount: int = 10
@export var seal_particle_color: Color = Color(1.0, 0.84, 0.52, 0.9)
@export_range(0.0, 32.0) var seal_particle_speed: float = 8.0

## 崩坏碎片：0→100 那一下爆开。
@export_range(0, 96) var collapse_particle_amount: int = 32
@export var collapse_particle_color: Color = Color(0.92, 0.24, 0.42, 1.0)
@export_range(0.0, 400.0) var collapse_particle_speed: float = 120.0
@export var collapse_particle_size: float = 3.0
