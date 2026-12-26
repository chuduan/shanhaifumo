extends Resource
class_name InGameSettings

## 战斗场景（局内界面）的布局与表现参数：背景、角色落位、手牌区、HUD、瞄准和提取炁动画。
## 仅供项目配置 / Inspector 调整，不提供游戏内玩家设置。
##
## 坐标口径与其他界面一致：**设计空间 1920×1080 的左上角为原点**（见 05_ui_hud.md），
## 位置一律指节点的左上角；例外会在字段注释里说明（如 `*_foot` 是脚底中心点）。
## 全部数值都在这里，脚本里不写死（不变量 2）。
##
## 战斗规则由 Battle 维护，场景交互与表现由 InGame 维护；可调布局和动画数值集中在此资源。

@export_group("背景")
## 阶段背景。地图与阶段已传入战斗；当前仍用暂定背景，尚未按遭遇切换阶段美术。
@export var background_texture: Texture2D

@export_group("环境切换表现")
## 烛龙「龙息·夏」切换后的泛红画面色。
@export var zhulong_summer_flash_color: Color = Color(0.65, 0.06, 0.02, 0.3)
## 烛龙「瞑目·夜」切换后的骤暗画面色。
@export var zhulong_night_flash_color: Color = Color(0.0, 0.0, 0.0, 0.62)
## 烛龙「龙息·冬」切换后的冰雪画面色。
@export var zhulong_winter_flash_color: Color = Color(0.6, 0.8, 1.0, 0.25)
## 烛龙「睁目·昼」切换后的强光画面色。
@export var zhulong_day_flash_color: Color = Color(1.0, 0.92, 0.68, 0.45)
## 烛龙环境切换色彩淡出的时长，单位：秒。
@export var zhulong_environment_flash_duration: float = 0.24
## 烛龙夜冬环境中的雪花颜色。
@export var zhulong_snow_color: Color = Color(0.9, 0.96, 1.0, 0.78)
## 烛龙夜冬环境中飘落的雪花数量。
@export var zhulong_snowflake_count: int = 42
## 雪花飘落速度范围，单位：像素 / 秒。
@export var zhulong_snowfall_speed_range: Vector2 = Vector2(72, 148)
## 雪花左右飘移幅度，单位：像素 / 秒。
@export var zhulong_snowfall_horizontal_drift: float = 20.0
## 单片雪花的边长，单位：像素。
@export var zhulong_snowflake_size: float = 3.0

@export_group("地面（前景）")
## 战斗地面。人物脚底要落在它上面（见下方落位字段）。
## **每个关卡阶段一张**（`battle_ground_{关卡号}_{阶段号}.png`，7 关 × 5 阶段共 35 张），
## 与阶段背景一一对应；当前仍用暂定贴图。
## 贴图里烘了**站立线**：所有阶段的地面都必须把它画在同一个纵向位置，否则人物会"飘"。
@export var ground_texture: Texture2D
## 地面带在设计空间里的矩形。人物脚底线应落在它的上下边之间。
## 地面**一直铺到屏幕底部**：只铺到站立线会让地面与手牌之间出现一条色带接缝。
@export var ground_rect: Rect2 = Rect2(0, 560, 1920, 520)
## 地面顶部羽化：把羽化后透出背景的高度（设计空间像素，从地面顶边算起）。
## 0 = 关闭。只影响地面**最上面一小条**，接缝处不做一刀切；
## 由 `assets/shaders/ground_feather.gdshader` 实现，35 张阶段地面图都不改。
@export var ground_feather_height: float = 90.0
## 羽化曲线：1 = 线性过渡；数值越大越贴着顶边开始变淡。
@export var ground_feather_curve: float = 1.0
## 最顶边保留的不透明度：0 = 完全透出背景，1 = 不透明（等价于只做很淡的过渡）。
@export_range(0.0, 1.0) var ground_feather_min_alpha: float = 0.0

