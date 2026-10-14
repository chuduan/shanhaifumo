extends Resource
class_name RoleDefinition

## 一名玩家可玩角色的定义。
##
## **角色专属内容全部留空**：海报、剪影、奥义图案与三段文案都还没有制作，
## 这里只定义字段，等角色做好后往 data/role_select_settings.tres 里填即可，不需要改脚本。


## 角色标识，同时用作节点名与后续配置的引用键。用蛇形小写（见 08_naming.md）。
@export var role_id: String = ""

## 角色名（模板描述面板里的「名字」）。
@export var display_name: String = ""

## 污染值**上限**的显示文案（描述面板顶部一行里的数字）。
## 用字符串是为了允许留空；口径见 03_rules.md——污染值满即失败，所以这个数字就是上限。
@export var pollution_max_text: String = ""

## **抽牌数**：抽牌阶段会一直抽牌，直到手牌数量等于这个数（见 01_core_loop.md）。
## 这是**角色属性**，不是全局值；0 表示尚未设置（占位角色都是 0）。
@export var draw_count: int = 0

## 简介（模板描述面板里的「简介」）。
@export var intro_text: String = ""

## 能力（模板描述面板里的「能力:」）。
@export var ability_text: String = ""

## 角色海报，选中该角色时作为整屏背景。留空时用 RoleSelectSettings.poster_fallback_texture 兜底。
@export var poster_texture: Texture2D

## 角色剪影，显示在下方三个方框里。留空时方框内为空。
@export var silhouette_texture: Texture2D

## 奥义按钮上的图案。留空时按钮上没有图案。
@export var ultimate_texture: Texture2D

## 角色在**局内界面**的形象（屏幕左侧那一个，见 05_ui_hud.md）。
## 留空时局内角色区域为空；局内目前仍先用配置里的暂定贴图（见 InGameSettings.character_texture）。
@export var ingame_texture: Texture2D


## 用于调试与测试的说明文字：当前还没有角色内容，所以允许全空。
func is_placeholder() -> bool:
	return display_name.is_empty() and pollution_max_text.is_empty() \
		and draw_count == 0 \
		and intro_text.is_empty() and ability_text.is_empty() \
		and poster_texture == null and silhouette_texture == null \
		and ultimate_texture == null and ingame_texture == null
