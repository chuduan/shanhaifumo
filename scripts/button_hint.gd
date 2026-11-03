extends RefCounted
class_name ButtonHint

## 灰色（禁用）按钮的悬浮提示：鼠标悬浮时在按钮**主文字下方**显示一行小字，说明为什么点不了
## （例如「请选择 1 张被动卡与 10 张卡牌」）。
##
## 为什么需要：`TextureButton` / `Button` 禁用时只是变灰，玩家看不出缺的是哪一步；
## `tooltip_text` 要停留一会儿才出现、且贴在鼠标旁，位置和节奏都不如就地一行小字直接。
##
## 两条实现约定：
## - 提示是**按钮的子 `Label`**，贴在按钮内部的下缘（`PRESET_BOTTOM_WIDE` + 底部留白），
##   所以「按钮主文字下方」这件事与按钮尺寸无关，不需要每个按钮单独算坐标。
## - `mouse_filter = IGNORE`——否则这个 `Label` 会吃掉按钮自己的悬停与点击。
##
## 只在**禁用**时显示：可点的按钮不该再叠一层说明。

const HINT_NODE_NAME: String = "Hint"
const HOVERED_META: StringName = &"hint_hovered"

## 给 `button` 挂一个提示标（初始空文本、不显示）。同一按钮只挂一次。
## `bottom_margin` 是提示带距按钮底边的留白，`height` 是提示带高度（放不下会自动折行往上长）。
static func attach(button: BaseButton, font_size: int, color: Color,
		bottom_margin: float, height: float) -> Label:
	var label := Label.new()
	label.name = HINT_NODE_NAME
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -(bottom_margin + height)
	label.offset_bottom = -bottom_margin
	label.text = ""
	label.visible = false
	button.add_child(label)
	button.set_meta(HOVERED_META, false)
	button.mouse_entered.connect(_mark_hovered.bind(button, true))
	button.mouse_exited.connect(_mark_hovered.bind(button, false))
	return label


## 更新提示文案，并按「是否禁用 / 是否悬浮」立刻校准显隐。空文本 = 不提示。
static func set_text(button: BaseButton, text: String) -> void:
	var label := button.get_node_or_null(HINT_NODE_NAME) as Label
	if label == null:
		return
	label.text = text
	update_visibility(button)


## 按按钮当前状态校准显隐：禁用、正被悬浮、且文案非空时才显示。
static func update_visibility(button: BaseButton) -> void:
	var label := button.get_node_or_null(HINT_NODE_NAME) as Label
	if label == null:
		return
	var hovered := bool(button.get_meta(HOVERED_META, false))
	label.visible = button.disabled and hovered and not label.text.is_empty()


static func _mark_hovered(button: BaseButton, hovered: bool) -> void:
	button.set_meta(HOVERED_META, hovered)
	update_visibility(button)