@export_group("被动卡（屏幕左下角）")
## 被动卡槽：缩略卡的位置与尺寸（设计空间绝对坐标）。落在角色贴图下沿（脚底 y=770）与
## 抽牌堆（y=964）之间的空档里，和抽/弃牌堆同一列——语义上就是「你的牌」。
## 这是**常驻 UI**，矩形不得与中央战场（400–1500 × 180–680）相交。
@export var passive_slot_rect: Rect2 = Rect2(20, 776, 92, 134)
## 缩略卡的缩放：卡面 242×372 乘它正好落在 92×134 槽位内（0.36 → 约 87×134）。
## 不要再往小调：卡名字号 = `CardSettings.title_font_size × 本值`，再小就很难读；
## 这里随卡面放大同步重算，卡面在槽位内水平居中（决策 #288）。
@export_range(0.1, 1.0, 0.01) var passive_card_scale: float = 0.36
## 缩略卡下方的短状态行（层数 / 进度）；文本为空时这一行隐藏。
@export var passive_state_rect: Rect2 = Rect2(16, 914, 100, 28)
## 状态行字号。
@export var passive_state_font_size: int = 16
## 状态行文字颜色。
@export var passive_state_color: Color = Color("#8FE7FF")
## 状态行描边宽度（0 = 不描边）。
@export var passive_state_outline_size: int = 2
## 状态行描边颜色。
@export var passive_state_outline_color: Color = Color(0, 0, 0, 0.7)
## 悬停时弹出的 1:1 卡面位置与尺寸（设计空间绝对坐标；底边 956，不压抽牌堆）。
## 卡面基准放大到 242×372 后上移 52px，底边仍保持 956（决策 #288）。
@export var passive_detail_rect: Rect2 = Rect2(104, 584, 242, 372)
## 悬停提示框的标题（框里只放当前数值，卡面本身已经写了效果描述）。
@export var passive_detail_tip_title: String = "当前状态"

@export_group("玩家（屏幕左侧）")
## 角色局内贴图的暂定值。实际选中的角色有 `ingame_texture` 时优先使用该贴图。
@export var character_texture: Texture2D
## **脚底中心点**（不是左上角）：贴图底边对齐这条线、横向以它为中点。
@export var character_foot: Vector2 = Vector2(250, 770)
## 角色的落位框最大尺寸：贴图按比例缩进它，不会被拉变形。
@export var character_max_size: Vector2 = Vector2(300, 500)
## 能量图标的**暂定值**：角色还没有传入时，能量圆圈显示它。
## 与 `character_texture` 同一套做法——真正的来源是 `RoleDefinition.energy_texture`（见 [`14_roles.md`]）。
@export var character_energy_texture: Texture2D
## 秘技图案的**暂定值**，同上；真正的来源是当前选择的 `UltimateDefinition.ultimate_texture`。
@export var character_ultimate_texture: Texture2D
## 第二种能量图标的**暂定值**，同上；真正的来源是 `RoleDefinition.secondary_energy_texture`
## （只有无极这种「有两种能量」的角色才用得上）。
@export var character_secondary_energy_texture: Texture2D
## 直接打开战斗场景时的默认角色；正常地图流程优先使用角色选择结果。
## 留空且没有角色选择结果时，界面保持纯布局状态。
@export var character_role: RoleDefinition

@export_group("风像残影")
## 风像残影站在角色右侧：与角色贴图右边缘的间距（设计像素）。
@export var clone_shade_gap: float = 28.0
## 残影立绘的落位框最大尺寸（比角色小一圈）。
@export var clone_shade_max_size: Vector2 = Vector2(210, 350)
## 残影立绘自身的色调（半透明虚影；不作用到血条与文字上）。
@export var clone_shade_modulate: Color = Color(0.72, 1.0, 0.94, 0.48)
## 残影血条尺寸（显示在虚影头顶）。
@export var clone_shade_bar_size: Vector2 = Vector2(170, 28)
## 血条与虚影顶部的间距。
@export var clone_shade_bar_gap: float = 30.0
## 残影名称文案（血条上方）。
@export var clone_shade_name: String = "风像残影"
## 残影名称字号。
@export var clone_shade_name_font_size: int = 16

@export_group("敌群（屏幕右侧，支持多个）")
## 敌人的默认占位贴图。敌人行为资源提供正式贴图前，遭遇敌人使用此图。
@export var enemy_texture: Texture2D
## 敌群可占的矩形：脚底线 = 它的底边，横向按数量等分。
## 它整块落在屏幕右半边，且**不把常驻 UI 放进中央战场**（400–1500 × 180–680）。
@export var enemy_area_rect: Rect2 = Rect2(1060, 446, 820, 300)
## 单个敌人的落位框最大尺寸（**前排**；后排按 `enemy_depth_scale` 缩小）。
## 2026-12-26：整体放大 20%（220×330 → 264×396）。
@export var enemy_max_size: Vector2 = Vector2(264, 396)
## 相邻两个敌人之间的横向间距。数量多时列宽自动压缩，间距保持这个值。
@export var enemy_spacing: float = 16.0
## 后排相对前排的缩小比例（1.0 = 不缩小）。
@export var enemy_depth_scale: float = 0.86
## 后排相对前排的脚底上移像素：越往后越靠画面上方，形成纵深错位。
@export var enemy_depth_rise: float = 46.0
## 只有两只敌人时，左侧（index 0）敌人额外上移的像素：
## 让它的名称 / 血条 / 状态图标底部（脚底 + 86）停在手牌区顶边 770 之上。
@export var enemy_two_left_rise: float = 70.0
## 直接打开战斗场景时的占位敌人数量；地图遭遇使用关卡配置的阵容。
@export var enemy_default_count: int = 3

