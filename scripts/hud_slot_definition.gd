extends Resource
class_name HudSlotDefinition

## 战斗 HUD 里的一个元素（按钮 / 牌堆图标 / 圆圈）的定义：**三态贴图 + 位置尺寸 + 文字**。
##
## 贴图是纯色块、不带字，文字全由 `Label` 渲染（与主界面 / ESC 菜单同一套做法）。
## 全部数值放在 `data/in_game_settings.tres`，脚本里不写死（不变量 2）。
## 现在 HUD 元素**只负责显示**：除了 `opens_esc_menu` 复用已有的 ESC 菜单，
## 其余都还没有接任何战斗逻辑（见 05_ui_hud.md 的「战斗场景约定」）。

## 元素标识，同时用作节点名（见 08_naming.md）。
@export var slot_id: String = ""

## 所属的 HUD 容器名：`HUDTopLeft` / `HUDTopRight` / `CardPiles` / `HandArea`。
## 容器只负责组织层级，**坐标仍是设计空间 1920×1080 的绝对值**。
@export var group: String = "HUDTopRight"

@export_group("贴图")
## 元素普通态贴图；悬停 / 按下由 `SmartButton` 程序化表态。
@export var texture_normal: Texture2D

@export_group("位置与尺寸")
@export var position: Vector2 = Vector2.ZERO
@export var size: Vector2 = Vector2(64, 64)

@export_group("文字")
## 元素**内部**的文字（按钮文字、牌堆张数、能量数值）。相对元素左上角。
@export var label_text: String = ""
@export var label_rect: Rect2 = Rect2(0, 0, 0, 0)
@export var label_font_size: int = 24
@export var label_color: Color = Color("#E9E1D2")
## 元素**下方**的短标签（如「抽牌」「卡组」）。相对元素左上角，可以落到元素矩形之外。
@export var caption_text: String = ""
@export var caption_rect: Rect2 = Rect2(0, 0, 0, 0)
@export var caption_font_size: int = 18
@export var caption_color: Color = Color("#2F2B26")
## 计数 / 短标签的描边；为 0 时不加描边（旧配置保持原样）。
@export var caption_outline_color: Color = Color(0, 0, 0, 0)
@export var caption_outline_size: int = 0

@export_group("状态")
## 占位阶段用来表示"还不能用"（例如秘技未满足条件）：变暗且不吃点击。
@export var dimmed: bool = false
## 点击时打开已有的 ESC 菜单（设置按钮复用，不新造暂停系统）。
@export var opens_esc_menu: bool = false


## 贴图从**当前角色**身上取（按角色统一的图案，见 [`14_roles.md`]）。
## 设成非 `NONE` 时，按钮的贴图改用角色的对应图案；**角色没有图案或还没有传入角色**时
## 回落到本定义的 `texture_normal`（占位圆圈）。角色图案是**单态**的，
## 悬停 / 按下的反馈由 `InGameSettings.hud_icon_hover_modulate` / `_pressed_modulate` 的明暗变化表现。
enum RoleIcon { NONE, ULTIMATE, ENERGY, SECONDARY_ENERGY }

## 该 HUD 元素显示哪个角色图案。默认 `NONE` = 用本定义的贴图。
@export var role_icon: RoleIcon = RoleIcon.NONE
