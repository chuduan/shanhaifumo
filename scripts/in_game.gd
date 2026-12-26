extends Control
class_name InGame

## 战斗场景（局内界面）：背景 + 地面 + 左侧玩家 + 右侧敌群 + 底部手牌区 + HUD。
##
## 场景负责布局、卡牌交互与动画；回合规则由 Battle 维护，布局和动画参数来自配置资源。
## 布局规则见 05_ui_hud.md 的「战斗场景约定」，坐标、尺寸、贴图全部来自
## `data/in_game_settings.tres`，脚本里不写死（不变量 2）。
##
## 节点结构（名字固定，见 08_naming.md）：
##   Background / Ground
##   Battlefield/Player、Battlefield/Enemies/Enemy0…N
##   HUD/HUDTopLeft/PollutionBadge、HUD/HUDTopRight/<按钮>
##   HUD/CardPiles/<牌堆>、HUD/HandArea/<手牌槽与能量 / 秘技 / 回合结束>
##
## 绘制顺序自下而上：背景 → 地面 → 战场（人物）→ HUD → 瞄准层 → 炁图标层。
## 手牌压在敌人脚部之上，是为了保证卡牌可读、可点（见 05_ui_hud.md）。

@export var in_game_settings: InGameSettings

const HUD_NODE := "HUD"
## 「回合结束」按钮的 `slot_id`（驱动阶段机）。
const END_TURN_SLOT_ID := "EndTurnButton"
## 能量圆圈的 `slot_id`（每次点击提取 1 点炁 / 阴）。
const ENERGY_SLOT_ID := "EnergyButton"
## 第二种能量圆圈的 `slot_id`（无极的「阳」）。角色只有一种能量时它一直隐藏。
const SECONDARY_ENERGY_SLOT_ID := "SecondaryEnergyButton"
## 秘技圆圈的 `slot_id`。
const ULTIMATE_SLOT_ID := "UltimateButton"
## 右上角切换敌人血条显示的 `slot_id`。
const ENEMY_HEALTH_BAR_SLOT_ID := "EnemyHealthBarButton"
## 右上角「卡组」按钮（点击打开开局卡组查看弹层）。
const DECK_SLOT_ID := "DeckButton"
## 左下角抽牌堆按钮（点击打开抽牌堆查看弹层）。
const DRAW_PILE_SLOT_ID := "DrawPile"
## 左下角弃牌堆按钮（点击打开弃牌堆查看弹层）。
const DISCARD_PILE_SLOT_ID := "DiscardPile"
## 右下角消耗牌堆按钮（点击打开消耗牌堆查看弹层）。
const EXHAUST_PILE_SLOT_ID := "ExhaustPile"
## 只读卡牌查看弹层（卡组 / 三个牌堆共用）。
const CARD_COLLECTION_VIEWER_SCENE := "res://scenes/CardCollectionViewer.tscn"
## 小怪受击灵炁特效配置（素材、配色、四档表现）。
const HIT_FX_SETTINGS_PATH := "res://data/enemy_hit_fx_settings.tres"
## 状态特效配置（状态 → 特效脚本绑定、缩放、回血一次性特效）。
const STATUS_FX_SETTINGS_PATH := "res://data/status_fx_settings.tres"
## 护盾特效配置（角色/形态 → 护盾样式、尺寸与位置）。
const SHIELD_FX_SETTINGS_PATH := "res://data/shield_fx_settings.tres"
## 一关完成或战败后返回地图界面。
const MAP_SCENE := "res://scenes/MapScreen.tscn"
## 把方形图案裁成圆形的遮罩（见 `assets/shaders/circular_mask.gdshader`）。
const CIRCULAR_MASK_SHADER := "res://assets/shaders/circular_mask.gdshader"
## 地面顶部羽化（见 `assets/shaders/ground_feather.gdshader`）：柔化前景与背景的横向接缝。
const GROUND_FEATHER_SHADER := "res://assets/shaders/ground_feather.gdshader"
## 卡面场景（提前放到手牌里的那张卡）。
const CARD_SCENE := "res://scenes/Card.tscn"
## 选卡覆盖层配置（现世本我 / 来生预取 / 往生溯回共用）。
const CARD_CHOICE_SETTINGS: CardChoiceSettings = preload("res://data/card_choice_settings.tres")
## 局内卡牌飞行 / 角色平移参数。
const CARD_MOTION_SETTINGS_PATH := "res://data/card_motion_settings.tres"
## 开发者控制台的观感与文案。
const DEV_CONSOLE_SETTINGS_PATH := "res://data/dev_console_settings.tres"
## 非战斗奇遇弹窗。
const EVENT_POPUP_SCENE := "res://scenes/EventPopup.tscn"
## 终章结局演出（击败烛龙后播放，决策 #326）。
const ENDING_CINEMATIC_SCRIPT := preload("res://scripts/ending_cinematic.gd")
## 结局播完回主菜单。
const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"

var _player: StandingSprite
## 风像残影的可见化身：半透明立绘 + 血条（数值来自 Battle.clone_health / clone_max_health）。
var _clone_shade: StandingSprite
var _enemies: Control
var _enemy_states: Array[BattleEnemyState] = []
## 受击灵炁特效：后景层（流带/光尘）与前景层（光丝/光珠/冲击波），都在 Battlefield 内。
var _hit_fx_back: Control
var _hit_fx_front: Control
var _hit_fx_settings: EnemyHitFxSettings
## 每个敌人一个控制器：下标 -> EnemyHitFx。
var _hit_fx: Dictionary = {}
## 所有创建过的控制器（含已死亡、正在收尾的），退出/重建时统一释放。
var _hit_fx_all: Array[EnemyHitFx] = []
## 状态特效层（Battlefield 内、Enemies 之后、EffectsBack 之前）与控制器。
var _status_fx_layer: Control
var _status_fx: StatusFxController
## 护盾特效层（Battlefield 内、Enemies 之后、StatusEffects 之前）与控制器。
var _shield_fx_layer: Control
var _shield_fx: ShieldFxController
## 卡牌打出后的屏幕中央书法特效层（独立于战场，不阻塞输入）。
var _card_play_fx: CardPlayFx
## 秘技释放全屏特写层（与卡牌打出特写共用 CardPlayFx，但使用独立配置和层）。
var _ultimate_play_fx: CardPlayFx
## 当前选卡覆盖层（现世本我 / 来生预取 / 往生溯回共用；没有选卡时为 null）。
var _card_choice_overlay: CardChoiceOverlay
var _show_all_enemy_health_bars: bool = false
var _badge: Control
## 状态图标悬停简介（圆角矩形，决策 #139）。
## 只有无极使用的整鱼阴阳模式：旋转能量按钮、5+5 圆点与按红 / 深色分区提取。
## 该标记同时让已提取的炁图标按 kind 换成对应分色贴图；其它双池角色（如网瘾）不进入此模式。
var _energy_pair_mode: bool = false
## 无极能量按钮当前旋转角度（弧度）。
var _energy_spin_angle: float = 0.0
## 鼠标悬停在能量按钮上时暂停旋转。
var _energy_spin_paused: bool = false
## 无极能量按钮的贴图缓存：点击时按颜色判定红（阳）/ 黑（阴）。
var _energy_spin_image: Image
## 无极能量图标周围的两圈圆点：0–4 阳（上半弧）、5–9 阴（下半弧）。
var _energy_dots: Array[Panel] = []
## 能量按钮悬浮提示（圆角矩形）。
var _energy_tip: PanelContainer
var _energy_tip_label: Label
var _energy_tip_hooked: bool = false
var _energy_spin_ready: bool = false
## 当前已应用的三态外观（`role_id:form_id`）；只有变化时才换图和重建轨道。
var _role_form_key: String = ""
## 一念神 / 魔形态：能量2 环绕能量主图标的装饰层（鼠标忽略，不参与手势）。
var _energy_form_orbit_layer: Control
var _energy_form_orbit_views: Array[TextureRect] = []
var _energy_form_orbit_angle: float = 0.0
var _energy_form_orbit_paused: bool = false
## 无极把阴 / 阳两半拼成整鱼时，两个半按钮的 SmartButton 反馈参数备份（切回不分半角色时恢复）。
var _energy_half_feedback_backup: Dictionary = {}
## 手牌名词提示：悬停 0.3 秒后显示（一个名词一个圆角矩形）。
const DECK_EDITOR_SETTINGS: DeckEditorSettings = preload("res://data/deck_editor_settings.tres")
const CARD_SETTINGS: CardSettings = preload("res://data/card_settings.tres")
var _hand_term_timer: Timer
var _hand_term_layer: Control
var _hand_term_panels: Array[PanelContainer] = []
var _hand_term_card: CardDefinition
var _hand_term_anchor: Control
## 开发者控制台（` / ~ 开关）。
var _dev_console: Control
var _dev_console_settings: DevConsoleSettings
var _dev_console_summary: Label
var _dev_console_log: Label
var _battle_log_lines: Array[String] = []
var _status_tip: PanelContainer
var _status_tip_name: Label
var _status_tip_desc: Label
var _badge_silhouette: TextureRect
var _badge_value: Label
var _pollution_sinan: SinanCompass
## 结局演出覆层（击败烛龙后创建；没有则为 null）。
var _ending_cinematic: EndingCinematic
## HUD 上的「进度」文字（角色属性，见 `03_rules.md`）；阈值为 0 的角色整条隐藏。
var _progress_label: Label
## 被动卡槽（常驻 UI，屏幕左下角）：缩略卡 + 短状态行，悬停弹出 1:1 卡面与说明。
var _passive_slot: Control
var _passive_card: CardView
var _passive_state_label: Label
var _passive_detail: CardView
## 缩略卡当前画的是哪张被动卡；换卡组时据此决定要不要重画（避免每次刷新都重排文字）。
var _passive_shown_card: CardDefinition
## 悬停提示是不是被动卡弹出来的（退出悬停时要把它收掉，别把别人的提示关掉）。
var _passive_tip_shown: bool = false
## 按 `slot_id` 索引的 HUD 按钮，用于按角色换图案（能量 / 秘技）与刷新数字。
var _hud_buttons: Dictionary = {}
## 显示角色图案的 HUD 元素（单态贴图）：它们的悬停 / 按下反馈靠 `modulate` 明暗，
## 其余元素的悬停 / 按下交给 `SmartButton` 程序化表态，`modulate` 只表示禁用与弃牌阶段的压暗。
var _hover_tint_buttons: Array[TextureButton] = []
## 圆形遮罩材质（能量 / 秘技显示方形图案时用），两个按钮共用一份。
var _icon_mask_material: ShaderMaterial
## 手牌区的容器（卡面按手牌张数重建）。
var _hand_area: Control
## 显示中的手牌：[{card, node, home}]，`home` 是未上浮时的原位。
var _hand_cards: Array[Dictionary] = []
## 瞄准时置于屏幕中央的卡牌层。
var _selected_card_layer: Control
## 提取炁的图标覆盖层；显示在准星与选中卡牌之上。
var _extracted_energy_layer: Control
## 当前绕鼠标或屏幕中心旋转的炁图标。
var _extracted_energy_views: Array[TextureRect] = []
## 正飞向已使用卡牌目标的炁图标。
var _flying_energy_views: Array[TextureRect] = []
## 正在移动的炁图标，避免轨道刷新覆盖补间动画。
var _energy_icon_tweens: Dictionary = {}
## 炁图标的动态节点名序号。
var _energy_icon_serial: int = 0
## 炁图标的当前轨道角度。
var _energy_orbit_angle: float = 0.0
## 释放卡牌时避免 `hand_changed` 刷新提前销毁飞行动画图标。
var _preserve_energy_views_during_release: bool = false
## 当前瞄准的卡面节点及其在手牌中的原始索引。
var _aimed_card_view: CardView
var _aimed_card_index: int = -1
## 卡牌取消瞄准后正在飞回手牌。
var _returning_aimed_card: bool = false
## 当前鼠标悬浮的手牌。
var _hovered_card_view: CardView
## 选中卡牌与手牌间的移动补间。
var _aimed_card_tween: Tween
## 卡牌飞行层与参数；真实手牌在抽牌飞行结束前隐藏。
var _card_motion_settings: CardMotionSettings
var _card_flight_layer: CardFlightLayer
## 抽牌飞行中的卡牌 id → 尚未落位的张数；每次手牌刷新据此重新隐藏真实卡面。
var _pending_draw_ids: Dictionary = {}
## 下一次手牌移除时优先使用的源矩形：card id → 矩形队列（弃牌阶段 / 选卡覆盖层）。
var _pending_discard_sources: Dictionary = {}
## 取消瞄准时卡牌已经在飞回手牌，下一次新增手牌不再产生抽牌飞行。
var _suppress_added_flight_card_id: String = ""
## 角色左右平移补间与基准位置。
var _player_motion_tween: Tween
var _player_motion_rest: Vector2 = Vector2.ZERO
var _player_motion_rest_valid: bool = false
## 战斗模块（逻辑与界面分离，见 `scripts/battle.gd`）。
var _battle: Battle
var _event_popup: EventPopup
## 只读卡牌查看弹层（卡组 / 牌堆）；关闭后释放并清空引用（决策 #265）。
var _card_viewer: CardCollectionViewer
## 战斗是否已经启动（没启动时界面保持纯布局状态）。
var _battle_started: bool = false
var _completed_stage_number: int = 0
## 当前角色（卡面外框等按角色统一的东西取自它）。
var _current_role: RoleDefinition
## 瞄准覆盖层：准星 + 预计伤害文字。
var _aim_layer: Control
var _crosshair: TextureRect
var _aim_preview: Label
## 准星当前吸附到的敌人（没有则为 null）。
var _snapped_enemy: Control
## 弃牌阶段的覆盖层：中心偏上的提示文字 + 屏幕中心半透明的已选卡 + 右侧「√」确认按钮。
var _discard_layer: Control
var _discard_prompt: Label
var _discard_confirm_button: TextureButton
## 屏幕中心那排半透明选中卡的容器与显示实例：[{index, node}]。
var _discard_selected_layer: Control
var _discard_selected_cards: Array[Dictionary] = []
## 能量圆圈的**按住 / 双击手势**状态（见 `_on_energy_press()` 一族）。
## `_energy_gesture_button`：按下的是哪个键（0 = 没有在手势中）。
var _energy_gesture_button: int = 0
## 手势方向：true = 提取，false = 放回。
var _energy_gesture_extracting: bool = true
## 手势作用在哪一池能量：0 = 主能量（炁 / 阴），1 = 第二种能量（阳）。
var _energy_gesture_kind: int = 0
## 已经按住了多久（毫秒）。
var _energy_gesture_held_ms: float = 0.0
## 是否已经进入"连续"阶段。
var _energy_gesture_repeating: bool = false
## 连续阶段里距离下一次操作的累计毫秒。
var _energy_gesture_repeat_accum_ms: float = 0.0

## 弃牌阶段已选中的手牌下标（`Battle.piles.hand` 的下标）。
var _discard_selected_indices: Array[int] = []
## 当前是否正在按弃牌阶段变暗（避免重复设置 `modulate`）。
var _discard_dim_active: bool = false
## 背景 / 地面 / 战场与环境表现：弃牌阶段要压暗的显示层。
var _background: TextureRect
var _ground: TextureRect
var _battlefield: Control
## 烛龙环境色彩覆盖层与夜冬飘雪层。
var _environment_overlay: ColorRect
var _snowfall_layer: Control
var _snowflakes: Array[ColorRect] = []
var _snowflake_speeds: Array[float] = []
var _snowflake_drifts: Array[float] = []
var _snowflakes_initialized: bool = false
var _zhulong_visual_behavior: ZhulongBehavior
var _zhulong_visual_environment: String = ""
## 上一次用过的场景变体键（九尾狐阶段 / 马腹形态 / 蜚场地），用于判断要不要换图。
var _last_scene_variant: String = ""
var _environment_transition_tween: Tween
## HUD 的四个分组（`HUDTopLeft` / `HUDTopRight` / `CardPiles` / `HandArea`）。
var _hud_groups: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if in_game_settings == null:
		push_error("InGame requires an InGameSettings resource.")
		return
	_card_motion_settings = load(CARD_MOTION_SETTINGS_PATH) as CardMotionSettings
	if _card_motion_settings == null:
		push_warning("局内动画配置缺失：%s，已关闭飞行与角色平移。" % CARD_MOTION_SETTINGS_PATH)
	_build_background()
	_build_ground()
	_build_battlefield()
	_build_environment_effects()
	_build_hud()
	_show_default_enemies()
	_setup_aim_layer()
	_setup_discard_layer()
	_setup_card_play_fx()
	_setup_card_flight_layer()
	# 教程必须在 `_setup_battle()` **之前**就绪：后者会立刻开打，
# 而固定牌序与死亡拦截都要在 `start()` 之前设置。
	_setup_tutorial()
	_setup_battle()
	_build_hand_terms()


## 退出战斗：受击特效必须当场清掉，不留孤儿粒子或未结束的计时器。
func _exit_tree() -> void:
	_dispose_hit_fx()
	if _status_fx != null:
		_status_fx.clear()
	if _shield_fx != null:
		_shield_fx.clear()
	if _card_play_fx != null:
		_card_play_fx.clear()
	if _ultimate_play_fx != null:
		_ultimate_play_fx.clear()
	_clear_card_motion()
	_stop_player_motion(true)
	_close_card_choice()


## 显示指定角色的局内形象：取该角色的 `ingame_texture`（见 14_roles.md）。
## 使用角色选择界面传入的角色；角色为 null 或该角色还没有局内贴图时，角色区域留空。
## 同时把能量 / 秘技按钮换成**该角色自己的图案**（见 05_ui_hud.md 的「战斗场景约定」）。
## **它不启动战斗**——战斗由 `start_battle()` 开始，两者分开，免得只是换图就重开一局。
func show_role(role: RoleDefinition) -> void:
	if _player == null:
		return
	_current_role = role
	_stop_player_motion(true)
	_player.set_sprite(role.ingame_texture if role != null else null)
	_reset_player_rest_position()
	_refresh_badge_silhouette(role)
	_apply_role_icons(role)
	# 角色替换后重新解析形态：神 / 魔态要在 show_role 当下就显示，而不是等下一次 HUD 刷新。
	_role_form_key = ""
	_refresh_role_form_visuals()
	# 残影立绘沿用当前角色的局内贴图，换角色后也要跟着换。
	_refresh_clone_shade()
	if _shield_fx != null:
		_shield_fx.sync()
	# 换角色时清掉上一角色留下的神 / 魔标签。
	_refresh_player_status_icons()
	_refresh_hand_area()


## 左上角污染值面板里的**角色剪影**跟着角色走：角色有自己的剪影就用它，
## 没给（占位角色）才回落到配置里的默认剪影。
func _refresh_badge_silhouette(role: RoleDefinition) -> void:
	if _badge_silhouette == null:
		return
	var silhouette: Texture2D = role.silhouette_texture if role != null else null
	_badge_silhouette.texture = silhouette if silhouette != null else in_game_settings.pollution_silhouette_texture


## **开始一局战斗**：卡组进抽牌堆、取开局能量、进入第一轮玩家回合（逻辑见 `scripts/battle.gd`）。
## 重复调用会用新角色重新开一局。
func start_battle(role: RoleDefinition,
		enemy_ids: PackedStringArray = PackedStringArray()) -> void:
	if _battle == null:
		return
	_clear_extracted_energy_views()
	if _status_fx != null:
		_status_fx.clear()
	if _shield_fx != null:
		_shield_fx.clear()
	if _card_play_fx != null:
		_card_play_fx.clear()
	if _ultimate_play_fx != null:
		_ultimate_play_fx.clear()
	_clear_card_motion()
	_stop_player_motion(true)
	_battle_log_lines.clear()
	_reset_hand_views_for_battle_start()
	_close_card_choice()
	_completed_stage_number = 0
	# 同一局内进入下一阶段时场景不重建，背景与地面要跟着当前阶段换。
	if _background != null:
		_background.texture = _stage_background_texture()
	if _ground != null:
		_ground.texture = _stage_ground_texture()
	var starting_energy_override := -1
	var starting_pollution_override := -1
	var starting_event_strength_override := -1
	var pending_battle_option: EventOptionDefinition
	var run_burn_per_hit := 0
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session != null and session.has_current_encounter():
		starting_energy_override = session.starting_energy_for_current_encounter(
			role.starting_energy if role != null else 0, role)
		# 污染值与炁一样跨战斗保留（决策 #97）
		starting_pollution_override = session.starting_pollution_for_current_encounter()
		starting_event_strength_override = \
			session.starting_event_strength_for_current_encounter()
		pending_battle_option = session.pending_battle_option
		run_burn_per_hit = session.run_burn_per_hit
	# 教程关：固定牌序与固定种子必须在 `_battle.start()` **之前**决定，start() 会带进牌堆。
	_apply_tutorial_battle_rules(session)
	# 难度：开战时读取一次当前档位；局内设置里该项是只读的，因此本场不会中途变化。
	var difficulty_override: DifficultyLevelDefinition = null
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and saves.has_method("get_difficulty"):
		difficulty_override = saves.get_difficulty()
	var deck_override := session.deck_for_role(role) if session != null else null
	if not _battle.start(role, enemy_ids, starting_energy_override, deck_override,
			starting_pollution_override, pending_battle_option, run_burn_per_hit,
			starting_event_strength_override, difficulty_override):
		return
	if session != null and pending_battle_option != null:
		session.consume_pending_battle_option()
	_battle_started = true
	_set_end_turn_button_state(false)
	if _battle.has_encounter():
		set_enemy_states(_battle.enemy_states)
	else:
		_show_default_enemies()
	_refresh_battle_music()
	show_role(role)
	_refresh_battle_hud()
	# 教程：每个小关只在**第一次**进入时播它自己的提示（关卡介绍按阶段出现），
	# 等一帧让 HUD 落位。
	if _tutorial_active and session != null:
		var stage_number := session.current_stage_number()
		if not _tutorial_shown_stages.has(stage_number):
			call_deferred("_play_tutorial_stage", stage_number)


## 战斗音乐（决策 #240）：场上任一敌人 `tier == 2`（领主 / Boss）就播 Boss 曲，
## 否则确保环境队列在播（已在播则不重头开始，见 `AudioManager.play_ambient_queue()`）。
func _refresh_battle_music() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	if _has_boss_enemy():
		audio.play_boss_music()
	else:
		audio.play_ambient_queue()


## 局内播放一次音效：统一经 AudioManager，不直接操作 AudioStreamPlayer。
func _play_sfx(sfx_id: String) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_sfx(sfx_id)


## 本场是否含 Boss（`enemies/*.tres` 的 `tier`；0=普通 / 1=精英 / 2=领主）。
func _has_boss_enemy() -> bool:
	if _battle == null:
		return false
	for enemy_state in _battle.enemy_states:
		if enemy_state == null or enemy_state.definition == null:
			continue
		if enemy_state.definition.tier == EnemyCombatDefinition.Tier.BOSS:
			return true
	return false


## 战斗模块（只读用途：测试与以后的结果面板取状态）。未启动时也存在，但阶段是"未开始"。
func battle() -> Battle:
	return _battle


## 战败或完成第 5 阶段后回到地图；胜利后自动进入下一已配置阶段。
func finish_battle() -> void:
	if _battle == null or _battle.phase != Battle.Phase.FINISHED:
		return
	var session := get_node_or_null("/root/RunSession") as GameSession
	if _battle.is_defeat() or _completed_stage_number == 5:
		_battle_started = false
		# 离开 Boss / 结束本场：停 Boss 曲并恢复环境队列（决策 #240）。
		var audio := get_node_or_null("/root/AudioManager")
		if audio != null:
			audio.stop_boss_music()
		if session != null:
			session.clear_level()
		var error := get_tree().change_scene_to_file(MAP_SCENE)
		if error != OK:
			push_error("无法返回地图界面：%s（错误 %d）" % [MAP_SCENE, error])
		return
	if session != null and session.has_current_encounter() \
			and session.current_stage_number() > _completed_stage_number:
		start_battle(_current_role, session.current_enemy_ids())
		return
	var missing_stage_number := _completed_stage_number + 1
	_show_unconfigured_stage(missing_stage_number)


## 放置敌群：按传入的贴图数量自动排布（见 `InGameSettings.enemy_layout()`）。
## 传空数组时敌群清空。**这就是"多个敌人同时出现"的入口**——数量由调用方决定，
## 布局（并排 + 前后错位 + 自动压缩列宽）由配置参数决定，不写死在脚本里。
func set_enemies(textures: Array[Texture2D]) -> void:
	if _enemies == null:
		return
	_enemy_states.clear()
	_clear_enemy_nodes()
	_create_enemy_nodes(textures)


func set_enemy_states(states: Array[BattleEnemyState]) -> void:
	if _enemies == null:
		return
	_enemy_states.clear()
	_enemy_states.append_array(states)
	var textures: Array[Texture2D] = []
	for enemy_state in _enemy_states:
		var texture := enemy_state.behavior.get_texture()
		textures.append(texture if texture != null else in_game_settings.enemy_texture)
	_clear_enemy_nodes()
	_create_enemy_nodes(textures)
	_refresh_enemy_displays()
	_refresh_zhulong_environment()


func _clear_enemy_nodes() -> void:
	# 敌人节点重建前，先把挂在它们身上的特效清干净，避免留下孤儿粒子。
	_dispose_hit_fx()
	for child in _enemies.get_children():
		_enemies.remove_child(child)
		child.queue_free()


func _create_enemy_nodes(textures: Array[Texture2D]) -> void:
	var layout := in_game_settings.enemy_layout(textures.size())
	for index in textures.size():
		var slot := layout[index]
		var sprite := StandingSprite.new()
		sprite.name = "Enemy%d" % index
		sprite.foot_center = slot["foot"]
		sprite.max_size = slot["max_size"]
		_enemies.add_child(sprite)
		sprite.set_sprite(textures[index])
		var idle_profile := "humanoid"
		if index < _enemy_states.size() and _enemy_states[index].behavior != null:
			var profile_name := _enemy_states[index].behavior.idle_profile
			if not profile_name.is_empty():
				idle_profile = profile_name
		sprite.setup_idle(idle_profile)
		_create_enemy_health_bar(sprite)
		_create_enemy_status_icons(sprite)
		_create_enemy_intent_display(sprite)
		_attach_hit_feedback(sprite)


## 给敌人挂受击表现组件（只对小怪生效，门控见 `_hit_feedback_enabled()`）。
## 组件是纯视觉的：不改数值、不改站位，动画结束会把变换全部写回基准。
func _attach_hit_feedback(sprite: Control) -> void:
	var feedback := EnemyHitFeedback.new()
	feedback.name = "HitFeedback"
	feedback.configure(in_game_settings)
	sprite.add_child(feedback)


## 敌人状态变化：数量变了（召唤）就重建全部敌人节点，否则只刷新显示。
func _on_enemy_states_changed() -> void:
	if _battle != null and _battle.enemy_states.size() != _enemy_states.size():
		set_enemy_states(_battle.enemy_states)
		return
	_refresh_enemy_displays()
	_refresh_zhulong_environment()


func _refresh_enemy_displays() -> void:
	if _enemies == null:
		return
	for index in _enemy_states.size():
		if index >= _enemies.get_child_count():
			break
		var enemy_state := _enemy_states[index]
		var enemy := _enemies.get_child(index) as Control
		if not enemy_state.is_alive() and not enemy_state.is_downed():
			_retire_hit_fx(index)
		_update_enemy_sprite_texture(enemy, enemy_state)
		var interactable := enemy_state.is_alive()
		enemy.visible = interactable or enemy_state.is_downed()
		enemy.mouse_filter = Control.MOUSE_FILTER_STOP if interactable \
			else Control.MOUSE_FILTER_IGNORE
		_refresh_enemy_health_bar(enemy, enemy_state)
		_refresh_enemy_status_icons(enemy, enemy_state)
		_refresh_enemy_intent_display(enemy, enemy_state, index)
	_refresh_enemy_health_bar_visibility(get_global_mouse_position())
	_refresh_battle_scene_art()


## 领主换阶段 / 换形态 / 倒地后换立绘；贴图没变就不动，免得每次刷新都重排布局。
func _update_enemy_sprite_texture(enemy: Control, enemy_state: BattleEnemyState) -> void:
	var sprite := enemy as StandingSprite
	if sprite == null:
		return
	var texture := enemy_state.behavior.get_downed_texture() \
		if enemy_state.is_downed() else enemy_state.behavior.get_texture()
	if texture == null or sprite.texture == texture:
		return
	# 倒地瞬间先收掉还在播的受击闪白 / 震动，别让倒地立绘接着抖。
	if enemy_state.is_downed():
		var feedback := enemy.get_node_or_null("HitFeedback") as EnemyHitFeedback
		if feedback != null:
			feedback.reset()
	sprite.set_sprite(texture)


func _refresh_zhulong_environment() -> void:
	var active_behavior: ZhulongBehavior
	for enemy_state in _enemy_states:
		if enemy_state.behavior is ZhulongBehavior:
			active_behavior = enemy_state.behavior as ZhulongBehavior
			break
	if active_behavior == null:
		_zhulong_visual_behavior = null
		_zhulong_visual_environment = ""
		_snowfall_layer.visible = false
		if _environment_transition_tween != null and _environment_transition_tween.is_running():
			_environment_transition_tween.kill()
		_environment_overlay.color = Color(1, 1, 1, 0)
		return

	var environment := active_behavior.environment_key()
	if _zhulong_visual_behavior != active_behavior:
		_zhulong_visual_behavior = active_behavior
		_zhulong_visual_environment = environment
	elif _zhulong_visual_environment != environment:
		_zhulong_visual_environment = environment
		_play_zhulong_environment_transition(active_behavior.last_environment_transition)
	_snowfall_layer.visible = environment == "night_winter"
	if _snowfall_layer.visible:
		_build_zhulong_snowflakes()


func _play_zhulong_environment_transition(intent_name: String) -> void:
	var flash_color: Color
	match intent_name:
		ZhulongBehavior.SUMMER_BREATH_INTENT:
			flash_color = in_game_settings.zhulong_summer_flash_color
		ZhulongBehavior.NIGHT_EYES_INTENT:
			flash_color = in_game_settings.zhulong_night_flash_color
		ZhulongBehavior.WINTER_BREATH_INTENT:
			flash_color = in_game_settings.zhulong_winter_flash_color
		ZhulongBehavior.DAY_EYES_INTENT:
			flash_color = in_game_settings.zhulong_day_flash_color
		_:
			return
	if _environment_transition_tween != null and _environment_transition_tween.is_running():
		_environment_transition_tween.kill()
	_environment_overlay.color = flash_color
	_environment_transition_tween = create_tween()
	_environment_transition_tween.tween_property(
		_environment_overlay,
		"color",
		Color(flash_color.r, flash_color.g, flash_color.b, 0),
		in_game_settings.zhulong_environment_flash_duration)


func _tick_zhulong_snowfall(delta: float) -> void:
	if _snowfall_layer == null or not _snowfall_layer.visible:
		return
	var drift_time := Time.get_ticks_msec() / 1000.0
	var viewport_size := get_viewport_rect().size
	for index in _snowflakes.size():
		var snowflake := _snowflakes[index]
		if snowflake.position.y > viewport_size.y:
			snowflake.position.y = -snowflake.size.y
			snowflake.position.x = randf_range(0, viewport_size.x)
		snowflake.position.y += _snowflake_speeds[index] * delta
		snowflake.position.x += sin(drift_time + index) * _snowflake_drifts[index] * delta