@export_group("敌人血条")
## 敌人血条尺寸；宽度会按敌人显示宽度收窄。
@export var enemy_health_bar_size: Vector2 = Vector2(150, 28)
## 血条与敌人贴图底边的间隔。
@export var enemy_health_bar_gap: float = 6.0
## 血条边框与内部填充之间的留白。
@export var enemy_health_bar_inset: Vector2 = Vector2(3, 3)
@export var enemy_health_bar_background_color: Color = Color("#241C1A")
@export var enemy_health_bar_border_color: Color = Color("#E9E1D2")
@export var enemy_health_bar_fill_color: Color = Color("#B32620")
@export var enemy_health_bar_text_color: Color = Color("#F7F1E8")
@export var enemy_health_bar_border_width: int = 1
@export var enemy_health_bar_font_size: int = 16

@export_group("状态与意图图标")
@export var status_icon_definitions: Array[CombatIndicatorDefinition] = []
@export var intent_icon_definitions: Array[CombatIndicatorDefinition] = []
## 状态图标尺寸（玩家 / 敌人共用；源图 64×64 等比缩小显示）。
@export var status_icon_size: Vector2 = Vector2(48, 48)
## 状态图标间距（玩家竖列 / 敌人横排共用）。
@export var status_icon_gap: float = 6.0
## 状态图标背后的圆角底衬，用于把图标从复杂战斗背景里托出来。
@export var status_icon_backdrop_color: Color = Color(0.102, 0.078, 0.063, 0.78)
@export var status_icon_backdrop_border_color: Color = Color(0.851, 0.71, 0.416, 0.65)
@export var status_icon_backdrop_border_width: int = 2
@export var status_icon_backdrop_corner_radius: int = 10
## 玩家状态图标**竖排**在角色左侧（决策 #108）：这是图标列与角色左沿的水平间距。
@export var player_status_side_gap: float = 12.0
## 玩家状态图标列的顶端距角色顶部的垂直偏移；0 表示从角色顶部开始往下排。
@export var player_status_vertical_gap: float = 8.0
@export var enemy_status_vertical_gap: float = 4.0

@export_group("敌人受击表现（只对小怪生效）")
## 闪白颜色与强度。用 shader `assets/shaders/enemy_hit_flash.gdshader` 做，
## 只改 rgb、保留 alpha，所以透明区域不会变成白方块。
@export var enemy_hit_flash_color: Color = Color("#FFFFFF")
@export var enemy_hit_flash_strength: float = 1.0
## 格挡命中用冷白色 + 更弱的强度，和掉血区分开。
@export var enemy_hit_block_flash_color: Color = Color("#CFE6FF")
@export var enemy_hit_block_flash_strength: float = 0.55
## 命中停顿：闪白在满强度上停留多久（秒），这就是受击的"定格"。
@export var enemy_hit_stop_seconds: float = 0.04
## 闪白在停顿之后衰减到 0 的时长（秒）。
@export var enemy_hit_flash_duration: float = 0.10
## 左右震动：幅度（像素）、总时长、往复次数。
@export var enemy_hit_shake_pixels: float = 6.0
@export var enemy_hit_shake_duration: float = 0.13
@export var enemy_hit_shake_cycles: float = 3.0
## 后仰：峰值角度（度）、升到峰值的时长、回正的总时长。
@export var enemy_hit_recoil_degrees: float = 2.5
@export var enemy_hit_recoil_rise_seconds: float = 0.06
@export var enemy_hit_recoil_duration: float = 0.24
## 压缩：纵向压缩比例（0.06 = 压到 94%）、压到最低点的时长、回正的总时长。
@export var enemy_hit_squash_amount: float = 0.06
@export var enemy_hit_squash_rise_seconds: float = 0.05
@export var enemy_hit_squash_duration: float = 0.12
## 攻击分级阈值：单段且原始伤害 >= 它就算「重击」（默认 12，可调）。
@export var enemy_hit_heavy_damage_threshold: int = 12
## 重击/连击档对**即时反馈**幅度的倍率（重击更狠、连击更轻，避免多段刷屏）。
@export var enemy_hit_heavy_multiplier: float = 1.5
@export var enemy_hit_combo_multiplier: float = 0.65

