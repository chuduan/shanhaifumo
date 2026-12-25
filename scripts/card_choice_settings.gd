extends Resource
class_name CardChoiceSettings

## 选卡覆盖层配置：文案、遮罩、卡牌排布、选中高亮与确认按钮。
## 数值集中在 data/card_choice_settings.tres，界面脚本不写死。

@export_group("文案")
@export var xianshi_title: String = "现世本我：选择一张弃掉"
@export var play_choice_title: String = "选择一张牌打出"
@export var confirm_text: String = "确认"
@export var confirm_tooltip_text: String = "确认选择"

@export_group("遮罩")
@export var dim_color: Color = Color(0.0, 0.0, 0.0, 0.72)

@export_group("标题")
@export var title_rect: Rect2 = Rect2(360, 70, 1200, 80)
@export var title_font_size: int = 40
@export var title_color: Color = Color(0.96, 0.93, 0.84, 1.0)
@export var title_outline_color: Color = Color(0.06, 0.05, 0.04, 0.95)
@export var title_outline_size: int = 6

@export_group("卡牌")
## 未选中时的基础缩放；选中后再乘 selected_scale。
@export var card_scale: float = 1.15
@export var card_gap: float = 64.0
@export var hover_scale: float = 1.03
@export var selected_scale: float = 1.08
@export var selected_padding: float = 8.0
@export var selected_border_width: int = 4
@export var selected_border_color: Color = Color(0.92, 0.75, 0.40, 1.0)
@export var selected_border_radius: int = 8
@export_range(0.01, 0.5, 0.01) var scale_tween_duration: float = 0.10

@export_group("确认")
@export var confirm_rect: Rect2 = Rect2(810, 780, 300, 84)
@export var confirm_button_texture: Texture2D
@export var confirm_font_size: int = 32
@export var confirm_font_color: Color = Color(0.2, 0.14, 0.09, 1.0)
@export var confirm_outline_color: Color = Color(0.06, 0.05, 0.04, 0.95)
@export var confirm_outline_size: int = 0
