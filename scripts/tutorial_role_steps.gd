extends Resource
class_name TutorialRoleSteps

## **一个角色**在新手教程里的专属内容：用哪套卡组、按什么顺序提示。
##
## 通用提示在 `TutorialSettings.common_steps`，四个角色共用；这里只放**角色各不相同**的部分。

## 角色标识，与 `RoleDefinition.role_id` 一致（`yunlan` / `yinian` / `wuji` / `wangyinshaonian`）。
@export var role_id: String = ""

## 教程专用卡组：这张卡组**只**给教程关用，不改角色的生产默认卡组
## （云岚的默认卡组按决策 #95 就是空的，无极靠编辑器的固定预选，见决策 #140）。
## 卡组里**每张 count = 1**，`entries` 的书写顺序**就是固定牌序**（有序抽牌按它取牌）。
@export var deck: DeckDefinition

## 角色专属提示，按从上到下的顺序播放。
@export var steps: Array[TutorialStep] = []