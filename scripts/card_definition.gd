extends Resource
class_name CardDefinition

## 一张卡牌的**最小定义**。
##
## **目前只定义「身份」**：费用、类型、效果、稀有度与全部数值**都还没定**
## （见 [`09_cards.md`] 的待定），所以这里**不写那些字段**——先写上等于现在就得把数值定下来。
##
## 卡牌资源放 `data/cards/<card_id>.tres`；牌堆只持有这些资源（见 [`CardPiles`]）。
## 牌堆只关心「牌在哪」，不关心出牌效果与费用。

## 卡牌标识，同时用作引用键与资源文件名；蛇形小写（见 08_naming.md）。
@export var card_id: String = ""

## 卡面显示名。
@export var display_name: String = ""

## 卡面文字（效果说明）。**效果本身尚未定**，这里只放给玩家看的描述。
@export var description: String = ""

## 卡面**插画**（见 [`05_ui_hud.md`] 的「卡面约定」）。
## 留空时卡面用占位纯色块（`CardSettings.illustration_placeholder_texture`）。
## 贴图尺寸必须正好等于 `CardSettings.get_illustration_rect()`（画布尺寸 = 显示尺寸）。
@export var illustration_texture: Texture2D


## 用于调试与测试的说明文字：字段还没填全时算占位卡。
func is_placeholder() -> bool:
	return card_id.is_empty() and display_name.is_empty() and description.is_empty() \
		and illustration_texture == null
