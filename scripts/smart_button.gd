extends TextureButton
class_name SmartButton

## **单贴图按钮**：按钮只给一张 `texture_normal`，悬停 / 按下 / 禁用三种反馈全部由本组件
## 用缩放、位置偏移与 `self_modulate` 的明暗补间实现。
##
## 为什么不再用三态贴图：每张交互贴图都要画三份，而且三份的 alpha 必须完全一致才能共用
## 同一张命中掩码（见 11_assets.md）。改由脚本表态以后，美术只维护普通态一张。
##
## **只动 `self_modulate`，不动 `modulate`**：外部代码会用 `modulate` 表示「禁用 /
## 负担不起 / 弃牌阶段压暗」（例如局内 `_refresh_icon_modulate()`），两种效果要能叠加，
## 所以本组件把 `modulate` 完整留给外部。
##
## 用法：`var button := SmartButton.new()`，只赋 `texture_normal` 即可；`ignore_texture_size`、
## `stretch_mode`、位置 / 尺寸、文字标签、信号连接都按原来的方式设置。

@export_group("悬停与按下")
## 悬停时相对基准尺寸的缩放倍数。
@export var hover_scale: float = 1.04
## 按下时相对基准尺寸的缩放倍数。
@export var pressed_scale: float = 0.96
## 按下时相对基准位置的下移量（像素）。按钮在容器里时自动跳过（位置由容器排版）。
@export var press_offset: Vector2 = Vector2(0, 2)
## 是否应用按下时的位置偏移；容器里的按钮无论如何都不应用。
@export var apply_press_offset: bool = true
## 悬停时的亮度倍数（> 1 提亮）。
@export var hover_brightness: float = 1.12
## 按下时的亮度倍数（< 1 压暗）。
@export var pressed_brightness: float = 0.88

@export_group("禁用")
## 禁用时把 RGB 压到这个系数（越小越暗、越像灰掉）。
@export var disabled_saturation: float = 0.35
## 禁用时的不透明度。
@export var disabled_alpha: float = 0.55

@export_group("过渡时长")
## 悬停 / 禁用切换的补间时长（秒）。
@export var hover_duration: float = 0.10
## 按下 / 松开切换的补间时长（秒）。
@export var press_duration: float = 0.08

## 基准缩放：所有缩放反馈都相对它计算，`_ready` 时记录一次。
var _base_scale: Vector2 = Vector2.ONE
## 基准位置：按下偏移相对它计算，`_ready` 时记录一次。
var _base_position: Vector2 = Vector2.ZERO
## 鼠标是否停在按钮上。
var _hovered: bool = false
## 左键是否按在按钮上。与 `_hovered` 分开记录：按住移出再移入不会把状态弄丢。
var _press_active: bool = false
## 上一次同步到的 `disabled`。`disabled` 没有变更信号，只能每帧比对一次。
var _last_disabled: bool = false
## 父节点是 `Container` 时，位置由容器排版决定，不能做位置补间 / 偏移。
var _in_container: bool = false
## 当前正在播放的状态补间；切换状态时先 kill 掉旧的，避免多条补间互相拉扯。
var _state_tween: Tween


func _ready() -> void:
	_base_scale = scale
	_base_position = position
	_in_container = get_parent() is Container
	_last_disabled = disabled
	_update_pivot()
	# 尺寸可能由容器在排版后改定：pivot 必须跟着尺寸走，缩放才是从中心放大。
	resized.connect(_update_pivot)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	_apply_state(true)


## `disabled` 在 Godot 里没有变更信号：每帧比对一次，外部随时改都能同步到外观。
## 每帧只是常数级比较，26 个按钮的开销可以忽略。
func _process(_delta: float) -> void:
	if _last_disabled == disabled:
		return
	_last_disabled = disabled
	if disabled:
		# 禁用时立刻丢掉悬停 / 按住状态，避免重新启用后卡在「按下」的姿态。
		_hovered = false
		_press_active = false
	else:
		# 重新可用时按鼠标真实位置同步：鼠标一直停在按钮上就应该是悬停态。
		_hovered = is_hovered()
	_apply_state()


## 按当前状态（禁用 > 按下 > 悬停 > 普通）求出目标外观并补间过去。
## `immediate` 为真时不补间，直接落到目标值（初始化用）。
func _apply_state(immediate: bool = false) -> void:
	var target_scale := _base_scale
	var target_position := _base_position
	var target_tint := Color.WHITE
	var duration := hover_duration
	if disabled:
		# 外部业务代码已经用 `modulate` 表示禁用 / 买不起时（例如 role_select 的
		# 开始战斗按钮、in_game 的 disabled_modulate），SmartButton 不再重复压 RGB，
		# 只补一层透明度；外部 modulate 仍是白色（没人压过）时才由组件自己压暗。
		if _external_modulate_dimmed():
			target_tint = Color(1.0, 1.0, 1.0, disabled_alpha)
		else:
			target_tint = Color(disabled_saturation, disabled_saturation,
				disabled_saturation, disabled_alpha)
	elif _press_active:
		target_scale = _base_scale * pressed_scale
		if apply_press_offset and not _in_container:
			target_position += press_offset
		target_tint = Color(pressed_brightness, pressed_brightness,
			pressed_brightness, 1.0)
		duration = press_duration
	elif _hovered:
		target_scale = _base_scale * hover_scale
		target_tint = Color(hover_brightness, hover_brightness,
			hover_brightness, 1.0)
	if _state_tween != null and _state_tween.is_valid():
		_state_tween.kill()
	if immediate:
		scale = target_scale
		if not _in_container:
			position = target_position
		self_modulate = target_tint
		return
	_state_tween = create_tween().set_parallel(true)
	_state_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_state_tween.tween_property(self, "scale", target_scale, duration)
	if not _in_container:
		_state_tween.tween_property(self, "position", target_position, duration)
	_state_tween.tween_property(self, "self_modulate", target_tint, duration)


## 外部是否已经用 `modulate` 压过（逐分量与白色比较，容忍浮点误差）。
## 压过时禁用外观只补透明度，避免「压两遍」把按钮弄得过暗。
func _external_modulate_dimmed() -> bool:
	return not (is_equal_approx(modulate.r, 1.0) and is_equal_approx(modulate.g, 1.0)
		and is_equal_approx(modulate.b, 1.0) and is_equal_approx(modulate.a, 1.0))


## 外部改过按钮的基准位置 / 尺寸（例如把两半拼成整鱼）后调用：重新记录基准并刷新 pivot。
## 不调用的话，下一次悬停补间会把按钮拉回创建时的旧位置。
func reset_base_layout() -> void:
	_base_scale = scale
	_base_position = position
	_update_pivot()


## 以控件中心为缩放原点；尺寸变化后重新计算。
func _update_pivot() -> void:
	pivot_offset = size / 2.0


func _on_mouse_entered() -> void:
	if disabled:
		return
	_hovered = true
	_apply_state()


func _on_mouse_exited() -> void:
	_hovered = false
	_apply_state()


func _on_button_down() -> void:
	if disabled:
		return
	_press_active = true
	_apply_state()


func _on_button_up() -> void:
	_press_active = false
	_apply_state()