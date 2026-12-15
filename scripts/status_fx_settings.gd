class_name StatusFxSettings
extends Resource
## 状态特效的**全局配置**：总开关、尺寸换算、状态绑定与回血一次性特效。
##
## 约定：
## - 状态是否显示由 `StatusFxBinding.status_id` 决定；没有绑定的状态（例如暂未接入的感电）
##   不会显示任何特效；
## - 缩放按「单位显示高度 / reference_body_height × 倍率」计算，并夹在 min/max 之间；
## - 所有可调数值都在 `data/status_fx_settings.tres`，脚本不写死观感参数。

@export_group("总开关与尺寸")
## 关闭后整条状态特效链路隐藏并清空已有节点。
@export var enabled: bool = true
## 素材基准身高（像素）：特效脚本按 150px 高的角色设计。
@export var reference_body_height: float = 150.0
## 自动换算后允许的最小缩放。
@export var min_scale: float = 0.5
## 自动换算后允许的最大缩放。
@export var max_scale: float = 3.5

@export_group("状态绑定")
## 持续状态绑定列表；状态存在期间常驻循环，状态消失即收起。
@export var bindings: Array[StatusFxBinding] = []

@export_group("回血（一次性）")
## 回血事件时播放的一次性特效脚本。
@export var heal_effect_script: Script
## 回血特效的缩放倍率。
@export_range(0.1, 4.0) var heal_scale_multiplier: float = 1.0
## 回血特效挂点（默认脚底）。
@export var heal_anchor_mode: StatusFxBinding.AnchorMode = StatusFxBinding.AnchorMode.FEET
## 回血特效从播放到释放的时长（秒），应不短于脚本的 `dur`。
@export var heal_duration: float = 1.1


## 按状态 id 取绑定；找不到返回 null。
func binding_for(status_id: String) -> StatusFxBinding:
	for binding in bindings:
		if binding != null and binding.status_id == status_id:
			return binding
	return null