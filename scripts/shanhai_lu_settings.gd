class_name ShanhaiLuSettings
extends Resource
## 山海录界面的**布局与样式配置**（决策 #269）：背景、书页内容矩形、按钮区域、
## 文字字号 / 颜色、人物 / 妖兽 / 卡牌网格参数。文字内容见 `ShanhaiLuContent`。

@export_group("背景与书页")
## 整屏书桌底图（`山海录.png`，16:9）。
@export var background_texture: Texture2D
## 左页可放内容的矩形（设计空间 1920×1080，已避开书脊与页边装饰）。
@export var left_page_rect: Rect2 = Rect2(410, 262, 505, 590)
## 右页可放内容的矩形。
@export var right_page_rect: Rect2 = Rect2(1000, 262, 505, 590)
## 标题与正文之间的垂直间距。
@export var title_body_gap: float = 12.0

@export_group("按钮")
## 按钮底图（复用 ESC 菜单羊皮纸按钮，单贴图 SmartButton）。
@export var button_texture_normal: Texture2D
## 左侧四个章节按钮的区域（竖排）。
@export var section_button_area: Rect2 = Rect2(30, 290, 280, 430)
@export var section_button_size: Vector2 = Vector2(280, 86)
@export var section_button_gap: float = 14.0
## 下侧三个翻页按钮的区域（横排）。
@export var paging_button_area: Rect2 = Rect2(560, 968, 800, 82)
@export var paging_button_size: Vector2 = Vector2(246, 76)
@export var paging_button_gap: float = 30.0
@export var button_font_size: int = 30
## 羊皮纸底较浅，文字用深墨色。
@export var button_text_color: Color = Color(0.18, 0.16, 0.14, 1.0)
## 按钮禁用（翻到边界 / 已在该章节）时的文字色；底图由 SmartButton 自动置灰。
@export var button_disabled_text_color: Color = Color(0.45, 0.42, 0.38, 1.0)

@export_group("文字样式")
## 书页上的墨色文字。
@export var ink_color: Color = Color(0.17, 0.13, 0.1, 1.0)
## 序章「序」/ 章节标题（人物志 / 妖兽志 / 后记）的字号。
@export var page_title_font_size: int = 46
## 人物页人名、生物详情标题的字号。
@export var character_name_font_size: int = 36
## 关卡页标题的字号。
@export var level_title_font_size: int = 30
## 妖兽目录六关入口按钮的字号。
@export var level_button_font_size: int = 28
## 卡牌一览小标题的字号。
@export var card_list_title_font_size: int = 26
## 正文介绍的字号。
@export var body_font_size: int = 24
## 网格名称 / 说明标签的字号。
@export var caption_font_size: int = 20

@export_group("人物志网格")
@export var character_grid_columns: int = 2
@export var character_cell_size: Vector2 = Vector2(230, 220)
@export var character_grid_gap: Vector2 = Vector2(18, 14)
@export var character_silhouette_size: Vector2 = Vector2(170, 170)
## 人物志标题与田字格之间的间距。
@export var character_grid_top_gap: float = 20.0
## 人物页局内贴图的最大显示尺寸。
@export var character_profile_image_max_size: Vector2 = Vector2(420, 420)
@export var character_profile_image_top_gap: float = 16.0

@export_group("妖兽志")
@export var beast_grid_columns: int = 2
## 每页妖兽格子的行数；超出的生物自动续到下一张妖兽页。
@export var beast_grid_rows: int = 2
@export var beast_cell_size: Vector2 = Vector2(240, 250)
@export var beast_grid_gap: Vector2 = Vector2(16, 14)
@export var beast_thumbnail_size: Vector2 = Vector2(220, 220)
@export var beast_grid_top_gap: float = 20.0
## 妖兽目录页六个关卡入口的行高与间距。
@export var beast_index_row_height: float = 58.0
@export var beast_index_gap: float = 8.0

@export_group("卡牌一览")
## 卡面场景（`scenes/Card.tscn`，根节点为 CardView）。
@export var card_scene: PackedScene
@export var card_columns: int = 2
@export var card_rows: int = 2
## 卡面整体缩放（基准卡面 242×372，0.71 ≈ 172×264；2×2 仍落在书页内，决策 #288）。
@export var card_scale: float = 0.71
## 同角色同名卡牌只显示一张（只影响山海录，不删除数据文件）。
@export var dedupe_cards_by_name: bool = true
@export var card_gap: float = 10.0
@export var card_row_gap: float = 10.0
## 卡牌一览页小标题与卡牌网格之间的间距。
@export var card_grid_top_gap: float = 8.0


## 每一页能放多少张卡牌。
func cards_per_page() -> int:
	return maxi(card_columns * card_rows, 1)


## 每一页能放多少个妖兽格子。
func beasts_per_page() -> int:
	return maxi(beast_grid_columns * beast_grid_rows, 1)