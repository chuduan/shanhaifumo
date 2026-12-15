extends Node2D
class_name StatusFxNode
## 状态特效节点的公共基类（决策 #272）：统一持有尺寸自适应参数与 `fit_size()`；
## 各具体特效脚本只 `extends StatusFxNode` 并实现自己的表现。

# —— 尺寸自适应 ——
@export var effect_scale: float = 1.0        # 手动整体缩放（1.0 = 基准尺寸）
@export var auto_fit: bool = false           # 自动跟随挂载的父节点尺寸
@export var ref_body_height: float = 150.0   # 基准身高（像素），素材按这个身高做的


func fit_size() -> void:
	var f: float = effect_scale
	if auto_fit:
		var p: Node = get_parent()
		if p != null:
			if "body_height" in p:
				f *= maxf(float(p.body_height) / ref_body_height, 0.05)
			elif "scale" in p:
				f *= maxf(absf(p.scale.x), 0.05)
	scale = Vector2(f, f)