## 伤害数字：默认存活时间（秒）；未单独设置时间的数字都用它。
@export var combat_number_default_lifetime: float = 0.9
## 敌人多段伤害之间的默认间隔（秒）；每段可单独覆盖。
@export var combat_number_enemy_hit_interval: float = 0.12
## 数字上浮距离。
@export var combat_number_rise_distance: float = 46.0
## 数字字号（后续可按 kind 单独扩展）。
@export var combat_number_font_size: int = 30
## 伤害数字用亮金色（与意图数字同色系），在宣纸底上更醒目。
@export var combat_number_damage_color: Color = Color("#FFD966")
@export var combat_number_block_color: Color = Color("#9FD8FF")
@export var combat_number_heal_color: Color = Color("#6BE58A")
## 格挡数字相对伤害数字的纵向错位（像素，负数=更靠上）；同一次承伤的两个数字不再重叠。
@export var combat_number_block_vertical_offset: float = -42.0
@export var intent_icon_size: Vector2 = Vector2(64, 64)
@export var intent_vertical_gap: float = 8.0
@export var status_count_font_size: int = 20
@export var intent_count_font_size: int = 22
@export var indicator_count_color: Color = Color("#FFD966")
@export var indicator_count_outline_color: Color = Color("#0B0806")
@export var indicator_count_outline_size: int = 3

@export_group("手牌区（屏幕底部中央）")
## 手牌区矩形。手牌槽在它内部**横向居中**、底边留 `hand_slot_bottom_margin`。
@export var hand_area_rect: Rect2 = Rect2(350, 770, 1220, 310)
## 占位卡槽的贴图（**只在战斗未启动时出现**；战斗中的手牌是真实卡面 `Card.tscn`，见 05_ui_hud.md）。
@export var hand_slot_texture: Texture2D
## 单个手牌槽的尺寸（卡面 242×372 的 0.8 倍）。
@export var hand_slot_size: Vector2 = Vector2(193.6, 297.6)
## 相邻手牌槽的间距。手牌多到放不下时（超出 `hand_area_rect`）自动收紧，不会越界。
@export var hand_slot_gap: float = 24.0

## 手牌区**左右各留出**的宽度（决策 #123）：这段空间不放手牌，留给左下角的能量圆圈
## 与右下角的秘技圆圈，避免手牌多时把它们盖住。手牌最终排在中间这段可用宽度里。
@export var hand_area_side_reserve: float = 140.0
## 手牌槽底边距手牌区底边的像素。卡面放大到 297.6 高后取 12，
## 槽位顶 770.4 仍落在手牌区顶 770 之内（决策 #288）。
@export var hand_slot_bottom_margin: float = 12.0
## 占位手牌的张数（战斗没启动时显示几张占位卡槽；启动后跟实际手牌张数走）。
@export var hand_slot_count: int = 5
## 手牌里**卡面**的缩放：卡面本身 242×372，缩到这个比例正好是 `hand_slot_size`（193.6×297.6）。
@export var hand_card_scale: float = 0.8
## 鼠标悬浮时卡牌**上浮**多少像素。
@export var hand_hover_lift: float = 28.0

@export_group("选中卡牌")
## 瞄准中的卡牌透明度（0 为全透明，1 为不透明）。
@export_range(0.0, 1.0, 0.01) var aimed_card_opacity: float = 0.3

@export_group("提取的炁")
## 按住能量圆圈多久（毫秒）后开始**连续**提取 / 放回。
@export var energy_hold_delay_ms: int = 300
## 连续提取 / 放回的间隔（毫秒）。
@export var energy_repeat_interval_ms: int = 100
## 每点炁图标的显示尺寸。
@export var extracted_energy_icon_size: Vector2 = Vector2(32, 32)
## 炁图标环绕鼠标或屏幕中心时的半径。
@export_range(0.0, 400.0, 1.0) var extracted_energy_orbit_radius: float = 64.0
## 炁图标绕轨道旋转的角速度（弧度 / 秒）。
@export_range(0.0, 12.0, 0.1) var extracted_energy_orbit_speed: float = 2.4
## 炁图标切换吸附目标或退还时的移动时长。
@export_range(0.05, 2.0, 0.05) var extracted_energy_transition_duration: float = 0.25
## 使用卡牌时，炁图标飞向目标所需时间。
@export_range(0.05, 2.0, 0.05) var extracted_energy_flight_duration: float = 0.3
## 拿起或取消卡牌时，卡面在手牌位置与屏幕中心间移动的时长。
@export_range(0.05, 2.0, 0.05) var aimed_card_transition_duration: float = 0.25

