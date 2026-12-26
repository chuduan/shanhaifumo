extends Resource
class_name CardSettings

## **卡面**（一张卡的图像）的布局与外观：外框、名称与描述文字。
## 仅供项目配置 / Inspector 调整，不提供游戏内玩家设置。
##
## 坐标口径：**卡面左上角为原点**（见 05_ui_hud.md 的「卡面约定」），位置一律指节点的左上角。
## 全部数值都在这里，脚本里不写死。
##
## **外框按角色统一**：外框贴图由角色提供（`RoleDefinition.card_frame_texture`），
## 还没有角色外框时用 `default_frame_texture` 这一张兜底。

@export_group("卡面尺寸")
## 卡面尺寸。**每个角色的外框贴图必须正好是这个尺寸**（画布尺寸 = 显示尺寸，见 05_ui_hud.md）。
## 242×372：宽度取 5 列可放下的 242，高度在 1.1 倍基础上再加 20px，
## 给最长 `description_short`（266px）留出安全区；不走缩小字号的路（决策 #288）。
## 注意：外框贴图必须与这里同尺寸，见 `tools/process_role_form_assets.py` 的 `CARD_SIZE`。
@export var card_size: Vector2 = Vector2(242, 372)

@export_group("外框")
## 共用兜底外框：角色没有自己的外框（`RoleDefinition.card_frame_texture` 为空）时用它。
## 它只含**宣纸底 + 外框线**；卡面**没有插画区**，名称下面是整块描述区。
@export var default_frame_texture: Texture2D

@export_group("名称")
## 名称区（卡面内坐标）。文字在其中横向与纵向都居中；默认框收进外框内沿，不压顶。
@export var title_rect: Rect2 = Rect2(16, 10, 210, 38)
## 按角色覆盖标题框：网瘾卡左上角有耗电圆圈、标题需要让位；无极卡框顶部有日月 / 太极装饰，
## 一念三态卡框顶部中央有“禅 / 佛 / 魔”徽记，标题下移避开（决策 #291）；云岚卡框的标题与描述
## 整体比无极再低 20px，让开顶部云纹横条（决策 #302）。
@export var role_title_rects: Dictionary[String, Rect2] = {
	"wangyinshaonian": Rect2(37, 79, 167, 34),
	"wuji": Rect2(44, 20, 154, 34),
	"yinian": Rect2(44, 32, 154, 34),
	"yunlan": Rect2(44, 40, 154, 34),
}
## 标题过长时允许缩到的最小字号。
@export var title_min_font_size: int = 14
## 名称字号。
@export var title_font_size: int = 24
## 名称文字色。默认墨色，画在宣纸底的卡面上。
@export var title_color: Color = Color("#2F2B26")

@export_group("描述")
## 描述区（卡面内坐标）。文字自动换行、从顶部开始排；默认框留出外框内边距。
@export var description_rect: Rect2 = Rect2(18, 52, 206, 282)
## 按角色覆盖描述区：网瘾卡顶部被耗电徽章与手柄图案占住，文字区整体下移；
## 无极三态卡框有侧边云纹与底部菱形，描述收进内框安全区（决策 #288）；
## 一念三态与云岚卡框同样按装饰内框留出安全区，不缩小字号（决策 #291）；
## 云岚描述区随标题整体下移 20px、底边不动（决策 #302）。
@export var role_description_rects: Dictionary[String, Rect2] = {
	"wangyinshaonian": Rect2(37, 118, 167, 195),
	"wuji": Rect2(24, 54, 194, 266),
	"yinian": Rect2(31, 68, 180, 250),
	"yunlan": Rect2(24, 74, 194, 246),
}
## 按角色覆盖描述字号（深色底、字号小的时候看不清，网瘾卡放大到 18）。
@export var role_description_font_sizes: Dictionary[String, int] = {
	"wangyinshaonian": 18,
}
## 按角色覆盖描述区的垂直对齐（`HorizontalAlignment` 之外的另一维）。
## 默认 0 = 顶部排；网瘾卡给 1 = 居中，避免文字挤在顶部、底下空一大块。
@export var role_description_vertical_alignments: Dictionary[String, int] = {
	"wangyinshaonian": 1,
}
## 文字描边宽度（像素，0 = 不描边）。深色底上的浅色字靠它拉开对比。
@export var text_outline_size: int = 0
## 按角色覆盖文字描边色（名称与描述共用）。
@export var role_text_outline_colors: Dictionary[String, Color] = {
	"wangyinshaonian": Color(0.043137, 0.039216, 0.094118, 1),
	"yinian": Color(0.960784, 0.929412, 0.858824, 0.9),
}
## 按角色覆盖文字描边宽度（像素）；缺省用 text_outline_size。
## 只围绕字形，不是整块底色；无极卡框字压在浅色云纹上、一念魔化卡框压在深紫火焰上时
## 用细浅描边防遮挡、保可读（决策 #287 / #291）。
@export var role_text_outline_sizes: Dictionary[String, int] = {
	"yinian": 3,
}
## 描述字号。
@export var description_font_size: int = 18
## 描述的行距（像素）。负数收紧行距，正数拉开；RichTextLabel 的 `line_separation`。
@export var description_line_spacing: int = -2
## 描述文字色。默认墨色。
@export var description_color: Color = Color("#2F2B26")
## 描述文字的水平对齐。默认居中；换成左对齐只改这一项。
@export var description_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER

