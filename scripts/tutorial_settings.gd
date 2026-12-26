extends Resource
class_name TutorialSettings

## 新手教程关（山经第 0 关）的全部可调配置：提示内容、固定牌序范围、复活次数与嘲讽文案。
##
## 数据在 `data/tutorial_settings.tres`；运行时由 `in_game.gd` 读取并驱动
## `TutorialOverlay`（提示气泡）与 `Battle.revive_player()`（教程内复活）。
##
## **教程要求**（见 12_levels.md 与 99_decisions）：
## 1. 只在第 0 关、且玩家**第一次**进时启动（`SaveManager.is_tutorial_seen()`）；
## 2. 前几阶段**去掉随机性、固定牌序**（`ordered_draw_stages`）；
## 3. 教程内死亡可复活，超过次数后不再复活（`revive_limit` + `death_taunts`）。

## 教程所在的关卡编号（山经第 0 关 = 青丘密林）。
@export var tutorial_level_number: int = 0

## 需要**有序抽牌**（固定牌序）的阶段编号；其余阶段照常随机抽牌。
## 默认前三个小关：两场普通 + 一场精英。第 4 关是奇遇（不战斗），第 5 关首领恢复随机。
@export var ordered_draw_stages: PackedInt32Array = PackedInt32Array([1, 2, 3])

## 有序阶段里给全局 RNG 用的固定种子：把抛硬币、随机打击目标、随机清负面也钉死，
## 这样同一关重开时整局表现完全一致（教程演示不该每次都不一样）。
@export var random_seed: int = 20260101

## 教程内**可以复活**的次数：前 N 次死亡清空污染并复活，第 N+1 次死亡正式败北。
@export var revive_limit: int = 3

## 每次死亡弹出的嘲讽文案，按第几次死亡依次取用；次数超出时取最后一条。
@export var death_taunts: PackedStringArray = PackedStringArray()

## 复活后保留的污染值（0 = 完全清空，按文档「清空污染值并复活」）。
@export var revive_pollution: int = 0

@export_group("提示层视觉")
## 浅宣纸、深墨、细墨线；朱砂只用于标题与按下反馈，暗金用于高亮。
@export var paper_color := Color(0.93, 0.89, 0.79, 0.98)
@export var ink_color := Color(0.15, 0.12, 0.09, 1.0)
@export var muted_ink_color := Color(0.35, 0.30, 0.23, 1.0)
@export var accent_color := Color(0.48, 0.16, 0.10, 1.0)
@export var border_color := Color(0.27, 0.22, 0.15, 0.82)
@export var dim_color := Color(0.10, 0.08, 0.06, 0.46)
@export var highlight_color := Color(0.43, 0.31, 0.14, 1.0)
@export var highlight_width: float = 2.0
@export var hole_margin: float = 8.0
@export var panel_border_width: int = 1
@export var panel_corner_radius: int = 4
@export var title_font_size: int = 25
@export var body_font_size: int = 28
@export var counter_font_size: int = 20
@export var hint_font_size: int = 20
@export var button_font_size: int = 24
@export var content_margin: int = 24
@export var content_separation: int = 10
@export var bubble_min_width: float = 560.0
@export var bubble_max_width: float = 980.0
@export var bubble_gap: float = 20.0
@export var screen_margin: float = 24.0
@export var button_size := Vector2(160, 52)
@export var next_button_text: String = "下一步"
@export var continue_button_text: String = "继续"
@export var condition_hint_text: String = "完成这个动作后可继续"
@export var condition_done_hint_text: String = "动作已完成，点「下一步」继续。"

@export_subgroup("死亡弹窗")
@export var death_panel_size := Vector2(680, 280)
@export var death_dim_color := Color(0.10, 0.08, 0.06, 0.46)
@export var death_paper_color := Color(0.93, 0.89, 0.79, 0.99)
@export var death_ink_color := Color(0.15, 0.12, 0.09, 1.0)
@export var death_border_color := Color(0.27, 0.22, 0.15, 0.82)
@export var death_accent_color := Color(0.48, 0.16, 0.10, 1.0)
@export var death_panel_border_width: int = 1
@export var death_panel_corner_radius: int = 4
@export var death_content_margin: int = 28
@export var death_content_separation: int = 18
@export var death_text_font_size: int = 32
@export var death_button_size := Vector2(176, 52)

## 四个角色共用的提示，先于角色专属提示播放。
@export var common_steps: Array[TutorialStep] = []

## 角色选择界面上的横幅：说明这一关用默认卡组、不需要配置。
@export var role_select_hint_text: String = ""

## 教程关里卡组编辑按钮被禁用时的提示文字。
@export var deck_edit_disabled_hint_text: String = ""

## 各角色的专属提示与教程卡组。
@export var role_steps: Array[TutorialRoleSteps] = []

## 角色选择界面的新手教程步骤（决策 #306）：按顺序高亮返回 / 切换 / 卡组编辑 / 秘技 / 开始战斗等按钮。
@export var role_select_steps: Array[TutorialStep] = []


## 这一关的阶段是否需要有序抽牌（固定牌序）。
func is_ordered_draw_stage(stage_number: int) -> bool:
	return ordered_draw_stages.has(stage_number)


## 取某个角色的教程分组；配置里没有这个角色时返回 null。
func role_group(role_id: String) -> TutorialRoleSteps:
	for group in role_steps:
		if group != null and group.role_id == role_id:
			return group
	return null


## 某个角色的专属提示；没有配就返回空数组（教程仍会播通用提示）。
func steps_for_role(role_id: String) -> Array[TutorialStep]:
	var group := role_group(role_id)
	var steps: Array[TutorialStep] = []
	if group == null:
		return steps
	for step in group.steps:
		if step != null:
			steps.append(step)
	return steps


## 某个角色的教程专用卡组；没配就用角色自己的默认卡组（调用方回落到 `GameSession` 原逻辑）。
func deck_for_role(role_id: String) -> DeckDefinition:
	var group := role_group(role_id)
	return group.deck if group != null else null


## 某个小关该播哪些**通用**提示：`stage == 0` 的属于「本局首战」，其余只播对应阶段。
## 顺序沿用 `common_steps` 的书写顺序（配置即编排）。
func steps_for_stage(stage_number: int) -> Array[TutorialStep]:
	var steps: Array[TutorialStep] = []
	for step in common_steps:
		if step == null:
			continue
		if step.stage == 0 or step.stage == stage_number:
			steps.append(step)
	return steps


## 第 `death_count` 次死亡该弹的文案（从 1 开始；超出配置长度时取最后一条）。
func death_taunt(death_count: int) -> String:
	if death_taunts.is_empty():
		return ""
	var index := clampi(death_count - 1, 0, death_taunts.size() - 1)
	return death_taunts[index]


## 第 `death_count` 次死亡是否还能复活（教程内前 `revive_limit` 次都算）。
func can_revive(death_count: int) -> bool:
	return death_count >= 1 and death_count <= revive_limit