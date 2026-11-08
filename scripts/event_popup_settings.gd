extends Resource
class_name EventPopupSettings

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
