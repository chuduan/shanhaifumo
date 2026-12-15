class_name StatusFxBinding
extends Resource
## 一条**状态 → 特效**绑定：哪个状态存在时显示哪个特效脚本、挂点在哪、缩放倍率。
##
## 约定：
## - 观感参数默认留在各特效脚本的 `@export` 上；需要按项目微调时写进
##   `parameter_overrides`，由控制器在加入场景树前统一 `set()`，不在控制器里写死；
## - 没有贴图或脚本的绑定由控制器跳过并告警，不伪造路径。

enum AnchorMode {
	## 挂在单位脚底：特效内部以脚底为原点向上绘制（大部分状态特效）。
	FEET,
	## 挂在单位身体中心：适合以自身为方形/圆形区域的居中特效。
	BODY_CENTER,
}

@export_group("绑定")
## 状态表里的 `status_id`（如 `poison` / `bleed` / `burn`）。
@export var status_id: String = ""
## 状态存在期间要实例化的特效脚本（`extends Node2D`）。
@export var effect_script: Script
## 特效节点的锚点：脚底或身体中心。
@export var anchor_mode: AnchorMode = AnchorMode.FEET
## 在按显示高度自动换算的缩放之上再乘的倍率（1.0 = 原样）。
@export_range(0.1, 4.0) var scale_multiplier: float = 1.0

@export_group("参数覆盖")
## 覆盖特效脚本的 `@export` 参数，例如 `{"show_wound": false}`。
@export var parameter_overrides: Dictionary = {}