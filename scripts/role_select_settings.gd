extends Resource
class_name RoleSelectSettings

## 角色选择界面：全部贴图、秘技按钮的明暗参数、布局坐标与角色列表。
## 仅供项目配置/Inspector 调整，不提供游戏内玩家设置。
##
## 坐标口径与其他界面一致：**设计分辨率 1920×1080 的左上角为原点**（见 05_ui_hud.md），
## 位置一律指节点的左上角。全部数值都在这里，脚本里不写死。

@export_group("按钮贴图：返回")
## 返回按钮普通态贴图（单贴图 SmartButton）。
@export var back_texture_normal: Texture2D

@export_group("按钮贴图：切换角色")
## 上一个角色按钮普通态贴图（左箭头，单贴图 SmartButton）。
@export var prev_texture_normal: Texture2D
## 下一个角色按钮普通态贴图（右箭头，单贴图 SmartButton）。
@export var next_texture_normal: Texture2D

@export_group("按钮贴图：卡组编辑")
## 卡组编辑按钮普通态贴图（新美术，图上自带「卡组编辑」文字，画布 = 按钮尺寸；单贴图 SmartButton）。
@export var deck_edit_texture_normal: Texture2D

@export_group("按钮贴图：开始战斗")
## 开始战斗按钮普通态贴图（新美术，图上自带「开始战斗」文字，画布 = 按钮尺寸；单贴图 SmartButton）。
## 这是局外流程「角色选择界面 → 局内界面」的确认入口。
@export var start_battle_texture_normal: Texture2D

@export_group("面板与方框贴图")
## 角色描述面板底（统一贴图背景，内部文字可变）。
@export var description_panel_texture: Texture2D
## 下方角色方框的外框（内部透明，用于承载剪影）。
@export var role_slot_frame_texture: Texture2D
## 描述面板里的**污染值司南**（司南圆盘 + 缓慢旋转的司南柄，决策 #308）。
## 污染值相当于传统游戏的生命值，但方向相反：**满值即失败**（见 03_rules.md）。
@export var pollution_sinan_settings: SinanCompassSettings
## 角色没有海报时的兜底背景，避免整屏空白。
@export var poster_fallback_texture: Texture2D

@export_group("秘技按钮")
## 秘技按钮的图案取自**当前角色**的 `ultimate_texture`，按钮自身不用三态贴图，
## 交互一律靠这三种 `modulate` 做明暗变化（1 为原色，大于 1 变亮，小于 1 变暗）。
@export var ultimate_normal_modulate: Color = Color.WHITE
@export var ultimate_hover_modulate: Color = Color(1.7, 1.7, 1.7, 1.0)
@export var ultimate_pressed_modulate: Color = Color(0.6, 0.6, 0.6, 1.0)
## 秘技因为「尚未确认路线被动卡」而禁用时的着色。
@export var ultimate_disabled_modulate: Color = Color(0.5, 0.5, 0.5, 1.0)
## 尚未确认路线被动卡时秘技按钮的提示。
@export var ultimate_passive_required_tooltip_text: String = "请先在卡组编辑中选择并确定被动卡"
## 秘技按钮的圆形底衬贴图（角色没有秘技图案时也能看见按钮）。
@export var ultimate_backdrop_texture: Texture2D

@export_group("秘技选择框")
## 秘技选择面板的最小尺寸；增加选项时按图标网格尺寸扩展。
@export var ultimate_chooser_minimum_size: Vector2 = Vector2(220, 132)
## 选择框距离秘技按钮的间隔。
@export var ultimate_chooser_button_gap: float = 12.0
## 图标网格列数与图标尺寸。
@export var ultimate_chooser_columns: int = 3
@export var ultimate_chooser_icon_size: Vector2 = Vector2(80, 80)
## 图标间距与选择框内边距。
@export var ultimate_chooser_icon_gap: float = 12.0
@export var ultimate_chooser_padding: Vector2 = Vector2(18, 18)
## 选择框与已选图标的颜色。
@export var ultimate_chooser_background_color: Color = Color(0.925, 0.898, 0.831, 0.98)
@export var ultimate_chooser_border_color: Color = Color(0.184, 0.169, 0.149, 1.0)
@export var ultimate_chooser_border_width: int = 2
@export var ultimate_chooser_corner_radius: int = 18
@export var ultimate_chooser_selected_modulate: Color = Color(1.2, 0.92, 0.62, 1.0)