func _create_enemy_health_bar(enemy: Control) -> void:
	var bar := Control.new()
	bar.name = "HealthBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = Vector2(minf(in_game_settings.enemy_health_bar_size.x, enemy.size.x),
		in_game_settings.enemy_health_bar_size.y)
	bar.position = Vector2((enemy.size.x - bar.size.x) / 2.0,
		enemy.size.y + in_game_settings.enemy_health_bar_gap)
	bar.visible = false
	bar.clip_contents = true
	enemy.add_child(bar)

	var frame := Panel.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = in_game_settings.enemy_health_bar_background_color
	frame_style.border_color = in_game_settings.enemy_health_bar_border_color
	frame_style.set_border_width_all(in_game_settings.enemy_health_bar_border_width)
	frame.add_theme_stylebox_override("panel", frame_style)
	bar.add_child(frame)

	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = in_game_settings.enemy_health_bar_fill_color
	fill.position = _enemy_health_bar_content_offset()
	fill.size = _enemy_health_bar_content_size(bar)
	bar.add_child(fill)

	var value_label := _create_label("Value", "",
		Rect2(Vector2.ZERO, bar.size),
		in_game_settings.enemy_health_bar_font_size,
		in_game_settings.enemy_health_bar_text_color)
	bar.add_child(value_label)

	var name_label := _create_label("Name", "",
		Rect2(Vector2(0, bar.position.y - bar.size.y),
			Vector2(enemy.size.x, bar.size.y)),
		in_game_settings.enemy_health_bar_font_size,
		in_game_settings.enemy_health_bar_text_color)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.visible = false
	enemy.add_child(name_label)


func _create_enemy_status_icons(enemy: Control) -> void:
	var bar := enemy.get_node_or_null("HealthBar") as Control
	if bar == null:
		push_error("无法创建敌人状态图标：缺少 HealthBar。")
		return
	var status_icons := Control.new()
	status_icons.name = "StatusIcons"
	status_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_icons.position = Vector2(bar.position.x,
		bar.position.y + bar.size.y + in_game_settings.enemy_status_vertical_gap)
	status_icons.size = Vector2(bar.size.x, in_game_settings.status_icon_size.y)
	status_icons.visible = false
	# 悬浮手牌在 z=1 与状态图标同层，会把后来的状态压住；状态图标提高一层。
	status_icons.z_index = 2
	enemy.add_child(status_icons)


func _create_enemy_intent_display(enemy: Control) -> void:
	var intent := Control.new()
	intent.name = "Intent"
	intent.mouse_filter = Control.MOUSE_FILTER_PASS
	intent.size = in_game_settings.intent_icon_size
	intent.position = Vector2((enemy.size.x - intent.size.x) / 2.0,
		-intent.size.y - in_game_settings.intent_vertical_gap)
	# 不提高 z：z=1 会让意图绘制在 z=0 的 HUD / 瞄准卡 / 选卡覆盖层之上（决策 #306）。
	# 意图是敌人节点的子节点，同 z 时按树序仍绘制在敌人立绘之后（在头顶）。
	intent.z_index = 0
	var icon := _create_indicator_texture("Icon", intent.size)
	intent.add_child(icon)
	var value := _create_indicator_value("Value", intent.size,
		in_game_settings.intent_count_font_size)
	intent.add_child(value)
	enemy.add_child(intent)


func _refresh_enemy_health_bar(enemy: Control, enemy_state: BattleEnemyState) -> void:
	var bar := enemy.get_node_or_null("HealthBar") as Control
	if bar == null:
		return
	var name_label := enemy.get_node_or_null("Name") as Label
	if name_label != null:
		name_label.text = enemy_state.behavior.get_display_name()
	var fill := bar.get_node_or_null("Fill") as ColorRect
	var value_label := bar.get_node_or_null("Value") as Label
	if fill == null or value_label == null:
		return
	var max_health := enemy_state.current_max_health()
	if max_health <= 0:
		push_error("敌人最大生命值必须大于 0：%s" % enemy_state.behavior.get_enemy_id())
		return
	var current_health := maxi(enemy_state.health, 0)
	var ratio := clampf(float(current_health) / float(max_health), 0.0, 1.0)
	fill.size = _enemy_health_bar_content_size(bar)
	fill.size.x *= ratio
	value_label.text = "%d/%d" % [current_health, max_health]
	var status_icons := enemy.get_node_or_null("StatusIcons") as Control
	if status_icons != null:
		status_icons.position = Vector2(bar.position.x,
			bar.position.y + bar.size.y + in_game_settings.enemy_status_vertical_gap)


## 状态栏显示（决策 #162）：可叠加状态合并成一行；不可叠加状态若有多条，
## 就把原本合并的那一行拆成多行，各显示各自的数字。
func _apply_stack_display(active: Array[Dictionary], bag: StatusBag) -> void:
	if bag == null:
		return
	var groups := {}
	for entry in bag.entries:
		if entry == null or entry.definition == null or entry.value <= 0:
			continue
		if entry.definition.stackable or entry.definition.icon_id == "":
			continue
		if not groups.has(entry.definition.icon_id):
			groups[entry.definition.icon_id] = []
		groups[entry.definition.icon_id].append(entry.value)
	for icon_id in groups:
		var values: Array = groups[icon_id]
		if values.size() <= 1:
			continue
		for index in range(active.size() - 1, -1, -1):
			if active[index].get("id", "") == icon_id:
				active.remove_at(index)
		for value in values:
			active.append({"id": icon_id, "count": value})


func _refresh_enemy_status_icons(enemy: Control, enemy_state: BattleEnemyState) -> void:
	var status_icons := enemy.get_node_or_null("StatusIcons") as Control
	if status_icons == null:
		return
	var active: Array[Dictionary] = []
	if enemy_state.is_downed():
		# 多阶段 BOSS 倒地：显示「倒地」，倒地期间其余状态都已清空。
		active.append({"id": "downed", "count": 1})
		_refresh_indicator_row(status_icons, in_game_settings.status_icon_definitions,
			active, in_game_settings.status_icon_size, in_game_settings.status_icon_gap,
			in_game_settings.status_count_font_size)
		return
	if enemy_state.shield > 0:
		active.append({"id": "shield", "count": enemy_state.shield})
	if enemy_state.bleed > 0:
		active.append({"id": "bleed", "count": enemy_state.bleed})
	if enemy_state.burn > 0:
		active.append({"id": "burn", "count": enemy_state.burn})
	if enemy_state.thorns > 0:
		active.append({"id": "thorns", "count": enemy_state.thorns})
	if enemy_state.armor > 0:
		active.append({"id": "armor", "count": enemy_state.armor})
	# 风压不显示数字：直接读山挥状态栏里的「风压·微风/劲风/狂风」条目（决策 #170）
	for entry in enemy_state.status_bag.entries:
		if entry.definition != null and entry.definition.status_id.begins_with("wind_"):
			active.append({"id": entry.definition.icon_id, "count": 1})
	if enemy_state.strength > 0:
		active.append({"id": "strength", "count": enemy_state.strength})
	if enemy_state.morale > 0:
		active.append({"id": "morale", "count": enemy_state.morale})
	if enemy_state.heads > 0:
		active.append({"id": "heads", "count": enemy_state.heads})
	for mark in enemy_state.behavior.status_marks(enemy_state):
		active.append(mark)
	if enemy_state.stat_reduction_percent > 0:
		active.append({"id": "stat_reduction", "count": enemy_state.stat_reduction_percent})
	var enemy_index := enemy.get_index()
	var intent_action := _battle.enemy_intent_action(enemy_index) if _battle != null else null
	if intent_action != null and intent_action.skip_action:
		active.append({"id": "stun", "count": 1})
	for entry in enemy_state.status_bag.entries:
		if entry.definition == null or entry.definition.icon_id == "":
			continue
		var shown := false
		for row in active:
			if row.get("id", "") == entry.definition.icon_id:
				shown = true
				break
		if not shown:
			active.append({"id": entry.definition.icon_id, "count": entry.value,
				"status_id": entry.definition.status_id})
	_apply_stack_display(active, enemy_state.status_bag)
	_refresh_indicator_row(status_icons, in_game_settings.status_icon_definitions,
		active, in_game_settings.status_icon_size, in_game_settings.status_icon_gap,
		in_game_settings.status_count_font_size)


func _refresh_enemy_intent_display(enemy: Control, enemy_state: BattleEnemyState,
		enemy_index: int) -> void:
	var intent := enemy.get_node_or_null("Intent") as Control
	if intent == null:
		return
	var action := _battle.enemy_intent_action(enemy_index) if _battle != null else null
	intent.visible = enemy_state.is_alive() and action != null
	if action == null:
		return
	var indicator_id := _intent_indicator_id(action.intent_type)
	var definition := _find_indicator_definition(in_game_settings.intent_icon_definitions,
		indicator_id)
	if definition == null:
		push_error("缺少敌人意图图标定义：%s。" % indicator_id)
		intent.visible = false
		return
	var icon := intent.get_node_or_null("Icon") as TextureRect
	var value := intent.get_node_or_null("Value") as Label
	if icon == null or value == null:
		push_error("敌人意图显示缺少图标或数值节点。")
		return
	icon.texture = definition.icon_texture
	var display_name := action.display_name if not action.display_name.is_empty() \
		else action.intent_name
	var description := action.description
	if action.intent_type == EnemyCombatAction.IntentType.STUN:
		display_name = definition.display_name
		description = definition.description
	value.text = _battle.enemy_intent_display_value(enemy_index) \
		if action.intent_type == EnemyCombatAction.IntentType.ATTACK else ""
	# 伤害为 0（被属性降低 / 减伤压到 0）时文本为空：显式隐藏，不留旧数字（决策 #306）。
	value.visible = not value.text.is_empty()
	# 多段攻击的数字（如「8（3*4）」）比原矩形宽：保持右下角对齐重新量宽，
	# 让它向左伸展，避免被右侧的附加意图图标遮住。
	if not value.text.is_empty():
		var natural := value.get_minimum_size()
		value.size = Vector2(maxf(icon.size.x * 0.56, natural.x),
			maxf(icon.size.y * 0.52, natural.y))
		value.position = Vector2(icon.size.x - value.size.x, icon.size.y - value.size.y)
	# 多意图：主图标右侧依次追加附加意图图标。
	for child in intent.get_children():
		if String(child.name).begins_with("ExtraIntent"):
			child.queue_free()
	var skill_name := action.display_name if not action.display_name.is_empty() \
		else action.intent_name
	intent.set_meta("intent_skill_name", skill_name)
	intent.mouse_filter = Control.MOUSE_FILTER_STOP
	if not intent.has_meta("intent_hover_hooked"):
		intent.set_meta("intent_hover_hooked", true)
		intent.mouse_entered.connect(_on_enemy_intent_hover.bind(enemy_index, intent))
		intent.mouse_exited.connect(_hide_status_tip)
	var primary_definition := _find_indicator_definition(
		in_game_settings.intent_icon_definitions, indicator_id)
	var extra_ids := _intent_indicator_ids(action)
	for i in range(1, extra_ids.size()):
		var extra_definition := _find_indicator_definition(
			in_game_settings.intent_icon_definitions, extra_ids[i])
		if extra_definition == null:
			continue
		var extra_icon := TextureRect.new()
		extra_icon.name = "ExtraIntent%d" % i
		extra_icon.texture = extra_definition.icon_texture
		extra_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		extra_icon.size = icon.size
		extra_icon.position = icon.position + Vector2((icon.size.x + 4.0) * i, 0.0)
		extra_icon.mouse_filter = Control.MOUSE_FILTER_STOP
		extra_icon.mouse_entered.connect(
			_show_intent_tip.bind(extra_definition, skill_name, extra_icon))
		extra_icon.mouse_exited.connect(_hide_status_tip)
		intent.add_child(extra_icon)


func _intent_indicator_id(intent_type: int) -> String:
	match intent_type:
		EnemyCombatAction.IntentType.ATTACK:
			return "attack"
		EnemyCombatAction.IntentType.DEFENSE:
			return "defense"
		EnemyCombatAction.IntentType.BUFF:
			return "buff"
		EnemyCombatAction.IntentType.DEBUFF:
			return "debuff"
		EnemyCombatAction.IntentType.STUN:
			return "stun"
		EnemyCombatAction.IntentType.SUMMON:
			return "summon"
		EnemyCombatAction.IntentType.FIELD:
			return "field"
		EnemyCombatAction.IntentType.IDLE:
			return "idle"
	return ""


## 一个技能要显示的全部意图 id（主意图 + 附加意图）。
func _intent_indicator_ids(action: EnemyCombatAction) -> Array[String]:
	var ids: Array[String] = []
	var primary := _intent_indicator_id(action.intent_type)
	if not primary.is_empty():
		ids.append(primary)
	for extra in action.additional_intent_types:
		var extra_id := _intent_indicator_id(extra)
		if not extra_id.is_empty() and not ids.has(extra_id):
			ids.append(extra_id)
	return ids


## 「五行」标记 → 状态图标的 id；没有五行时返回空串（见 05_ui_hud/battle.md）。
func _element_indicator_id(element: int) -> String:
	match element:
		CardDefinition.Element.METAL:
			return "five_elements_metal"
		CardDefinition.Element.WOOD:
			return "five_elements_wood"
		CardDefinition.Element.WATER:
			return "five_elements_water"
		CardDefinition.Element.FIRE:
			return "five_elements_fire"
		CardDefinition.Element.EARTH:
			return "five_elements_earth"
		_:
			return ""


func _refresh_player_status_icons() -> void:
	if _player == null or _battle == null:
		return
	var status_icons := _player.get_node_or_null("StatusIcons") as Control
	if status_icons == null:
		return
	var active: Array[Dictionary] = []
	# 一念：50% 觉醒后才显示「神化 / 魔化」标签（纯展示，无数值效果）。
	# 普通态（<50%）不显示，避免与普通立绘 / 普通能量图不一致。
	if _current_role != null and _current_role.role_id == "yinian":
		var form_id := _battle.current_form_id()
		if form_id == "god" or form_id == "demon":
			active.append({"id": "shenhua" if form_id == "god" else "mohua", "count": 1})
	if _battle.player_labor > 0:
		active.append({"id": "labor", "count": _battle.player_labor})
	if _battle.player_weak_turns > 0:
		active.append({"id": "weak", "count": _battle.player_weak_turns})
	if _battle.player_bleed > 0:
		active.append({"id": "bleed", "count": _battle.player_bleed})
	if _battle.player_poison > 0:
		active.append({"id": "poison", "count": _battle.player_poison})
	if _battle.player_tangle > 0:
		active.append({"id": "tangle", "count": _battle.player_tangle})
	if _battle.player_drought > 0:
		active.append({"id": "drought", "count": _battle.player_drought})
	if _battle.player_fear:
		active.append({"id": "fear", "count": 1})
	if _battle.player_fragile > 0:
		active.append({"id": "fragile", "count": _battle.player_fragile})
	if _battle.player_burn > 0:
		active.append({"id": "burn", "count": _battle.player_burn})
	if _battle.player_shield > 0:
		active.append({"id": "shield", "count": _battle.player_shield})
	if _battle.player_strength + _battle.event_strength > 0:
		active.append({"id": "strength",
			"count": _battle.player_strength + _battle.event_strength})
	if _battle.event_thorns > 0:
		active.append({"id": "thorns", "count": _battle.event_thorns})
	if _battle.player_agility > 0:
		active.append({"id": "agility", "count": _battle.player_agility})
	if _battle.earth_metal_turns > 0:
		active.append({"id": "earth_metal", "count": _battle.earth_metal_turns})
	if _battle.metal_water_turns > 0:
		active.append({"id": "metal_water", "count": _battle.metal_water_turns})
	# 无极的两个标记状态：只有「有两种能量」的角色才有（云岚没有）
	if _current_role != null and _current_role.role_id == "wuji":
		active.append({
			"id": "yin_yang_yin" if _battle.yin_yang_state == 1 else "yin_yang_yang",
			"count": 1,
		})
		var element_id := _element_indicator_id(_battle.element_state)
		if not element_id.is_empty():
			active.append({"id": element_id, "count": 1})
	if _battle.player_damage_reduction_percent > 0:
		active.append({"id": "damage_reduction", "count": _battle.player_damage_reduction_percent})
	if _battle.pending_energy > 0:
		active.append({"id": "dantian", "count": _battle.pending_energy})
	if _battle.player_attribute_buff_percent > 0:
		active.append({
			"id": "myriad_qi_return_to_origin",
			"count": _battle.player_attribute_buff_percent,
		})
	# 「能量枯竭」：层数 = 本回合还剩几张非被动卡可打出（角色配了出牌数才存在）
	if _battle.has_energy_depletion():
		active.append({"id": "energy_depletion", "count": _battle.player_energy_depletion})
	# 被动卡带来的常驻状态（炁体源流 · 攻 / 防，煞炁五劫进度）
	if _battle.has_passive_card(Battle.PASSIVE_QI_BODY_ORIGIN_FLOW):
		if _battle.passive_damage_bonus() > 0:
			active.append({
				"id": "origin_flow_attack",
				"count": _battle.passive_damage_bonus(),
			})
		if _battle.passive_damage_reduction() > 0:
			active.append({
				"id": "origin_flow_defense",
				"count": _battle.passive_damage_reduction(),
			})
	if _battle.passive_calamity_progress() > 0:
		active.append({
			"id": "five_calamities",
			"count": _battle.passive_calamity_progress(),
		})
	# 玩家状态图标**竖排**在角色左侧，从上到下（决策 #108）
	# 状态栏里还没被字段清单覆盖的状态（存血、黄裳、水镜、大旱、大兵等）。
	for entry in _battle.player_status_bag.entries:
		if entry.definition == null or entry.definition.icon_id == "":
			continue
		if entry.definition.status_id in ["yin_yang", "five_elements"]:
			continue
		if entry.definition.status_id in ["yin_yang", "five_elements"]:
			continue
		var shown := false
		for row in active:
			if row.get("id", "") == entry.definition.icon_id:
				shown = true
				break
		if not shown:
			active.append({"id": entry.definition.icon_id, "count": entry.value,
				"status_id": entry.definition.status_id})
	_apply_stack_display(active, _battle.player_status_bag)
	_refresh_indicator_column(status_icons, in_game_settings.status_icon_definitions,
		active, in_game_settings.status_icon_size, in_game_settings.status_icon_gap,
		in_game_settings.status_count_font_size)
	status_icons.position = Vector2(
		-(in_game_settings.status_icon_size.x + in_game_settings.player_status_side_gap),
		in_game_settings.player_status_vertical_gap)
	status_icons.visible = not active.is_empty()


func _refresh_indicator_row(container: Control,
		definitions: Array[CombatIndicatorDefinition], active: Array[Dictionary],
		icon_size: Vector2, gap: float, count_font_size: int) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
	var row_width := float(active.size()) * icon_size.x \
		+ maxf(0.0, float(active.size() - 1) * gap)
	container.size = Vector2(row_width, icon_size.y)
	for index in active.size():
		var indicator_id: String = active[index]["id"]
		var definition := _find_indicator_definition(definitions, indicator_id)
		if definition == null:
			push_error("缺少状态图标定义：%s。" % indicator_id)
			continue
		var icon := _create_indicator_icon(definition, int(active[index]["count"]),
			icon_size, count_font_size, String(active[index].get("status_id", "")))
		icon.set_meta("status_value", int(active[index]["count"]))
		icon.position.x = float(index) * (icon_size.x + gap)
		container.add_child(icon)


## 与 `_refresh_indicator_row()` 同样的内容，但**从上到下**排成一列（玩家状态图标用它）。
func _refresh_indicator_column(container: Control,
		definitions: Array[CombatIndicatorDefinition], active: Array[Dictionary],
		icon_size: Vector2, gap: float, count_font_size: int) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
	var column_height := float(active.size()) * icon_size.y \
		+ maxf(0.0, float(active.size() - 1) * gap)
	container.size = Vector2(icon_size.x, column_height)
	for index in active.size():
		var indicator_id: String = active[index]["id"]
		var definition := _find_indicator_definition(definitions, indicator_id)
		if definition == null:
			push_error("缺少状态图标定义：%s。" % indicator_id)
			continue
		var icon := _create_indicator_icon(definition, int(active[index]["count"]),
			icon_size, count_font_size, String(active[index].get("status_id", "")))
		icon.set_meta("status_value", int(active[index]["count"]))
		icon.position.y = float(index) * (icon_size.y + gap)
		container.add_child(icon)


## 状态图标的悬停简介：圆角矩形 + 居中大名词 + 左对齐简介（决策 #139）。
## 敌人意图悬浮：技能名 + 对应意图简介（圆角矩形，与状态悬浮同款）。
func _on_enemy_intent_hover(enemy_index: int, intent_control: Control) -> void:
	if _battle == null:
		return
	var action := _battle.enemy_intent_action(enemy_index)
	if action == null:
		return
	var intent_id := _intent_indicator_id(action.intent_type)
	var definition := _find_indicator_definition(
		in_game_settings.intent_icon_definitions, intent_id)
	if definition == null:
		return
	var skill_name: String = intent_control.get_meta(
		"intent_skill_name", definition.display_name)
	_show_intent_tip(definition, skill_name, intent_control)


func _show_intent_tip(definition: CombatIndicatorDefinition, skill_name: String,
		icon: Control) -> void:
	if _status_tip == null:
		_build_status_tip()
	if _status_tip == null or definition == null:
		return
	_status_tip_name.text = skill_name
	_status_tip_desc.text = definition.description
	_status_tip.visible = true
	_status_tip.size = _status_tip.get_combined_minimum_size()
	var rect := icon.get_global_rect()
	var target := Vector2(rect.end.x + in_game_settings.status_tip_offset,
		rect.position.y)
	target.x = minf(target.x, size.x - _status_tip.size.x)
	_status_tip.position = target


## 状态悬浮：优先按状态词条取名称与「局内简介」，避免共用图标时显示错名。
## 状态简介占位符：{X} / {X × 2} / {阴阳状态} / {五行状态}。
func _format_status_description(text: String, value: int) -> String:
	var result := text
	result = result.replace("{X × 2}", str(value * 2))
	result = result.replace("{X×2}", str(value * 2))
	result = result.replace("{X*2}", str(value * 2))
	result = result.replace("{X}", str(value))
	if result.contains("{阴阳状态}"):
		var yin := _battle != null and _battle.yin_yang_state == 1
		result = result.replace("{阴阳状态}", "阴" if yin else "阳")
	if result.contains("{五行状态}"):
		var element_names := {
			"five_elements_metal": "金", "five_elements_wood": "木",
			"five_elements_water": "水", "five_elements_fire": "火",
			"five_elements_earth": "土",
		}
		var element_id := _element_indicator_id(_battle.element_state) if _battle != null else ""
		result = result.replace("{五行状态}", String(element_names.get(element_id, "无")))
	return result


func _show_catalog_status_tip(status_id: String, icon: Control) -> void:
	var catalog := load("res://data/status_catalog.tres") as StatusCatalog
	var status := catalog.find(status_id) if catalog != null else null
	if status == null:
		return
	var value := int(icon.get_meta("status_value", 0))
	var description := _format_status_description(status.description, value)
	if status.description_at_zero != "" and value <= 0:
		description = status.description_at_zero
	_show_tip_text(status.display_name, description, icon)


## 统一的状态/意图圆角提示（名称 + 简介）。
func _show_tip_text(tip_name: String, description: String, icon: Control) -> void:
	if _status_tip == null:
		_build_status_tip()
	if _status_tip == null:
		return
	_status_tip_name.text = tip_name
	_status_tip_desc.text = description
	_status_tip.visible = true
	_status_tip.size = _status_tip.get_combined_minimum_size()
	var rect := icon.get_global_rect()
	var target := Vector2(rect.end.x + in_game_settings.status_tip_offset,
		rect.position.y)
	target.x = minf(target.x, size.x - _status_tip.size.x)
	_status_tip.position = target


func _show_status_tip(definition: CombatIndicatorDefinition, icon: Control) -> void:
	if _status_tip == null:
		_build_status_tip()
	if _status_tip == null or definition == null:
		return
	_status_tip_name.text = definition.display_name
	var value := int(icon.get_meta("status_value", 0))
	var description := _format_status_description(definition.description, value)
	if value <= 0 and not definition.description_at_zero.is_empty():
		description = definition.description_at_zero
	if definition.indicator_id == "progress" and _battle != null:
		description = "当前进度：%d / %d；攒满后获得 1 点能量。" % [
			_battle.progress, _battle.progress_threshold()]
	_status_tip_desc.text = description
	_status_tip.visible = true
	_status_tip.size = _status_tip.get_combined_minimum_size()
	var rect := icon.get_global_rect()
	var target := Vector2(rect.end.x + in_game_settings.status_tip_offset,
		rect.position.y)
	target.x = minf(target.x, size.x - _status_tip.size.x)
	target.y = clampf(target.y, 0.0, size.y - _status_tip.size.y)
	_status_tip.position = target - global_position
	_status_tip.move_to_front()


func _hide_status_tip() -> void:
	if _status_tip != null:
		_status_tip.visible = false


func _build_status_tip() -> void:
	_status_tip = PanelContainer.new()
	_status_tip.name = "StatusTip"
	_status_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = in_game_settings.status_tip_color
	style.set_corner_radius_all(in_game_settings.status_tip_corner_radius)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = in_game_settings.status_tip_border_color
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	_status_tip.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	_status_tip.add_child(box)
	_status_tip_name = Label.new()
	_status_tip_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_tip_name.add_theme_font_size_override("font_size",
		in_game_settings.status_tip_name_font_size)
	_status_tip_name.add_theme_color_override("font_color",
		in_game_settings.status_tip_text_color)
	_status_tip_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_status_tip_name)
	_status_tip_desc = Label.new()
	_status_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_tip_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_status_tip_desc.custom_minimum_size = Vector2(in_game_settings.status_tip_width, 0)
	_status_tip_desc.add_theme_font_size_override("font_size",
		in_game_settings.status_tip_desc_font_size)
	_status_tip_desc.add_theme_color_override("font_color",
		in_game_settings.status_tip_text_color)
	_status_tip_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_status_tip_desc)
	_status_tip.z_index = 20
	_status_tip.visible = false
	add_child(_status_tip)


func _create_indicator_icon(definition: CombatIndicatorDefinition, count: int,
		icon_size: Vector2, count_font_size: int, status_id: String = "") -> Control:
	var indicator := Control.new()
	indicator.name = "Status_%s" % definition.indicator_id
	indicator.size = icon_size
	indicator.mouse_filter = Control.MOUSE_FILTER_PASS
	if status_id.is_empty():
		indicator.mouse_entered.connect(_show_status_tip.bind(definition, indicator))
	else:
		indicator.mouse_entered.connect(_show_catalog_status_tip.bind(status_id, indicator))
	indicator.mouse_exited.connect(_hide_status_tip)
	# 圆角深色底衬把图标从复杂战斗背景中托出来；它不接收鼠标，悬停仍落在 indicator 上。
	var backdrop := Panel.new()
	backdrop.name = "Backdrop"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.position = Vector2.ZERO
	backdrop.size = icon_size
	var backdrop_style := StyleBoxFlat.new()
	backdrop_style.bg_color = in_game_settings.status_icon_backdrop_color
	backdrop_style.border_color = in_game_settings.status_icon_backdrop_border_color
	backdrop_style.set_border_width_all(
		maxi(in_game_settings.status_icon_backdrop_border_width, 0))
	backdrop_style.set_corner_radius_all(
		maxi(in_game_settings.status_icon_backdrop_corner_radius, 0))
	backdrop.add_theme_stylebox_override("panel", backdrop_style)
	indicator.add_child(backdrop)
	var icon := _create_indicator_texture("Icon", icon_size)
	icon.texture = definition.icon_texture
	indicator.add_child(icon)
	var value := _create_indicator_value("Count", icon_size, count_font_size)
	value.text = str(count) if count > 0 else ""
	indicator.add_child(value)
	return indicator


func _create_indicator_texture(node_name: String, icon_size: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = node_name
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return icon


func _create_indicator_value(node_name: String, icon_size: Vector2,
		font_size: int) -> Label:
	var value := Label.new()
	value.name = node_name
	value.position = Vector2(icon_size.x * 0.44, icon_size.y * 0.48)
	value.size = Vector2(icon_size.x * 0.56, icon_size.y * 0.52)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	value.add_theme_font_size_override("font_size", font_size)
	value.add_theme_color_override("font_color", in_game_settings.indicator_count_color)
	value.add_theme_color_override(
		"font_outline_color", in_game_settings.indicator_count_outline_color)
	value.add_theme_constant_override(
		"outline_size", in_game_settings.indicator_count_outline_size)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return value


func _find_indicator_definition(definitions: Array[CombatIndicatorDefinition],
		indicator_id: String) -> CombatIndicatorDefinition:
	for definition in definitions:
		if definition != null and definition.indicator_id == indicator_id:
			return definition
	return null


func _enemy_health_bar_content_offset() -> Vector2:
	return in_game_settings.enemy_health_bar_inset \
		+ Vector2.ONE * float(in_game_settings.enemy_health_bar_border_width)


func _enemy_health_bar_content_size(bar: Control) -> Vector2:
	var offset := _enemy_health_bar_content_offset()
	return Vector2(
		maxf(0.0, bar.size.x - offset.x * 2.0),
		maxf(0.0, bar.size.y - offset.y * 2.0)
	)


func _refresh_enemy_health_bar_visibility(mouse_position: Vector2) -> void:
	if _enemies == null:
		return
	var hovered_enemy := _enemy_under_pointer(mouse_position)
	for child in _enemies.get_children():
		var enemy := child as Control
		if enemy == null:
			continue
		var health_bar := enemy.get_node_or_null("HealthBar") as Control
		var name_label := enemy.get_node_or_null("Name") as Label
		var status_icons := enemy.get_node_or_null("StatusIcons") as Control
		var enemy_index := enemy.get_index()
		if health_bar == null or enemy_index >= _enemy_states.size():
			continue
		health_bar.visible = (_enemy_states[enemy_index].is_alive()
			or _enemy_states[enemy_index].is_downed()) \
			and (_show_all_enemy_health_bars or enemy == hovered_enemy)
		if name_label != null:
			name_label.visible = health_bar.visible
		if status_icons != null:
			status_icons.visible = health_bar.visible


func _enemy_under_pointer(mouse_position: Vector2) -> Control:
	if _enemies == null:
		return null
	var nearest: Control
	var nearest_distance := INF
	for child in _enemies.get_children():
		var enemy := child as Control
		if enemy == null or not enemy.visible:
			continue
		var enemy_index := enemy.get_index()
		if enemy_index < _enemy_states.size() and not _enemy_states[enemy_index].is_alive():
			continue
		if not _enemy_hovered(enemy, mouse_position):
			continue
		var distance := mouse_position.distance_to(_enemy_center(enemy))
		if distance < nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest


func _enemy_hovered(enemy: Control, mouse_position: Vector2) -> bool:
	var hover_rect := _enemy_rect(enemy)
	for node_name in ["Name", "HealthBar", "StatusIcons"]:
		var hover_area := enemy.get_node_or_null(node_name) as Control
		if hover_area != null and hover_area.visible \
				and hover_area.size.x > 0.0 and hover_area.size.y > 0.0:
			hover_rect = hover_rect.merge(hover_area.get_global_rect())
	return hover_rect.has_point(mouse_position)


## 当前在场的敌人数量（调试 / 测试用）。
func enemy_count() -> int:
	return _enemies.get_child_count() if _enemies != null else 0


func _show_default_enemies() -> void:
	var textures: Array[Texture2D] = []
	for _index in in_game_settings.enemy_default_count:
		textures.append(in_game_settings.enemy_texture)
	set_enemies(textures)


func _build_background() -> void:
	var background := TextureRect.new()
	background.name = "Background"
	background.texture = _stage_background_texture()
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_background = background


func _build_environment_effects() -> void:
	_environment_overlay = ColorRect.new()
	_environment_overlay.name = "EnvironmentOverlay"
	_environment_overlay.color = Color(1, 1, 1, 0)
	_environment_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_environment_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_environment_overlay)

	_snowfall_layer = Control.new()
	_snowfall_layer.name = "Snowfall"
	_snowfall_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snowfall_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_snowfall_layer.visible = false
	add_child(_snowfall_layer)


