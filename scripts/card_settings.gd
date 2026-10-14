extends Resource
class_name CardSettings

## **卡面**（一张卡的图像）的布局与外观：外框、插画区、名称与描述文字。
## 仅供项目配置 / Inspector 调整，不提供游戏内玩家设置。
##
## 坐标口径：**卡面左上角为原点**（见 05_ui_hud.md 的「卡面约定」），位置一律指节点的左上角。
## 全部数值都在这里，脚本里不写死。
##
## **外框按角色统一**：外框贴图由角色提供（`RoleDefinition.card_frame_texture`），
## 暂时所有角色都用 `default_frame_texture` 这一张。

@export_group("卡面尺寸")
## 卡面尺寸。**每个角色的外框贴图必须正好是这个尺寸**（画布尺寸 = 显示尺寸，见 05_ui_hud.md）。
@export var card_size: Vector2 = Vector2(220, 320)

@export_group("外框")
## 共用外框：角色没有自己的外框（`RoleDefinition.card_frame_texture` 为空）时用它。
## 它包含**宣纸底 + 外框线 + 插画框线**三样，插画贴图填在插画框线的内侧。
@export var default_frame_texture: Texture2D

@export_group("名称")
## 名称区（卡面内坐标）。文字在其中横向与纵向都居中。
@export var title_rect: Rect2 = Rect2(4, 0, 212, 34)
## 名称字号。
@export var title_font_size: int = 24
## 名称文字色。默认墨色，画在宣纸底的卡面上。
@export var title_color: Color = Color("#2F2B26")

@export_group("插画")
## 插画框（**含框线**）在卡面内的位置与尺寸。框线画在外框贴图上。
@export var illustration_frame_rect: Rect2 = Rect2(8, 34, 204, 127)
## 插画框的线宽。插画贴图的位置与尺寸 = 插画框**内缩这条线**，由 `get_illustration_rect()` 算出。
@export var illustration_border_width: int = 4
## 插画占位纯色块：卡还没有插画（`CardDefinition.illustration_texture` 为空）时用它。
@export var illustration_placeholder_texture: Texture2D

@export_group("描述")
## 描述区（卡面内坐标）。文字自动换行、从顶部开始排。
@export var description_rect: Rect2 = Rect2(12, 168, 196, 140)
## 描述字号。
@export var description_font_size: int = 16
## 描述文字色。默认墨色。
@export var description_color: Color = Color("#2F2B26")
## 描述文字的水平对齐。默认居中；换成左对齐只改这一项。
@export var description_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER


## 插画贴图的位置与尺寸：插画框内缩框线宽。**换插画贴图必须按这个尺寸出图**。
func get_illustration_rect() -> Rect2:
	var inset := float(illustration_border_width)
	return Rect2(illustration_frame_rect.position + Vector2(inset, inset),
		illustration_frame_rect.size - Vector2(inset * 2.0, inset * 2.0))
