extends Resource
class_name EventPopupSettings

@export_group("悬浮布局（全屏底图 + 底部悬浮）")
## 底图缺失时的兜底底色（不显示"图片待补"字样，避免打断沉浸感）。
@export var overlay_fallback_color: Color = Color("#14110E")
## 底部渐变遮罩的最终不透明度与其起始高度（0=屏幕顶部，1=底部）。
@export var overlay_shade_color: Color = Color(0, 0, 0, 0.68)
@export var overlay_shade_start_ratio: float = 0.40
## 内容区边距（设计空间 1920×1080 下的像素值）。
@export var overlay_side_margin: int = 96
@export var overlay_top_margin: int = 0
@export var overlay_bottom_margin: int = 48
@export var overlay_stack_separation: int = 18
## 字号：标题 / 正文 / 次要说明 / 选项卡片内描述 / 返回按钮。
@export var overlay_title_font_size: int = 44
@export var overlay_body_font_size: int = 26
@export var overlay_small_font_size: int = 20
@export var overlay_option_desc_font_size: int = 18
@export var overlay_back_font_size: int = 20
## 文字颜色（深色底图用浅色字）。
@export var overlay_text_color: Color = Color(0.949, 0.918, 0.847, 1)
@export var overlay_secondary_text_color: Color = Color(0.831, 0.796, 0.741, 1)
@export var overlay_disabled_text_color: Color = Color(0.541, 0.506, 0.455, 1)
@export var overlay_text_shadow_color: Color = Color(0, 0, 0, 0.65)
## 深色半透明卡片：默认 / 悬停 / 按下 / 不可选。
@export var overlay_card_color: Color = Color(0.055, 0.047, 0.039, 0.62)
@export var overlay_card_hover_color: Color = Color(0.094, 0.08, 0.067, 0.74)
@export var overlay_card_pressed_color: Color = Color(0.129, 0.11, 0.09, 0.82)
@export var overlay_card_disabled_color: Color = Color(0.055, 0.047, 0.039, 0.35)
@export var overlay_card_border_color: Color = Color(0.941, 0.902, 0.824, 0.42)
@export var overlay_card_border_hover_color: Color = Color(0.941, 0.902, 0.824, 0.72)
@export var overlay_card_corner_radius: int = 6
## 卡片尺寸：分支页窄、选项页宽、继续按钮最短；4 个以上选项时自动压扁。
@export var overlay_card_width_branch: float = 760.0
@export var overlay_card_width_option: float = 1040.0
@export var overlay_card_width_continue: float = 360.0
@export var overlay_card_height: float = 96.0
@export var overlay_card_height_compact: float = 86.0
@export var overlay_card_spacing: int = 14
@export var overlay_description_width: float = 1150.0

@export_group("旧版中央面板配置（已不再参与渲染，仅保留兼容）")
@export var panel_size: Vector2 = Vector2(1320, 900)
@export var panel_margin: int = 48
@export var image_size: Vector2 = Vector2(1120, 260)
@export var backdrop_color: Color = Color(0.08, 0.07, 0.06, 0.78)
@export var panel_color: Color = Color("#E9E1D2")
@export var panel_border_color: Color = Color("#6E6851")
@export var image_placeholder_color: Color = Color("#D7CDBB")
@export var placeholder_text: String = "图片待补"
@export var preview_notice_text: String = "点击「继续」后，所选效果将立即结算，并按说明在本局或下一场战斗生效。"
@export var text_color: Color = Color("#2F2B26")
@export var secondary_text_color: Color = Color("#6E6851")
@export var disabled_text_color: Color = Color("#8A8174")
@export var heading_font_size: int = 38
@export var body_font_size: int = 26
@export var option_font_size: int = 24
@export var notice_font_size: int = 18
@export var button_normal_color: Color = Color("#D8CBAF")
@export var button_hover_color: Color = Color("#C7B894")
@export var button_pressed_color: Color = Color("#B5A47D")
@export var button_disabled_color: Color = Color("#D4CEC2")
@export var button_border_color: Color = Color("#6E6851")
@export var panel_texture: Texture2D
@export var option_texture_normal: Texture2D
@export var option_texture_hover: Texture2D
@export var option_texture_pressed: Texture2D
@export var option_texture_disabled: Texture2D
@export var continue_texture_normal: Texture2D
@export var continue_texture_hover: Texture2D
@export var continue_texture_pressed: Texture2D