func _build_zhulong_snowflakes() -> void:
	if _snowflakes_initialized:
		return
	_snowflakes_initialized = true
	var viewport_size := get_viewport_rect().size
	for index in maxi(in_game_settings.zhulong_snowflake_count, 0):
		var snowflake := ColorRect.new()
		snowflake.name = "Snowflake%d" % index
		snowflake.size = Vector2.ONE * in_game_settings.zhulong_snowflake_size
		snowflake.rotation = deg_to_rad(45)
		snowflake.color = in_game_settings.zhulong_snow_color
		snowflake.mouse_filter = Control.MOUSE_FILTER_IGNORE
		snowflake.position = Vector2(
			randf_range(0, viewport_size.x), randf_range(0, viewport_size.y))
		_snowfall_layer.add_child(snowflake)
		_snowflakes.append(snowflake)
		_snowflake_speeds.append(randf_range(
			in_game_settings.zhulong_snowfall_speed_range.x,
			in_game_settings.zhulong_snowfall_speed_range.y))
		_snowflake_drifts.append(randf_range(
			-in_game_settings.zhulong_snowfall_horizontal_drift,
			in_game_settings.zhulong_snowfall_horizontal_drift))


## 当前领主的美术变体键（九尾狐 `three_tail`/`six_tail`/`nine_tail`、马腹 `human`/`tiger`、
## 蜚 `field1`/`field2`/`field3`）。场上没有多形态领主时返回空字符串。
func _battle_art_variant_key() -> String:
	for enemy_state in _enemy_states:
		var variant: String = enemy_state.behavior.art_variant_key()
		if not variant.is_empty():
			return variant
	return ""


## 背景候选路径，**按顺序取第一个存在的**：
## `{关}_{阶段}_{变体}` → `{关}_{变体}` → `{关}_{阶段}` → `{关}`。
## 所以一关多阶段共用一张通用图，只有带专属美术的领主才需要变体图。
func scene_background_candidates(level_number: int, stage_number: int,
		variant: String) -> PackedStringArray:
	var base := "res://assets/textures/levels/level%d" % level_number
	var paths := PackedStringArray()
	if not variant.is_empty():
		paths.append("%s_%d_%s_background.png" % [base, stage_number, variant])
		paths.append("%s_%s_background.png" % [base, variant])
	paths.append("%s_%d_background.png" % [base, stage_number])
	paths.append("%s_background.png" % base)
	return paths


## 地面带的候选路径，编号与背景一致（`assets/textures/battle/`）。
func scene_ground_candidates(level_number: int, stage_number: int,
		variant: String) -> PackedStringArray:
	var base := "res://assets/textures/battle/battle_ground_%d" % level_number
	var paths := PackedStringArray()
	if not variant.is_empty():
		paths.append("%s_%d_%s.png" % [base, stage_number, variant])
		paths.append("%s_%s.png" % [base, variant])
	paths.append("%s_%d.png" % [base, stage_number])
	paths.append("%s.png" % base)
	return paths


## 关卡背景：候选路径里第一个存在的图；都没有（或还没选关）时回退到
## `in_game_settings.background_texture`。
func _stage_background_texture() -> Texture2D:
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session != null and session.has_selected_level() and session.selected_level != null:
		var candidates := scene_background_candidates(
			session.selected_level.level_number, session.current_stage_number(),
			_battle_art_variant_key())
		for path in candidates:
			if not ResourceLoader.exists(path):
				continue
			var stage_texture := load(path) as Texture2D
			if stage_texture != null:
				return stage_texture
	return in_game_settings.background_texture


## 地面带：同一套候选编号；缺文件时回退到 `in_game_settings.ground_texture`。
func _stage_ground_texture() -> Texture2D:
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session != null and session.has_current_encounter():
		var candidates := scene_ground_candidates(
			session.selected_level.level_number, session.current_stage_number(),
			_battle_art_variant_key())
		for path in candidates:
			if not ResourceLoader.exists(path):
				continue
			var stage_texture := load(path) as Texture2D
			if stage_texture != null:
				return stage_texture
	return in_game_settings.ground_texture


## 领主的阶段 / 形态 / 场地变了就换背景与地面；变体键没变时什么都不做。
func _refresh_battle_scene_art() -> void:
	if _background == null and _ground == null:
		return
	var variant := _battle_art_variant_key()
	if variant == _last_scene_variant:
		return
	_last_scene_variant = variant
	if _background != null:
		_background.texture = _stage_background_texture()
	if _ground != null:
		_ground.texture = _stage_ground_texture()


func _build_ground() -> void:
	var rect := in_game_settings.ground_rect
	var ground := TextureRect.new()
	ground.name = "Ground"
	ground.texture = _stage_ground_texture()
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 地面贴图的画布尺寸就是显示尺寸，所以直接拉伸不产生额外变形
	ground.stretch_mode = TextureRect.STRETCH_SCALE
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.material = _build_ground_feather_material(rect.size)
	ground.position = rect.position
	ground.size = rect.size
	add_child(ground)
	_ground = ground


## 地面顶部的羽化材质：高度按 `ground_rect` 换算成 UV 比例，参数全部来自 `InGameSettings`。
## 高度 <= 0 时返回 `null`（不挂材质，等价于关闭）。
func _build_ground_feather_material(ground_size: Vector2) -> ShaderMaterial:
	if in_game_settings == null or in_game_settings.ground_feather_height <= 0.0:
		return null
	var shader := load(GROUND_FEATHER_SHADER) as Shader
	if shader == null:
		push_warning("缺少地面羽化 shader：%s" % GROUND_FEATHER_SHADER)
		return null
	var material := ShaderMaterial.new()
	material.shader = shader
	var ratio := in_game_settings.ground_feather_height / maxf(ground_size.y, 1.0)
	material.set_shader_parameter("feather_height", clampf(ratio, 0.0, 1.0))
	material.set_shader_parameter("feather_curve", maxf(in_game_settings.ground_feather_curve, 0.01))
	material.set_shader_parameter("feather_min_alpha",
		clampf(in_game_settings.ground_feather_min_alpha, 0.0, 1.0))
	return material


func _build_battlefield() -> void:
	var battlefield := _create_layer("Battlefield")
	_battlefield = battlefield

	_player = StandingSprite.new()
	_player.name = "Player"
	_player.foot_center = in_game_settings.character_foot
	_player.max_size = in_game_settings.character_max_size
	battlefield.add_child(_player)
	_player.set_sprite(in_game_settings.character_texture)
	_reset_player_rest_position()
	var player_status_icons := Control.new()
	player_status_icons.name = "StatusIcons"
	player_status_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.add_child(player_status_icons)
	_build_clone_shade(battlefield)

	_enemies = _create_group(battlefield, "Enemies")
	# 护盾特效：在敌人之上、状态特效之下；只做视觉，不挂到单位节点下。
	_shield_fx_layer = _create_group(battlefield, "ShieldEffects")
	# 状态特效：在敌人之上、受击灵炁特效之下；只做视觉，不挂到敌人节点下。
	_status_fx_layer = _create_group(battlefield, "StatusEffects")
	# 受击灵炁特效：两层的绘制顺序 = 添加顺序，都夹在敌人之后、HUD 之前。
	_hit_fx_back = _create_group(battlefield, "EffectsBack")
	_hit_fx_front = _create_group(battlefield, "EffectsFront")


## 风像残影的可见化身：站在角色右侧的半透明立绘，头顶带名称与「生命 X/Y」血条。
## 它只显示 `Battle.clone_health / clone_max_health`，不参与规则结算。
func _build_clone_shade(battlefield: Control) -> void:
	_clone_shade = StandingSprite.new()
	_clone_shade.name = "PlayerClone"
	_clone_shade.foot_center = in_game_settings.character_foot
	_clone_shade.max_size = in_game_settings.clone_shade_max_size
	_clone_shade.visible = false
	battlefield.add_child(_clone_shade)
	_clone_shade.set_sprite(in_game_settings.character_texture)
	_clone_shade.self_modulate = in_game_settings.clone_shade_modulate

	var bar := Control.new()
	bar.name = "HealthBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = in_game_settings.clone_shade_bar_size
	_clone_shade.add_child(bar)

	var frame := Panel.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = in_game_settings.enemy_health_bar_background_color
	frame_style.border_color = in_game_settings.enemy_health_bar_border_color
	frame_style.set_border_width_all(in_game_settings.enemy_health_bar_border_width)
	frame.add_theme_stylebox_override("panel", frame_style)
	bar.add_child(frame)

	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = in_game_settings.enemy_health_bar_fill_color
	fill.position = in_game_settings.enemy_health_bar_inset
	fill.size = _clone_shade_bar_content_size()
	bar.add_child(fill)

	var value_label := _create_label("Value", "", Rect2(Vector2.ZERO, bar.size),
		in_game_settings.enemy_health_bar_font_size,
		in_game_settings.enemy_health_bar_text_color)
	bar.add_child(value_label)

	var name_label := _create_label("Name", in_game_settings.clone_shade_name,
		Rect2(Vector2(0, -26), Vector2(bar.size.x, 24)),
		in_game_settings.clone_shade_name_font_size,
		in_game_settings.enemy_health_bar_text_color)
	name_label.add_theme_constant_override("outline_size", 4)
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	bar.add_child(name_label)


func _clone_shade_bar_content_size() -> Vector2:
	return in_game_settings.clone_shade_bar_size - in_game_settings.enemy_health_bar_inset * 2.0


## 残影数值 / 角色变化后刷新立绘与血条；没有残影（生命 <= 0）时整块隐藏。
func _refresh_clone_shade() -> void:
	if _clone_shade == null:
		return
	var has_clone := _battle != null and _battle.clone_health > 0
	_clone_shade.visible = has_clone
	if not has_clone:
		return
	var role_texture: Texture2D = _current_role.ingame_texture if _current_role != null else null
	if role_texture == null:
		role_texture = in_game_settings.character_texture
	if _clone_shade.texture != role_texture:
		_clone_shade.set_sprite(role_texture)
	_layout_clone_shade()
	var bar := _clone_shade.get_node_or_null("HealthBar") as Control
	if bar == null:
		return
	var name_label := bar.get_node_or_null("Name") as Label
	if name_label != null:
		name_label.text = in_game_settings.clone_shade_name
	var fill := bar.get_node_or_null("Fill") as ColorRect
	var value_label := bar.get_node_or_null("Value") as Label
	if fill == null or value_label == null:
		return
	var max_health := maxi(_battle.clone_max_health, _battle.clone_health)
	var current := maxi(_battle.clone_health, 0)
	var ratio := 0.0 if max_health <= 0 \
		else clampf(float(current) / float(max_health), 0.0, 1.0)
	fill.size = _clone_shade_bar_content_size()
	fill.size.x *= ratio
	value_label.text = "生命 %d/%d" % [current, max_health]


## 把残影摆在角色贴图右侧、脚底对齐同一地面线，血条挂在头顶。
func _layout_clone_shade() -> void:
	if _clone_shade == null or _player == null:
		return
	var clone_size := _clone_shade.displayed_size()
	var foot_x := _player.position.x + _player.size.x \
		+ in_game_settings.clone_shade_gap + clone_size.x / 2.0
	_clone_shade.foot_center = Vector2(foot_x, in_game_settings.character_foot.y)
	_clone_shade.apply_layout()
	var bar := _clone_shade.get_node_or_null("HealthBar") as Control
	if bar == null:
		return
	bar.size = in_game_settings.clone_shade_bar_size
	bar.position = Vector2(
		round((_clone_shade.size.x - bar.size.x) / 2.0),
		round(-bar.size.y - in_game_settings.clone_shade_bar_gap))


func _build_hud() -> void:
	var hud := _create_layer(HUD_NODE)
	var top_left := _create_group(hud, "HUDTopLeft")
	var top_right := _create_group(hud, "HUDTopRight")
	var piles := _create_group(hud, "CardPiles")
	var hand := _create_group(hud, "HandArea")

	_build_pollution_badge(top_left)
	_build_hand_slots(hand)

	var groups := {
		"HUDTopLeft": top_left,
		"HUDTopRight": top_right,
		"CardPiles": piles,
		"HandArea": hand,
	}
	_hud_groups = groups
	for definition in in_game_settings.hud_slots:
		if definition == null:
			continue
		var parent: Node = groups.get(definition.group, hud)
		var button := _create_hud_button(definition)
		_hud_buttons[definition.slot_id] = button
		parent.add_child(button)
	# 还没传入角色时，能量 / 秘技用配置里的占位圆圈（见 `_apply_role_icons`）
	_apply_role_icons(null)
	_connect_end_turn_button()
	_connect_energy_button()
	_connect_ultimate_button()
	_connect_enemy_health_bar_button()
	_connect_card_collection_viewer_buttons()


## 「进度」文字：挂在 HUD 层，位置与样式取自 `InGameSettings`。
## 进度是**角色属性**（造成 / 受到伤害累积、攒够阈值换能量），不走状态图标体系。
func _build_progress_label(parent: Node) -> void:
	_progress_label = Label.new()
	_progress_label.name = "ProgressLabel"
	_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_label.position = in_game_settings.progress_label_rect.position
	_progress_label.size = in_game_settings.progress_label_rect.size
	_progress_label.add_theme_font_size_override("font_size",
		in_game_settings.progress_label_font_size)
	_progress_label.add_theme_color_override("font_color",
		in_game_settings.progress_label_color)
	parent.add_child(_progress_label)
	_refresh_progress_label()


## 刷新进度文字（例如「进度 3/10」）。`progress_threshold() = 0` 的角色完全不启用，整条隐藏。
func _refresh_progress_label() -> void:
	if _progress_label == null:
		return
	var threshold := 0
	if _battle != null:
		threshold = _battle.progress_threshold()
	if threshold <= 0:
		_progress_label.visible = false
		_progress_label.text = ""
		return
	_progress_label.visible = true
	_progress_label.text = in_game_settings.progress_label_template % [
		_battle.progress_name(), _battle.progress_ratio_text()]


## 被动卡槽：当前卡组的那张被动卡（每个卡组正好 1 张），放在屏幕左下角。
## 缩略卡只留卡名与外框（0.33 缩放后描述文字是糊的），卡下跟一行短状态；
## 悬停时在右上方弹出 1:1 卡面 + 名称与完整说明。位置 / 尺寸 / 颜色都在
## `InGameSettings.passive_*`（见 05_ui_hud/battle.md）。
func _refresh_passive_slot() -> void:
	var passive: CardDefinition = _battle.passive_card if _battle != null else null
	if passive == null:
		if _passive_slot != null:
			_passive_slot.visible = false
		if _passive_state_label != null:
			_passive_state_label.visible = false
		_hide_passive_detail()
		return
	_ensure_passive_slot()
	if _passive_slot == null:
		return
	_passive_slot.visible = true
	if _passive_shown_card != passive and _passive_card != null:
		_passive_card.show_card(passive, _frame_for_definition(passive))
		var description := _passive_card.get_node_or_null("Description") as Control
		if description != null:
			description.visible = false
		_passive_shown_card = passive
	var state_text := _battle.passive_state_text()
	_passive_state_label.text = state_text
	_passive_state_label.visible = not state_text.is_empty()
	if _passive_detail != null and _passive_detail.visible:
		_passive_detail.show_card(passive, _frame_for_definition(passive))


## 第一次需要时把被动卡槽、状态行与悬停详情卡建出来（之后复用）。
func _ensure_passive_slot() -> void:
	if _passive_slot != null:
		return
	if in_game_settings == null:
		return
	var hud := get_node_or_null(HUD_NODE)
	var scene := load(CARD_SCENE) as PackedScene
	if hud == null or scene == null:
		return

	_passive_slot = Control.new()
	_passive_slot.name = "PassiveSlot"
	_passive_slot.position = in_game_settings.passive_slot_rect.position
	_passive_slot.size = in_game_settings.passive_slot_rect.size
	_passive_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	hud.add_child(_passive_slot)

	var card := scene.instantiate() as CardView
	if card != null:
		card.name = "Card"
		card.scale = Vector2.ONE * in_game_settings.passive_card_scale
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_passive_slot.add_child(card)
		# 基准卡面变高后按高度贴满槽位，宽度会略窄；水平居中，避免缩略图贴左。
		card.position = Vector2(
			maxf((_passive_slot.size.x - card.size.x * card.scale.x) / 2.0, 0.0), 0.0)
		_passive_card = card

	# 悬停热区铺满槽位：卡面自己不吃鼠标，交互统一由这一层按钮收。
	var hover := Button.new()
	hover.name = "Hover"
	hover.flat = true
	hover.focus_mode = Control.FOCUS_NONE
	hover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hover.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hover.mouse_entered.connect(_on_passive_hover.bind(true))
	hover.mouse_exited.connect(_on_passive_hover.bind(false))
	_passive_slot.add_child(hover)

	_passive_state_label = Label.new()
	_passive_state_label.name = "PassiveState"
	_passive_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_passive_state_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_passive_state_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_passive_state_label.position = in_game_settings.passive_state_rect.position
	_passive_state_label.size = in_game_settings.passive_state_rect.size
	_passive_state_label.add_theme_font_size_override("font_size",
		in_game_settings.passive_state_font_size)
	_passive_state_label.add_theme_color_override("font_color",
		in_game_settings.passive_state_color)
	_passive_state_label.add_theme_constant_override("outline_size",
		in_game_settings.passive_state_outline_size)
	_passive_state_label.add_theme_color_override("font_outline_color",
		in_game_settings.passive_state_outline_color)
	_passive_state_label.visible = false
	hud.add_child(_passive_state_label)

	var detail := scene.instantiate() as CardView
	if detail != null:
		detail.name = "PassiveDetail"
		detail.position = in_game_settings.passive_detail_rect.position
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.visible = false
		hud.add_child(detail)
		_passive_detail = detail


func _on_passive_hover(entered: bool) -> void:
	if entered:
		_show_passive_detail()
	else:
		_hide_passive_detail()


## 悬停：1:1 卡面（卡面本身已经写了效果描述）+ 只显示**当前数值**的提示框。
## 没有额外数值的被动（如阴阳无极）就只弹卡面，不弹空提示框。
func _show_passive_detail() -> void:
	if _passive_detail == null or _battle == null or _battle.passive_card == null:
		return
	var passive := _battle.passive_card
	_passive_detail.show_card(passive, _frame_for_definition(passive))
	_passive_detail.visible = true
	var detail := _battle.passive_detail_text()
	if detail.is_empty():
		return
	_show_tip_text(in_game_settings.passive_detail_tip_title, detail, _passive_detail)
	_passive_tip_shown = true


func _hide_passive_detail() -> void:
	if _passive_detail != null:
		_passive_detail.visible = false
	if _passive_tip_shown:
		if _status_tip != null:
			_status_tip.visible = false
		_passive_tip_shown = false


## 能量圆圈：点一次提取 1 点，之后点有目标的卡时全部注入（见 `05_ui_hud.md` 的「手牌与瞄准」）。
## 角色有两种能量时（无极的阴 / 阳）左右各一个圆圈，各管各的那一池。
func _connect_energy_button() -> void:
	_connect_energy_circle(ENERGY_SLOT_ID, 0)
	_connect_energy_circle(SECONDARY_ENERGY_SLOT_ID, 1)


func _connect_energy_circle(slot_id: String, kind: int) -> void:
	var button := _hud_buttons.get(slot_id) as TextureButton
	if button == null:
		if kind == 0:
			push_warning("战斗场景缺少能量圆圈（slot_id = %s）。" % slot_id)
		return
	# 能量圆圈自己收鼠标事件：单击 1 点、按住连续、双击全部（见 `_on_energy_button_input`）
	button.gui_input.connect(_on_energy_button_input.bind(kind))
	button.visible = kind == 0



func _connect_ultimate_button() -> void:
	var button := _hud_buttons.get(ULTIMATE_SLOT_ID) as TextureButton
	if button == null:
		push_warning("战斗场景缺少秘技圆圈（slot_id = %s）。" % ULTIMATE_SLOT_ID)
		return
	button.set_meta("sfx_id", "ultimate_click")
	button.pressed.connect(_on_ultimate_pressed)


func _connect_enemy_health_bar_button() -> void:
	var button := _hud_buttons.get(ENEMY_HEALTH_BAR_SLOT_ID) as TextureButton
	if button == null:
		push_warning("战斗场景缺少敌人血条显示按钮（slot_id = %s）。" \
			% ENEMY_HEALTH_BAR_SLOT_ID)
		return
	button.toggle_mode = true
	button.pressed.connect(_on_enemy_health_bar_button_pressed.bind(button))


func _on_enemy_health_bar_button_pressed(button: TextureButton) -> void:
	_show_all_enemy_health_bars = button.button_pressed
	_refresh_enemy_health_bar_visibility(get_global_mouse_position())


## 「卡组」与三个牌堆：点击弹出只读查看弹层（决策 #265）。
## 卡组看**开局卡组快照**；牌堆看点击那一刻该牌堆里的牌。
func _connect_card_collection_viewer_buttons() -> void:
	_connect_viewer_button(DECK_SLOT_ID, _open_opening_deck_viewer)
	_connect_viewer_button(DRAW_PILE_SLOT_ID, _open_draw_pile_viewer)
	_connect_viewer_button(DISCARD_PILE_SLOT_ID, _open_discard_pile_viewer)
	_connect_viewer_button(EXHAUST_PILE_SLOT_ID, _open_exhaust_pile_viewer)


func _connect_viewer_button(slot_id: String, callback: Callable) -> void:
	var button := _hud_buttons.get(slot_id) as TextureButton
	if button == null:
		push_warning("战斗场景缺少卡牌查看按钮（slot_id = %s）。" % slot_id)
		return
	# 打开只读查看弹层，属于菜单入口，给统一的菜单点击音。
	button.set_meta("sfx_id", "menu_button")
	button.pressed.connect(callback)


func _open_opening_deck_viewer() -> void:
	if _battle == null:
		return
	_open_card_collection_viewer(in_game_settings.deck_viewer_title,
		_battle.opening_deck_cards)


func _open_draw_pile_viewer() -> void:
	_open_pile_viewer(in_game_settings.draw_pile_viewer_title, "draw")


func _open_discard_pile_viewer() -> void:
	_open_pile_viewer(in_game_settings.discard_pile_viewer_title, "discard")


func _open_exhaust_pile_viewer() -> void:
	_open_pile_viewer(in_game_settings.exhaust_pile_viewer_title, "exhaust")


func _open_pile_viewer(title: String, pile_id: String) -> void:
	if _battle == null:
		return
	match pile_id:
		"draw":
			_open_card_collection_viewer(title, _battle.piles.draw_pile.get_cards())
		"discard":
			_open_card_collection_viewer(title, _battle.piles.discard_pile.get_cards())
		"exhaust":
			_open_card_collection_viewer(title, _battle.piles.exhaust_pile.get_cards())


func _open_card_collection_viewer(title: String, cards: Array[CardDefinition]) -> void:
	if _battle == null or _battle.phase == Battle.Phase.NOT_STARTED:
		return
	if _card_viewer != null and is_instance_valid(_card_viewer):
		return
	var packed_scene := load(CARD_COLLECTION_VIEWER_SCENE) as PackedScene
	if packed_scene == null:
		push_error("无法加载卡牌查看弹层场景：%s" % CARD_COLLECTION_VIEWER_SCENE)
		return
	var viewer := packed_scene.instantiate() as CardCollectionViewer
	if viewer == null:
		push_error("卡牌查看弹层场景根节点必须是 CardCollectionViewer：%s"
			% CARD_COLLECTION_VIEWER_SCENE)
		return
	_card_viewer = viewer
	viewer.closed.connect(_on_card_collection_viewer_closed)
	add_child(viewer)
	var role: RoleDefinition = _battle.role if _battle.role != null else _current_role
	viewer.open(title, cards, role, Callable(self, "_frame_state_for_definition"))


func _on_card_collection_viewer_closed() -> void:
	_card_viewer = null


## 「回合结束」是这一轮唯一接战斗逻辑的按钮（它要驱动阶段机，见 `Battle.end_turn()`）。
## 按 `slot_id` 认它是实现细节：以后 HUD 上要接逻辑的按钮变多时，改为在 `HudSlotDefinition`
## 上加一个动作枚举，而不是在脚本里按名字写分支。
func _connect_end_turn_button() -> void:
	var button := _hud_buttons.get(END_TURN_SLOT_ID) as TextureButton
	if button == null:
		push_warning("战斗场景缺少「回合结束」按钮（slot_id = %s）。" % END_TURN_SLOT_ID)
		return
	button.pressed.connect(_on_end_turn_pressed)


func _on_end_turn_pressed() -> void:
	if _battle != null and _battle.phase == Battle.Phase.FINISHED:
		finish_battle()
		return
	if _battle == null or not _battle.is_playable():
		push_warning("现在不是出牌阶段，「回合结束」不生效。")
		return
	_battle.end_turn()
	_refresh_battle_hud()


func _set_end_turn_button_state(disabled: bool, tooltip_text: String = "") -> void:
	var button := _hud_buttons.get(END_TURN_SLOT_ID) as TextureButton
	if button == null:
		return
	button.disabled = disabled
	button.tooltip_text = tooltip_text
	# 贴图没有禁用态：变暗与「为什么点不了」的小字都得自己来。
	ButtonHint.set_text(button,
		in_game_settings.end_turn_disabled_hint_text if disabled else "")
	_refresh_icon_modulate(button)


## 左上角的污染值面板：角色头像 + 司南 + **常显**的污染数字。
## 它与人物完全分离（不贴在人物头顶），也不显示敌人血条。
## 司南是唯一玉器元素（不变量 3），外框仍是宣纸墨线风格。
func _build_pollution_badge(parent: Node) -> void:
	_badge = Control.new()
	_badge.name = "PollutionBadge"
	_badge.position = in_game_settings.pollution_badge_position
	_badge.size = in_game_settings.pollution_badge_size
	# 面板不再需要悬浮，放行鼠标，免得挡住下面的点击。
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_badge)

	var silhouette := TextureRect.new()
	silhouette.name = "Silhouette"
	silhouette.texture = in_game_settings.pollution_silhouette_texture
	silhouette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	silhouette.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	silhouette.position = in_game_settings.pollution_silhouette_offset
	silhouette.size = in_game_settings.pollution_silhouette_size
	silhouette.modulate = in_game_settings.pollution_silhouette_modulate
	_badge.add_child(silhouette)
	_badge_silhouette = silhouette
	_refresh_badge_silhouette(_current_role)

	# 高对比度背景蒙版：把司南从战场背景里托出来（圆形暗底 + 浅色描边）。
	_build_pollution_icon_backdrop()

	_pollution_sinan = SinanCompass.new()
	_pollution_sinan.name = "Sinan"
	_pollution_sinan.sinan_settings = in_game_settings.pollution_sinan_settings
	_pollution_sinan.position = in_game_settings.pollution_sinan_offset
	_pollution_sinan.size = in_game_settings.pollution_sinan_size
	_pollution_sinan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_child(_pollution_sinan)

	var caption := _create_label("Caption", in_game_settings.pollution_caption_text,
		Rect2(in_game_settings.pollution_caption_offset, Vector2(160, 20)),
		in_game_settings.pollution_caption_font_size, in_game_settings.pollution_caption_color)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_badge.add_child(caption)

	# 数字常显：教程让玩家「看左上角的数字」，就不该悬浮才出现。
	_badge_value = _create_label("Value", in_game_settings.pollution_value_text,
		Rect2(in_game_settings.pollution_value_offset, Vector2(160, 44)),
		in_game_settings.pollution_value_font_size, in_game_settings.pollution_value_color)
	_badge_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_badge_value.add_theme_color_override("font_outline_color", in_game_settings.pollution_value_outline_color)
	_badge_value.add_theme_constant_override("outline_size", in_game_settings.pollution_value_outline_size)
	_badge.add_child(_badge_value)


## 污染值图标（司南）的高对比度背景蒙版：圆形暗底 + 浅色描边，画在司南下层。
func _build_pollution_icon_backdrop() -> void:
	var padding := in_game_settings.pollution_icon_backdrop_padding
	var backdrop := Panel.new()
	backdrop.name = "IconBackdrop"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.position = in_game_settings.pollution_sinan_offset - Vector2(padding, padding)
	backdrop.size = in_game_settings.pollution_sinan_size + Vector2(padding, padding) * 2.0
	var style := StyleBoxFlat.new()
	style.bg_color = in_game_settings.pollution_icon_backdrop_color
	style.border_color = in_game_settings.pollution_icon_backdrop_border_color
	style.set_border_width_all(in_game_settings.pollution_icon_backdrop_border_width)
	style.set_corner_radius_all(int(round(minf(backdrop.size.x, backdrop.size.y) * 0.5)))
	backdrop.add_theme_stylebox_override("panel", style)
	_badge.add_child(backdrop)


## 手牌区：摆**真实卡面**（`Card.tscn`）——鼠标悬浮上浮、左键使用、右键取消，
## 有目标的卡会进入准星瞄准（见 [`05_ui_hud.md`] 的「手牌与瞄准」）。
## 战斗没启动时退回占位卡槽，纯粹用于看布局。
func _build_hand_slots(parent: Node) -> void:
	_hand_area = parent
	_refresh_hand_area()