@export_group("瞄准（有目标的卡）")
## 准星贴图（未吸附到目标时）。
@export var crosshair_texture: Texture2D
## 准星贴图（已吸附到目标时，换一张更亮的）。
@export var crosshair_snap_texture: Texture2D
## 准星显示尺寸。
@export var crosshair_size: Vector2 = Vector2(64, 64)
## 吸附范围 = **敌人的人物方框**（贴图按比例缩进落位框后的显示矩形），不再按"到中心多少像素"。
## 这个值把判定框在方框外再放宽多少像素：`0` = 正好是方框。
@export var aim_snap_margin: float = 0.0
## 已吸附后，鼠标离开到方框外**这么多像素**才**脱离**。默认 `0` = 与吸附同一个方框（出框立刻脱离）；
## 若觉得沿边缘移动时准星跳得太厉害，单独把它调大即可得到一圈滞后，不必改代码。
@export var aim_release_margin: float = 0.0
## 「预计伤害」文字相对准星的偏移。
@export var aim_preview_offset: Vector2 = Vector2(40, 30)
@export var aim_preview_font_size: int = 26
@export var aim_preview_color: Color = Color("#2F2B26")

@export_group("玩家污染值（左上角）")
## 污染值面板左上角坐标。面板含**角色剪影 + 灵核 + 污染值数字**，与人物分离（不贴在人物头顶）。
@export var pollution_badge_position: Vector2 = Vector2(24, 24)
## 面板尺寸。司南是常驻主视觉，所以比旧版（108×56）大一圈。
@export var pollution_badge_size: Vector2 = Vector2(372, 140)
## 山南（污染值图标）的可调参数（贴图 / 颜色 / 比例 / 扫过区）。
@export var pollution_sinan_settings: SinanCompassSettings
## 司南相对面板左上角的位置（128×128）。
@export var pollution_sinan_offset: Vector2 = Vector2(80, 6)
## 司南的显示尺寸。
@export var pollution_sinan_size: Vector2 = Vector2(128, 128)
## 司南背后**高对比度背景蒙版**（局内用）：圆形暗底 + 浅色描边，把图标从战场背景里托出来。
@export var pollution_icon_backdrop_color: Color = Color(0.05, 0.04, 0.03, 0.86)
@export var pollution_icon_backdrop_border_color: Color = Color(0.94, 0.88, 0.72, 0.9)
@export var pollution_icon_backdrop_border_width: int = 2
## 蒙版比司南大出的边（每边）。
@export var pollution_icon_backdrop_padding: float = 6.0
## 角色头像（复用角色剪影贴图）。留空时面板只有司南与数字。
@export var pollution_silhouette_texture: Texture2D
## 头像的显示尺寸与位置（相对面板左上角）。
@export var pollution_silhouette_offset: Vector2 = Vector2(8, 38)
@export var pollution_silhouette_size: Vector2 = Vector2(64, 64)
## 头像的叠色：默认原色。
@export var pollution_silhouette_modulate: Color = Color(1, 1, 1, 1)
## 「污染」说明字（用正文原字，不造新术语）。
@export var pollution_caption_text: String = "污染"
@export var pollution_caption_offset: Vector2 = Vector2(216, 32)
@export var pollution_caption_font_size: int = 16
@export var pollution_caption_color: Color = Color(0.36, 0.30, 0.24, 1)
## 战斗状态尚未启动时显示的污染值占位文案；启动后由 Battle 状态覆盖。
@export var pollution_value_text: String = "100/100"
@export var pollution_value_offset: Vector2 = Vector2(216, 54)
@export var pollution_value_font_size: int = 30
@export var pollution_value_color: Color = Color("#2F2B26")
## 数字的描边：浅色战斗背景上以深字为主，描边只做极轻的一层，避免糊成一团墨。
@export var pollution_value_outline_color: Color = Color(0.96, 0.93, 0.86, 0.55)
@export var pollution_value_outline_size: int = 1

@export_group("玩家进度")
## 「进度」文字的位置与尺寸（设计空间绝对值）。进度是**角色属性**，不进状态图标体系：
## 造成 / 受到伤害时累积，攒够阈值自动换能量（见 `03_rules.md`）。
@export var progress_label_rect: Rect2 = Rect2(300, 838, 220, 34)
## 进度文字的字号与颜色。
@export var progress_label_font_size: int = 22
@export var progress_label_color: Color = Color(0.83, 0.72, 0.52, 1.0)
## 进度文字的模板：第一个 `%s` 是进度的叫法（角色可自定义），第二个是「当前/阈值」。
@export var progress_label_template: String = "%s %s"

