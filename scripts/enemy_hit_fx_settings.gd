class_name EnemyHitFxSettings
extends Resource
## 小怪受击灵炁特效的**全局配置**：总开关、并发上限、命中点推算、素材、配色与四档表现。
##
## 约定：
## - 素材缺失（`null`）时对应元素**整条跳过**，不伪造路径、也不把占位当完成；
## - `max_groups_per_enemy` 控制同一敌人最多同时存在的「一波」特效，超出的清最旧；
## - 命中点由敌人可见矩形推算，`point_*` 是比例，接口另外接受真实命中坐标与方向。

@export_group("总开关与并发")
## 关闭后整条灵炁特效链路不播放（受击闪白/震动仍由 `EnemyHitFeedback` 负责）。
@export var enabled: bool = true
## 同一敌人最多同时存在的特效组数（需求文档：2 组短暂重叠）。
@export_range(1, 4) var max_groups_per_enemy: int = 2

@export_group("命中点推算")
## 命中点高度：占敌人可见矩形高度的比例（需求：约 45%）。
@export_range(0.0, 1.0) var point_height_ratio: float = 0.45
## 命中点横向偏移：向玩家一侧偏移宽度的比例。
@export_range(0.0, 0.5) var point_side_ratio: float = 0.2
## 随机抖动半径（像素）。
@export var point_jitter: float = 12.0

@export_group("素材")
## 灵炁流带贴图（2 张起，按随机顺序取用）。
@export var ribbon_textures: Array[Texture2D] = []
## 灵炁光丝贴图。
@export var filament_textures: Array[Texture2D] = []
## 灵炁光尘贴图（给 CPUParticles2D 用）。
@export var dust_textures: Array[Texture2D] = []
## 灵炁光珠贴图。
@export var orb_textures: Array[Texture2D] = []
## 青蓝冲击波贴图。
@export var shockwave_texture: Texture2D

@export_group("配色")
@export var ribbon_tint: Color = Color(0.80, 1.0, 0.94, 1.0)
@export var filament_tint: Color = Color(0.95, 0.90, 0.62, 1.0)
@export var dust_tint: Color = Color(0.86, 1.0, 0.95, 1.0)
@export var orb_tint: Color = Color(0.78, 0.96, 1.0, 1.0)
@export var shockwave_tint: Color = Color(0.72, 0.92, 1.0, 1.0)
## 护盾吸收用的冷色调（只换颜色，不放大）。
@export var block_tint: Color = Color(0.82, 0.92, 1.0, 1.0)

@export_group("分档")
@export var normal: EnemyHitFxTier
@export var heavy: EnemyHitFxTier
@export var combo: EnemyHitFxTier
@export var block: EnemyHitFxTier


## 按档位名取配置；未知档位回退普通档。
func tier(tier_name: String) -> EnemyHitFxTier:
	var found: EnemyHitFxTier = null
	match tier_name:
		"heavy":
			found = heavy
		"combo":
			found = combo
		"block":
			found = block
		_:
			found = normal
	if found == null:
		found = EnemyHitFxTier.new()
	return found