@export_group("秘技介绍框")
## 悬浮秘技图标时显示的介绍框尺寸与相对选择框的间隔。
@export var ultimate_description_panel_size: Vector2 = Vector2(440, 280)
@export var ultimate_description_gap: float = 12.0
@export var ultimate_description_padding: Vector2 = Vector2(18, 16)
@export var ultimate_description_background_color: Color = Color(0.925, 0.898, 0.831, 0.98)
@export var ultimate_description_border_color: Color = Color(0.184, 0.169, 0.149, 1.0)
@export var ultimate_description_border_width: int = 2
@export var ultimate_description_corner_radius: int = 18
@export var ultimate_description_title_font_size: int = 28
@export var ultimate_description_body_font_size: int = 19
@export var ultimate_description_text_color: Color = Color(0.184, 0.169, 0.149, 1.0)
@export var ultimate_description_title_height: float = 42.0
@export var ultimate_description_effect_height: float = 126.0
@export var ultimate_description_section_gap: float = 8.0


## 秘技按钮在给定交互状态下应使用的着色。
## 抽成方法是为了让「明暗变化」这条规则能被无窗口测试直接断言，不必依赖真实的鼠标悬停。
func ultimate_color(pressed: bool, hovered: bool) -> Color:
	if pressed:
		return ultimate_pressed_modulate
	if hovered:
		return ultimate_hover_modulate
	return ultimate_normal_modulate

@export_group("布局：按钮与面板")
## 返回按钮左上角坐标。
@export var back_button_position: Vector2 = Vector2(50, 35)
## 返回按钮尺寸。
@export var back_button_size: Vector2 = Vector2(120, 80)
## 上一个角色按钮左上角坐标。
@export var prev_button_position: Vector2 = Vector2(118, 785)
## 上一个角色按钮尺寸。
@export var prev_button_size: Vector2 = Vector2(180, 170)
## 下一个角色按钮左上角坐标。右边缘与上方「卡组编辑 / 秘技」按钮对齐（都落在 x=1840）。
@export var next_button_position: Vector2 = Vector2(1660, 785)
## 下一个角色按钮尺寸。
@export var next_button_size: Vector2 = Vector2(180, 170)
## 卡组编辑按钮左上角坐标。
@export var deck_edit_button_position: Vector2 = Vector2(1660, 152)
## 卡组编辑按钮尺寸（新美术 440×657 等比缩到 180×269）。
@export var deck_edit_button_size: Vector2 = Vector2(180, 269)
## 开始战斗按钮左上角坐标（在卡组编辑按钮下方）；水平中心与卡组编辑对齐（都落在 x=1750）。
@export var start_battle_button_position: Vector2 = Vector2(1630, 445)
## 开始战斗按钮尺寸（新美术 679×303 等比缩到 240×107，横向匾额）。
@export var start_battle_button_size: Vector2 = Vector2(240, 107)
## 秘技按钮**相对描述面板左上角**的偏移（与 PollutionIcon 等同一口径）。
## 秘技缩小后移到面板的右上角，因此它是面板的子节点、坐标随面板走。
@export var ultimate_button_offset: Vector2 = Vector2(475, 24)
## 秘技按钮尺寸。贴图是圆形，宽高必须相等，否则会被拉成椭圆。
@export var ultimate_button_size: Vector2 = Vector2(112, 112)
## 角色描述面板左上角坐标。
@export var description_panel_position: Vector2 = Vector2(989, 145)
## 角色描述面板的基础尺寸；文字较多时高度会自动增加。
@export var description_panel_size: Vector2 = Vector2(611, 484)
## 简介 / 题记 / 描述 / 能力四段文字之间的垂直间距。
@export var description_text_gap: float = 8.0
## 最后一段文字底部到面板底边的留白。
@export var description_panel_bottom_padding: float = 24.0
## 简介框底边与下方角色方框顶边的最小间隔；空间不足时优先向上扩展。
@export var description_panel_slot_gap: float = 12.0
## 简介框向上扩展时允许到达的最小 y 坐标，避免盖住顶部按钮。
@export var description_panel_min_top: float = 16.0

@export_group("布局：下方角色方框")
## 每个角色方框的尺寸（三个相同）。
@export var slot_size: Vector2 = Vector2(286, 340)
## 三个方框左上角坐标，顺序固定为 **上一个角色、目前角色、下一个角色**。
@export var slot_positions: Array[Vector2] = [
	Vector2(437, 700), Vector2(821, 700), Vector2(1209, 700)]
## 未选中方框的不透明度（左右两个）。1 表示不淡化。
@export var slot_unselected_opacity: float = 0.5
## 剪影在方框内的内边距，单位：像素。
@export var slot_silhouette_margin: float = 10.0