## 重建手牌：每张手牌一个 `Card.tscn` 实例。
##
## 瞄准中的卡从手牌区移到屏幕中央；规则上仍属于手牌，四堆守恒不变。
func _refresh_hand_area() -> void:
	if _hand_area == null or in_game_settings == null:
		return
	if _returning_aimed_card:
		return
	if _battle != null and _battle.aimed_card() == null and _aimed_card_view != null:
		_remove_aimed_card_view()
	var old_snapshots := _snapshot_hand_entries()
	for child in _hand_area.get_children():
		if child.name.begins_with("Slot") or child.name.begins_with("HandCard"):
			_hand_area.remove_child(child)
			child.queue_free()
	_hand_cards.clear()
	if not _battle_started or _battle == null:
		_build_placeholder_slots(in_game_settings.hand_slot_count)
		return
	var cards := _battle.piles.hand.get_cards()
	var aimed_card_index := _aimed_card_index if _battle.aimed_card() != null else -1
	var count := cards.size()
	if aimed_card_index >= 0 and aimed_card_index < cards.size():
		count -= 1
	if count <= 0:
		_animate_hand_transition(old_snapshots)
		return
	var positions := in_game_settings.hand_slot_positions(count)
	var scene := load(CARD_SCENE) as PackedScene
	if scene == null:
		push_error("找不到卡面场景 %s，手牌退回占位卡槽。" % CARD_SCENE)
		_build_placeholder_slots(count)
		return
	var display_index := 0
	for card_index in cards.size():
		if card_index == aimed_card_index:
			continue
		if display_index >= positions.size():
			break
		var card := scene.instantiate() as CardView
		if card == null:
			continue
		card.name = "HandCard%d" % display_index
		card.z_index = 0
		# 卡面 242×372，缩到 hand_slot_size（193.6×297.6）正好放进手牌区
		card.scale = Vector2.ONE * in_game_settings.hand_card_scale
		card.position = positions[display_index]
		_hand_area.add_child(card)
		var definition: CardDefinition = cards[card_index]
		var display_mode := _battle.card_display_mode(definition) if _battle != null else "default"
		card.show_card(definition, _frame_for_definition(definition, display_mode),
			definition.description_for_mode(display_mode))
		var battery_cost_value = definition.get("battery_cost") if definition != null else null
		if _battle != null and battery_cost_value != null:
			card.set_battery_cost(_battle.preview_battery_cost(definition))
		# 本回合的**出牌上限**已用满：手牌整体压淡，表示这一张现在打不出去（见 `max_cards_per_turn`）。
		if _battle.is_playable() and (not _battle.can_play_more_cards()
				or not _battle.can_play_card(definition)):
			card.modulate = in_game_settings.disabled_modulate
		var entry := {
			"card": definition,
			"node": card,
			"home": card.position,
			"index": card_index,
			"mark": _create_discard_mark(card, card_index),
		}
		_hand_cards.append(entry)
		card.mouse_entered.connect(_on_hand_card_hover.bind(entry, true))
		card.mouse_exited.connect(_on_hand_card_hover.bind(entry, false))
		card.gui_input.connect(_on_hand_card_input.bind(entry))
		display_index += 1
	_animate_hand_transition(old_snapshots)


## 新一局开始前清空旧手牌视图：旧牌与旧瞄准卡不能和新一局的同名牌匹配，
## 否则相同 card_id 会被当成“留在原位”，新局抽牌将没有入场飞行。
func _reset_hand_views_for_battle_start() -> void:
	_returning_aimed_card = false
	_hovered_card_view = null
	if _aimed_card_view != null and is_instance_valid(_aimed_card_view):
		_remove_aimed_card_view()
	if _aimed_card_tween != null and _aimed_card_tween.is_running():
		_aimed_card_tween.kill()
	_aimed_card_tween = null
	_hand_cards.clear()
	if _hand_area == null:
		return
	for child in _hand_area.get_children():
		if child.name.begins_with("Slot") or child.name.begins_with("HandCard"):
			_hand_area.remove_child(child)
			child.queue_free()


## 仅保存手牌快照（卡 id、定义、全局矩形、是否仍在抽牌飞行），不持有旧节点。
func _snapshot_hand_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _hand_cards:
		var node := entry.get("node") as CardView
		var definition := entry.get("card") as CardDefinition
		if definition == null or node == null or not is_instance_valid(node) \
				or node == _aimed_card_view:
			continue
		result.append({
			"card_id": definition.card_id,
			"definition": definition,
			"rect": node.get_global_rect(),
			"pending": node.has_meta("card_flight_pending"),
			"matched": false,
		})
	return result


## 手牌刷新后的新旧对比：保留牌重排、新牌抽入、移除牌弃掉。
func _animate_hand_transition(old_snapshots: Array[Dictionary]) -> void:
	if not _battle_started or _battle == null or _hand_area == null:
		return
	var old_pool := old_snapshots.duplicate()
	var added: Array[Dictionary] = []
	for entry in _hand_cards:
		var definition := entry.get("card") as CardDefinition
		var node := entry.get("node") as CardView
		if definition == null or node == null or not is_instance_valid(node):
			continue
		var match_index := -1
		for index in old_pool.size():
			if bool(old_pool[index].get("matched", false)):
				continue
			if str(old_pool[index].get("card_id", "")) == definition.card_id:
				match_index = index
				break
		if match_index >= 0:
			old_pool[match_index]["matched"] = true
			var old_rect: Rect2 = old_pool[match_index].get("rect", Rect2())
			_animate_hand_reflow(node, old_rect)
		else:
			added.append({"definition": definition, "node": node})
	# 瞄准中的牌只是离开了手牌画面、规则上仍在手里；不把它当成被弃掉。
	if _battle.aimed_card() == null:
		for old in old_pool:
			if bool(old.get("matched", false)):
				continue
			var definition := old.get("definition") as CardDefinition
			if definition == null:
				continue
			if bool(old.get("pending", false)):
				continue
			var card_id := str(old.get("card_id", ""))
			var queued := _pop_pending_discard_source(card_id)
			var source: Rect2 = queued if queued.has_area() else (old.get("rect") as Rect2)
			_launch_discard_flight(definition, source)
	_pending_discard_sources.clear()
	var draw_index := 0
	for item in added:
		var definition := item.get("definition") as CardDefinition
		var node := item.get("node") as CardView
		if definition == null or node == null:
			continue
		if not _suppress_added_flight_card_id.is_empty() \
				and _suppress_added_flight_card_id == definition.card_id:
			_suppress_added_flight_card_id = ""
			continue
		_launch_draw_flight(definition, node, float(draw_index) * _draw_stagger())
		draw_index += 1
	_suppress_added_flight_card_id = ""
	_sync_pending_draw_visibility()


func _draw_stagger() -> float:
	return _card_motion_settings.draw_stagger if _card_motion_settings != null else 0.0


func _card_motion_enabled() -> bool:
	return _card_flight_layer != null and _card_motion_settings != null \
		and _card_motion_settings.enabled


func _animate_hand_reflow(node: CardView, old_rect: Rect2) -> void:
	if node == null or not is_instance_valid(node) or not _card_motion_enabled() \
			or not old_rect.has_area() or _card_motion_settings.hand_reflow_duration <= 0.0:
		return
	var home_position := node.position
	var home_scale := node.scale
	var inverse := _hand_area.get_global_transform().affine_inverse()
	var old_position := inverse * old_rect.position
	var hand_scale := _hand_area.get_global_transform().get_scale()
	var old_size := Vector2(
		old_rect.size.x / maxf(absf(hand_scale.x), 0.0001),
		old_rect.size.y / maxf(absf(hand_scale.y), 0.0001))
	var base_size := node.size
	if base_size.x <= 0.0 or base_size.y <= 0.0:
		return
	var old_scale := Vector2(old_size.x / base_size.x, old_size.y / base_size.y)
	if old_position.is_equal_approx(home_position) and old_scale.is_equal_approx(home_scale):
		return
	node.position = old_position
	node.scale = old_scale
	var tween := node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "position", home_position,
		_card_motion_settings.hand_reflow_duration) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", home_scale,
		_card_motion_settings.hand_reflow_duration) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.finished.connect(_on_hand_reflow_finished.bind(node, tween))
	node.set_meta("reflow_tween", tween)


func _on_hand_reflow_finished(node: CardView, tween: Tween) -> void:
	if node != null and is_instance_valid(node) and node.has_meta("reflow_tween") \
			and node.get_meta("reflow_tween") == tween:
		node.remove_meta("reflow_tween")


func _pile_global_rect(slot_id: String) -> Rect2:
	var button := _hud_buttons.get(slot_id) as Control
	if button == null or not is_instance_valid(button):
		return Rect2()
	return button.get_global_rect()


func _make_flight_card_view(definition: CardDefinition) -> CardView:
	if definition == null:
		return null
	var scene := load(CARD_SCENE) as PackedScene
	if scene == null:
		return null
	var view := scene.instantiate() as CardView
	if view == null:
		return null
	view.name = "FlightCard"
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mode_name := _battle.card_display_mode(definition) if _battle != null else "default"
	view.show_card(definition, _frame_for_definition(definition, mode_name),
		definition.description_for_mode(mode_name))
	var battery_cost_value = definition.get("battery_cost")
	if _battle != null and battery_cost_value != null:
		view.set_battery_cost(_battle.preview_battery_cost(definition))
	return view


func _launch_draw_flight(definition: CardDefinition, node: CardView, delay: float) -> void:
	if definition == null or node == null or not is_instance_valid(node):
		return
	if not _card_motion_enabled():
		return
	var ghost := _make_flight_card_view(definition)
	if ghost == null:
		return
	_pending_draw_ids[definition.card_id] = int(_pending_draw_ids.get(definition.card_id, 0)) + 1
	var source := _pile_global_rect(DRAW_PILE_SLOT_ID)
	_card_flight_layer.launch(ghost, source, node.get_global_rect(),
		_card_motion_settings.draw_duration, delay, _on_draw_flight_finished,
		definition.card_id)


func _launch_discard_flight(definition: CardDefinition, source: Rect2) -> void:
	if definition == null or not source.has_area() or not _card_motion_enabled():
		return
	var ghost := _make_flight_card_view(definition)
	if ghost == null:
		return
	_card_flight_layer.launch(ghost, source, _pile_global_rect(DISCARD_PILE_SLOT_ID),
		_card_motion_settings.discard_duration, 0.0, Callable(), "")


func _on_draw_flight_finished(card_id: String) -> void:
	if _pending_draw_ids.is_empty():
		return
	var left := int(_pending_draw_ids.get(card_id, 0)) - 1
	if left > 0:
		_pending_draw_ids[card_id] = left
	else:
		_pending_draw_ids.erase(card_id)
	_sync_pending_draw_visibility()


## 抽牌飞行期间：按卡 id 让真实手牌保持隐藏；飞行结束后显示同样张数。
## 卡面相同（同 card id）时无需追踪具体那次抽到的是哪一张。
func _sync_pending_draw_visibility() -> void:
	for card_id in _pending_draw_ids.keys():
		var target_count := int(_pending_draw_ids[card_id])
		if target_count <= 0:
			_pending_draw_ids.erase(card_id)
			continue
		var hidden: Array[CardView] = []
		var visible: Array[CardView] = []
		for entry in _hand_cards:
			var definition := entry.get("card") as CardDefinition
			var node := entry.get("node") as CardView
			if definition == null or node == null or not is_instance_valid(node):
				continue
			if definition.card_id != str(card_id):
				continue
			if node.has_meta("card_flight_pending") and not node.visible:
				hidden.append(node)
			elif node.visible:
				visible.append(node)
		if hidden.size() > target_count:
			for index in hidden.size() - target_count:
				_set_card_flight_pending(hidden[index], false)
		elif hidden.size() < target_count:
			for index in mini(target_count - hidden.size(), visible.size()):
				_set_card_flight_pending(visible[index], true)
	# 最后一次飞行完成后该卡 id 已从 counts 里删除；此时要把仍隐藏的同 id 真实牌放出来。
	for entry in _hand_cards:
		var definition := entry.get("card") as CardDefinition
		var node := entry.get("node") as CardView
		if definition == null or node == null or not is_instance_valid(node):
			continue
		if node.has_meta("card_flight_pending") and not node.visible \
				and not _pending_draw_ids.has(definition.card_id):
			_set_card_flight_pending(node, false)


func _set_card_flight_pending(node: CardView, pending: bool) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.visible = not pending
	if pending:
		node.set_meta("card_flight_pending", true)
	elif node.has_meta("card_flight_pending"):
		node.remove_meta("card_flight_pending")


func _push_pending_discard_source(definition: CardDefinition, rect: Rect2) -> void:
	if definition == null or not rect.has_area():
		return
	var queue: Array = _pending_discard_sources.get(definition.card_id, [])
	queue.append(rect)
	_pending_discard_sources[definition.card_id] = queue


func _pop_pending_discard_source(card_id: String) -> Rect2:
	if card_id.is_empty():
		return Rect2()
	var queue: Array = _pending_discard_sources.get(card_id, [])
	if queue.is_empty():
		return Rect2()
	var rect: Rect2 = queue.pop_front()
	if queue.is_empty():
		_pending_discard_sources.erase(card_id)
	else:
		_pending_discard_sources[card_id] = queue
	return rect


## 战斗没启动时的占位卡槽。
func _build_placeholder_slots(count: int) -> void:
	var positions := in_game_settings.hand_slot_positions(count)
	for index in positions.size():
		var slot := TextureRect.new()
		slot.name = "Slot%d" % index
		slot.texture = in_game_settings.hand_slot_texture
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_SCALE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.position = positions[index]
		slot.size = in_game_settings.hand_slot_size
		_hand_area.add_child(slot)


## 卡面此刻应显示的**卡框状态**（决策 #287 / #291）：战斗内若角色有当前形态卡框
## （如已达形态阈值的 `god` / `demon`），优先使用它；否则跟随 `Battle.card_display_mode()`
## （阴 / 阳 / 阴阳同时提取 → 阴框 / 阳框 / 太极框），没有战斗或没有当前路时回落固有阴阳。
## 只读显示状态；不改 `polarity`、注入或出牌结算。
func _frame_state_for_definition(definition: CardDefinition,
		display_mode: String = "") -> String:
	if definition == null:
		return "neutral"
	# 形态卡框：战斗内达到形态阈值后整套卡牌优先切到当前形态（一念 = god / demon）。
	# 没有对应形态卡框的角色回落到下面的卡牌状态逻辑（决策 #291）。
	if _battle != null and _current_role != null:
		var form_id := _battle.current_form_id()
		if form_id != "" and form_id != "default" \
				and _current_role.card_frame_textures.has(form_id):
			return form_id
	var mode := display_mode
	if mode.is_empty() and _battle != null:
		mode = _battle.card_display_mode(definition)
	if mode.is_empty():
		return definition.frame_state()
	return definition.frame_state_for_mode(mode)


## 卡面贴图：按当前角色 + 这张卡的**当前卡框状态**取（见 [`14_roles.md`] 与决策 #287）。
## 角色没配时返回 null，由卡面回落到兜底卡面；局外（没有战斗）按卡牌的固有阴阳显示。
func _frame_for_definition(definition: CardDefinition,
		display_mode: String = "") -> Texture2D:
	if _current_role != null:
		return _current_role.card_frame_texture_for(
			_frame_state_for_definition(definition, display_mode))
	return null


## 手牌右上角的「已选中」标记（弃牌阶段用）。标记挂在卡面节点下，跟着卡牌的缩放一起缩。
func _create_discard_mark(card: CardView, card_index: int) -> TextureRect:
	var mark := TextureRect.new()
	mark.name = "DiscardMark"
	mark.texture = in_game_settings.discard_selected_mark_texture
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.size = in_game_settings.discard_selected_mark_size
	mark.position = Vector2(
		card.size.x - mark.size.x - in_game_settings.discard_selected_mark_inset.x,
		in_game_settings.discard_selected_mark_inset.y)
	mark.visible = _discard_selected_indices.has(card_index)
	card.add_child(mark)
	return mark


## 鼠标悬浮：卡牌上浮、**两侧卡牌向外让开**（避免被相邻卡压住），移出后全部归位（决策 #137）。

## 手牌名词提示：0.3 秒定时器 + 一个名词一个圆角矩形（与牌组编辑一致）。
func _build_hand_terms() -> void:
	_hand_term_timer = Timer.new()
	_hand_term_timer.name = "HandTermTimer"
	_hand_term_timer.one_shot = true
	_hand_term_timer.wait_time = maxf(DECK_EDITOR_SETTINGS.term_panel_show_delay, 0.01)
	_hand_term_timer.timeout.connect(_populate_hand_terms)
	var hud := get_node_or_null("HUD")
	var term_parent: Node = hud if hud != null else self
	term_parent.add_child(_hand_term_timer)
	_hand_term_layer = Control.new()
	_hand_term_layer.name = "HandTermLayer"
	_hand_term_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hand_term_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	term_parent.add_child(_hand_term_layer)


func _clear_hand_terms() -> void:
	for panel in _hand_term_panels:
		if is_instance_valid(panel):
			panel.queue_free()
	_hand_term_panels.clear()


func _populate_hand_terms() -> void:
	_clear_hand_terms()
	if _hand_term_card == null or _hand_term_anchor == null:
		return
	var display_mode := _battle.card_display_mode(_hand_term_card) if _battle != null else "default"
	var text := _hand_term_card.description_for_mode(display_mode)
	if text.is_empty():
		text = _hand_term_card.description
	var rect := _hand_term_anchor.get_global_rect()
	var x := rect.end.x + DECK_EDITOR_SETTINGS.term_panel_offset
	var y := rect.position.y

	# 只显示卡牌描述里出现的特殊名词（状态等），不重复卡牌描述本身。
	var terms: Array[String] = []
	for term in CARD_SETTINGS.description_bold_terms:
		if not term.is_empty() and text.contains(term) and DECK_EDITOR_SETTINGS.term_glossary.has(term):
			terms.append(term)
	if terms.is_empty():
		return
	for term in terms:
		var panel := _create_hand_term_panel(term, DECK_EDITOR_SETTINGS.term_glossary[term])
		panel.position = Vector2(x, y)
		_hand_term_layer.add_child(panel)
		panel.size = panel.get_combined_minimum_size()
		panel.move_to_front()
		_hand_term_panels.append(panel)
		y += panel.size.y + DECK_EDITOR_SETTINGS.term_panel_gap


func _create_hand_term_panel(term: String, description: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = DECK_EDITOR_SETTINGS.term_panel_color
	style.set_corner_radius_all(DECK_EDITOR_SETTINGS.term_panel_corner_radius)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = DECK_EDITOR_SETTINGS.term_panel_border_color
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var name_label := Label.new()
	name_label.text = term
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", DECK_EDITOR_SETTINGS.term_name_font_size)
	name_label.add_theme_color_override("font_color", DECK_EDITOR_SETTINGS.term_panel_text_color)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var desc_label := Label.new()
	desc_label.text = description
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc_label.custom_minimum_size = Vector2(DECK_EDITOR_SETTINGS.term_panel_width, 0)
	desc_label.add_theme_font_size_override("font_size", DECK_EDITOR_SETTINGS.term_desc_font_size)
	desc_label.add_theme_color_override("font_color", DECK_EDITOR_SETTINGS.term_panel_text_color)
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(desc_label)
	return panel


## 开发者控制台：` / ~ 开关；含标题、关闭按钮与「秒杀敌人」「解锁秘技」。
func _toggle_dev_console() -> void:
	if _dev_console == null:
		_build_dev_console()
	_dev_console.visible = not _dev_console.visible
	if _dev_console.visible:
		_dev_console.move_to_front()
		_refresh_dev_console()


func _build_dev_console() -> void:
	if _dev_console_settings == null:
		_dev_console_settings = load(DEV_CONSOLE_SETTINGS_PATH) as DevConsoleSettings
	if _dev_console_settings == null:
		_dev_console_settings = DevConsoleSettings.new()
	var settings := _dev_console_settings
	_dev_console = Control.new()
	_dev_console.name = "DevConsole"
	_dev_console.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dev_console.mouse_filter = Control.MOUSE_FILTER_STOP
	_dev_console.process_mode = Node.PROCESS_MODE_ALWAYS
	_dev_console.z_index = 80
	# 新建 Control 默认可见；先隐藏，第一次按 ~ 才会打开。
	_dev_console.visible = false
	add_child(_dev_console)

	var dim := ColorRect.new()
	dim.name = "ConsoleDim"
	dim.color = settings.dim_color
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dev_console.add_child(dim)

	var center := CenterContainer.new()
	center.name = "ConsoleCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dev_console.add_child(center)

	var window := PanelContainer.new()
	window.name = "ConsoleWindow"
	window.custom_minimum_size = settings.window_size
	window.size = settings.window_size
	window.add_theme_stylebox_override("panel", _console_panel_style(
		settings.window_bg_color, settings.window_border_color,
		settings.window_border_width, settings.window_corner_radius))
	center.add_child(window)

	var margin := MarginContainer.new()
	margin.name = "ConsoleMargin"
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, settings.content_margin)
	window.add_child(margin)

	var root := VBoxContainer.new()
	root.name = "ConsoleRoot"
	root.add_theme_constant_override("separation", settings.section_gap)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(root)

	var title_bar := HBoxContainer.new()
	title_bar.name = "TitleBar"
	title_bar.custom_minimum_size = Vector2(0, 72)
	title_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(title_bar)

	var titles := VBoxContainer.new()
	titles.name = "TitleBlock"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	title_bar.add_child(titles)

	var kicker := Label.new()
	kicker.name = "Kicker"
	kicker.text = settings.kicker_text
	kicker.add_theme_font_size_override("font_size", settings.kicker_font_size)
	kicker.add_theme_color_override("font_color", settings.accent_color)
	kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_child(kicker)

	var title := Label.new()
	title.name = "Title"
	title.text = settings.title_text
	title.add_theme_font_size_override("font_size", settings.title_font_size)
	title.add_theme_color_override("font_color", settings.title_color)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_child(title)

	var subtitle := Label.new()
	subtitle.name = "Subtitle"
	subtitle.text = settings.subtitle_text
	subtitle.add_theme_font_size_override("font_size", settings.subtitle_font_size)
	subtitle.add_theme_color_override("font_color", settings.muted_color)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_child(subtitle)

	var close_button := _make_console_text_button(
		"ConsoleClose", settings.close_text, settings.close_button_texture,
		settings.close_button_size, settings.close_font_size,
		settings.command_text_color)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(func() -> void: _dev_console.visible = false)
	title_bar.add_child(close_button)

	var divider := ColorRect.new()
	divider.name = "Divider"
	divider.color = Color(settings.accent_color.r, settings.accent_color.g,
		settings.accent_color.b, 0.38)
	divider.custom_minimum_size = Vector2(0, 1)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(divider)

	var content := HBoxContainer.new()
	content.name = "ConsoleContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", settings.section_gap)
	root.add_child(content)

	var command_panel := PanelContainer.new()
	command_panel.name = "CommandPanel"
	command_panel.custom_minimum_size = Vector2(280, 0)
	command_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	command_panel.size_flags_stretch_ratio = 0.78
	command_panel.add_theme_stylebox_override("panel", _console_panel_style(
		settings.inner_bg_color, settings.inner_border_color, 1,
		settings.inner_corner_radius))
	content.add_child(command_panel)

	var command_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		command_margin.add_theme_constant_override("margin_" + side,
			maxi(settings.content_margin / 2, 8))
	command_panel.add_child(command_margin)

	var command_box := VBoxContainer.new()
	command_box.name = "CommandBox"
	command_box.add_theme_constant_override("separation", settings.section_gap)
	command_margin.add_child(command_box)

	var command_heading := Label.new()
	command_heading.name = "CommandHeading"
	command_heading.text = settings.command_section_text
	command_heading.add_theme_font_size_override("font_size", settings.section_font_size)
	command_heading.add_theme_color_override("font_color", settings.accent_color)
	command_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	command_box.add_child(command_heading)

	var kill_button := _make_console_text_button(
		"KillAllEnemiesButton", settings.command_title, settings.command_button_texture,
		settings.command_button_size, settings.command_font_size,
		settings.command_text_color)
	kill_button.pressed.connect(_dev_kill_all_enemies)
	command_box.add_child(kill_button)

	var command_description := Label.new()
	command_description.name = "CommandDescription"
	command_description.text = settings.command_description
	command_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	command_description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_description.add_theme_font_size_override("font_size", settings.body_font_size)
	command_description.add_theme_color_override("font_color", settings.text_color)
	command_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	command_box.add_child(command_description)

	var unlock_button := _make_console_text_button(
		"UnlockUltimateButton", settings.unlock_command_title,
		settings.command_button_texture, settings.command_button_size,
		settings.command_font_size, settings.command_text_color)
	unlock_button.pressed.connect(_dev_unlock_selected_ultimate)
	command_box.add_child(unlock_button)

	var unlock_description := Label.new()
	unlock_description.name = "UnlockCommandDescription"
	unlock_description.text = settings.unlock_command_description
	unlock_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unlock_description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock_description.add_theme_font_size_override("font_size",
		settings.body_font_size)
	unlock_description.add_theme_color_override("font_color", settings.text_color)
	unlock_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	command_box.add_child(unlock_description)

	var info_panel := PanelContainer.new()
	info_panel.name = "InfoPanel"
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_panel.size_flags_stretch_ratio = 1.15
	info_panel.add_theme_stylebox_override("panel", _console_panel_style(
		settings.inner_bg_color, settings.inner_border_color, 1,
		settings.inner_corner_radius))
	content.add_child(info_panel)

	var info_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		info_margin.add_theme_constant_override("margin_" + side,
			maxi(settings.content_margin / 2, 8))
	info_panel.add_child(info_margin)

	var info_box := VBoxContainer.new()
	info_box.name = "InfoBox"
	info_box.add_theme_constant_override("separation", 10)
	info_margin.add_child(info_box)

	var info_heading := Label.new()
	info_heading.name = "InfoHeading"
	info_heading.text = settings.info_section_text
	info_heading.add_theme_font_size_override("font_size", settings.section_font_size)
	info_heading.add_theme_color_override("font_color", settings.accent_color)
	info_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_child(info_heading)

	_dev_console_summary = Label.new()
	_dev_console_summary.name = "BattleSummary"
	_dev_console_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dev_console_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dev_console_summary.add_theme_font_size_override("font_size", settings.body_font_size)
	_dev_console_summary.add_theme_color_override("font_color", settings.text_color)
	_dev_console_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_child(_dev_console_summary)

	var log_heading := Label.new()
	log_heading.name = "LogHeading"
	log_heading.text = settings.log_section_text
	log_heading.add_theme_font_size_override("font_size", settings.section_font_size)
	log_heading.add_theme_color_override("font_color", settings.accent_color)
	log_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_child(log_heading)

	_dev_console_log = Label.new()
	_dev_console_log.name = "BattleLog"
	_dev_console_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dev_console_log.clip_text = true
	_dev_console_log.max_lines_visible = settings.max_log_lines
	_dev_console_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dev_console_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dev_console_log.add_theme_font_size_override("font_size", settings.log_font_size)
	_dev_console_log.add_theme_color_override("font_color", settings.muted_color)
	_dev_console_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_child(_dev_console_log)

	var footer := Label.new()
	footer.name = "ConsoleHint"
	footer.text = settings.hint_text
	footer.add_theme_font_size_override("font_size", settings.subtitle_font_size)
	footer.add_theme_color_override("font_color", settings.muted_color)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(footer)
	_refresh_dev_console()


