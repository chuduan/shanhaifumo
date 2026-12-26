class_name ShieldFxSettings
extends Resource
## 护盾特效的全局配置：开关、各角色/敌人对应的护盾样式、尺寸与位置。
##
## 约定：
## - 样式只决定"用哪套护盾素材"，不写战斗数值；
## - 角色映射按 `role_id` 走，一念（武僧）额外按神/魔形态换色；
## - 所有可调参数在 `data/shield_fx_settings.tres`，脚本不写死观感数值。

@export_group("总开关")
## 关闭后整条护盾特效链路隐藏并清空已有节点。
@export var enabled: bool = true

@export_group("样式映射")
## 角色 id -> 样式名：qi_barrier / bagua / cube / white / gold / purple。
@export var role_styles: Dictionary = {}
## 武僧形态 id（default / god / demon）-> 样式名。
@export var yinian_form_styles: Dictionary = {
	"default": "white",
	"god": "gold",
	"demon": "purple",
}
## 所有普通敌人的护盾样式。
@export var enemy_style: String = "white"
## 找不到映射时回退的样式。
@export var fallback_style: String = "white"

@export_group("气流屏障")
## 云岚气流屏障改用亮色气贴图：原墨色在浅色战斗底上偏暗、偏淡。
@export var qi_barrier_use_light: bool = true

@export_group("尺寸与位置")
## 罩体（白色 / 金色 / 紫色）宽度相对单位显示高度的比例。
@export_range(0.1, 2.0) var shell_width_ratio: float = 0.68
## 前方三套护盾（气流 / 八卦 / 立方体）的高度相对单位显示高度的比例。
@export_range(0.1, 2.0) var front_height_ratio: float = 0.92
## 前方三套护盾的挂点偏移（相对单位显示高度）：右侧身前。
@export var front_offset_ratio: Vector2 = Vector2(0.34, -0.40)
## 立方体单块边长相对护盾高度的比例。
@export_range(0.01, 0.5) var cube_size_ratio: float = 0.082
## 收盾淡出时长（秒）。
@export_range(0.0, 1.0) var fade_time: float = 0.26
## 深色背景时是否换用亮色素材。
@export var use_light: bool = false

@export_group("护盾场景")
@export var white_scene: PackedScene
@export var gold_scene: PackedScene
@export var purple_scene: PackedScene
@export var qi_barrier_scene: PackedScene
@export var bagua_scene: PackedScene
@export var cube_scene: PackedScene


## 按样式名取场景；未知样式返回 null。
func scene_for_style(style: String) -> PackedScene:
	match style:
		"white":
			return white_scene
		"gold":
			return gold_scene
		"purple":
			return purple_scene
		"qi_barrier":
			return qi_barrier_scene
		"bagua":
			return bagua_scene
		"cube":
			return cube_scene
	return null


## 按角色与当前形态取样式名。
func style_for(role_id: String, form_id: String = "default") -> String:
	if role_id == "yinian":
		return String(yinian_form_styles.get(form_id,
			yinian_form_styles.get("default", fallback_style)))
	return String(role_styles.get(role_id, fallback_style))