@export_group("弃牌阶段")
## 进入弃牌阶段时，**除抽牌 / 弃牌堆与手牌之外**的界面元素相乘的变暗颜色。
## 变暗只改外观，被压暗的部分**仍然可以交互**（例如悬浮敌人仍会显示血条）。
@export var discard_dim_modulate: Color = Color(0.45, 0.45, 0.45, 1)
## 弃牌阶段中心偏上的提示文案。
@export var discard_prompt_text: String = "请选择要丢弃的卡牌"
## 提示文案的位置与尺寸（设计空间绝对值）。
@export var discard_prompt_rect: Rect2 = Rect2(560, 190, 800, 64)
@export var discard_prompt_font_size: int = 40
@export var discard_prompt_color: Color = Color("#F7F1E8")
@export var discard_prompt_outline_color: Color = Color("#241C1A")
@export var discard_prompt_outline_size: int = 6
## 「√」确认按钮的贴图、位置与尺寸。位置默认放在「回合结束」按钮**正上方、水平居中**
## （决策 #109）：弃牌阶段回合结束按钮是灰的，确认动作就落在它上方那一块，玩家视线不用来回跑。
@export var discard_confirm_texture: Texture2D
@export var discard_confirm_rect: Rect2 = Rect2(1694, 684, 120, 120)
@export var discard_confirm_hover_modulate: Color = Color(1.25, 1.25, 1.25, 1)
@export var discard_confirm_pressed_modulate: Color = Color(0.75, 0.75, 0.75, 1)
@export var discard_confirm_tooltip_text: String = "确认丢弃选中的卡牌"
## 被选中的手牌右上角的选中标记（贴图、尺寸、内边距；尺寸在卡面自己的坐标系里，会被手牌缩放一起缩）。
@export var discard_selected_mark_texture: Texture2D
@export var discard_selected_mark_size: Vector2 = Vector2(48, 48)
@export var discard_selected_mark_inset: Vector2 = Vector2(6, 6)
## 选中的手牌会**半透明地横向排列在屏幕中心**，点击这里的卡牌取消选中。
## 排列区域、卡牌尺寸与间距；卡牌横向居中、垂直居中于该区域。
@export var discard_selected_card_rect: Rect2 = Rect2(240, 300, 1440, 320)
@export var discard_selected_card_size: Vector2 = Vector2(193.6, 297.6)
@export var discard_selected_card_gap: float = 24.0
## 屏幕中心这些半透明卡牌的不透明度（0 为全透明，1 为不透明）。
@export_range(0.05, 1.0, 0.05) var discard_selected_card_opacity: float = 0.5

@export_group("战斗结果文案")
@export var turn_end_label_template: String = "第 %d 回合结束"
@export var victory_return_text: String = "胜利 · 返回地图"
@export var defeat_return_text: String = "失败 · 返回地图"
@export var unconfigured_stage_text_template: String = "第 %d 阶段尚未配置"
@export var unconfigured_stage_tooltip_text: String = "后续阶段尚未配置，暂时无法继续。"

@export_group("HUD 元素")
## HUD 里的按钮 / 牌堆 / 圆圈，按数组顺序创建（`slot_id` 即节点名）。
## 加一个元素只需在这里加一条，不必改脚本。
@export var hud_slots: Array[HudSlotDefinition]
## 无极把阴 / 阳**两半拼成整鱼**时，两个半按钮下方角标的字号。
## 半按钮只有整圆一半宽（42px），沿用整圆字号会挤出按钮，所以单独配一个小一号的值。
@export var energy_half_caption_font_size: int = 20
## 两半拼图时两个半按钮的亮度反馈：缩放 / 位移会让拼缝错位，所以反馈只靠亮度。
## 此时不再叠加角色图案按钮的 `modulate` 明暗（避免亮两遍），只由 SmartButton 提亮 / 压暗。
@export var energy_half_hover_brightness: float = 1.12
@export var energy_half_pressed_brightness: float = 0.88

@export_group("HUD 状态外观")
## 占位/不可用状态的变暗程度（`HudSlotDefinition.dimmed` 为真时使用）。
@export var disabled_modulate: Color = Color(1, 1, 1, 0.45)
## 角色图案按钮（能量 / 秘技）禁用时只盖在**图标区域**上的遮罩色；
## 这样按钮下方的计数文字不被压暗，仍保持高对比。
@export var icon_disabled_overlay_color: Color = Color(0.04, 0.03, 0.02, 0.45)
## 显示**角色图案**的 HUD 元素（能量 / 秘技）在悬停时的明暗。角色图案是单态贴图，
## 状态反馈靠 `modulate` 明暗而不是三态（与角色选择界面的秘技按钮同一套做法）。
@export var hud_icon_hover_modulate: Color = Color(1.7, 1.7, 1.7, 1)
## 同上，按下时。
@export var hud_icon_pressed_modulate: Color = Color(0.6, 0.6, 0.6, 1)