@export_group("描述里的特殊名词")
## 这些词在卡面描述里会**加粗**显示（决策 #139）。只放多字词，不要放单个「阴 / 阳」之类的字。
@export var description_bold_terms: PackedStringArray = PackedStringArray()

@export_group("五行大字")
## 五行大字的区域（卡面内坐标），文字在其中居中。**只有无极的卡**有这一层（决策 #112）；
## 卡上没有五行标记时整层不显示。
@export var element_glyph_rect: Rect2 = Rect2(0, 82, 242, 210)
## 五行大字的字号。
## 网瘾卡：左上角圆圈内的耗电数字。
@export var battery_cost_rect: Rect2 = Rect2(11, 13, 50, 53)
@export var battery_cost_font_size: int = 22
@export var battery_cost_color: Color = Color("#2F2B26")
@export var element_glyph_font_size: int = 120
## 五行大字的颜色，**透明度写在颜色里**（默认墨色 alpha 0.15，只做标识、不抢名称与描述）。
@export var element_glyph_color: Color = Color(0.184314, 0.168627, 0.14902, 0.15)

@export_group("按角色：内部底色与文字色")
## 卡面内部的底色层，画在 `Frame` **下面**。key 是 `role_id`；**没有条目的角色不加这一层**
## （云岚 / 无极 / 一念都靠外框贴图自带的宣纸底，行为与以前完全一致）。
## 这一层只做底色，边框与徽章仍由 `Frame` 贴图负责。
@export var role_card_background_colors: Dictionary[String, Color] = {
	"wangyinshaonian": Color(0.078431, 0.062745, 0.156863, 0.96),
}
## 底色层的区域（卡面内坐标）：取边框内缘，留出装饰边。
@export var card_background_rect: Rect2 = Rect2(29, 49, 185, 279)
## 底色层的圆角半径（像素）。
@export var card_background_corner_radius: int = 6
## 底色层的描边颜色（alpha 写在颜色里）。
@export var card_background_border_color: Color = Color(0.294118, 0.235294, 0.560784, 0.55)
## 底色层的描边宽度（像素，0 = 不描边）。
@export var card_background_border_width: int = 1
## 按角色覆盖标题色（深色底的角色要用浅色字）。
@export var role_title_colors: Dictionary[String, Color] = {
	"wangyinshaonian": Color(0.917647, 0.949020, 1, 1),
}
## 按角色覆盖描述色。
@export var role_description_colors: Dictionary[String, Color] = {
	"wangyinshaonian": Color(0.839216, 0.850980, 0.949020, 1),
}
## 按角色覆盖耗电数字色（它画在深蓝圆圈里，默认墨色看不清）。
@export var role_battery_cost_colors: Dictionary[String, Color] = {
	"wangyinshaonian": Color(0.486275, 0.890196, 1, 1),
}