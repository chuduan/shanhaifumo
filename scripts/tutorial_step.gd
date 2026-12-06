extends Resource
class_name TutorialStep

## 新手教程的**一条提示**：说什么、高亮哪里、怎么往下走。
##
## 提示全部挂在**现有界面**上（不新建教学场景）：`anchor` 是界面上的一个锚点名，
## 由 `in_game.gd` 的 `_tutorial_anchor_rect()` 解析成屏幕矩形，气泡贴在高亮框旁边。
##
## 推进方式（决策 #241）：
## - `MANUAL`：气泡带「下一步」，玩家自己点；
## - `CONDITION`：等玩家**做出对应动作**才自动继续（不打按钮，逼他真的去点）。
##   适用动作由 `condition` 指定，见下方枚举。

## 推进方式。**枚举顺序不能改**：`.tres` 按整数存值，插在中间会静默改变已有步骤的行为。
enum AdvanceMode {
	MANUAL,     ## 玩家点「下一步」才继续
	CONDITION,  ## 等 condition 指定的动作完成
}

## `CONDITION` 模式要等的动作。
## **枚举顺序不能改**：`.tres` 按整数存值；新成员一律追加在末尾。
enum Condition {
	NONE,          ## 不等任何动作（等价于 MANUAL）
	EXTRACT,       ## 提取过一次炁 / 阴阳
	CARD_PLAYED,   ## 成功打出过一张牌
	PASSIVE,       ## 角色的被动第一次生效
	ULTIMATE,      ## 第一次使用秘技
	AIMED,         ## 第一次把一张手牌举起来瞄准（点手牌选中）
}

## 步骤标识，用于「这一步做过了」的去重记录；同一份配置里不要重复。
@export var step_id: String = ""

## 气泡**标题行**：写「角色 · 机制」或「小关 · 主题」，让玩家一眼知道这条在讲什么。
@export var title: String = ""

## 气泡里显示的文字。用文档里的原始措辞，别润色。
@export_multiline var text: String = ""

## 这条提示**在哪个小关播**：
## - `0` = 本局**第一场战斗**（角色专属步骤都用它）；
## - `1`–`5` = 只在对应阶段播（例如精英在 3、奇遇在 4 的弹窗前、首领在 5）。
@export var stage: int = 0

## 高亮锚点：`pollution` / `piles` / `hand` / `energy` / `ultimate` / `end_turn` / `enemy`。
## 留空 = 不挖空高亮，气泡居中显示（用于纯说明性提示）。
@export var anchor: String = ""

@export var advance_mode: AdvanceMode = AdvanceMode.MANUAL

@export var condition: Condition = Condition.NONE