@export_group("文案")
## 按钮上的文字，留空则不显示。卡组编辑 / 开始战斗的文字已画在新贴图内，这里留空。
@export var deck_edit_label_text: String = ""
## 秘技按钮**按需求不带文字**（留空即不生成文字节点）；按钮上的图案由当前角色的
## `ultimate_texture` 提供（见 14_roles.md）。
@export var ultimate_label_text: String = ""
@export var start_battle_label_text: String = ""
## 按钮文字的字号与颜色（保留配置；当前三个按钮都不再叠加运行时文字）。
@export var button_label_font_size: int = 28
@export var button_label_color: Color = Color(0.913725, 0.882353, 0.823529, 1.0)
## 描述面板里各段文字的字号。
@export var name_font_size: int = 44
@export var pollution_max_font_size: int = 28
@export var intro_font_size: int = 26
@export var ability_font_size: int = 28
@export var tagline_font_size: int = 24
@export var description_font_size: int = 19
## 描述面板里文字的颜色。
@export var text_color: Color = Color(0.184314, 0.168627, 0.14902, 1.0)
## 各段文字相对**描述面板左上角**的偏移，单位：像素。
## 面板顶部一行从左到右是「名字 → 污染值图标 → 污染值上限 → 秘技按钮」，
## 名字/图标/上限三者的**视觉中心落在同一条水平线上**（约 y=71）；
## CJK 文字的墨迹中心 ≈ 偏移 + 0.71×字号，改字号时这里要跟着调。
@export var name_offset: Vector2 = Vector2(44, 40)
@export var pollution_icon_offset: Vector2 = Vector2(264, 23)
@export var pollution_max_offset: Vector2 = Vector2(380, 51)
## 简介与能力都排在**秘技按钮下方**（秘技底边 y=136），避免文字跑到按钮底下；两者按换行宽度折行。
@export var intro_offset: Vector2 = Vector2(44, 150)
@export var ability_offset: Vector2 = Vector2(44, 392)
@export var tagline_offset: Vector2 = Vector2(44, 196)
@export var description_offset: Vector2 = Vector2(44, 236)
## 污染值图标的尺寸（司南）：放大到 96×96（决策 #308）。
@export var pollution_icon_size: Vector2 = Vector2(96, 96)
## 描述面板里长文本（简介 / 能力）的换行宽度，单位：像素。默认 = 面板宽 611 − 左右各 44。
@export var description_text_wrap_width: float = 523.0

@export_group("跳转目标")
## 返回按钮的目标场景。局外流程规定「角色选择界面 → 地图界面」（见 13_outer_flow.md）。
@export var back_target_scene_path: String = "res://scenes/MapScreen.tscn"
## 卡组编辑按钮的目标场景。卡组编辑界面尚未实现，留空表示点击只输出警告。
@export var deck_edit_target_scene_path: String = ""
## 开始战斗按钮的目标场景：**局内界面**（局外流程第四步，见 13_outer_flow.md）。
@export var start_battle_target_scene_path: String = "res://scenes/InGame.tscn"
## 卡组还没编辑完成时，开始战斗按钮的提示文案。
@export var deck_incomplete_tooltip_text: String = \
	"请先在「卡组编辑」中选好 1 张被动卡与 10 张非被动卡。"

@export_group("禁用按钮与悬浮提示")
## 「开始战斗」点不了时的变暗颜色。三态贴图**没有**禁用态贴图，不自己压暗的话
## 按钮看起来仍然可点（见 [`05_ui_hud.md`]）。
@export var start_battle_disabled_modulate: Color = Color(0.5, 0.5, 0.5, 1.0)
## 悬浮提示的小字：字号、颜色，以及它贴在按钮内部下缘时的留白与高度带（放不下会自动折行）。
@export var button_hint_font_size: int = 18
@export var button_hint_color: Color = Color(0.929412, 0.85098, 0.658824, 1.0)
## 提示带距按钮底边的留白；负值表示放在按钮**外部下方**（开始战斗按钮 107 高，64 高的提示带放到下方才不压字）。
@export var button_hint_bottom_margin: float = -68.0
@export var button_hint_height: float = 64.0
## 悬浮提示的文案：按钮为什么点不了，分情况给**具体**的一句（比 tooltip 更短）。
@export var encounter_unconfigured_hint_text: String = "关卡阶段尚未配置"
@export var role_unconfigured_hint_text: String = "角色配置不完整"
@export var deck_incomplete_hint_text: String = "请选择 1 张被动卡与 10 张卡牌"

@export_group("角色列表")
## 全部可选角色；顺序即切换顺序，切换是**循环**的（首尾相接）。
@export var roles: Array[RoleDefinition] = []
