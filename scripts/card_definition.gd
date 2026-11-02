extends Resource
class_name CardDefinition

## 一张卡牌的静态定义与出牌效果。
##
## 卡牌资源放 `data/cards/<card_id>.tres`；牌堆只管理卡牌所在牌堆，
## 效果数据由 `CardEffectDefinition` 提供并在 `Battle` 出牌阶段结算。

## 卡牌标识，同时用作引用键与资源文件名；蛇形小写（见 08_naming.md）。
@export var card_id: String = ""

## 归属角色标识，用于编辑卡组时筛选角色卡池。
@export var role_id: String = ""

## 卡面显示名。
@export var display_name: String = ""

## 卡面文字（效果说明）。
@export var description: String = ""

## 卡面**插画**（见 [`05_ui_hud.md`] 的「卡面约定」）。
## 留空时卡面用占位纯色块（`CardSettings.illustration_placeholder_texture`）。
## 贴图尺寸必须正好等于 `CardSettings.get_illustration_rect()`（画布尺寸 = 显示尺寸）。
@export var illustration_texture: Texture2D

## **效果列表**（见 [`CardEffectDefinition`]）。按数组顺序结算，固定在出牌阶段即时生效。
##
## 效果是**数据**，所以加一张新卡通常只需要配一条 `.tres`，不用写脚本。
## 费用体系尚未实现，所以这里没有 cost 字段。
@export var effects: Array[CardEffectDefinition]


## 这张卡**要不要选目标**（决定出牌后是否进入瞄准）。
##
## 有目标的卡打出后变成准星跟随鼠标，要吸附到合法目标上才能真正释放
## （见 [`05_ui_hud.md`](05_ui_hud.md) 的「手牌与瞄准」）。没有目标的卡点一下就直接结算。
enum Target {
	## 不需要目标：点了就结算。
	NONE,
	## 目标是**敌人**（右侧敌群里的任意一个）。
	ENEMY,
}

## 需要选什么目标。默认不需要。
@export var target: Target = Target.NONE

## 被动卡在卡组中单独保存，不进入战斗牌堆。
@export var is_passive: bool = false


## 用于调试与测试的说明文字：字段还没填全时算占位卡。
func is_placeholder() -> bool:
	return card_id.is_empty() and role_id.is_empty() and display_name.is_empty() \
		and description.is_empty() and illustration_texture == null \
		and effects.is_empty() and not is_passive


## 这张卡是否需要玩家选一个目标。
func needs_target() -> bool:
	return target != Target.NONE
