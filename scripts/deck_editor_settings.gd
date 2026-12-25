extends Resource
class_name DeckEditorSettings

@export var role_select_scene_path: String = "res://scenes/RoleSelect.tscn"
@export var card_scene: PackedScene
@export var cards: Array[CardDefinition] = []
@export var panel_texture: Texture2D
@export var selection_mark_texture: Texture2D
@export var scroll_track_texture: Texture2D
@export var scroll_thumb_normal_texture: Texture2D
@export var scroll_thumb_hover_texture: Texture2D
@export var scroll_thumb_pressed_texture: Texture2D

@export_group("特殊名词介绍框")
## 卡面里用到的特殊名词 → 解释。鼠标在卡上停留后，右侧会**一个名词一个圆角矩形**列出来（决策 #139）。
@export var term_glossary: Dictionary[String, String] = {}
## 悬停多久后才出现介绍框（秒）。
@export var term_panel_show_delay: float = 0.3
## 介绍框与卡牌右边缘的水平间距、竖排时两块之间的间距。
@export var term_panel_offset: float = 10.0
@export var term_panel_gap: float = 6.0
## 每块介绍框的宽度（高度按内容自适应）。
@export var term_panel_width: float = 240.0
## 不透明圆角矩形的外观。
@export var term_panel_color: Color = Color(0.16, 0.15, 0.13, 0.96)
@export var term_panel_border_color: Color = Color(0.72, 0.64, 0.5, 1)
@export var term_panel_corner_radius: int = 12
@export var term_name_font_size: int = 22
@export var term_desc_font_size: int = 15
@export var term_panel_text_color: Color = Color(0.94, 0.9, 0.82, 1)

@export_group("布局")
@export var panel_rect: Rect2 = Rect2(100, 70, 1460, 900)
@export var viewport_rect: Rect2 = Rect2(32, 72, 1300, 800)
@export var scroll_track_rect: Rect2 = Rect2(1350, 72, 22, 800)
@export var selection_label_rect: Rect2 = Rect2(32, 20, 1300, 38)
@export var confirm_button_rect: Rect2 = Rect2(1620, 750, 220, 100)
@export var cancel_button_rect: Rect2 = Rect2(1620, 870, 220, 100)
## 单卡显示尺寸：卡面 242×372，1.0 倍铺满（5 列总宽 1282 ≤ 1300 视口）。
@export var card_display_size: Vector2 = Vector2(242, 372)
@export var card_scale: float = 1.0
@export var selection_mark_size: Vector2 = Vector2(36, 36)
@export var selection_mark_inset: Vector2 = Vector2(4, 4)
## 每行列数；从 6 减到 5，换单卡明显放大（决策 #288）。
@export var card_columns: int = 5
@export var card_gap: float = 18.0
@export var card_row_gap: float = 18.0
@export var section_header_height: float = 36.0
@export var section_gap: float = 24.0
@export var content_top_padding: float = 8.0
@export var content_bottom_padding: float = 20.0
@export var scroll_wheel_step: float = 72.0
@export var scroll_thumb_minimum_height: float = 72.0
@export var passive_section_text: String = "被动卡（必须选择 1 张）"
## 非被动卡区块标题，`%d` = 当前角色必须选满的**种数**（云岚 10 / 无极 8）。
@export var active_section_text_template: String = "其他卡牌（每种最多选择 1 张，必须选满 %d 种）"
## 预设卡组角色（网瘾少年）：被动卡分区标题。
@export var preset_passive_section_text: String = "选择流派"
## 预设卡组角色（网瘾少年）：主动卡分区标题。
@export var preset_active_section_text: String = "流派卡牌一览"
## 顶部计数文案：被动卡与主动卡各一条，用分隔符拼在一起。
@export var passive_count_template: String = "被动卡：%d / %d"
@export var selection_count_template: String = "非被动卡：%d / %d"
@export var selection_label_separator: String = "　　"
@export var confirm_button_text: String = "确定"
@export var cancel_button_text: String = "取消"
## 被动卡**必须**选的张数（卡组里只有一张被动卡位）。
@export var required_passive_count: int = 1
## 主动卡**必须**选的张数（也是可选的种数上限：每种最多 1 张）。
@export var target_active_card_count: int = 10
## 数量不满足要求时，「确定」按钮的变暗颜色（同时按钮 `disabled`）。
@export var confirm_disabled_modulate: Color = Color(0.5, 0.5, 0.5, 1)

@export_group("文字与按钮")
@export var section_font_size: int = 24
@export var section_text_color: Color = Color("#342B22")
@export var selection_font_size: int = 22
@export var selection_text_color: Color = Color("#342B22")
@export var button_font_size: int = 30
@export var button_text_color: Color = Color("#F7F1E8")
@export var button_normal_color: Color = Color("#514237")
@export var button_hover_color: Color = Color("#765A3F")
@export var button_pressed_color: Color = Color("#3E3027")
@export var button_border_color: Color = Color("#C7AE80")
@export var button_corner_radius: int = 18
@export var button_border_width: int = 2
