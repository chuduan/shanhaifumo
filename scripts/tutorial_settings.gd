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

## 四个角色共用的提示，先于角色专属提示播放。
@export var common_steps: Array[TutorialStep] = []

## 角色选择界面上的横幅：说明这一关用默认卡组、不需要配置。
@export var role_select_hint_text: String = ""

## 教程关里卡组编辑按钮被禁用时的提示文字。
@export var deck_edit_disabled_hint_text: String = ""

## 各角色的专属提示与教程卡组。
@export var role_steps: Array[TutorialRoleSteps] = []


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