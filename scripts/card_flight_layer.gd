extends Control
class_name CardFlightLayer

## 卡牌跨区域飞行的视觉层：只负责移动幽灵卡面，不占输入、不改牌堆。
## 幽灵和真实手牌是分开的；抽牌完成的回调由 InGame 负责把对应真实手牌显示出来。

var _active: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50


## 播放一张幽灵卡面的飞行。delay 期间先完全隐藏，随后沿位置与缩放补间到目标矩形。
## callback 只在完整结束后触发；card_id 供调用方找到对应真实手牌。
func launch(ghost: CardView, from_global_rect: Rect2, to_global_rect: Rect2,
		duration: float, delay: float, callback: Callable = Callable(),
		card_id: String = "") -> void:
	if ghost == null:
		return
	var base_size := ghost.size
	if base_size.x <= 0.0 or base_size.y <= 0.0:
		base_size = Vector2(220, 320)
	var from_rect := _to_local_rect(from_global_rect)
	var to_rect := _to_local_rect(to_global_rect)
	ghost.position = from_rect.position
	ghost.scale = Vector2(from_rect.size.x / base_size.x, from_rect.size.y / base_size.y)
	ghost.visible = delay <= 0.0
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost)
	var entry := {"ghost": ghost, "tween": null, "callback": callback, "card_id": card_id}
	_active.append(entry)
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
		if not _active.has(entry):
			return
		if not is_instance_valid(ghost) or ghost.get_parent() != self:
			_active.erase(entry)
			return
		ghost.visible = true
	var end_scale := Vector2(to_rect.size.x / base_size.x, to_rect.size.y / base_size.y)
	var tween := ghost.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ghost, "position", to_rect.position, maxf(duration, 0.001)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(ghost, "scale", end_scale, maxf(duration, 0.001)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_callback(_on_flight_finished.bind(entry))
	entry["tween"] = tween


func is_idle() -> bool:
	return _active.is_empty()


func active_count() -> int:
	return _active.size()


## 立即清空所有飞行幽灵（重开战斗 / 退出场景）；不触发回调。
func clear() -> void:
	for entry in _active.duplicate():
		var tween := entry.get("tween") as Tween
		if tween != null and tween.is_valid():
			tween.kill()
		var ghost := entry.get("ghost") as CardView
		if ghost != null and is_instance_valid(ghost):
			ghost.queue_free()
	_active.clear()


func _to_local_rect(global_rect: Rect2) -> Rect2:
	var inverse := get_global_transform().affine_inverse()
	var a := inverse * global_rect.position
	var b := inverse * (global_rect.position + global_rect.size)
	return Rect2(a, b - a).abs()


func _on_flight_finished(entry: Dictionary) -> void:
	_active.erase(entry)
	var ghost := entry.get("ghost") as CardView
	if ghost != null and is_instance_valid(ghost):
		ghost.queue_free()
	var callback := entry.get("callback") as Callable
	if callback.is_valid():
		callback.call(str(entry.get("card_id", "")))