@export_group("禁用按钮与悬浮提示")
## 「回合结束」点不了时（例如后续阶段尚未配置）在按钮主文字下方显示的小字：
## 字号、颜色，以及它贴在按钮内部下缘时的留白与高度带。
@export var hud_hint_font_size: int = 14
@export var hud_hint_color: Color = Color(0.929412, 0.85098, 0.658824, 1.0)
@export var hud_hint_bottom_margin: float = 6.0
@export var hud_hint_height: float = 24.0
@export var end_turn_disabled_hint_text: String = "后续阶段尚未配置"

@export_group("卡牌查看弹层")
## 局内点击右上角「卡组」按钮时，只读查看弹层标题的来源名（张数由弹层配置的模板拼上）。
@export var deck_viewer_title: String = "卡组"
## 点击抽牌堆按钮时查看弹层的标题。
@export var draw_pile_viewer_title: String = "抽牌堆"
## 点击弃牌堆按钮时查看弹层的标题。
@export var discard_pile_viewer_title: String = "弃牌堆"
## 点击消耗牌堆按钮时查看弹层的标题。
@export var exhaust_pile_viewer_title: String = "消耗牌堆"


## 敌群在给定数量下的落位：每项 `{"foot": Vector2, "max_size": Vector2}`。
##
## 排布规则（多个敌人同时出现时仍然可用）：横向在 `enemy_area_rect` 里等分并排，
## 编号为**偶数**的站**前排**（脚底 = 区域底边），**奇数**的后退一层
## （脚底上移 `enemy_depth_rise`、整体缩 `enemy_depth_scale`），形成纵深错位。
## 单列的宽度同时是**宽度上限**——敌人变多时逐个缩小，绝不会横向重叠或越界
## （不能只压缩列宽而不缩贴图：那样贴图会互相压住）。
func enemy_layout(count: int) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	if count <= 0:
		return slots
	var column := (enemy_area_rect.size.x - enemy_spacing * float(count - 1)) / float(count)
	# 贴图宽度不得超过所在列，否则相邻敌人会重叠
	var column_scale := minf(1.0, column / enemy_max_size.x)
	for index in count:
		var depth := index % 2
		var depth_scale := pow(enemy_depth_scale, depth)
		var column_center := enemy_area_rect.position.x + enemy_spacing * float(index) \
			+ column * (float(index) + 0.5)
		var foot := Vector2(
			column_center,
			enemy_area_rect.position.y + enemy_area_rect.size.y - enemy_depth_rise * float(depth))
		# 两只敌人时左侧那只（index 0）额外上移：它落在手牌区横向范围内，
		# 必须让名 / 血条 / 状态图标底部停在手牌区顶边（770）之上。
		if count == 2 and index == 0:
			foot.y -= enemy_two_left_rise
		slots.append({
			"foot": foot.round(),
			"max_size": (enemy_max_size * depth_scale * column_scale).round(),
		})
	return slots


## 手牌槽在给定数量下的左上角坐标（设计空间绝对值）：
## 在 `hand_area_rect` **去掉左右 `hand_area_side_reserve` 之后的中间段**里横向居中、
## 底边距区域底边 `hand_slot_bottom_margin`。
## 放不下时先收紧间距（可以变成负值 = 叠牌），保证不会盖住两侧的能量 / 秘技圆圈。
## 242×372 × 0.8 的手牌槽带小数尺寸；**不再对每个槽位单独取整**，否则整排的中心偏移
## 会让左右留白不一致（决策 #288）。
func hand_slot_positions(count: int) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	if count <= 0:
		return positions
	var usable_left := hand_area_rect.position.x + hand_area_side_reserve
	var usable_width := maxf(hand_area_rect.size.x - hand_area_side_reserve * 2.0,
		hand_slot_size.x)
	var gap := hand_slot_gap
	if count > 1:
		var max_gap := (usable_width - hand_slot_size.x * float(count)) / float(count - 1)
		gap = minf(hand_slot_gap, max_gap)
	var total := hand_slot_size.x * float(count) + gap * float(count - 1)
	var left := usable_left + (usable_width - total) / 2.0
	var bottom := hand_area_rect.position.y + hand_area_rect.size.y - hand_slot_bottom_margin
	for index in count:
		positions.append(Vector2(left + (hand_slot_size.x + gap) * float(index),
			bottom - hand_slot_size.y))
	return positions