func _console_panel_style(bg: Color, border: Color, border_width: int,
		radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _make_console_text_button(button_name: String, text: String, texture: Texture2D,
		min_size: Vector2, font_size: int, color: Color) -> SmartButton:
	var button := SmartButton.new()
	button.name = button_name
	button.texture_normal = texture
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = min_size
	button.size = min_size
	var label := Label.new()
	label.name = "ButtonLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	button.add_child(label)
	return button


## 刷新控制台的战斗摘要与日志；只在打开时读取当前状态。
func _refresh_dev_console() -> void:
	if _dev_console_summary == null or _dev_console_log == null:
		return
	var settings := _dev_console_settings
	if settings == null:
		return
	if _battle == null:
		_dev_console_summary.text = settings.empty_battle_text
		_dev_console_log.text = "\n".join(PackedStringArray(_battle_log_lines))
		return
	var alive := 0
	for enemy in _battle.enemy_states:
		if enemy != null and enemy.is_alive():
			alive += 1
	var lines: Array[String] = [
		settings.round_format % _battle.round_number,
		settings.enemy_format % [alive, _battle.enemy_states.size()],
	]
	if _current_role != null and not _current_role.uses_energy:
		lines.append(settings.awakening_format % _battle.awaken_percent())
	else:
		var energy_name := _current_role.energy_name if _current_role != null \
			and not _current_role.energy_name.is_empty() else "能量"
		lines.append(settings.energy_format % [energy_name, _battle.energy])
	lines.append(settings.pollution_format % [_battle.pollution, _battle.pollution_max])
	_dev_console_summary.text = "\n".join(PackedStringArray(lines))
	var max_lines := maxi(settings.max_log_lines, 1)
	var start := maxi(_battle_log_lines.size() - max_lines, 0)
	_dev_console_log.text = "\n".join(PackedStringArray(_battle_log_lines.slice(start)))


func _on_battle_logged(message: String) -> void:
	_battle_log_lines.append(message)
	if _battle_log_lines.size() > 80:
		_battle_log_lines.pop_front()
	if _dev_console != null and _dev_console.visible:
		_refresh_dev_console()


func _dev_unlock_selected_ultimate() -> void:
	if _battle == null:
		return
	var unlocked := _battle.dev_unlock_selected_ultimate()
	_refresh_dev_console()
	if unlocked:
		print("开发者控制台：已解锁当前秘技。")


func _dev_kill_all_enemies() -> void:
	if _battle == null:
		return
	for index in _battle.enemy_states.size():
		if _battle.enemy_state(index) != null and _battle.enemy_state(index).is_alive():
			_battle._damage_enemy(index, 999, true)
	_refresh_enemy_displays()
	_refresh_dev_console()
	print("开发者控制台：对所有敌人造成 999 伤害。")

func _on_hand_card_hover(entry: Dictionary, hovered: bool) -> void:
	var node := entry.get("node") as CardView
	if node == null:
		return
	if node == _aimed_card_view or (_battle != null and _battle.aimed_card() != null):
		return
	var home: Vector2 = entry.get("home", Vector2.ZERO)
	if hovered:
		_hovered_card_view = node
		_apply_hand_hover_push(node)
		_tween_card_position(node, home - Vector2(0, in_game_settings.hand_hover_lift))
		# 悬浮提示：记录卡片与锚点，延时后弹出「卡名 + 完整描述」与术语说明。
		_hand_term_card = entry.get("card") as CardDefinition
		_hand_term_anchor = node
		if _hand_term_timer != null and _hand_term_card != null:
			_hand_term_timer.start()
	else:
		if _hand_term_timer != null:
			_hand_term_timer.stop()
		_hand_term_card = null
		_hand_term_anchor = null
		_clear_hand_terms()
		if _hovered_card_view == node:
			_hovered_card_view = null
		_tween_card_position(node, home)
		_restore_hand_positions()
	_animate_extracted_energy_views_to_orbit()


## 悬浮某张手牌时：把它的邻居向两侧推开，并把它提到最上层，保证不会被盖住。
func _apply_hand_hover_push(hovered: CardView) -> void:
	var count := _hand_cards.size()
	if count <= 1:
		return
	var homes: Array[Vector2] = []
	for entry in _hand_cards:
		homes.append(entry.get("home", Vector2.ZERO))
	var hovered_index := 0
	for index in count:
		if _hand_cards[index].get("node") == hovered:
			hovered_index = index
			break
	var base_step := absf(homes[1].x - homes[0].x) if count > 1 else 0.0
	var overlap := maxf(in_game_settings.hand_slot_size.x - base_step, 0.0)
	var push := minf(overlap, 96.0)
	var band_left := in_game_settings.hand_area_rect.position.x \
		+ in_game_settings.hand_area_side_reserve
	var band_right := in_game_settings.hand_area_rect.position.x \
		+ in_game_settings.hand_area_rect.size.x \
		- in_game_settings.hand_area_side_reserve
	hovered.z_index = 1
	for index in count:
		var entry := _hand_cards[index]
		var node := entry.get("node") as CardView
		if node == null or node == hovered:
			continue
		node.z_index = 0
		var target: Vector2 = entry.get("home", Vector2.ZERO)
		target.x = target.x - push if index < hovered_index else target.x + push
		target.x = clampf(target.x, band_left,
			band_right - in_game_settings.hand_slot_size.x)
		_tween_card_position(node, target)
	# 用 z_index 把悬浮卡提到最上层；不要 move_child 改子节点顺序，
	# 否则退出悬浮后叠放顺序就变了，手牌会看起来「堆叠不一致」（决策 #151）。
	hovered.z_index = 1


## 取消悬浮后，其他手牌回到各自的基准位置。
func _restore_hand_positions() -> void:
	for entry in _hand_cards:
		var node := entry.get("node") as CardView
		if node == null or node == _hovered_card_view:
			continue
		node.z_index = 0
		_tween_card_position(node, entry.get("home", Vector2.ZERO))


## 卡牌位置补间；重复调用时先停掉上一条补间，避免互相拉扯。
func _tween_card_position(node: CardView, target: Vector2) -> void:
	# 不能写成 get_meta("move_tween", null)：Godot 4 把 null 当成没给默认值，缺 key 会报 ERROR。
	var previous: Tween = null
	if node.has_meta("move_tween"):
		previous = node.get_meta("move_tween") as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	var tween := node.create_tween()
	tween.tween_property(node, "position", target, 0.12).set_trans(Tween.TRANS_QUAD)
	node.set_meta("move_tween", tween)


## 手牌被点击：**先拿起**（浮到屏幕中央），再由下一次左键释放。
## 需要目标的卡拿起后要吸附到敌人再释放；不需要目标的卡再单击一次即释放。右键取消拿起。
func _on_hand_card_input(event: InputEvent, entry: Dictionary) -> void:
	if _battle == null or _returning_aimed_card:
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_aim()
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	var card := entry.get("card") as CardDefinition
	if card == null:
		return
	if _battle.is_discard_selectable():
		_toggle_discard_selection(int(entry.get("index", -1)))
		return
	if not _battle.is_playable():
		push_warning("现在不是出牌阶段。")
		return
	if not _battle.can_play_more_cards():
		push_warning("本回合已达到行动次数上限，不能再出牌了。")
		return
	if _battle.aimed_card() != null:
		_cancel_aim()
		return
	_hovered_card_view = entry.get("node") as CardView
	if not _move_card_to_selected_layer(entry):
		return
	if not _battle.begin_aim(card):
		_remove_aimed_card_view()
	else:
		# 教程：牌已经举起来、正在等玩家点敌人。
		_mark_tutorial_condition(TutorialStep.Condition.AIMED)
	_refresh_battle_hud()


## 把被选中的手牌移到屏幕正中央，等待玩家瞄准并释放或取消。
func _move_card_to_selected_layer(entry: Dictionary) -> bool:
	var card_view := entry.get("node") as CardView
	if card_view == null or _selected_card_layer == null:
		push_error("无法显示选中的卡牌：手牌节点或 SelectedCardLayer 不存在。")
		return false
	_aimed_card_index = -1
	for index in _hand_cards.size():
		if _hand_cards[index].get("node") == card_view:
			_aimed_card_index = index
			break
	if _aimed_card_index < 0:
		push_error("无法显示选中的卡牌：该卡不在当前手牌视图中。")
		return false

	_aimed_card_view = card_view
	if _aimed_card_tween != null and _aimed_card_tween.is_running():
		_aimed_card_tween.kill()
	_aimed_card_tween = null
	var global_origin := card_view.get_global_transform() * Vector2.ZERO
	_hand_area.remove_child(card_view)
	_selected_card_layer.add_child(card_view)
	card_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hovered_card_view = card_view
	card_view.modulate = Color(1.0, 1.0, 1.0, in_game_settings.aimed_card_opacity)
	var displayed_size := card_view.size * card_view.scale
	card_view.position = _selected_card_layer.get_global_transform().affine_inverse() * global_origin
	var target_global := get_global_rect().get_center() - displayed_size / 2.0
	var target_local := (
		_selected_card_layer.get_global_transform().affine_inverse() * target_global
	)
	_aimed_card_tween = card_view.create_tween()
	_aimed_card_tween.set_parallel(true)
	_aimed_card_tween.tween_property(
		card_view, "position", target_local, in_game_settings.aimed_card_transition_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_aimed_card_tween.finished.connect(_on_aimed_card_transition_finished.bind(_aimed_card_tween))
	_stop_energy_icon_tweens()
	_update_extracted_energy_orbit()
	return true


func _on_aimed_card_transition_finished(tween: Tween) -> void:
	if _aimed_card_tween == tween:
		_aimed_card_tween = null


## 取消瞄准后让卡牌回到它在手牌中的槽位。
func _return_aimed_card_to_hand() -> void:
	if _aimed_card_view == null or not is_instance_valid(_aimed_card_view):
		_refresh_battle_hud()
		return
	var positions := in_game_settings.hand_slot_positions(_battle.piles.hand.size())
	if _aimed_card_index < 0 or _aimed_card_index >= positions.size():
		push_error("无法将选中卡牌放回手牌：原手牌位置无效。")
		_remove_aimed_card_view()
		_refresh_battle_hud()
		return
	_returning_aimed_card = true
	if _aimed_card_tween != null and _aimed_card_tween.is_running():
		_aimed_card_tween.kill()
	var target_global := _hand_area.get_global_transform() * positions[_aimed_card_index]
	var target_local := (
		_selected_card_layer.get_global_transform().affine_inverse() * target_global
	)
	_aimed_card_tween = _aimed_card_view.create_tween()
	_aimed_card_tween.set_parallel(true)
	_aimed_card_tween.tween_property(
		_aimed_card_view, "position", target_local,
		in_game_settings.aimed_card_transition_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_aimed_card_tween.tween_property(
		_aimed_card_view, "modulate:a", 1.0,
		in_game_settings.aimed_card_transition_duration
	)
	_aimed_card_tween.finished.connect(_on_aimed_card_return_finished)


func _on_aimed_card_return_finished() -> void:
	_aimed_card_tween = null
	_returning_aimed_card = false
	_remove_aimed_card_view()
	_refresh_battle_hud()


## 瞄准结束后移除中央卡面；手牌刷新会按牌堆状态重新创建剩余卡面。
func _remove_aimed_card_view() -> void:
	if _aimed_card_tween != null and _aimed_card_tween.is_running():
		_aimed_card_tween.kill()
	_aimed_card_tween = null
	if _aimed_card_view != null and is_instance_valid(_aimed_card_view):
		var parent := _aimed_card_view.get_parent()
		if parent != null:
			parent.remove_child(_aimed_card_view)
		_aimed_card_view.queue_free()
	_aimed_card_view = null
	_aimed_card_index = -1


## 当前显示的卡面张数（测试与调试用；瞄准中的卡不算）。
func hand_card_count() -> int:
	return _hand_cards.size()


## 把战斗模块的状态显示到 HUD 上：三个牌堆的张数、能量、回合数、手牌张数。
## **只读**——界面从不改战斗状态，按钮触发 `Battle` 的方法，再由信号回灌到这里。
func _refresh_battle_hud() -> void:
	_refresh_hand_area()
	if _battle == null:
		return
	# 觉醒跨过神 / 魔门槛时，立绘、能量主图、三个能量2 轨道与神魔标签一起换。
	_refresh_role_form_visuals()
	_refresh_clone_shade()
	# 教程：本回合已经打出过牌，就满足「出牌」类提示的等待条件。
	if _battle.cards_played_this_turn > 0:
		_mark_tutorial_condition(TutorialStep.Condition.CARD_PLAYED)
	_sync_extracted_energy_views()
	_refresh_pollution_value()
	var sizes := _battle.pile_sizes()
	_set_slot_label("DrawPile", str(sizes["draw"]))
	_set_slot_label("DiscardPile", str(sizes["discard"]))
	_set_slot_label("ExhaustPile", str(sizes["exhaust"]))
	# 无极：能量是一整条旋转的阴阳鱼，两池点数合并成一个角标；其它角色各显示自己的点数。
	if _energy_pair_mode:
		# 无极不显示数字：改用绕图标一圈的 5+5 圆点（决策 #154）
		_set_slot_caption(ENERGY_SLOT_ID, "")
	else:
		if _battle.role != null and not _battle.role.uses_energy:
			_set_slot_caption(ENERGY_SLOT_ID, "%d%%" % _battle.awaken_percent())
		else:
			_set_slot_caption(ENERGY_SLOT_ID, str(_battle.energy))
		_set_slot_caption(SECONDARY_ENERGY_SLOT_ID, str(_battle.secondary_energy))
	_refresh_energy_dots()
	_refresh_energy_tip_text()
	_refresh_progress_label()
	_refresh_passive_slot()
	_refresh_energy_dots()
	_refresh_secondary_energy_visibility()
	_update_energy_button_tooltip()
	_refresh_ultimate_button()
	if _battle.phase != Battle.Phase.FINISHED:
		_set_slot_label(END_TURN_SLOT_ID,
			in_game_settings.turn_end_label_template % _battle.round_number)
		_set_end_turn_button_state(false)
	if _dev_console != null and _dev_console.visible:
		_refresh_dev_console()


## 第二种能量圆圈只在角色**有两种能量**时出现（无极的阳，排在阴左边）；云岚只有炁，它一直隐藏。
func _refresh_secondary_energy_visibility() -> void:
	var button := _hud_buttons.get(SECONDARY_ENERGY_SLOT_ID) as TextureButton
	if button == null:
		return
	# 无极：阴 / 阳合成一整条旋转的阴阳鱼，第二个圆圈不显示（决策 #151）。
	if _energy_pair_mode:
		button.visible = false
		return
	button.visible = _battle != null and _battle.has_secondary_energy()


func _update_energy_button_tooltip() -> void:
	var energy_button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if energy_button == null or _battle == null:
		return
	if _battle.role != null and not _battle.role.uses_energy:
		energy_button.tooltip_text = "觉醒程度：%d%%" % _battle.awaken_percent()
		return
	var energy_name := _current_role.energy_name if _current_role != null \
		and not _current_role.energy_name.is_empty() else "能量"
	energy_button.tooltip_text = "当前可用%s：%d（临时%s：%d）" % [
		energy_name, _battle.energy, energy_name, _battle.temporary_energy]
	var secondary_button := _hud_buttons.get(SECONDARY_ENERGY_SLOT_ID) as TextureButton
	if secondary_button != null and _battle.has_secondary_energy():
		secondary_button.tooltip_text = "当前可用%s：%d" % [
			_battle.secondary_energy_name(), _battle.secondary_energy]


## 改某个 HUD 元素**内部**的文字（`Label`）。
func _set_slot_label(slot_id: String, text: String) -> void:
	var button := _hud_buttons.get(slot_id) as TextureButton
	if button == null:
		return
	var label := button.get_node_or_null("Label") as Label
	if label != null:
		label.text = text


## 改某个 HUD 元素**下方短标签**的文字（`Caption`）。
func _set_slot_caption(slot_id: String, text: String) -> void:
	var button := _hud_buttons.get(slot_id) as TextureButton
	if button == null:
		return
	var label := button.get_node_or_null("Caption") as Label
	if label != null:
		label.text = text


## HUD 元素：单张贴图 + 内部文字 + 下方短标签；悬停 / 按下由 `SmartButton` 程序化表态。
## **不接战斗逻辑**，例外有三个：`opens_esc_menu`（复用已有的 ESC 菜单）、
## 「回合结束」（驱动阶段机）、「能量」（每次点击提取 1 点炁，见 `_on_energy_pressed`）。
func _create_hud_button(definition: HudSlotDefinition) -> TextureButton:
	var button := SmartButton.new()
	button.name = definition.slot_id
	button.texture_normal = definition.texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.position = definition.position
	button.size = definition.size
	button.custom_minimum_size = definition.size
	if definition.dimmed:
		button.modulate = in_game_settings.disabled_modulate
		button.disabled = true
	if definition.opens_esc_menu:
		# 打开 ESC 菜单属于菜单入口；其余 HUD 战斗操作按钮保持静默。
		button.set_meta("sfx_id", "menu_button")
		button.pressed.connect(_open_esc_menu)
	if definition.role_icon != HudSlotDefinition.RoleIcon.NONE:
		# 角色图案的明暗反馈由 `_refresh_icon_modulate()` 用 modulate 负责
		# （hud_icon_hover_modulate 约 1.7），SmartButton 再提亮会叠得过亮，
		# 所以这里只保留缩放反馈，亮度全部交给 modulate。
		button.hover_brightness = 1.0
		button.pressed_brightness = 1.0
		# 禁用时不再整体压暗（那会把按钮下方的计数文字一起压暗）：
		# 只给图标区域盖一层遮罩，计数文字保持高对比。
		button.disabled_saturation = 1.0
		button.disabled_alpha = 1.0
		var disabled_mask := TextureRect.new()
		disabled_mask.name = "DisabledMask"
		disabled_mask.texture = definition.texture_normal
		disabled_mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		disabled_mask.stretch_mode = TextureRect.STRETCH_SCALE
		disabled_mask.modulate = in_game_settings.icon_disabled_overlay_color
		disabled_mask.position = Vector2.ZERO
		disabled_mask.size = definition.size
		disabled_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		disabled_mask.visible = false
		button.add_child(disabled_mask)
		# 角色图案是单态贴图：悬停 / 按下的反馈靠明暗变化（与角色选择界面的秘技按钮同一套）
		if not definition.dimmed:
			_hover_tint_buttons.append(button)
			button.mouse_entered.connect(_refresh_icon_modulate.bind(button))
			button.mouse_exited.connect(_refresh_icon_modulate.bind(button))
			button.button_down.connect(_refresh_icon_modulate.bind(button))
			button.button_up.connect(_refresh_icon_modulate.bind(button))
	if not definition.label_text.is_empty():
		button.add_child(_create_label("Label", definition.label_text, definition.label_rect,
			definition.label_font_size, definition.label_color))
	if not definition.caption_text.is_empty():
		var caption := _create_label("Caption", definition.caption_text,
			definition.caption_rect, definition.caption_font_size, definition.caption_color)
		if definition.caption_outline_size > 0:
			caption.add_theme_color_override(
				"font_outline_color", definition.caption_outline_color)
			caption.add_theme_constant_override(
				"outline_size", definition.caption_outline_size)
		button.add_child(caption)
	if definition.slot_id == END_TURN_SLOT_ID:
		# 后续阶段没配置时它是灰的：悬浮时在文字下方说明原因。
		ButtonHint.attach(button, in_game_settings.hud_hint_font_size,
			in_game_settings.hud_hint_color, in_game_settings.hud_hint_bottom_margin,
			in_game_settings.hud_hint_height)
	return button


## 复用已有的 ESC 菜单（它本身就是「暂停/设置」菜单，见 05_ui_hud.md 的「ESC 菜单约定」）。
func _open_esc_menu() -> void:
	var menu := get_node_or_null("/root/EscMenu")
	if menu == null:
		push_warning("设置按钮找不到 ESC 菜单（Autoload），已忽略。")
		return
	menu.open()


## 把能量 / 秘技按钮换成**角色图案**：优先取传入角色的
## `ultimate_texture` / `energy_texture`（见 [`14_roles.md`]）；
## 角色为 null 或该角色还没有对应图案时，用配置里的**暂定值**
## （`character_ultimate_texture` / `character_energy_texture`）；
## 再没有就回落到该元素自己的普通态贴图（占位圆圈）。
func _apply_role_icons(role: RoleDefinition) -> void:
	# 无极专属的整鱼模式；Wanyin 的「电量 / 回合电量」仍走普通双能量显示。
	_energy_pair_mode = role != null and role.role_id == "wuji"
	for definition in in_game_settings.hud_slots:
		if definition == null or definition.role_icon == HudSlotDefinition.RoleIcon.NONE:
			continue
		var button := _hud_buttons.get(definition.slot_id) as TextureButton
		if button == null:
			continue
		if definition.role_icon == HudSlotDefinition.RoleIcon.ULTIMATE:
			button.tooltip_text = _ultimate_tooltip(role)
		var icon := _role_icon_texture(role, definition.role_icon)
		if icon == null:
			icon = _placeholder_icon_texture(definition.role_icon)
		# 无极：阴 / 阳各一张分色贴图，两个能量圆圈各显示自己那条鱼；
		# 贴图自带透明底，不套圆形遮罩（决策 #140）。
		var kind_icon := _energy_kind_icon(role, definition.role_icon)
		if kind_icon != null:
			button.texture_normal = kind_icon
			button.material = null
			_refresh_icon_modulate(button)
			continue
		if icon == null:
			button.texture_normal = definition.texture_normal
			# 占位圆圈本身就是圆的，不需要遮罩
			button.material = null
		else:
			# 角色图案是单态贴图，悬停 / 按下的表态交给 SmartButton 与 modulate
			button.texture_normal = icon
			# 图案是白底方图：套圆形遮罩，别在界面上盖出一个白方块
			button.material = _icon_mask()
		_refresh_icon_modulate(button)
	# 无极：整条阴阳鱼缓慢旋转；其它角色恢复常规布局与反馈参数。
	_hook_energy_tip()
	_apply_energy_spin_layout(role)


func _ultimate_tooltip(role: RoleDefinition) -> String:
	var ultimate := _selected_ultimate(role)
	if ultimate == null:
		return ""
	if _battle != null and _current_role != null and role == _current_role:
		return _ultimate_dynamic_tooltip(ultimate)
	var description := ultimate.ultimate_name
	if not ultimate.ultimate_description.is_empty():
		description += "\n" + ultimate.ultimate_description
	if not ultimate.unlock_description.is_empty():
		description += "\n解封条件：" + ultimate.unlock_description
	return _wrap_ultimate_tooltip(description)


## 刷新秘技按钮的可用态、冷却计数与悬浮说明。
## 提取 / 放回能量、举手牌取消等不经过完整 HUD 刷新的入口也必须调用它，
## 否则「阴阳倒转」在提取后仍是灰的（必须举手牌再取消才亮）。
func _refresh_ultimate_button() -> void:
	if _battle == null:
		return
	var ultimate_button := _hud_buttons.get(ULTIMATE_SLOT_ID) as TextureButton
	if ultimate_button != null:
		ultimate_button.disabled = not _battle.can_use_ultimate()
		_refresh_icon_modulate(ultimate_button)
	_refresh_ultimate_counter()


## 局内秘技计数 + 悬浮：条件进度来自 Battle；按钮只负责文本。
func _refresh_ultimate_counter() -> void:
	if _battle == null or _current_role == null:
		return
	var ultimate := _selected_ultimate(_current_role)
	if ultimate == null:
		return
	var caption := "就绪"
	var rows := _battle.ultimate_condition_rows(ultimate)
	for row in rows:
		if not bool(row.get("met", false)):
			caption = "%d/%d" % [int(row.get("current", 0)), int(row.get("required", 1))]
			break
	var cooldown := _battle.ultimate_cooldown_state(ultimate)
	if bool(cooldown.get("used_up", false)):
		caption = "已用"
	elif caption == "就绪" and bool(cooldown.get("active", false)):
		caption = "%d/%d" % [int(cooldown.get("elapsed", 0)), int(cooldown.get("required", 1))]
	_set_slot_caption(ULTIMATE_SLOT_ID, caption)
	var button := _hud_buttons.get(ULTIMATE_SLOT_ID) as TextureButton
	if button != null:
		button.tooltip_text = _ultimate_dynamic_tooltip(ultimate)


func _ultimate_dynamic_tooltip(ultimate: UltimateDefinition) -> String:
	var lines: Array[String] = [ultimate.ultimate_name]
	if not ultimate.ultimate_description.is_empty():
		lines.append(ultimate.ultimate_description)
	if not ultimate.unlock_description.is_empty():
		lines.append("解封条件：" + ultimate.unlock_description)
	var rows := _battle.ultimate_condition_rows(ultimate)
	if not rows.is_empty():
		lines.append("释放条件：")
		for row in rows:
			var line := "· %s %d/%d" % [
				str(row.get("label", "")), int(row.get("current", 0)), int(row.get("required", 1))]
			var detail := str(row.get("detail", ""))
			if not detail.is_empty():
				line += "（%s）" % detail
			lines.append(line)
	var cooldown := _battle.ultimate_cooldown_state(ultimate)
	var used_up := bool(cooldown.get("used_up", false))
	if used_up:
		lines.append("本场已使用，无法再次使用。")
	if bool(cooldown.get("active", false)):
		lines.append("冷却：还需等待 %d 回合（%d/%d）" % [
			int(cooldown.get("remaining", 0)), int(cooldown.get("elapsed", 0)),
			int(cooldown.get("required", 1))])
	# 冷却型秘技即使没有解封条件，也把当前可释放状态写出来。
	if not used_up and rows.is_empty() and not bool(cooldown.get("active", false)):
		lines.append("冷却：已就绪")
	var hint := _battle.ultimate_availability_hint(ultimate)
	if not hint.is_empty() and not used_up:
		lines.append("当前不可用：" + hint)
	return _wrap_ultimate_tooltip("\n".join(lines))


## 系统 tooltip 的 Label 不自动换行：整段压在一条超长行上会在屏幕边缘被截掉
## （尤其无极「八卦归道」的卦象进度）。按标点切成短行，确保解封条件能完整读到。
const ULTIMATE_TOOLTIP_LINE_CHARS := 28


func _wrap_ultimate_tooltip(text: String) -> String:
	var wrapped: Array[String] = []
	for raw_line in text.split("\n"):
		var line: String = raw_line
		while line.length() > ULTIMATE_TOOLTIP_LINE_CHARS:
			var cut := ULTIMATE_TOOLTIP_LINE_CHARS
			for i in range(ULTIMATE_TOOLTIP_LINE_CHARS, 8, -1):
				if "，。；：、）".find(line[i - 1]) >= 0:
					cut = i
					break
			wrapped.append(line.substr(0, cut))
			line = line.substr(cut)
		wrapped.append(line)
	return "\n".join(wrapped)


func _selected_ultimate(role: RoleDefinition) -> UltimateDefinition:
	if role == null:
		return null
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session != null:
		return session.selected_ultimate_for(role)
	for ultimate in role.ultimates:
		if ultimate != null:
			return ultimate
	return null


## 无极的**阴阳鱼两半**贴图：`energy_pair_halves` = [0] 阴（右半）、[1] 阳（左半）。
## 没有两半贴图时回落到全画布分色贴图 `energy_kind_textures`（已提取图标仍用后者）。
## 都没有时返回 null，调用方回落到 `energy_texture` / `secondary_energy_texture`。
func _energy_kind_icon(role: RoleDefinition,
		kind: HudSlotDefinition.RoleIcon) -> Texture2D:
	if role == null:
		return null
	# 无极：整条阴阳鱼（会缓慢旋转）作为唯一能量按钮；阴 / 阳靠点击位置红黑分区判定（决策 #151）。
	if not role.secondary_energy_name.is_empty() and role.energy_texture != null:
		match kind:
			HudSlotDefinition.RoleIcon.ENERGY:
				return role.energy_texture
			_:
				return null
	if role.energy_kind_textures.size() < 2:
		return null
	match kind:
		HudSlotDefinition.RoleIcon.ENERGY:
			return role.energy_kind_textures[0]
		HudSlotDefinition.RoleIcon.SECONDARY_ENERGY:
			return role.energy_kind_textures[1]
		_:
			return null


## 三态外观：按 `Battle.current_form_id()` 切换立绘、能量主图和能量2轨道。
## 用缓存键避免每帧重建；普通态与无形态配置的角色直接清空轨道。
func _refresh_role_form_visuals() -> void:
	if _current_role == null or _battle == null or not _current_role.has_form_visuals():
		_role_form_key = ""
		_clear_energy_form_orbit()
		return
	var form_id := _battle.current_form_id()
	var key := "%s:%s" % [_current_role.role_id, form_id]
	if key == _role_form_key:
		return
	_role_form_key = key
	var ingame_texture := _current_role.ingame_texture_for_form(form_id)
	if _player != null and _player.texture != ingame_texture:
		_stop_player_motion(true)
		_player.set_sprite(ingame_texture)
		_reset_player_rest_position()
	_apply_energy_form_visual(form_id)
	if _shield_fx != null:
		_shield_fx.sync()
	# 50% 门槛达到后，神魔标签与立绘、能量图同步出现。
	_refresh_player_status_icons()


## 把能量主图切到当前形态，并按角色配置重建三个能量2 轨道。
func _apply_energy_form_visual(form_id: String) -> void:
	if _current_role == null:
		return
	if _current_role.energy_form_textures.is_empty() \
			and _current_role.energy_orbit_form_textures.is_empty():
		return
	var button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if button == null:
		return
	var texture := _current_role.energy_texture_for_form(form_id)
	if texture != null and button.texture_normal != texture:
		button.texture_normal = texture
		_refresh_icon_modulate(button)
	_clear_energy_form_orbit()
	if form_id == "default":
		return
	var orbit_texture := _current_role.energy_orbit_texture_for_form(form_id)
	var orbit_count := _current_role.energy_orbit_count
	if orbit_texture == null or orbit_count <= 0:
		return
	var layer := Control.new()
	layer.name = "EnergyFormOrbit"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.use_parent_material = false
	layer.size = button.size
	button.add_child(layer)
	# 放在按钮子节点最底层：位于主图标之上、计数文字之下，不挡觉醒百分比。
	button.move_child(layer, 0)
	_energy_form_orbit_layer = layer
	_energy_form_orbit_views.clear()
	for index in orbit_count:
		var icon := TextureRect.new()
		icon.name = "EnergyFormOrbitIcon%d" % index
		icon.texture = orbit_texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = in_game_settings.energy_form_orbit_icon_size
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.use_parent_material = false
		layer.add_child(icon)
		_energy_form_orbit_views.append(icon)
	_energy_form_orbit_angle = 0.0
	_energy_form_orbit_paused = false
	# 只在真正有轨道时接悬停暂停，普通角色不增加 EnergyButton 的连接数。
	if not button.mouse_entered.is_connected(_on_energy_form_orbit_enter):
		button.mouse_entered.connect(_on_energy_form_orbit_enter)
	if not button.mouse_exited.is_connected(_on_energy_form_orbit_exit):
		button.mouse_exited.connect(_on_energy_form_orbit_exit)
	_update_energy_form_orbit_positions()


## 清除轨道层并释放其子节点；普通态、换角色和重开时都会走这里。
func _clear_energy_form_orbit() -> void:
	_energy_form_orbit_views.clear()
	if _energy_form_orbit_layer != null and is_instance_valid(_energy_form_orbit_layer):
		_energy_form_orbit_layer.free()
	_energy_form_orbit_layer = null
	_energy_form_orbit_angle = 0.0
	_energy_form_orbit_paused = false
	var button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if button != null:
		if button.mouse_entered.is_connected(_on_energy_form_orbit_enter):
			button.mouse_entered.disconnect(_on_energy_form_orbit_enter)
		if button.mouse_exited.is_connected(_on_energy_form_orbit_exit):
			button.mouse_exited.disconnect(_on_energy_form_orbit_exit)


## 把能量2 均匀排在按钮中心周围；图标自身保持竖直，只改变位置。
func _update_energy_form_orbit_positions() -> void:
	if _energy_form_orbit_layer == null or _energy_form_orbit_views.is_empty():
		return
	var center := _energy_form_orbit_layer.size / 2.0
	var icon_count := _energy_form_orbit_views.size()
	var radius := in_game_settings.energy_form_orbit_radius
	for index in icon_count:
		var icon := _energy_form_orbit_views[index]
		if icon == null:
			continue
		var angle := _energy_form_orbit_angle + TAU * float(index) / float(icon_count) \
			- PI / 2.0
		icon.position = (center + Vector2(cos(angle), sin(angle)) * radius
			- icon.size / 2.0).round()


func _tick_energy_form_orbit(delta: float) -> void:
	if _energy_form_orbit_layer == null or _energy_form_orbit_views.is_empty():
		return
	if _energy_form_orbit_paused or _battle == null:
		return
	_energy_form_orbit_angle = fposmod(
		_energy_form_orbit_angle
		+ delta * deg_to_rad(in_game_settings.energy_form_orbit_degrees_per_second),
		TAU)
	_update_energy_form_orbit_positions()


func _on_energy_form_orbit_enter() -> void:
	_energy_form_orbit_paused = true


func _on_energy_form_orbit_exit() -> void:
	_energy_form_orbit_paused = false


## 无极：能量按钮显示整条阴阳鱼并缓慢旋转；其它角色恢复常规矩形与反馈参数（决策 #151）。
func _apply_energy_spin_layout(role: RoleDefinition) -> void:
	_energy_spin_angle = 0.0
	_energy_spin_paused = false
	_energy_spin_image = null
	var energy_button := _hud_buttons.get(ENERGY_SLOT_ID) as SmartButton
	var secondary_button := _hud_buttons.get(SECONDARY_ENERGY_SLOT_ID) as SmartButton
	_energy_spin_ready = role != null and _energy_pair_mode and role.energy_texture != null
	if energy_button == null:
		return
	var definition := _hud_slot_definition(ENERGY_SLOT_ID)
	if definition != null:
		_apply_energy_button_rect(energy_button, definition,
			Rect2(definition.position, definition.size))
	energy_button.rotation = 0.0
	var caption := energy_button.get_node_or_null("Caption") as Label
	if caption != null:
		if _energy_spin_ready:
			# 无极：数字改由 5+5 圆点表示，数字角标隐藏（决策 #154）
			caption.text = ""
			caption.visible = false
		else:
			# 云岚：数字位置 / 字号全部读配置（Rect2 允许落在按钮矩形外）。
			# 一念有能量2 轨道，角标移到按钮正下方，避让绕圈的卫星。
			caption.visible = true
			var caption_rect := in_game_settings.energy_caption_rect
			if role != null and role.has_form_visuals():
				caption_rect = in_game_settings.energy_form_caption_rect
			caption.position = caption_rect.position
			caption.size = caption_rect.size
			caption.add_theme_font_size_override(
				"font_size", in_game_settings.energy_caption_font_size)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_restore_energy_button_feedback(energy_button)
	if secondary_button != null:
		_restore_energy_button_feedback(secondary_button)
	if not _energy_spin_ready:
		# 其它角色不清圆点层会把无极的 5+5 留在按钮上；形态轨道也依赖这里保持干净。
		_clear_energy_dots()
		return
	# 旋转的整鱼要按中心转：pivot 取控件中心，并退出角色图案的 modulate 明暗，避免与亮度叠两遍。
	energy_button.pivot_offset = energy_button.size / 2.0
	_hover_tint_buttons.erase(energy_button)
	_refresh_icon_modulate(energy_button)
	_build_energy_dots(energy_button, role)
	_hook_energy_tip()
	if not energy_button.mouse_entered.is_connected(_on_energy_spin_hover):
		energy_button.mouse_entered.connect(_on_energy_spin_hover.bind(true))
		energy_button.mouse_exited.connect(_on_energy_spin_hover.bind(false))


## 两池圆点的数量：依次为 [阳, 阴]，取角色的 energy_max / secondary_energy_max（缺省 5）。
func _energy_dot_counts(role: RoleDefinition) -> Array[int]:
	var yang_count := 5
	var yin_count := 5
	if role != null:
		if role.secondary_energy_max > 0:
			yang_count = role.secondary_energy_max
		if role.energy_max > 0:
			yin_count = role.energy_max
	var counts: Array[int] = [yang_count, yin_count]
	return counts


## 能量圆点：沿圆边按两池上限均匀排布，前段阳、后段阴；随按钮旋转（作为按钮子节点）。
func _build_energy_dots(button: TextureButton, role: RoleDefinition) -> void:
	_clear_energy_dots()
	var layer := Control.new()
	layer.name = "EnergyDots"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.size = button.size
	button.add_child(layer)
	var dot_size := in_game_settings.energy_dot_size
	var radius: float = button.size.x / 2.0 - in_game_settings.energy_dot_inset - dot_size / 2.0
	var center := button.size / 2.0
	var counts := _energy_dot_counts(role)
	for side in 2:
		var dot_count := maxi(int(counts[side]), 1)
		for index in dot_count:
			var dot := Panel.new()
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.size = Vector2(dot_size, dot_size)
			var style := StyleBoxFlat.new()
			style.set_corner_radius_all(int(dot_size / 2.0))
			dot.add_theme_stylebox_override("panel", style)
			var ratio := 0.5 if dot_count <= 1 else float(index) / float(dot_count - 1)
			var center_degrees := in_game_settings.energy_dot_yang_center_degrees if side == 0 \
				else in_game_settings.energy_dot_yin_center_degrees
			center_degrees += in_game_settings.energy_dot_rotation_degrees
			var degrees := center_degrees - in_game_settings.energy_dot_arc_span_degrees / 2.0 \
				+ in_game_settings.energy_dot_arc_span_degrees * ratio
			var angle := deg_to_rad(degrees)
			dot.position = center + Vector2(cos(angle), sin(angle)) * radius - Vector2(dot_size, dot_size) / 2.0
			layer.add_child(dot)
			_energy_dots.append(dot)


func _clear_energy_dots() -> void:
	_energy_dots.clear()
	var button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if button == null:
		return
	var layer := button.get_node_or_null("EnergyDots")
	if layer != null:
		layer.queue_free()


## 圆点亮 / 暗表示当前的阳、阴点数；每侧数量按角色两池上限确定。
func _refresh_energy_dots() -> void:
	if _energy_dots.is_empty() or _battle == null:
		return
	var counts := _energy_dot_counts(_battle.role)
	var yang_count := maxi(int(counts[0]), 1)
	for index in _energy_dots.size():
		var filled := false
		if index < yang_count:
			filled = index < _battle.secondary_energy
		else:
			filled = index - yang_count < _battle.energy
		var style := _energy_dots[index].get_theme_stylebox("panel") as StyleBoxFlat
		if style != null:
			style.bg_color = in_game_settings.energy_dot_filled_color if filled \
				else in_game_settings.energy_dot_empty_color


## 鼠标停在能量按钮上时，在下方显示圆角提示「炁：N」/「阴：N　阳：N」。
func _hook_energy_tip() -> void:
	if _energy_tip_hooked:
		return
	_energy_tip_hooked = true
	for slot_id in [ENERGY_SLOT_ID, SECONDARY_ENERGY_SLOT_ID]:
		var button := _hud_buttons.get(slot_id) as TextureButton
		if button == null:
			continue
		button.mouse_entered.connect(_show_energy_tip.bind(button))
		button.mouse_exited.connect(_hide_energy_tip)


func _build_energy_tip() -> void:
	if _energy_tip != null:
		return
	_energy_tip = PanelContainer.new()
	_energy_tip.name = "EnergyTip"
	_energy_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = in_game_settings.energy_tip_color
	style.set_corner_radius_all(in_game_settings.energy_tip_corner_radius)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = in_game_settings.energy_tip_border_color
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_energy_tip.add_theme_stylebox_override("panel", style)
	_energy_tip_label = Label.new()
	_energy_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_energy_tip_label.add_theme_font_size_override(
		"font_size", in_game_settings.energy_tip_font_size)
	_energy_tip_label.add_theme_color_override(
		"font_color", in_game_settings.energy_tip_text_color)
	_energy_tip.add_child(_energy_tip_label)
	_energy_tip.visible = false
	add_child(_energy_tip)


func _refresh_energy_tip_text() -> void:
	if _energy_tip_label == null or _battle == null:
		return
	if _battle.role != null and not _battle.role.uses_energy:
		_energy_tip_label.text = "觉醒程度 %d%%" % _battle.awaken_percent()
		return
	if _battle.has_secondary_energy():
		_energy_tip_label.text = "%s：%d　%s：%d" % [
			_battle.energy_name_of_kind(0), _battle.energy,
			_battle.energy_name_of_kind(1), _battle.secondary_energy]
	else:
		var energy_name := _battle.role.energy_name if _battle.role != null \
			and not _battle.role.energy_name.is_empty() else "能量"
		_energy_tip_label.text = "%s：%d" % [energy_name, _battle.energy]


## 能量悬浮提示的锚点：按钮旋转 / 悬浮缩放不应让提示框跟着偏移。
## 用父控件的全局变换乘按钮本地矩形，而不是 `button.get_global_rect()`（旋转后左上角会移动）。
func _energy_tip_anchor_rect(button: TextureButton) -> Rect2:
	var parent_item := button.get_parent() as CanvasItem
	if parent_item == null:
		return button.get_global_rect()
	var local_rect := Rect2(button.position, button.size)
	var transform := parent_item.get_global_transform()
	var origin := transform * local_rect.position
	return Rect2(origin, transform * local_rect.end - origin)


func _show_energy_tip(button: TextureButton) -> void:
	_build_energy_tip()
	if _energy_tip == null:
		return
	_refresh_energy_tip_text()
	_energy_tip.visible = true
	_energy_tip.move_to_front()
	_energy_tip.reset_size()
	var rect := _energy_tip_anchor_rect(button)
	_energy_tip.global_position = Vector2(
		rect.position.x + (rect.size.x - _energy_tip.size.x) / 2.0,
		rect.position.y + rect.size.y + in_game_settings.energy_tip_offset)


func _hide_energy_tip() -> void:
	if _energy_tip != null:
		_energy_tip.visible = false


func _on_energy_spin_hover(paused: bool) -> void:
	_energy_spin_paused = paused


## 每帧把无极能量按钮转一点点；鼠标悬停时暂停。
func _tick_energy_spin(delta: float) -> void:
	if not _energy_spin_ready or _energy_spin_paused or _battle == null:
		return
	var button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if button == null:
		return
	_energy_spin_angle = fposmod(
		_energy_spin_angle + delta * deg_to_rad(in_game_settings.energy_spin_degrees_per_second),
		TAU)
	button.rotation = _energy_spin_angle


## 点击落在阴阳鱼的哪一块：红 = 阳（kind 1）、深色 = 阴（kind 0）。
## 先把点击点相对按钮中心反向旋转回正，再换算到贴图像素采样颜色。
## 返回值：0 / 1 = 阴 / 阳，-1 = 点在透明区域（本次点击应被忽略）。
func _energy_pair_kind_at(local_position: Vector2) -> int:
	var button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if button == null or button.texture_normal == null:
		return 0
	if _energy_spin_image == null:
		_energy_spin_image = button.texture_normal.get_image()
	if _energy_spin_image == null:
		return 0
	var image_size := Vector2(_energy_spin_image.get_width(), _energy_spin_image.get_height())
	if image_size.x <= 0.0 or image_size.y <= 0.0:
		return 0
	var ratio := Vector2(local_position.x / maxf(button.size.x, 1.0),
		local_position.y / maxf(button.size.y, 1.0))
	var pixel := Vector2i(
		clampi(int(ratio.x * image_size.x), 0, int(image_size.x) - 1),
		clampi(int(ratio.y * image_size.y), 0, int(image_size.y) - 1))
	var color := _energy_spin_image.get_pixelv(pixel)
	if color.a < 0.1:
		return -1
	var kind := _energy_pair_kind_for_color(color)
	if kind >= 0:
		return kind
	# 白色 / 金色中性区域：由近到远环形采样，找最近的红 / 暗区域并取多数。
	var max_radius := maxi(int(image_size.x), int(image_size.y))
	var radius := 8
	while radius < max_radius:
		var votes := [0, 0]
		for direction in 16:
			var angle := TAU * float(direction) / 16.0
			var sample_pixel := Vector2i(
				clampi(pixel.x + int(round(cos(angle) * radius)), 0, int(image_size.x) - 1),
				clampi(pixel.y + int(round(sin(angle) * radius)), 0, int(image_size.y) - 1))
			var sample_kind := _energy_pair_kind_for_color(
				_energy_spin_image.get_pixelv(sample_pixel))
			if sample_kind == 0 or sample_kind == 1:
				votes[sample_kind] += 1
		if votes[0] + votes[1] > 0:
			return 1 if votes[1] > votes[0] else 0
		radius *= 2
	# 兜底：贴图左半归阳、右半归阴（与当前美术的红左 / 青右分布一致）。
	return 1 if ratio.x < 0.5 else 0


## 把单个像素归成「阳 / 阴 / 中性 / 透明」，供点击分区与环形采样共用。
func _energy_pair_kind_for_color(color: Color) -> int:
	if color.a < 0.1:
		return -1
	var red_gap := color.r - maxf(color.g, color.b)
	if red_gap > 0.08:
		return 1
	if maxf(color.r, maxf(color.g, color.b)) < 0.55:
		return 0
	return -2


## 无极：把阴 / 阳两个按钮并排拼回**一条完整的阴阳鱼**。
## 整鱼矩形取 `EnergyButton` 的配置（(370,888,84,84)），左右各 42×84：
## 阳（kind 1 / `SecondaryEnergyButton`）在左半、阴（kind 0 / `EnergyButton`）在右半。
## 两半必须严丝合缝，所以这两个按钮关掉缩放与按下位移，反馈只留亮度；
## 非拼图角色（云岚）恢复各自在配置里的布局与反馈参数。
func _apply_energy_halves_layout(role: RoleDefinition) -> void:
	var energy_button := _hud_buttons.get(ENERGY_SLOT_ID) as SmartButton
	var secondary_button := _hud_buttons.get(SECONDARY_ENERGY_SLOT_ID) as SmartButton
	if energy_button == null or secondary_button == null:
		return
	var energy_definition := _hud_slot_definition(ENERGY_SLOT_ID)
	var secondary_definition := _hud_slot_definition(SECONDARY_ENERGY_SLOT_ID)
	if energy_definition == null or secondary_definition == null:
		return
	var whole_rect := Rect2(energy_definition.position, energy_definition.size)
	if role == null or role.energy_pair_halves.size() < 2:
		_apply_energy_button_rect(energy_button, energy_definition, whole_rect)
		_apply_energy_button_rect(secondary_button, secondary_definition,
			Rect2(secondary_definition.position, secondary_definition.size))
		_restore_energy_button_feedback(energy_button)
		_restore_energy_button_feedback(secondary_button)
		return
	var half_size := Vector2(whole_rect.size.x * 0.5, whole_rect.size.y)
	var yang_rect := Rect2(whole_rect.position, half_size)
	var yin_rect := Rect2(whole_rect.position + Vector2(half_size.x, 0.0), half_size)
	_apply_energy_button_rect(secondary_button, secondary_definition, yang_rect)
	_apply_energy_button_rect(energy_button, energy_definition, yin_rect)
	# 拼缝不能抖：缩放 / 位移全关，反馈只留亮度（由 SmartButton 自己补间）。
	_backup_energy_button_feedback(energy_button)
	_backup_energy_button_feedback(secondary_button)
	for button in [energy_button, secondary_button]:
		button.hover_scale = 1.0
		button.pressed_scale = 1.0
		button.apply_press_offset = false
		button.hover_brightness = in_game_settings.energy_half_hover_brightness
		button.pressed_brightness = in_game_settings.energy_half_pressed_brightness
		# 角色图案按钮的 modulate 明暗会与这层亮度叠成「亮两遍」，拼图时先退出那套。
		_hover_tint_buttons.erase(button)
		button.reset_base_layout()
		_refresh_icon_modulate(button)


## 把能量按钮摆到指定矩形，并同步角标：半宽时字号取 `energy_half_caption_font_size`，
## 角标宽度跟着按钮宽度走（两半各居中在自己那一半下方）。
func _apply_energy_button_rect(button: SmartButton, definition: HudSlotDefinition,
		rect: Rect2) -> void:
	button.position = rect.position
	# 先放小最小尺寸再设 size：size 会被最小尺寸钳住，顺序反了会缩不到 42px。
	button.custom_minimum_size = rect.size
	button.size = rect.size
	button.reset_base_layout()
	var caption := button.get_node_or_null("Caption") as Label
	if caption == null:
		return
	var halved := rect.size.x < definition.size.x
	caption.position = definition.caption_rect.position
	caption.size = Vector2(rect.size.x, definition.caption_rect.size.y)
	caption.add_theme_font_size_override("font_size",
		in_game_settings.energy_half_caption_font_size if halved
		else definition.caption_font_size)


## 按 `slot_id` 找 HUD 元素定义（能量按钮布局要读它的配置矩形）。
func _hud_slot_definition(slot_id: String) -> HudSlotDefinition:
	for definition in in_game_settings.hud_slots:
		if definition != null and definition.slot_id == slot_id:
			return definition
	return null


## 拼图时把两个能量按钮的 SmartButton 反馈参数备份一次，切回不分半的角色时恢复。
func _backup_energy_button_feedback(button: SmartButton) -> void:
	if _energy_half_feedback_backup.has(button):
		return
	_energy_half_feedback_backup[button] = {
		"hover_scale": button.hover_scale,
		"pressed_scale": button.pressed_scale,
		"press_offset": button.apply_press_offset,
		"hover_brightness": button.hover_brightness,
		"pressed_brightness": button.pressed_brightness,
		"in_hover_tint": _hover_tint_buttons.has(button),
	}


func _restore_energy_button_feedback(button: SmartButton) -> void:
	if not _energy_half_feedback_backup.has(button):
		return
	var backup: Dictionary = _energy_half_feedback_backup[button]
	button.hover_scale = backup["hover_scale"]
	button.pressed_scale = backup["pressed_scale"]
	button.apply_press_offset = backup["press_offset"]
	button.hover_brightness = backup["hover_brightness"]
	button.pressed_brightness = backup["pressed_brightness"]
	if backup["in_hover_tint"] and not _hover_tint_buttons.has(button):
		_hover_tint_buttons.append(button)
	button.reset_base_layout()
	_refresh_icon_modulate(button)


## 角色身上的图案；没有角色或该角色没配这个图案时返回 null。
func _role_icon_texture(role: RoleDefinition, kind: HudSlotDefinition.RoleIcon) -> Texture2D:
	if role == null:
		return null
	match kind:
		HudSlotDefinition.RoleIcon.ULTIMATE:
			var ultimate := _selected_ultimate(role)
			return ultimate.ultimate_texture if ultimate != null else null
		HudSlotDefinition.RoleIcon.ENERGY:
			return role.energy_texture
		HudSlotDefinition.RoleIcon.SECONDARY_ENERGY:
			return role.secondary_energy_texture
		_:
			return null


## 配置里的暂定图案（角色还没传入时用，见 `InGameSettings`）。
func _placeholder_icon_texture(kind: HudSlotDefinition.RoleIcon) -> Texture2D:
	match kind:
		HudSlotDefinition.RoleIcon.ULTIMATE:
			return in_game_settings.character_ultimate_texture
		HudSlotDefinition.RoleIcon.ENERGY:
			return in_game_settings.character_energy_texture
		HudSlotDefinition.RoleIcon.SECONDARY_ENERGY:
			return in_game_settings.character_secondary_energy_texture
		_:
			return null


## 圆形遮罩材质：把方形的角色图案裁成圆（见 `assets/shaders/circular_mask.gdshader`）。
func _icon_mask() -> ShaderMaterial:
	if _icon_mask_material == null:
		var shader := load(CIRCULAR_MASK_SHADER) as Shader
		if shader == null:
			push_warning("找不到圆形遮罩 %s，能量 / 秘技图案会显示为方块。" % CIRCULAR_MASK_SHADER)
			return null
		_icon_mask_material = ShaderMaterial.new()
		_icon_mask_material.shader = shader
	return _icon_mask_material


## 按按钮当前状态设置明暗。只有**显示角色图案**的元素（能量 / 秘技）靠 `modulate` 做
## 悬停 / 按下表态（单态贴图），其余元素的悬停 / 按下交给 `SmartButton`，
## `modulate` 只表示「禁用」与弃牌阶段的压暗。
func _refresh_icon_modulate(button: TextureButton) -> void:
	var shade := Color.WHITE
	var disabled_mask := button.get_node_or_null("DisabledMask") as TextureRect
	if disabled_mask != null:
		# 角色图案按钮只压暗图标区域，下方的计数文字保持高对比。
		disabled_mask.texture = button.texture_normal
		disabled_mask.visible = button.disabled
	if button.disabled and disabled_mask == null:
		# 其它没有图标遮罩的按钮仍按原来的整体压淡处理。
		shade = in_game_settings.disabled_modulate
	elif not button.disabled and _hover_tint_buttons.has(button):
		match button.get_draw_mode():
			BaseButton.DRAW_HOVER:
				shade = in_game_settings.hud_icon_hover_modulate
			BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED:
				shade = in_game_settings.hud_icon_pressed_modulate
			_:
				shade = Color.WHITE
	if _discard_dim_active:
		shade *= in_game_settings.discard_dim_modulate
	button.modulate = shade


## 重算 HUD 里这几个按钮的明暗（禁用 / 悬停 / 弃牌阶段压暗的**唯一**入口）。
## 明暗必须由状态推导、不能在别处零散赋值：一旦漏了一次复位，
## 按钮就会停在错误的明暗上（例如回合结束后仍是弃牌阶段的灰）。
func _refresh_hud_button_tints() -> void:
	for slot_id in [ENERGY_SLOT_ID, SECONDARY_ENERGY_SLOT_ID, ULTIMATE_SLOT_ID,
			END_TURN_SLOT_ID]:
		var button := _hud_buttons.get(slot_id) as TextureButton
		if button != null:
			_refresh_icon_modulate(button)


## 建立战斗模块并（配置里有暂定角色时）立刻开一局。
## 逻辑与界面分离：`Battle` 只管规则，界面靠信号与只读状态刷新。
func _setup_battle() -> void:
	_battle = Battle.new()
	_battle.hand_changed.connect(_refresh_battle_hud)
	_battle.phase_changed.connect(_on_phase_changed)
	_battle.enemy_states_changed.connect(_on_enemy_states_changed)
	_battle.pollution_changed.connect(_refresh_pollution_value)
	_battle.player_status_changed.connect(_refresh_pollution_value)
	_battle.player_status_changed.connect(_refresh_hand_battery_costs)
	_battle.yinian_evolved.connect(_play_evolution_flash)
	_battle.xianshi_choice_required.connect(_show_xianshi_choice)
	_battle.combat_number.connect(_on_combat_number)
	_battle.enemy_hit_visual.connect(_on_enemy_hit_visual)
	_battle.player_hit_visual.connect(_on_player_hit_visual)
	_battle.player_shield_gained.connect(_on_player_shield_gained)
	_battle.card_resolved.connect(_on_card_resolved)
	_battle.logged.connect(_on_battle_logged)
	_battle.play_choice_required.connect(_show_play_choice)
	_battle.progress_changed.connect(_refresh_progress_label)
	_battle.progress_changed.connect(_refresh_player_status_icons)
	_battle.ultimate_progress_changed.connect(_refresh_ultimate_counter)
	# 风像残影：召唤 / 替玩家承受伤害都会发 player_status_changed，用它驱动血条。
	_battle.player_status_changed.connect(_refresh_clone_shade)
	_battle.combat_ended.connect(_on_combat_ended)
	if _status_fx != null:
		_status_fx.clear()
	_status_fx = StatusFxController.new()
	var status_fx_settings := load(STATUS_FX_SETTINGS_PATH) as StatusFxSettings
	if status_fx_settings == null:
		push_warning("状态特效配置缺失：%s" % STATUS_FX_SETTINGS_PATH)
	_status_fx.configure(status_fx_settings, _status_fx_layer, _player, _enemies, _battle)
	if _shield_fx != null:
		_shield_fx.clear()
	_shield_fx = ShieldFxController.new()
	var shield_fx_settings := load(SHIELD_FX_SETTINGS_PATH) as ShieldFxSettings
	if shield_fx_settings == null:
		push_warning("护盾特效配置缺失：%s" % SHIELD_FX_SETTINGS_PATH)
	_shield_fx.configure(shield_fx_settings, _shield_fx_layer, _player, _enemies, _battle)
	var session := get_node_or_null("/root/RunSession") as GameSession
	var role := in_game_settings.character_role
	var enemy_ids := PackedStringArray()
	if session != null:
		if session.selected_role != null:
			role = session.selected_role
		if session.has_current_encounter():
			enemy_ids = session.current_enemy_ids()
		elif session.has_selected_level():
			push_warning("所选关卡阶段没有已配置的遭遇，战斗未启动。")
			set_enemies([])
			_refresh_battle_hud()
			return
	if role != null:
		show_role(role)
		start_battle(role, enemy_ids)
	else:
		_refresh_battle_hud()


func _on_combat_ended(victory: bool) -> void:
	if _status_fx != null:
		_status_fx.clear()
	if _shield_fx != null:
		_shield_fx.clear()
	if _card_play_fx != null:
		_card_play_fx.clear()
	if _ultimate_play_fx != null:
		_ultimate_play_fx.clear()
	_clear_card_motion()
	_stop_player_motion(true)
	_close_card_choice()
	var session := get_node_or_null("/root/RunSession") as GameSession
	_completed_stage_number = 0
	# 教程：这一场的提示随战斗结束收起，别跟着飘到下一场。
	_tutorial_cancel_stage()
	if session != null:
		_completed_stage_number = session.current_stage_number()
		session.record_combat_result(victory, _battle.energy, _battle.pollution)
	# 闯关制：最终阶段（第 5 阶段）胜利即记为通关当前存档，解锁下一关。
	# 必须在 `session.clear_level()` 之前读 selected_level；这里先记，避免玩家
	# 胜利后直接退出导致进度丢失。
	if victory and _completed_stage_number == 5 and session != null \
			and session.selected_level != null:
		var saves := get_node_or_null("/root/SaveManager")
		if saves != null and saves.has_method("mark_level_cleared"):
			saves.mark_level_cleared(session.selected_level.level_number)
	# 终章：击败烛龙后直接播结局演出（决策 #326），不再走「胜利 · 返回地图」。
	if victory and _battle_defeated_zhulong():
		call_deferred("_play_ending_cinematic")
		return
	if not victory:
		_set_slot_label(END_TURN_SLOT_ID, in_game_settings.defeat_return_text)
		_set_end_turn_button_state(false)
	elif _completed_stage_number == 5:
		_set_slot_label(END_TURN_SLOT_ID, in_game_settings.victory_return_text)
		_set_end_turn_button_state(false)
	elif session != null and session.event_for_stage(_completed_stage_number + 1) != null:
		call_deferred("_show_event_stage", _completed_stage_number + 1)
	elif session != null and session.has_current_encounter() \
			and session.current_stage_number() > _completed_stage_number:
		call_deferred("finish_battle")
	else:
		var missing_stage_number := _completed_stage_number + 1
		_show_unconfigured_stage(missing_stage_number)


## 本场战斗打的是不是烛龙（终章 Boss）。在 `_on_combat_ended` 里调用时 `_battle.enemy_states` 仍在。
func _battle_defeated_zhulong() -> bool:
	if _battle == null:
		return false
	for state in _battle.enemy_states:
		if state != null and state.definition != null \
				and state.definition.enemy_id == "zhulong":
			return true
	return false


## 播放终章结局演出（决策 #326）：全屏覆层，盖住 HUD；等「继续」后回主菜单。
func _play_ending_cinematic() -> void:
	if _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		return
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		# 结局期间静场：Boss 曲淡出，不恢复环境队列；界面曲也停。
		audio.stop_boss_music(false)
		audio.stop_ambient_queue()
		audio.stop_music()
	_ending_cinematic = ENDING_CINEMATIC_SCRIPT.new()
	_ending_cinematic.name = "EndingCinematic"
	add_child(_ending_cinematic)
	_ending_cinematic.finished.connect(_on_ending_cinematic_finished)
	_ending_cinematic.start()


## 结局演出播完（玩家在黑屏点了「继续」）：清掉本关运行状态，回主菜单。
func _on_ending_cinematic_finished() -> void:
	_ending_cinematic = null
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session != null:
		session.clear_level()
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.stop_narration()
		audio.stop_boss_music()
	var error := get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	if error != OK:
		push_error("结局结束后无法返回主菜单：%s（错误 %d）" % [MAIN_MENU_SCENE, error])


## 显示第 `stage_number` 阶段的奇遇。
## 教程里第 4 小关**先播一句说明**（弹窗一开就占满屏，说明只能抢在它前面）。
func _show_event_stage(stage_number: int) -> void:
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session == null:
		push_error("显示奇遇需要 RunSession。")
		return
	if _tutorial_active and _tutorial != null \
			and not _tutorial_shown_stages.has(stage_number) \
			and not _tutorial.steps_for_stage(stage_number).is_empty():
		_play_tutorial_stage(stage_number,
			func() -> void: _open_event_popup(stage_number))
		return
	_open_event_popup(stage_number)


## 真正创建并展示奇遇弹窗。
func _open_event_popup(stage_number: int) -> void:
	var event := session_event_for_stage(stage_number)
	if event == null:
		push_error("找不到待显示的第 %d 阶段奇遇。" % stage_number)
		return
	var packed_scene := load(EVENT_POPUP_SCENE) as PackedScene
	if packed_scene == null:
		push_error("无法加载奇遇弹窗场景：%s" % EVENT_POPUP_SCENE)
		return
	_event_popup = packed_scene.instantiate() as EventPopup
	if _event_popup == null:
		push_error("奇遇弹窗场景根节点类型错误：%s" % EVENT_POPUP_SCENE)
		return
	_event_popup.event_completed.connect(_on_event_completed)
	_event_popup.deck_view_requested.connect(_on_event_deck_view_requested)
	add_child(_event_popup)
	_event_popup.present_event(event, stage_number,
		_battle.pollution, _battle.pollution_max)


## 奇遇界面点「卡组」：打开本场开局卡组的只读查看弹层（决策 #306）。
func _on_event_deck_view_requested() -> void:
	if _battle == null:
		return
	_open_card_collection_viewer(in_game_settings.deck_viewer_title,
		_battle.opening_deck_cards)


## 取某阶段的奇遇定义（`_open_event_popup` 用；分开写是为了让教程钩子先跑）。
func session_event_for_stage(stage_number: int) -> EventDefinition:
	var session := get_node_or_null("/root/RunSession") as GameSession
	return session.event_for_stage(stage_number) if session != null else null


func _on_event_completed(event_id: String, stage_number: int,
		branch_id: String, option_id: String) -> void:
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session == null or not session.complete_event_stage(
			stage_number, event_id, branch_id, option_id):
		return
	if _battle != null:
		_battle.pollution = session.carried_pollution
		_battle.pollution_changed.emit()
	if _event_popup != null:
		_event_popup.queue_free()
		_event_popup = null
	var next_stage_number := stage_number + 1
	if session.has_current_encounter() \
			and session.current_stage_number() == next_stage_number:
		call_deferred("start_battle", _current_role, session.current_enemy_ids())
		return
	_show_unconfigured_stage(next_stage_number)


func _show_unconfigured_stage(stage_number: int) -> void:
	_set_slot_label(END_TURN_SLOT_ID,
		in_game_settings.unconfigured_stage_text_template % stage_number)
	_set_end_turn_button_state(true, in_game_settings.unconfigured_stage_tooltip_text)
	push_warning("关卡后续阶段尚未配置：第 %d 阶段，当前停留在局内。" % stage_number)


func _refresh_pollution_value() -> void:
	if _badge_value != null and _battle != null:
		_badge_value.text = "%d/%d" % [_battle.pollution, _battle.pollution_max]
		if _pollution_sinan != null:
			_pollution_sinan.set_pollution(_battle.pollution, _battle.pollution_max)
		_refresh_player_status_icons()
		if _enemies != null:
			for index in mini(_enemy_states.size(), _enemies.get_child_count()):
				_refresh_enemy_intent_display(
					_enemies.get_child(index) as Control, _enemy_states[index], index)


## 阶段变化刷新 HUD（手牌可点性、回合结束按钮等都由 `Battle` 的当前阶段决定），
## 并同步弃牌阶段的选择界面。
func _on_phase_changed(_phase: int) -> void:
	_refresh_battle_hud()
	_update_discard_ui()


## 弃牌阶段覆盖层：屏幕中心半透明的已选卡、中心偏上的提示文字与右侧「√」确认按钮。
## 它**只管显示与收下选择**；变暗由 `_set_discard_dim_active()` 负责，选择本身交给 `Battle.confirm_discard()`。
func _setup_discard_layer() -> void:
	_discard_layer = _create_layer("DiscardLayer")
	_discard_layer.visible = false
	# 先加选中卡容器，提示与确认按钮后加，画在它上面
	_discard_selected_layer = _create_group(_discard_layer, "SelectedCards")

	_discard_prompt = _create_label("Prompt", in_game_settings.discard_prompt_text,
		in_game_settings.discard_prompt_rect, in_game_settings.discard_prompt_font_size,
		in_game_settings.discard_prompt_color)
	_discard_prompt.add_theme_color_override(
		"font_outline_color", in_game_settings.discard_prompt_outline_color)
	_discard_prompt.add_theme_constant_override(
		"outline_size", in_game_settings.discard_prompt_outline_size)
	_discard_layer.add_child(_discard_prompt)

	_discard_confirm_button = TextureButton.new()
	_discard_confirm_button.name = "ConfirmButton"
	_discard_confirm_button.texture_normal = in_game_settings.discard_confirm_texture
	_discard_confirm_button.ignore_texture_size = true
	_discard_confirm_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_discard_confirm_button.position = in_game_settings.discard_confirm_rect.position
	_discard_confirm_button.size = in_game_settings.discard_confirm_rect.size
	_discard_confirm_button.custom_minimum_size = in_game_settings.discard_confirm_rect.size
	_discard_confirm_button.tooltip_text = in_game_settings.discard_confirm_tooltip_text
	_discard_confirm_button.mouse_entered.connect(
		_set_discard_confirm_modulate.bind(in_game_settings.discard_confirm_hover_modulate))
	_discard_confirm_button.mouse_exited.connect(
		_set_discard_confirm_modulate.bind(Color.WHITE))
	_discard_confirm_button.button_down.connect(
		_set_discard_confirm_modulate.bind(in_game_settings.discard_confirm_pressed_modulate))
	_discard_confirm_button.button_up.connect(
		_set_discard_confirm_modulate.bind(in_game_settings.discard_confirm_hover_modulate))
	_discard_confirm_button.pressed.connect(_on_discard_confirm_pressed)
	_discard_layer.add_child(_discard_confirm_button)


func _set_discard_confirm_modulate(shade: Color) -> void:
	if _discard_confirm_button != null:
		_discard_confirm_button.modulate = shade


## 显示 / 隐藏弃牌界面，并按需要整片压暗。离开弃牌阶段时清空已选中的卡牌。
func _update_discard_ui() -> void:
	var selecting := _battle != null and _battle.is_discard_selectable()
	if _discard_layer != null:
		_discard_layer.visible = selecting
	if not selecting:
		_discard_selected_indices.clear()
	_set_discard_dim_active(selecting)
	_refresh_discard_marks()
	_refresh_discard_selected_cards()


## 弃牌阶段压暗：**抽牌 / 弃牌堆与手牌保持原样**，其余界面按 `discard_dim_modulate` 相乘变暗。
## 只用 `modulate`，不挡输入——被压暗的部分照旧可交互（例如悬浮敌人仍会显示血条）。
##
## **每次都重新赋值，不做「状态没变就早退」的优化**：明暗必须能从当前阶段推出来，
## 一旦某条路径漏了复位，按钮就会停在弃牌阶段的灰色上（见 `_refresh_hud_button_tints()`）。
func _set_discard_dim_active(active: bool) -> void:
	_discard_dim_active = active
	var shade := in_game_settings.discard_dim_modulate if active else Color.WHITE
	for node in _discard_dim_targets():
		node.modulate = shade
	_refresh_hud_button_tints()


## 弃牌阶段要压暗的节点：背景、地面、战场，以及 HUD 里不可用的部分。
## **刻意不含 `CardPiles` 与手牌**——它们在弃牌阶段仍是可交互 UI。
func _discard_dim_targets() -> Array[CanvasItem]:
	var targets: Array[CanvasItem] = []
	for node in [_background, _ground, _battlefield, _environment_overlay, _snowfall_layer,
			_hud_groups.get("HUDTopLeft"), _hud_groups.get("HUDTopRight"),
			_hud_buttons.get(ENERGY_SLOT_ID), _hud_buttons.get(SECONDARY_ENERGY_SLOT_ID),
			_hud_buttons.get(ULTIMATE_SLOT_ID),
			_hud_buttons.get(END_TURN_SLOT_ID)]:
		var item := node as CanvasItem
		if item != null:
			targets.append(item)
	return targets


## 左键点手牌：在弃牌阶段是"选中 / 取消选中"，不是出牌。
func _toggle_discard_selection(card_index: int) -> void:
	if card_index < 0:
		return
	if _discard_selected_indices.has(card_index):
		_discard_selected_indices.erase(card_index)
	else:
		_discard_selected_indices.append(card_index)
		_discard_selected_indices.sort()
	_refresh_discard_marks()
	_refresh_discard_selected_cards()


## 按当前选择刷新手牌上的「已选中」标记。
func _refresh_discard_marks() -> void:
	var selecting := _battle != null and _battle.is_discard_selectable()
	for entry in _hand_cards:
		var mark := entry.get("mark") as TextureRect
		if mark == null:
			continue
		mark.visible = selecting and _discard_selected_indices.has(int(entry.get("index", -1)))


## 按当前选择重建屏幕中心那排**半透明选中卡**（横向排列、点击可取消选中）。
## 这些只是**显示副本**——真牌仍在手牌堆里，四堆守恒不破（同瞄准中的卡）。
func _refresh_discard_selected_cards() -> void:
	if _discard_selected_layer == null:
		return
	for child in _discard_selected_layer.get_children():
		_discard_selected_layer.remove_child(child)
		child.queue_free()
	_discard_selected_cards.clear()
	if _battle == null or not _battle.is_discard_selectable():
		return
	var hand := _battle.piles.hand.get_cards()
	var indices: Array[int] = []
	for index in _discard_selected_indices:
		if index >= 0 and index < hand.size():
			indices.append(index)
	if indices.is_empty():
		return
	var scene := load(CARD_SCENE) as PackedScene
	if scene == null:
		push_error("找不到卡面场景 %s，屏幕中心无法显示选中的卡。" % CARD_SCENE)
		return
	var positions := in_game_settings.discard_selected_card_positions(indices.size())
	var card_size := in_game_settings.discard_selected_card_size
	for order in indices.size():
		if order >= positions.size():
			break
		var card := scene.instantiate() as CardView
		if card == null:
			continue
		card.name = "SelectedCard%d" % order
		_discard_selected_layer.add_child(card)
		var definition := hand[indices[order]]
		var display_mode := _battle.card_display_mode(definition) if _battle != null else "default"
		card.show_card(definition, _frame_for_definition(definition, display_mode),
			definition.description_for_mode(display_mode))
		# 卡面在 `_ready()` 里按配置落位，缩到 `discard_selected_card_size`
		card.scale = Vector2(
			card_size.x / card.size.x if card.size.x > 0.0 else 1.0,
			card_size.y / card.size.y if card.size.y > 0.0 else 1.0)
		card.position = positions[order]
		card.modulate = Color(1, 1, 1, in_game_settings.discard_selected_card_opacity)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(_on_discard_selected_card_input.bind(indices[order]))
		_discard_selected_cards.append({"index": indices[order], "node": card})


## 点击屏幕中心的半透明卡牌：取消这张牌的选中。
func _on_discard_selected_card_input(event: InputEvent, card_index: int) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	_toggle_discard_selection(card_index)


## 右侧「√」：确认丢弃选中的卡牌（可以一张都不选）并结束弃牌阶段。
func _on_discard_confirm_pressed() -> void:
	if _battle == null or not _battle.is_discard_selectable():
		return
	var indices := _discard_selected_indices.duplicate()
	# 手牌刷新发生在 confirm_discard 内部：先从屏幕中心选中的卡面捕获起飞位置。
	var hand := _battle.piles.hand.get_cards()
	for selected in _discard_selected_cards:
		var card_index := int(selected.get("index", -1))
		var node := selected.get("node") as CardView
		if card_index >= 0 and card_index < hand.size() and node != null:
			_push_pending_discard_source(hand[card_index], node.get_global_rect())
	_discard_selected_indices.clear()
	_battle.confirm_discard(indices)
	_refresh_battle_hud()
	_update_discard_ui()


## 瞄准覆盖层：准星 + 预计伤害。放在 HUD 之上，只在瞄准时可见。
## 炁图标层置于最上层，图标全部忽略鼠标输入。
func _setup_aim_layer() -> void:
	_aim_layer = Control.new()
	_aim_layer.name = "AimLayer"
	_aim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_aim_layer.visible = false
	add_child(_aim_layer)
	_selected_card_layer = _create_group(_aim_layer, "SelectedCardLayer")

	_crosshair = TextureRect.new()
	_crosshair.name = "Crosshair"
	_crosshair.texture = in_game_settings.crosshair_texture
	_crosshair.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crosshair.stretch_mode = TextureRect.STRETCH_SCALE
	_crosshair.size = in_game_settings.crosshair_size
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_layer.add_child(_crosshair)

	_aim_preview = Label.new()
	_aim_preview.name = "DamagePreview"
	_aim_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_preview.add_theme_font_size_override("font_size", in_game_settings.aim_preview_font_size)
	_aim_preview.add_theme_color_override("font_color", in_game_settings.aim_preview_color)
	_aim_layer.add_child(_aim_preview)

	_extracted_energy_layer = _create_layer("ExtractedEnergyLayer")


## 每帧刷新准星、吸附状态、伤害预览与炁图标轨道。
func _process(delta: float) -> void:
	if _status_fx != null:
		_status_fx.tick(delta)
	if _shield_fx != null:
		_shield_fx.tick(delta)
	_refresh_enemy_health_bar_visibility(get_global_mouse_position())
	_tick_zhulong_snowfall(delta)
	_tick_energy_gesture(delta)
	_tick_energy_spin(delta)
	_tick_energy_form_orbit(delta)
	if _battle == null:
		return
	# 看门狗：瞄准卡住超过配置秒数就强制取消，避免界面停在「举着一张牌」、点击全被吞掉。
	if _battle.aim_watchdog_expired():
		push_warning("瞄准超过 %s 秒未释放或取消，看门狗已把卡退回手牌。"
			% _battle.aim_stuck_seconds())
		_cancel_aim()
	# 结算看门狗：结算卡住（例如某张卡的效果没走完）时强制收尾，保证还能继续出牌。
	if _battle.resolution_watchdog_expired():
		_battle.force_finish_resolution()
		_refresh_battle_hud()
	var aiming := _battle.aimed_card() != null
	if _aim_layer.visible != aiming:
		_aim_layer.visible = aiming
		if not aiming:
			_snapped_enemy = null
		else:
			# 刚进入瞄准：卡牌要从手牌里消失一张，并立刻显示准心
			_refresh_hand_area()
			_update_aim()
	if not _extracted_energy_views.is_empty():
		_energy_orbit_angle = fposmod(
			_energy_orbit_angle + delta * in_game_settings.extracted_energy_orbit_speed,
			TAU
		)
		_update_extracted_energy_orbit()
	_update_extracted_energy_layer_visibility()
	if not aiming:
		return
	_update_aim()


## 让每点已提取的炁各自显示一个能量图标。
func _sync_extracted_energy_views() -> void:
	if _battle == null or _extracted_energy_layer == null or _preserve_energy_views_during_release:
		return
	var point_count := _battle.extracted_points()
	# 教程：提取过一次炁 / 阴阳，就满足「提取」类提示的等待条件。
	if point_count > 0:
		_mark_tutorial_condition(TutorialStep.Condition.EXTRACT)
	var changed := false
	while _extracted_energy_views.size() < point_count:
		var icon := _create_extracted_energy_view()
		if icon == null:
			return
		_extracted_energy_views.append(icon)
		changed = true
	while _extracted_energy_views.size() > point_count:
		var icon: TextureRect = _extracted_energy_views.pop_back()
		_flying_energy_views.append(icon)
		_tween_energy_icon_to(
			icon, _energy_button_center_global(),
			in_game_settings.extracted_energy_transition_duration
		)
		changed = true
	if changed:
		_animate_extracted_energy_views_to_orbit()
	_apply_extracted_energy_kinds()
	_update_extracted_energy_layer_visibility()


## 阴阳鱼模式：每个已提取的图标换成对应的那条鱼（阴 / 阳），并去掉圆形遮罩（决策 #140）。
func _apply_extracted_energy_kinds() -> void:
	if not _energy_pair_mode or _current_role == null \
			or _current_role.energy_kind_textures.size() < 2:
		return
	for index in _extracted_energy_views.size():
		var view := _extracted_energy_views[index]
		if view == null:
			continue
		var kind := _battle.extracted_kind_at(index) if _battle != null else 0
		var texture := _current_role.energy_kind_textures[1 if kind == 1 else 0]
		if texture != null:
			view.texture = texture
		view.material = null


func _create_extracted_energy_view() -> TextureRect:
	var energy_button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	if energy_button == null or energy_button.texture_normal == null:
		push_warning("无法显示提取的炁：能量按钮或其图标不存在。")
		return null
	var icon := TextureRect.new()
	icon.name = "ExtractedEnergyIcon%d" % _energy_icon_serial
	_energy_icon_serial += 1
	icon.texture = energy_button.texture_normal
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.size = in_game_settings.extracted_energy_icon_size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.material = null if _energy_pair_mode else _icon_mask()
	_extracted_energy_layer.add_child(icon)
	icon.position = _energy_layer_position(_energy_button_center_global()) - icon.size / 2.0
	return icon


## 炁图标吸附到悬浮卡或选中卡；没有卡牌锚点时围绕鼠标。
func _energy_orbit_center_global() -> Vector2:
	if _battle != null and _battle.aimed_card() != null and is_instance_valid(_aimed_card_view):
		return _aimed_card_view.get_global_transform() * (_aimed_card_view.size / 2.0)
	if is_instance_valid(_hovered_card_view):
		return _hovered_card_view.get_global_transform() * (_hovered_card_view.size / 2.0)
	return get_global_mouse_position()


func _energy_orbit_position_global(index: int, point_count: int, center: Vector2) -> Vector2:
	var angle := _energy_orbit_angle + TAU * float(index) / point_count
	var offset := Vector2(cos(angle), sin(angle)) * in_game_settings.extracted_energy_orbit_radius
	return center + offset


func _energy_layer_position(global_position: Vector2) -> Vector2:
	return _extracted_energy_layer.get_global_transform().affine_inverse() * global_position


func _energy_button_center_global() -> Vector2:
	var button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
	return button.get_global_rect().get_center()


## 炁图标切换卡牌或鼠标锚点时飞向新的轨道位置。
func _animate_extracted_energy_views_to_orbit() -> void:
	var point_count := _extracted_energy_views.size()
	if point_count == 0:
		return
	var center := _energy_orbit_center_global()
	for index in point_count:
		var icon := _extracted_energy_views[index]
		var target := _energy_orbit_position_global(index, point_count, center)
		_tween_energy_icon_to(
			icon, target, in_game_settings.extracted_energy_transition_duration
		)


func _tween_energy_icon_to(icon: TextureRect, target_global: Vector2, duration: float) -> void:
	if not is_instance_valid(icon):
		return
	var previous := _energy_icon_tweens.get(icon) as Tween
	if previous != null and previous.is_running():
		previous.kill()
	_energy_icon_tweens.erase(icon)
	var tween := icon.create_tween()
	_energy_icon_tweens[icon] = tween
	tween.tween_property(
		icon, "position", _energy_layer_position(target_global) - icon.size / 2.0, duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.finished.connect(_on_energy_icon_transition_finished.bind(icon, tween))


func _on_energy_icon_transition_finished(icon: TextureRect, tween: Tween) -> void:
	if _energy_icon_tweens.get(icon) != tween:
		return
	_energy_icon_tweens.erase(icon)
	if _flying_energy_views.has(icon):
		_flying_energy_views.erase(icon)
		if is_instance_valid(icon):
			icon.queue_free()
		_update_extracted_energy_layer_visibility()


## 围绕鼠标或卡牌布置炁图标；所有锚点共用同一轨道半径。
func _update_extracted_energy_orbit() -> void:
	var point_count := _extracted_energy_views.size()
	if point_count == 0:
		return
	var center := _energy_orbit_center_global()
	for index in point_count:
		var icon := _extracted_energy_views[index]
		if _energy_icon_tweens.has(icon):
			continue
		icon.position = _energy_layer_position(
			_energy_orbit_position_global(index, point_count, center)
		) - icon.size / 2.0


## 使用卡牌时，所有代表已提取炁的图标同时飞向目标。
func _start_extracted_energy_flight(target: Control) -> void:
	_start_extracted_energy_flight_to(_enemy_center(target))


func _start_extracted_energy_flight_to(target_global: Vector2) -> void:
	if _extracted_energy_views.is_empty():
		return
	var icons := _extracted_energy_views.duplicate()
	_extracted_energy_views.clear()
	for icon in icons:
		_flying_energy_views.append(icon)
		_tween_energy_icon_to(
			icon, target_global, in_game_settings.extracted_energy_flight_duration
		)
	_update_extracted_energy_layer_visibility()


func _update_extracted_energy_layer_visibility() -> void:
	if _extracted_energy_layer != null:
		_extracted_energy_layer.visible = (
			not _extracted_energy_views.is_empty() or not _flying_energy_views.is_empty()
		)


func _clear_extracted_energy_views() -> void:
	_stop_energy_icon_tweens()
	# 立刻从父节点摘掉再 queue_free：否则在下一帧之前，旧图标仍占着图层里的下标 0，
	# 战斗刚切换时按图标读尺寸 / 位置会读到上一场的残留（测试里表现为偶发的尺寸不符）。
	for icon in _extracted_energy_views:
		if is_instance_valid(icon):
			if icon.get_parent() != null:
				icon.get_parent().remove_child(icon)
			icon.queue_free()
	for icon in _flying_energy_views:
		if is_instance_valid(icon):
			if icon.get_parent() != null:
				icon.get_parent().remove_child(icon)
			icon.queue_free()
	_extracted_energy_views.clear()
	_flying_energy_views.clear()
	_update_extracted_energy_layer_visibility()


func _stop_energy_icon_tweens() -> void:
	for tween in _energy_icon_tweens.values():
		var energy_tween := tween as Tween
		if energy_tween != null and energy_tween.is_running():
			energy_tween.kill()
	_energy_icon_tweens.clear()


## 准星跟随鼠标；鼠标**在敌人的人物方框内**就**吸附**，出框立刻重新跟随。
## 吸附与脱离默认用**同一个方框**（`aim_snap_margin` / `aim_release_margin` 都是 0）；
## 想加一圈滞后只调 `aim_release_margin` 即可。
func _update_aim() -> void:
	var mouse := get_global_mouse_position()
	if _snapped_enemy != null and not is_instance_valid(_snapped_enemy):
		_snapped_enemy = null
	if _snapped_enemy != null:
		var release_box := _enemy_rect(_snapped_enemy).grow(in_game_settings.aim_release_margin)
		if not release_box.has_point(mouse):
			_snapped_enemy = null
	if _snapped_enemy == null:
		_snapped_enemy = _find_snap_target(mouse)

	var half := in_game_settings.crosshair_size / 2.0
	var needs_target := _battle.aimed_card_needs_target()
	# 不需要目标的卡不显示准星：它不用指定敌人，再单击一次就在空中释放
	_crosshair.visible = needs_target
	if _snapped_enemy != null:
		_crosshair.texture = in_game_settings.crosshair_snap_texture
		_crosshair.position = (_enemy_center(_snapped_enemy) - half).round()
	else:
		_crosshair.texture = in_game_settings.crosshair_texture
		_crosshair.position = (mouse - half).round()

	var injected := _battle.extracted_points()
	var needs_target_card := _battle.aimed_card_needs_target()
	var lines := _battle.aimed_effect_lines()
	if injected > 0:
		lines.append("使用后注入 %d 点" % injected)
	if not needs_target_card or _snapped_enemy == null:
		lines.append("右键取消")
	_aim_preview.text = "\n".join(lines)
	if needs_target_card:
		_aim_preview.position = _crosshair.position + in_game_settings.aim_preview_offset
	else:
		_aim_preview.position = mouse + in_game_settings.aim_preview_offset
	_aim_preview.reset_size()


## 找出鼠标**所在方框**的敌人（可释放目标 = 右侧敌群里的任意一个）。
## **吸附范围就是人物方框**——不是"离中心多少像素"，所以鼠标在人物轮廓之外的空地上不会吸附。
## 公开是为了可测试：无窗口测试没法真的移动鼠标。
func enemy_at(position: Vector2) -> Control:
	return _find_snap_target(position)


func _find_snap_target(mouse: Vector2) -> Control:
	if _enemies == null:
		return null
	var snap_margin := in_game_settings.aim_snap_margin
	var best: Control = null
	var best_distance := INF
	for child in _enemies.get_children():
		var enemy := child as Control
		if enemy == null:
			continue
		var enemy_index := enemy.get_index()
		if enemy_index < _enemy_states.size() and not _enemy_states[enemy_index].is_alive():
			continue
		if not _enemy_rect(enemy).grow(snap_margin).has_point(mouse):
			continue
		# 方框重叠（前后错位时可能发生）由"离中心最近"决定，保证结果唯一、可重复
		var distance := mouse.distance_to(_enemy_center(enemy))
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


## 敌人的**人物方框**：贴图按比例缩进落位框后的显示矩形（`StandingSprite.size`）。
## `get_global_rect()` 不含 scale，所以按全局缩放把尺寸补回来（`StandingSprite` 目前不用 scale，留作保险）。
func _enemy_rect(enemy: Control) -> Rect2:
	var rect := enemy.get_global_rect()
	var sprite_scale := enemy.get_global_transform().get_scale()
	if sprite_scale != Vector2.ONE:
		rect.size *= sprite_scale
	return rect


func _enemy_center(enemy: Control) -> Vector2:
	return _enemy_rect(enemy).get_center()


## 右键取消瞄准时卡牌飞回手牌、炁飞回鼠标；未瞄准时只退还 1 点炁。
func _cancel_aim() -> void:
	if _battle == null:
		return
	if _battle.has_choice_aim():
		_battle.cancel_choice_aim()
		_hovered_card_view = null
		_refresh_battle_hud()
		return
	if _battle.aimed_card() != null:
		_suppress_added_flight_card_id = _battle.aimed_card().card_id
		_battle.cancel_aim()
		_hovered_card_view = null
		_return_aimed_card_to_hand()
		_animate_extracted_energy_views_to_orbit()
	else:
		# 未瞄准时右键（空白处）：把两池已提取的能量一次性全部退回。
		if _battle.cancel_all_extractions() <= 0:
			return
		_sync_extracted_energy_views()
		_refresh_energy_gesture_hud()
	_snapped_enemy = null
	_refresh_battle_hud()


## 拿起卡牌后按鼠标：右键取消；左键释放（带目标的卡要先吸附到敌人，不带目标的卡直接释放）。
func _input(event: InputEvent) -> void:
	# 结局演出期间，局内输入全部让位（不可跳过，也不该误触发战斗操作）。
	if _ending_cinematic != null and is_instance_valid(_ending_cinematic):
		return
	if _dev_console != null and _dev_console.visible:
		var console_key := event as InputEventKey
		if console_key != null and console_key.pressed and not console_key.echo \
				and (console_key.keycode == KEY_QUOTELEFT or console_key.keycode == KEY_ASCIITILDE \
					or console_key.physical_keycode == KEY_QUOTELEFT \
					or console_key.physical_keycode == KEY_ASCIITILDE):
			_toggle_dev_console()
			get_viewport().set_input_as_handled()
		return
	if _card_viewer != null and is_instance_valid(_card_viewer):
		return
	if _card_choice_overlay != null and is_instance_valid(_card_choice_overlay):
		return
	if _battle == null:
		return
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo:
		if key_event.keycode == KEY_QUOTELEFT or key_event.keycode == KEY_ASCIITILDE \
				or key_event.physical_keycode == KEY_QUOTELEFT \
				or key_event.physical_keycode == KEY_ASCIITILDE:
			_toggle_dev_console()
			get_viewport().set_input_as_handled()
			return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		# 瞄准中：右键只取消瞄准，已提取的炁保留（不退款）。
		if _battle.aimed_card() != null or _battle.has_choice_aim():
			_cancel_aim()
			get_viewport().set_input_as_handled()
			return
		# 指针在能量圆圈上：交给按钮自己的手势，只退该池（单击 1 点 / 双击全部）。
		if _pointer_on_energy_button():
			return
		# 空白处：一次性退回全部已提取能量（阴 / 阳两池都退）。
		if _battle.extracted_points() > 0:
			_cancel_aim()
			get_viewport().set_input_as_handled()
			return
		# 右键悬停的三连卡：切换档位（养龙虾时锁定）
		if _hovered_card_view != null:
			for entry in _hand_cards:
				if entry.get("node") == _hovered_card_view:
					var tier_card: CardDefinition = entry.get("card")
					if tier_card != null and String(tier_card.get("role_action_id")) == "sanjian":
						_battle.cycle_sanjian_tier(tier_card)
						_refresh_hand_area()
						get_viewport().set_input_as_handled()
						return
					break
	elif button.button_index == MOUSE_BUTTON_LEFT:
		if _battle.aimed_card() == null:
			return
		if not _battle.aimed_card_needs_target():
			# 不需要目标的卡：再单击一次就在空中释放
			release_aim_on(null)
			get_viewport().set_input_as_handled()
			return
		if _snapped_enemy == null:
			# 没吸附到目标：不释放、也不取消（只有右键能取消）
			return
		release_aim_on(_snapped_enemy)
		get_viewport().set_input_as_handled()


## 释放拿起的卡：带目标的卡必须传入吸附到的目标（`target` 为 null 表示"没有目标的卡"）。
func release_aim_on(target: Control) -> bool:
	if _battle == null:
		return false
	var extracted_points := _battle.extracted_points()
	_preserve_energy_views_during_release = true
	var target_index := -1
	if target != null and target.get_parent() == _enemies:
		target_index = target.get_index()
	var released := _battle.release_aim(target, target_index)
	_preserve_energy_views_during_release = false
	if not released:
		_sync_extracted_energy_views()
		return false
	_snapped_enemy = null
	if extracted_points > 0:
		if target != null:
			_start_extracted_energy_flight(target)
		else:
			_start_extracted_energy_flight_to(_aimed_card_center_global())
	else:
		_sync_extracted_energy_views()
	_refresh_battle_hud()
	return true


## 浮在屏幕中央的那张卡的中心（全局坐标）；没有时退回屏幕中心。
func _aimed_card_center_global() -> Vector2:
	if _aimed_card_view != null and is_instance_valid(_aimed_card_view):
		return _aimed_card_view.get_global_transform() * (_aimed_card_view.size / 2.0)
	return get_global_rect().get_center()


## 能量圆圈的鼠标手势：**左键提取、右键放回**（提取的炁在成功使用有目标的卡时一次性注入）。
## - 单击（按下后立刻松开）：操作 1 点
## - 按住超过 `energy_hold_delay_ms`：开始连续操作，每 `energy_repeat_interval_ms` 一次
## - 双击：一次性提取 / 放回**全部**
## `kind` 由信号绑定传入：0 = 主能量圆圈，1 = 第二种能量圆圈（两池分开计数，各管各的）。
func _on_energy_button_input(event: InputEvent, kind: int = 0) -> void:
	if _energy_pair_mode:
		var pair_button := event as InputEventMouseButton
		var energy_button := _hud_buttons.get(ENERGY_SLOT_ID) as TextureButton
		if pair_button != null and energy_button != null:
			var local := energy_button.get_global_transform().affine_inverse() \
				* pair_button.global_position
			kind = _energy_pair_kind_at(local)
	var button := event as InputEventMouseButton
	if button == null:
		return
	if button.button_index != MOUSE_BUTTON_LEFT and button.button_index != MOUSE_BUTTON_RIGHT:
		return
	if _battle == null:
		return
	if _battle.role != null and not _battle.role.uses_energy:
		return
	if button.pressed:
		# 阴阳鱼上点到透明角：这次按下无效，不消耗也不提取；松开仍会结束旧手势。
		if kind < 0:
			return
		if button.double_click:
			# 双击：直接全部（第一次点击已经做过 1 点，这里补齐剩下的）
			_energy_gesture_button = 0
			_energy_gesture_repeating = false
			_run_energy_gesture(button.button_index, true, kind)
		else:
			_begin_energy_gesture(button.button_index, kind)
		return
	_finish_energy_gesture(button.button_index, kind)


## 鼠标当前停在哪个能量圆圈上：0 / 1 = 对应的那一池，-1 = 都不在。
func _energy_circle_under_pointer() -> int:
	for kind in [0, 1]:
		var button := _hud_buttons.get(
			ENERGY_SLOT_ID if kind == 0 else SECONDARY_ENERGY_SLOT_ID) as TextureButton
		if button == null or not button.visible:
			continue
		if button.get_global_rect().has_point(get_global_mouse_position()):
			return kind
	return -1


## 鼠标是否正按在**任意一个**能量圆圈里（右键放回时用来决定要不要交给圆圈处理）。
func _pointer_on_energy_button() -> bool:
	return _energy_circle_under_pointer() >= 0


func _begin_energy_gesture(mouse_button: int, kind: int) -> void:
	_energy_gesture_button = mouse_button
	_energy_gesture_extracting = mouse_button == MOUSE_BUTTON_LEFT
	_energy_gesture_kind = kind
	_energy_gesture_held_ms = 0.0
	_energy_gesture_repeating = false
	_energy_gesture_repeat_accum_ms = 0.0


## 松开：短按就补一次"单击"的操作；已经进入连续状态的就不再补（免得松手多走一步）。
## 操作始终沿用按下时记录的池，鼠标跨过阴阳分界不会把整次点击吞掉。
func _finish_energy_gesture(mouse_button: int, _kind: int) -> void:
	if _energy_gesture_button != mouse_button:
		return
	var gesture_kind := _energy_gesture_kind
	var was_repeating := _energy_gesture_repeating
	_energy_gesture_button = 0
	_energy_gesture_repeating = false
	_energy_gesture_held_ms = 0.0
	_energy_gesture_repeat_accum_ms = 0.0
	_energy_gesture_kind = 0
	if was_repeating:
		return
	_run_energy_gesture(mouse_button, false, gesture_kind)


## 执行一次操作。`all` 为真时把当前可操作的炁**全部**提取 / 放回。
func _run_energy_gesture(mouse_button: int, all: bool, kind: int) -> void:
	var extract := mouse_button == MOUSE_BUTTON_LEFT
	var acted := false
	if all:
		while _extract_or_return_step(extract, kind):
			acted = true
	else:
		acted = _extract_or_return_step(extract, kind)
	if acted:
		_refresh_energy_gesture_hud()


## 提取或放回 1 点；返回 false 表示这一步做不了（没炁 / 没待注入 / 正在瞄准）。
func _extract_or_return_step(extract: bool, kind: int = 0) -> bool:
	if _battle == null or _battle.aimed_card() != null:
		return false
	return _battle.extract_point(kind) if extract else _battle.cancel_extraction(kind)


func _refresh_energy_gesture_hud() -> void:
	_sync_extracted_energy_views()
	_refresh_player_status_icons()
	_refresh_hand_descriptions()
	# 提取 / 放回会改变「阴阳倒转」是否可用的条件（至少 1 点已提取能量）。
	_refresh_ultimate_button()


## 提取 / 退还能量后，手牌描述与卡框按**当前要打出的那一路**一起刷新
## （阴 / 阳 / 阴阳，见决策 #137 / #287）。
func _refresh_hand_descriptions() -> void:
	if _battle == null:
		return
	for entry in _hand_cards:
		var node := entry.get("node") as CardView
		var definition := entry.get("card") as CardDefinition
		if node == null or definition == null:
			continue
		var display_mode := _battle.card_display_mode(definition)
		node.set_description(definition.description_for_mode(display_mode))
		node.set_frame_texture(_frame_for_definition(definition, display_mode))
	if _battle.role != null and not _battle.role.uses_energy:
		_set_slot_caption(ENERGY_SLOT_ID, "%d%%" % _battle.awaken_percent())
	else:
		_set_slot_caption(ENERGY_SLOT_ID, str(_battle.energy))
	_set_slot_caption(SECONDARY_ENERGY_SLOT_ID, str(_battle.secondary_energy))
	_update_energy_button_tooltip()


## 每帧推进按住计时的连续提取 / 放回。
func _tick_energy_gesture(delta: float) -> void:
	if _energy_gesture_button == 0 or _battle == null:
		return
	_energy_gesture_held_ms += delta * 1000.0
	if not _energy_gesture_repeating:
		if _energy_gesture_held_ms < float(in_game_settings.energy_hold_delay_ms):
			return
		_energy_gesture_repeating = true
		_energy_gesture_repeat_accum_ms = 0.0
		_run_energy_gesture(_energy_gesture_button, false, _energy_gesture_kind)
		return
	_energy_gesture_repeat_accum_ms += delta * 1000.0
	var interval := maxf(float(in_game_settings.energy_repeat_interval_ms), 1.0)
	while _energy_gesture_repeat_accum_ms >= interval:
		_energy_gesture_repeat_accum_ms -= interval
		if not _extract_or_return_step(_energy_gesture_button == MOUSE_BUTTON_LEFT,
				_energy_gesture_kind):
			_energy_gesture_repeat_accum_ms = 0.0
			break
		_refresh_energy_gesture_hud()


func _on_ultimate_pressed() -> void:
	if _battle != null and _battle.activate_ultimate():
		var ultimate := _battle.current_ultimate()
		if _ultimate_play_fx != null and ultimate != null and ultimate.ultimate_art != null:
			_ultimate_play_fx.play_texture(ultimate.ultimate_art)
		_mark_tutorial_condition(TutorialStep.Condition.ULTIMATE)
		_refresh_battle_hud()


## 一张牌完成结算 → 播放对应书法名特效；没有映射的卡不产生任何节点。
func _on_card_resolved(card: CardDefinition) -> void:
	if card == null:
		return
	if _card_play_fx != null:
		var mode := _battle.last_resolved_cast_mode() if _battle != null else ""
		_card_play_fx.play(card.fx_name_for_mode(mode))
	# 打出的牌从瞄准 / 选卡卡面飞向弃牌堆；隐藏原卡面，避免和幽灵同时出现。
	if _card_motion_enabled() and _aimed_card_view != null \
			and is_instance_valid(_aimed_card_view):
		var ghost := _make_flight_card_view(card)
		if ghost != null:
			_card_flight_layer.launch(ghost, _aimed_card_view.get_global_rect(),
				_pile_global_rect(DISCARD_PILE_SLOT_ID),
				_card_motion_settings.discard_duration, 0.0, Callable(), "")
			_aimed_card_view.visible = false
	_play_player_motion("play")


## 卡牌打出后的屏幕中央书法特效层：在 HUD 之上、教程/ESC 菜单之下，不占输入。
func _setup_card_play_fx() -> void:
	_card_play_fx = CardPlayFx.new()
	_card_play_fx.name = "CardPlayFxLayer"
	add_child(_card_play_fx)
	var ultimate_settings := load("res://data/ultimate_play_fx_settings.tres") as CardPlayFxSettings
	if ultimate_settings == null:
		push_error("秘技全屏特写缺少配置：res://data/ultimate_play_fx_settings.tres")
		return
	_ultimate_play_fx = CardPlayFx.new()
	_ultimate_play_fx.name = "UltimatePlayFxLayer"
	_ultimate_play_fx.settings = ultimate_settings
	add_child(_ultimate_play_fx)
	_ultimate_play_fx.z_index = 65


## 卡牌跨区域飞行层：在 HUD 之上、瞄准 / 选卡 / 字体特效之下。
func _setup_card_flight_layer() -> void:
	_card_flight_layer = CardFlightLayer.new()
	_card_flight_layer.name = "CardFlightLayer"
	add_child(_card_flight_layer)


## 清空飞行与待显示状态；已经落位的真实手牌恢复可见，避免战斗结束后留下隐藏卡。
func _clear_card_motion() -> void:
	if _card_flight_layer != null:
		_card_flight_layer.clear()
	_pending_draw_ids.clear()
	_pending_discard_sources.clear()
	_suppress_added_flight_card_id = ""
	for entry in _hand_cards:
		var node := entry.get("node") as CardView
		if node != null and is_instance_valid(node):
			node.visible = true
			if node.has_meta("card_flight_pending"):
				node.remove_meta("card_flight_pending")


func _reset_player_rest_position() -> void:
	if _player == null:
		return
	_player_motion_rest = _player.position
	_player_motion_rest_valid = true


func _stop_player_motion(restore: bool = true) -> void:
	if _player_motion_tween != null and _player_motion_tween.is_valid():
		_player_motion_tween.kill()
	_player_motion_tween = null
	if restore and _player != null and _player_motion_rest_valid:
		_player.position = _player_motion_rest


## 简单左右平移：受击与出牌共用；开始前回到基准位置，结束后一定回位。
func _play_player_motion(kind: String) -> void:
	if _player == null or _card_motion_settings == null or not _card_motion_settings.enabled:
		return
	if not _player_motion_rest_valid:
		_reset_player_rest_position()
	_stop_player_motion(true)
	var amplitude := _card_motion_settings.player_hit_amplitude \
		if kind == "hit" else _card_motion_settings.player_play_amplitude
	var offsets: Array = [-amplitude, amplitude * 0.7, -amplitude * 0.4, 0.0] \
		if kind == "hit" else [amplitude * 0.8, -amplitude * 0.55, 0.0]
	var total := maxf(_card_motion_settings.player_motion_duration, 0.02)
	var step_time := total / float(maxi(offsets.size(), 1))
	var tween := _player.create_tween()
	for offset in offsets:
		tween.tween_property(_player, "position:x", _player_motion_rest.x + offset, step_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.finished.connect(_on_player_motion_finished)
	_player_motion_tween = tween


func _on_player_motion_finished() -> void:
	_player_motion_tween = null
	if _player != null and _player_motion_rest_valid:
		_player.position = _player_motion_rest


## 供动画测试与 UI 测试等待：卡牌飞行完成、抽牌待显示清零、角色平移结束。
func is_motion_idle() -> bool:
	var flights_idle := _card_flight_layer == null or _card_flight_layer.is_idle()
	var player_idle := _player_motion_tween == null \
		or not _player_motion_tween.is_running()
	if not flights_idle or not _pending_draw_ids.is_empty() or not player_idle:
		return false
	for entry in _hand_cards:
		var node := entry.get("node") as CardView
		if node == null or not is_instance_valid(node) or not node.has_meta("reflow_tween"):
			continue
		var tween := node.get_meta("reflow_tween") as Tween
		if tween != null and tween.is_valid() and tween.is_running():
			return false
	return true


## 组织用的整屏容器：自身忽略鼠标，不影响子控件的点击。
func _create_layer(node_name: String) -> Control:
	var layer := Control.new()
	layer.name = node_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	return layer


## 容器**内部**的分组节点（HUD 分区、敌群）。同样只负责层级，坐标仍是设计空间绝对值。
func _create_group(parent: Node, node_name: String) -> Control:
	var group := Control.new()
	group.name = node_name
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(group)
	return group


func _create_label(node_name: String, text: String, rect: Rect2, font_size: int,
		color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

## 状态变化后，刷新手牌上的当前耗电数字（养龙虾=0、省电=减半）。
## 神魔进化：全屏闪光 + 提示文字（简化版专属演出）。
func _play_evolution_flash() -> void:
	var flash := ColorRect.new()
	flash.name = "EvolutionFlash"
	flash.color = Color(1, 0.92, 0.7, 0.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var label := Label.new()
	label.text = "神魔进化"
	label.add_theme_font_size_override("font_size", 64)
	label.add_theme_color_override("font_color", Color(1, 0.95, 0.8, 0))
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	flash.add_child(label)
	var tween := create_tween()
	tween.tween_property(flash, "color:a", 0.75, 0.15)
	tween.parallel().tween_property(label, "modulate:a", 1.0, 0.15)
	tween.tween_interval(0.35)
	tween.tween_property(flash, "color:a", 0.0, 0.4)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4)
	tween.tween_callback(flash.queue_free)


func _refresh_hand_battery_costs() -> void:
	if _battle == null:
		return
	for entry in _hand_cards:
		var node := entry.get("node") as CardView
		var definition: CardDefinition = entry.get("card")
		if node == null or definition == null:
			continue
		if definition.get("battery_cost") != null:
			node.set_battery_cost(_battle.preview_battery_cost(definition))

# ---------- 选卡覆盖层（现世本我 / 来生预取 / 往生溯回） ----------

## 现世本我：抽 2 选 1 弃。与三选一共用同一覆盖层，点击确认才结算。
func _show_xianshi_choice(cards: Array) -> void:
	_open_card_choice(cards, CARD_CHOICE_SETTINGS.xianshi_title,
		_on_xianshi_choice_confirmed)


## 三选一打出（来生预取 / 往生溯回）：确认后进入原有瞄准 / 打出流程；
## 右键取消瞄准时 Battle 会重新发 play_choice_required，因此会回到这套选卡界面。
func _show_play_choice(cards: Array) -> void:
	_open_card_choice(cards, CARD_CHOICE_SETTINGS.play_choice_title,
		_on_play_choice_confirmed)


## 打开前先关闭旧覆盖层，避免两层选卡叠在一起挡住确认按钮。
func _open_card_choice(cards: Array, title_text: String, on_confirmed: Callable) -> void:
	_close_card_choice()
	if cards.is_empty():
		return
	var frame_textures: Array = []
	var description_texts: Array = []
	for card in cards:
		var texture: Texture2D = null
		var description := ""
		var definition := card as CardDefinition
		if definition != null:
			texture = _frame_for_definition(definition)
			var mode_name := _battle.card_display_mode(definition) if _battle != null else "default"
			description = definition.description_for_mode(mode_name)
		frame_textures.append(texture)
		description_texts.append(description)

	var overlay := CardChoiceOverlay.new()
	overlay.name = "CardChoiceLayer"
	overlay.settings = CARD_CHOICE_SETTINGS
	overlay.confirmed.connect(on_confirmed)
	add_child(overlay)
	overlay.open(cards, title_text, frame_textures, description_texts)
	_card_choice_overlay = overlay


## 立即让旧覆盖层失去可见性与输入，再排队释放；新层可以立刻使用同一个名字。
func _close_card_choice() -> void:
	if _card_choice_overlay != null and is_instance_valid(_card_choice_overlay):
		_card_choice_overlay.visible = false
		_card_choice_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_choice_overlay.name = "CardChoiceLayerClosing%d" \
			% _card_choice_overlay.get_instance_id()
		_card_choice_overlay.queue_free()
	_card_choice_overlay = null


func _on_xianshi_choice_confirmed(index: int) -> void:
	if _battle == null:
		_close_card_choice()
		return
	if _card_choice_overlay != null and is_instance_valid(_card_choice_overlay):
		_push_pending_discard_source(_card_choice_overlay.card_definition(index),
			_card_choice_overlay.card_global_rect(index))
	_battle.resolve_xianshi(index)
	_close_card_choice()
	_refresh_battle_hud()


func _on_play_choice_confirmed(index: int) -> void:
	if _battle == null:
		_close_card_choice()
		return
	var resolved := _battle.resolve_play_choice(index)
	_close_card_choice()
	if resolved:
		_refresh_battle_hud()

# ---------- 伤害/格挡/回血数字 ----------

var _combat_number_last_time: Dictionary = {}


func _on_combat_number(kind: String, target: String, index: int, amount: int,
		interval: float, lifetime: float) -> void:
	if _battle == null:
		return
	if target == "player" and kind == "damage":
		_play_player_motion("hit")
	if kind == "heal" and target == "player" and _status_fx != null:
		_status_fx.play_heal()
	var key := "%s:%d" % [target, index]
	var now := Time.get_ticks_msec() / 1000.0
	var gap := interval
	if gap <= 0.0:
		gap = in_game_settings.combat_number_enemy_hit_interval if target == "enemy" else 0.06
	var start := maxf(now, float(_combat_number_last_time.get(key, 0.0)) + gap)
	_combat_number_last_time[key] = start
	await get_tree().create_timer(maxf(start - now, 0.0)).timeout
	if not is_instance_valid(self):
		return
	_spawn_combat_number(kind, target, index, amount, lifetime)


## 数字文本格式集中在此，便于后续加颜色/字号/图标。
func _combat_number_text(kind: String, amount: int) -> String:
	match kind:
		"block":
			return "格挡"
		"heal":
			return "+%d" % amount
		_:
			return "-%d" % amount


func _combat_number_color(kind: String) -> Color:
	match kind:
		"block":
			return in_game_settings.combat_number_block_color
		"heal":
			return in_game_settings.combat_number_heal_color
		_:
			return in_game_settings.combat_number_damage_color


func _spawn_combat_number(kind: String, target: String, index: int, amount: int,
		lifetime: float) -> void:
	var anchor := _player if target == "player" else _enemies.get_child(index) if index >= 0 \
		and index < _enemies.get_child_count() else null
	if anchor == null:
		return
	var world_center: Vector2 = anchor.get_global_rect().get_center()
	var local_center: Vector2 = get_global_transform().affine_inverse() * world_center
	var label := Label.new()
	label.text = _combat_number_text(kind, amount)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", in_game_settings.combat_number_font_size)
	label.add_theme_color_override("font_color", _combat_number_color(kind))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	label.size = Vector2(180, 42)
	label.pivot_offset = label.size * 0.5
	# 同一次承伤会先后弹「格挡」和「伤害」两个数字：格挡固定上移一段，避免叠在一起。
	var vertical_offset := in_game_settings.combat_number_block_vertical_offset \
		if kind == "block" else 0.0
	label.position = local_center - Vector2(label.size.x * 0.5, 40.0 - vertical_offset)
	label.z_index = 50
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)

	var life := lifetime if lifetime > 0.0 else in_game_settings.combat_number_default_lifetime
	var rise := in_game_settings.combat_number_rise_distance
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - rise, life)
	tween.tween_property(label, "modulate:a", 0.0, life).set_delay(life * 0.45)
	tween.chain().tween_callback(label.queue_free)


## 小怪受击表现：闪白 / 震动 / 后仰 / 压缩。
##
## **只在小怪关触发**（阶段 1、2）；精英关（阶段 3）与领主关（阶段 5）不触发，
## 这是需求里明确的本阶段范围。判定放在这里而不是敌人身上，是因为「精英还是小怪」
## 是关卡阶段的信息，不是敌人自己的属性。
func _hit_feedback_enabled() -> bool:
	var session := get_node_or_null("/root/RunSession") as GameSession
	if session == null:
		return false
	return session.current_stage_number() <= 2


func _play_enemy_hit_feedback(index: int, tier: String) -> void:
	if not _hit_feedback_enabled():
		return
	if index < 0 or index >= _enemies.get_child_count():
		return
	var enemy := _enemies.get_child(index) as Control
	var feedback := enemy.get_node_or_null("HitFeedback") as EnemyHitFeedback
	if feedback == null:
		return
	# 后仰方向：敌人在玩家右侧就朝右（远离玩家）倒，反之朝左。
	var recoil_sign := 1.0
	if _player != null:
		var enemy_x := enemy.get_global_rect().get_center().x
		var player_x := _player.get_global_rect().get_center().x
		recoil_sign = 1.0 if enemy_x >= player_x else -1.0
	var behavior: EnemyBehavior = null
	if index < _enemy_states.size():
		behavior = _enemy_states[index].behavior
	feedback.play_hit(tier, recoil_sign, behavior)


## 受击反馈 + 灵炁特效的统一入口：每次 `_damage_enemy()` 结算只进来一次。
## 门控只在小怪关（阶段 1、2）；精英与领主保持原表现。
func _on_enemy_hit_visual(index: int, amount: int, absorbed: int, health_loss: int,
		hit_index: int, hit_total: int) -> void:
	# 命中音效独立于受击演出：小怪关的演出门控不会把声音一起关掉。
	_play_sfx("attack_hit")
	if _shield_fx != null:
		_shield_fx.hit_enemy(index, _shield_hit_strength(absorbed, health_loss))
	if not _hit_feedback_enabled():
		return
	if index < 0 or index >= _enemies.get_child_count():
		return
	var tier := _hit_visual_tier(amount, health_loss, absorbed, hit_total)
	_play_enemy_hit_feedback(index, tier)
	_play_enemy_hit_fx(index, tier, hit_index, hit_total)


## 敌人攻击命中玩家：护盾完全吸收也算命中，每段播一次命中音。
func _on_player_hit_visual(_index: int, _amount: int, absorbed: int, health_loss: int,
		_hit_index: int, _hit_total: int) -> void:
	_play_sfx("attack_hit")
	if _shield_fx != null:
		_shield_fx.hit_player(_shield_hit_strength(absorbed, health_loss))


## 护盾受击强度：按这次命中实际吸掉 / 打掉的血量给 0.6~1.6 档。
func _shield_hit_strength(absorbed: int, health_loss: int) -> float:
	var weight := absorbed if absorbed > 0 else health_loss
	return clampf(0.6 + float(weight) / 40.0, 0.6, 1.6)


## 玩家实际获得护盾时播放护盾音；`amount` 由 Battle 的同一信号传入。
func _on_player_shield_gained(amount: int) -> void:
	if amount > 0:
		_play_sfx("gain_shield")
		if _shield_fx != null:
			_shield_fx.sync()


## 攻击分级（顺序固定，见需求文档）：完全被护盾吸收 → 护盾档；
## 多段 → 连击档；单段原始伤害 ≥ 阈值 → 重击档；其余 → 普通档。
func _hit_visual_tier(amount: int, health_loss: int, absorbed: int, hit_total: int) -> String:
	if health_loss <= 0 and absorbed > 0:
		return "block"
	if hit_total > 1:
		return "combo"
	if amount >= in_game_settings.enemy_hit_heavy_damage_threshold:
		return "heavy"
	return "normal"


func _hit_fx_settings_or_load() -> EnemyHitFxSettings:
	if _hit_fx_settings == null:
		_hit_fx_settings = load(HIT_FX_SETTINGS_PATH) as EnemyHitFxSettings
		if _hit_fx_settings == null:
			push_warning("受击灵炁特效配置缺失：%s" % HIT_FX_SETTINGS_PATH)
	return _hit_fx_settings


## 命中点：优先取敌人可见矩形「朝向玩家一侧、约 45% 高度」的位置，
## 并加小幅随机抖动；接口保留真实命中坐标/方向参数，便于以后接弹道。
func _hit_fx_point(enemy: Control, hit_index: int, hit_total: int) -> Vector2:
	var settings := _hit_fx_settings
	var rect := enemy.get_global_rect()
	var toward := 1.0
	if _player != null:
		toward = signf(_player.get_global_rect().get_center().x - rect.get_center().x)
	var global_point := Vector2(
		rect.get_center().x + toward * rect.size.x * settings.point_side_ratio,
		rect.position.y + rect.size.y * settings.point_height_ratio)
	var jitter := settings.point_jitter
	if hit_total > 1:
		jitter *= 0.6
	global_point.x += randf_range(-jitter, jitter)
	global_point.y += randf_range(-jitter, jitter) * 0.6
	global_point.y -= minf(float(hit_index - 1), 3.0) * 4.0
	return _hit_fx_front.get_global_transform().affine_inverse() * global_point


func _play_enemy_hit_fx(index: int, tier: String, hit_index: int, hit_total: int) -> void:
	var settings := _hit_fx_settings_or_load()
	if settings == null or not settings.enabled:
		return
	if _hit_fx_back == null or _hit_fx_front == null:
		return
	var enemy := _enemies.get_child(index) as Control
	if enemy == null:
		return
	var controller := _hit_fx.get(index) as EnemyHitFx
	if controller == null or not is_instance_valid(controller):
		controller = EnemyHitFx.new()
		controller.name = "HitFx%d" % index
		add_child(controller)
		controller.configure(settings, _hit_fx_back, _hit_fx_front)
		_hit_fx[index] = controller
		_hit_fx_all.append(controller)
	var point := _hit_fx_point(enemy, hit_index, hit_total)
	var direction := Vector2(-1.0, -0.35)
	if _player != null:
		direction = point - _hit_fx_front.get_global_transform().affine_inverse() \
			* _player.get_global_rect().get_center()
		direction.y -= absf(direction.y) * 0.6
		direction = direction.normalized()
	controller.play(point, direction, settings.tier(tier))


## 敌人死亡：停新组，已发射的粒子自然播完。
func _retire_hit_fx(index: int) -> void:
	var controller := _hit_fx.get(index) as EnemyHitFx
	if controller != null and is_instance_valid(controller):
		controller.mark_dying()
	_hit_fx.erase(index)


## 立即清空全部特效（重建敌人 / 退出战斗）。
## 除了映射里的控制器，还要处理「敌人已死亡、正在收尾」的那些（它们已不在映射里）。
func _dispose_hit_fx() -> void:
	for controller in _hit_fx_all:
		if controller != null and is_instance_valid(controller):
			controller.clear()
			controller.queue_free()
	_hit_fx_all.clear()
	_hit_fx.clear()


# ---------------------------------------------------------------- 新手教程
#
# 山经第 0 关 = 新手教程关（见 12_levels.md、tutorial_settings.gd）：
# 1. 提示锚定**现有 HUD**，由 `TutorialOverlay` 挖空高亮 + 气泡说明；
# 2. 前几阶段**去掉随机性、固定牌序**（`Battle.force_ordered_draw` + 固定种子）；
# 3. 教程内死亡**清空污染并复活**，超过次数才真正败北（`Battle.defeat_interceptor`）。

## 教程配置路径（Autoload 之外的纯数据，按需加载）。
const TUTORIAL_SETTINGS_PATH := "res://data/tutorial_settings.tres"

var _tutorial: TutorialSettings
var _tutorial_overlay: TutorialOverlay
var _tutorial_popup: TutorialPopup
## 本局是否处在**教程模式**（由 `GameSession.tutorial_mode` 决定，整关有效）。
var _tutorial_active: bool = false
## 已经播过提示的小关号：同一个小关不重复播（关卡介绍按阶段分发）。
var _tutorial_shown_stages: Dictionary = {}
## 当前这段提示播完后要执行的动作（奇遇：提示关掉再弹弹窗）。
var _tutorial_after: Callable
var _tutorial_steps: Array[TutorialStep] = []
var _tutorial_step_index: int = 0
## 玩家已经做过的动作（`TutorialStep.Condition` 为键）：用于「已完成就跳过等待」。
var _tutorial_conditions_met: Dictionary = {}
## 教程内的死亡次数：前 `revive_limit` 次复活，之后不再复活。
var _tutorial_deaths: int = 0


## 建教程用的两个覆盖层（提示气泡 / 死亡嘲讽）。不进教程模式时**不创建任何节点**。
func _setup_tutorial() -> void:
	_tutorial = load(TUTORIAL_SETTINGS_PATH) as TutorialSettings
	if _tutorial == null:
		return
	var session := get_node_or_null("/root/RunSession") as GameSession
	_tutorial_active = session != null and session.tutorial_mode
	if not _tutorial_active:
		# 打出原因，省得以后「教程怎么没出现」再排查一遍：第 0 关只看「有没有看过」这个标记。
		var at_tutorial_level := session != null and session.selected_level != null \
			and session.selected_level.level_number == _tutorial.tutorial_level_number
		if at_tutorial_level:
			print("[教程] 第 %d 关已标记「看过」——本次按普通关卡运行（设置 → 其他 可重置）。"
				% _tutorial.tutorial_level_number)
		return
	print("[教程] 第 %d 关 + 未看过 → 进入教程模式。" % _tutorial.tutorial_level_number)
	_tutorial_overlay = TutorialOverlay.new()
	add_child(_tutorial_overlay)
	_tutorial_overlay.advance_requested.connect(_on_tutorial_advance)
	_tutorial_popup = TutorialPopup.new()
	add_child(_tutorial_popup)


## 开战**之前**应用教程规则：要不要固定牌序、钉不钉随机种子、挂不挂复活拦截。
## 非教程关卡会明确复位成「随机抽牌 + 没有复活」，正式战斗行为不变。
func _apply_tutorial_battle_rules(session: GameSession) -> void:
	if _battle == null:
		return
	_battle.force_ordered_draw = false
	_battle.defeat_interceptor = Callable()
	if not _tutorial_active or _tutorial == null or session == null:
		return
	if _tutorial.is_ordered_draw_stage(session.current_stage_number()):
		# 有序抽牌：牌序 = 教程卡组的 entries 顺序，每次都一样。
		_battle.force_ordered_draw = true
		# 顺带把抛硬币、随机打击目标、随机清负面也钉死：教程演示不该每次都不一样。
		seed(_tutorial.random_seed)
	_battle.defeat_interceptor = _on_tutorial_defeat


## 播放**某个小关**的提示：关卡介绍按阶段分发（1 总览/意图/污染/复活，3 精英，4 奇遇，5 首领），
## 第 1 小关再追加本角色的专属步骤（讲清「这个角色怎么玩」）。
## 同一个小关只播一次；播完可选地执行 `after`（奇遇要等提示关掉再弹弹窗）。
func _play_tutorial_stage(stage_number: int, after: Callable = Callable()) -> void:
	if not _tutorial_active or _tutorial == null or _tutorial_overlay == null:
		return
	if _tutorial_shown_stages.has(stage_number):
		return
	_tutorial_shown_stages[stage_number] = true
	_tutorial_steps.clear()
	for step in _tutorial.steps_for_stage(stage_number):
		_tutorial_steps.append(step)
	if stage_number == 1 and _current_role != null:
		for step in _tutorial.steps_for_role(_current_role.role_id):
			_tutorial_steps.append(step)
	_tutorial_step_index = 0
	_tutorial_after = after
	if _tutorial_steps.is_empty():
		_finish_tutorial_hints()
		return
	_show_tutorial_step()


## 收起当前小关的提示并把队列清空（换阶段/战斗结束时用，免得旧提示卡在下一场）。
func _tutorial_cancel_stage() -> void:
	_tutorial_steps.clear()
	_tutorial_step_index = 0
	_tutorial_after = Callable()
	if _tutorial_overlay != null:
		_tutorial_overlay.hide_overlay()


func _current_tutorial_step() -> TutorialStep:
	if _tutorial_step_index < 0 or _tutorial_step_index >= _tutorial_steps.size():
		return null
	return _tutorial_steps[_tutorial_step_index]


func _show_tutorial_step() -> void:
	var step := _current_tutorial_step()
	if step == null or _tutorial_overlay == null:
		_finish_tutorial_hints()
		return
	var holes := _tutorial_anchor_rects(step.anchor)
	var manual := step.advance_mode == TutorialStep.AdvanceMode.MANUAL
	_tutorial_overlay.show_step(step.title, step.text, holes, manual,
		_tutorial_step_index + 1, _tutorial_steps.size())
	if not manual and bool(_tutorial_conditions_met.get(step.condition, false)):
		_tutorial_overlay.set_can_advance(true)


## 气泡上的「下一步」（以及等动作步骤里被放出来的「继续」）。
func _on_tutorial_advance() -> void:
	if not _tutorial_active:
		return
	_tutorial_step_index += 1
	if _tutorial_step_index >= _tutorial_steps.size():
		_finish_tutorial_hints()
	else:
		_show_tutorial_step()


## 玩家做出了某个动作：若当前步骤正等它，就放出「继续」。
func _mark_tutorial_condition(condition: int) -> void:
	if not _tutorial_active:
		return
	if bool(_tutorial_conditions_met.get(condition, false)):
		return
	_tutorial_conditions_met[condition] = true
	var step := _current_tutorial_step()
	if step != null and step.advance_mode == TutorialStep.AdvanceMode.CONDITION \
			and step.condition == condition and _tutorial_overlay != null:
		_tutorial_overlay.set_can_advance(true)


## 这一段提示播完了（或玩家中途放弃）：收起气泡、记下「教程已看过」，再执行排队的 `after`。
func _finish_tutorial_hints() -> void:
	if _tutorial_overlay != null:
		_tutorial_overlay.hide_overlay()
	_tutorial_steps.clear()
	_tutorial_step_index = 0
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and saves.has_method("mark_tutorial_seen"):
		saves.mark_tutorial_seen()
	var after := _tutorial_after
	_tutorial_after = Callable()
	if after.is_valid():
		after.call()


## 死亡拦截：前 `revive_limit` 次清空污染复活并弹一句嘲讽，第 N+1 次放任败北。
func _on_tutorial_defeat() -> bool:
	if not _tutorial_active or _tutorial == null or _battle == null:
		return false
	_tutorial_deaths += 1
	if not _tutorial.can_revive(_tutorial_deaths):
		# 教程的最后一次死亡：提示收掉、标记看过，然后走正常败北流程。
		_finish_tutorial_hints()
		return false
	_battle.revive_player(_tutorial.revive_pollution)
	_show_tutorial_popup(_tutorial.death_taunt(_tutorial_deaths))
	return true


func _show_tutorial_popup(text: String) -> void:
	if _tutorial_popup == null or text.is_empty():
		return
	_tutorial_popup.open(text)


## 锚点字段 → 一组屏幕矩形：支持用 `|` 写多个锚点（如 `energy|progress`），
## 让一条提示能同时框住「讲的那几块」。解析不出矩形的锚点会被丢掉。
func _tutorial_anchor_rects(anchor_field: String) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if anchor_field.is_empty():
		return rects
	for anchor_id in anchor_field.split("|", false):
		var rect := _tutorial_anchor_rect(anchor_id.strip_edges())
		if rect.has_area():
			rects.append(rect)
	return rects


## 单个锚点名 → 现有控件的屏幕矩形（设计分辨率坐标）。
## 名字表见 05_ui_hud/index.md 的「锚点表」；找不到或不可见时返回空矩形。
func _tutorial_anchor_rect(anchor_id: String) -> Rect2:
	var node: Control = null
	match anchor_id:
		"pollution":
			node = _badge
		"pollution_value":
			# 数字标签只在悬停时显示；不显示时退回到整块徽章，别让框消失。
			node = _badge_value if _badge_value != null \
				and _badge_value.is_visible_in_tree() else _badge
		"progress":
			node = _progress_label if _progress_label != null \
				and _progress_label.is_visible_in_tree() else _hud_groups.get("HUDTopLeft") as Control
		"piles":
			return _group_content_rect(_hud_groups.get("CardPiles") as Control)
		"draw_pile":
			node = _hud_buttons.get("DrawPile") as Control
		"discard_pile":
			node = _hud_buttons.get("DiscardPile") as Control
		"exhaust_pile":
			node = _hud_buttons.get("ExhaustPile") as Control
		"hand":
			return _hand_cards_rect()
		"hand_card":
			node = _first_hand_card_view()
		"energy":
			node = _hud_buttons.get(ENERGY_SLOT_ID) as Control
		"secondary_energy":
			node = _hud_buttons.get(SECONDARY_ENERGY_SLOT_ID) as Control
		"extracted":
			return _extracted_energy_rect()
		"ultimate":
			node = _hud_buttons.get(ULTIMATE_SLOT_ID) as Control
		"end_turn":
			node = _hud_buttons.get(END_TURN_SLOT_ID) as Control
		"enemy":
			return _group_content_rect(_enemies)
		"enemy_intent":
			node = _first_enemy_intent_view()
		_:
			node = null
	if node == null or not node.is_visible_in_tree():
		return Rect2()
	return _control_screen_rect(node)


## 控件在屏幕上的**视觉**矩形：按变换取两个角再归一。
## 直接用 `global_position + size` 会漏掉 `scale`（手牌卡是 0.8 倍缩放）——框会比卡大一圈。
func _control_screen_rect(node: Control) -> Rect2:
	var xform := node.get_global_transform_with_canvas()
	var rect := Rect2(xform * Vector2.ZERO, Vector2.ZERO)
	rect = rect.expand(xform * node.size)
	return rect


## 分组容器（`HUD/CardPiles`、`HUD/HandArea`、`Battlefield/Enemies` 等）本身铺满整屏，
## 直接框它等于框住整个屏幕。这里取**可见子节点的并集**当它的实际范围。
func _group_content_rect(group: Control) -> Rect2:
	if group == null or not group.is_visible_in_tree():
		return Rect2()
	var rect := Rect2()
	for child in group.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			var item := _control_screen_rect(child)
			if item.has_area():
				rect = item if not rect.has_area() else rect.merge(item)
	return rect


## `HUD/HandArea` 分组里还挂着能量圆、秘技、回合结束这些控件，直接取并集会把它们全框进来。
## 这里只取**手牌本身**（节点名 `HandCard*`，没开打时是占位槽 `Slot*`）。
func _hand_cards_rect() -> Rect2:
	var hand := _hud_groups.get("HandArea") as Control
	if hand == null:
		return Rect2()
	var rect := Rect2()
	for child in hand.get_children():
		if not (child is Control) or not (child as Control).is_visible_in_tree():
			continue
		var child_name := String(child.name)
		if not (child_name.begins_with("HandCard") or child_name.begins_with("Slot")):
			continue
		var item := _control_screen_rect(child)
		if item.has_area():
			rect = item if not rect.has_area() else rect.merge(item)
	return rect


## 手牌区里的第一张卡（卡节点名以 `HandCard` 开头）；没有牌时退回到整个手牌区。
func _first_hand_card_view() -> Control:
	var hand := _hud_groups.get("HandArea") as Control
	if hand == null:
		return null
	for child in hand.get_children():
		if child is Control and String(child.name).begins_with("HandCard") \
				and (child as Control).is_visible_in_tree():
			return child
	return hand


## 第一个敌人的意图图标（没有敌人 / 没显示意图时返回 null → 不挖洞）。
func _first_enemy_intent_view() -> Control:
	if _enemies == null:
		return null
	for child in _enemies.get_children():
		var intent := child.get_node_or_null("Intent") as Control
		if intent != null and intent.is_visible_in_tree():
			return intent
	return null


## 场上浮着的炁图标的包围矩形；一个都没有时返回空矩形。
func _extracted_energy_rect() -> Rect2:
	var rect := Rect2()
	for view in _extracted_energy_views:
		if view == null or not view.is_visible_in_tree():
			continue
		var item := _control_screen_rect(view)
		rect = item if not rect.has_area() else rect.merge(item)
	return rect