## 屏幕中心那排**半透明选中卡**的左上角坐标：横向居中于 `discard_selected_card_rect`、
## 垂直居中于该区域；放不下时先收紧间距（最小 0）。与手牌一样不对单张坐标取整，
## 保证 193.6×297.6 的中心卡仍正好落在选区中心（决策 #288）。
func discard_selected_card_positions(count: int) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	if count <= 0:
		return positions
	var gap := discard_selected_card_gap
	if count > 1:
		var max_gap := (discard_selected_card_rect.size.x
			- discard_selected_card_size.x * float(count)) / float(count - 1)
		gap = minf(discard_selected_card_gap, max_gap)
	var total := discard_selected_card_size.x * float(count) + gap * float(count - 1)
	var left := discard_selected_card_rect.position.x + (discard_selected_card_rect.size.x - total) / 2.0
	var top := discard_selected_card_rect.position.y \
		+ (discard_selected_card_rect.size.y - discard_selected_card_size.y) / 2.0
	for index in count:
		positions.append(Vector2(left + (discard_selected_card_size.x + gap) * float(index),
			top))
	return positions


## 按 `slot_id` 取一条 HUD 元素定义；没有时返回 null。
func find_hud_slot(slot_id: String) -> HudSlotDefinition:
	for definition in hud_slots:
		if definition != null and definition.slot_id == slot_id:
			return definition
	return null

@export_group("状态图标悬停简介")
## 鼠标停在状态图标上时弹出的圆角矩形（决策 #139）：居中大名词 + 左对齐简介。
@export var status_tip_color: Color = Color(0.16, 0.15, 0.13, 0.96)
@export var status_tip_border_color: Color = Color(0.72, 0.64, 0.5, 1)
@export var status_tip_corner_radius: int = 12
@export var status_tip_width: float = 220.0
@export var status_tip_name_font_size: int = 20
@export var status_tip_desc_font_size: int = 14
@export var status_tip_text_color: Color = Color(0.94, 0.9, 0.82, 1)
@export var status_tip_offset: float = 8.0

@export_group("无极能量旋转")
## 无极的整条阴阳鱼每秒旋转的角度（度）。鼠标悬停时暂停。
@export var energy_spin_degrees_per_second: float = 6.0

@export_group("角色形态能量轨道")
## 一念神/魔形态：能量2 绕能量1 旋转的卫星图标边长。
@export var energy_form_orbit_icon_size: Vector2 = Vector2(32, 32)
## 卫星图标中心到能量按钮中心的半径（设计空间像素）。
## 必须大于能量主图半径，否则卫星会压在主球体上。
@export var energy_form_orbit_radius: float = 60.0
## 卫星每秒绕中心旋转的角度（度）；鼠标悬停在能量按钮上时暂停。
@export var energy_form_orbit_degrees_per_second: float = 24.0
## 带能量轨道的角色（一念）把觉醒百分比放到按钮下方，避让三颗卫星。
@export var energy_form_caption_rect: Rect2 = Rect2(0, 140, 118, 32)

@export_group("能量圆点与悬浮提示")
## 5+5 能量圆点：亮色 = 有、暗色 = 无。
## 无极能量圆点：阳 / 阴两段弧的中心角与张角（度，0°=右、90°=下）。
@export var energy_dot_yang_center_degrees: float = 180.0
@export var energy_dot_yin_center_degrees: float = 0.0
@export var energy_dot_arc_span_degrees: float = 120.0
## 两段弧整体旋转角（度，正数=逆时针、负数=顺时针）。
@export var energy_dot_rotation_degrees: float = -20.0
@export var energy_dot_filled_color: Color = Color(0.96, 0.82, 0.5, 0.95)
@export var energy_dot_empty_color: Color = Color(0.3, 0.28, 0.24, 0.85)
@export var energy_dot_size: float = 10.0
## 圆点距图标边缘的内缩。
@export var energy_dot_inset: float = 7.0
## 云岚能量数字：按钮右下角的位置与字号。
@export var energy_caption_rect: Rect2 = Rect2(70, 96, 44, 26)
@export var energy_caption_font_size: int = 26
## 鼠标悬浮能量按钮时，下方圆角提示。
@export var energy_tip_color: Color = Color(0.16, 0.15, 0.13, 0.96)
@export var energy_tip_border_color: Color = Color(0.72, 0.64, 0.5, 1)
@export var energy_tip_corner_radius: int = 12
@export var energy_tip_font_size: int = 20
@export var energy_tip_offset: float = 6.0
@export var energy_tip_text_color: Color = Color(0.94, 0.9, 0.82, 1)
