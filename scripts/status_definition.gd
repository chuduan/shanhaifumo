extends Resource
class_name StatusDefinition

## **状态词条**：一条状态的权威定义（决策 #161）。
## 玩家与敌人共用同一份词条；运行时各自的数值仍存在 `Battle` / `BattleEnemyState` 字段里，
## 但「叫什么、怎么计量、图标是哪个、简介怎么写」统一看这里。

## 稳定 id（英文小写/下划线）。玩家侧与敌人侧都按它关联。
@export var status_id: String = ""
## 中文显示名（与 `docs/setting/states.md` 一致）。
@export var display_name: String = ""
## 是否可叠加：true = 再次获得同名状态时合并数值；false = 状态栏里保留多条、各显示各的数字。
@export var stackable: bool = true
## 是否为「特殊状态」：特殊状态不参与「玩家/敌人共用」的通用规则，也不吃状态的默认写法。
@export var is_special: bool = false
## 计量方式：层数 / 点数 / 百分比 / 回合 / 标记。
@export var metric: String = "层数"
## 对应的 HUD 状态图标 id（`CombatIndicatorDefinition.indicator_id`）；没有图标时留空。
@export var icon_id: String = ""
## 局内简介（`states.md` 的「简介」原文）。
@export var description: String = ""

## 数值为 0 时使用的简介（例如「冬见夏蛰」在蛰伏时切换文案）；留空表示沿用 description。
@export var description_at_zero: String = ""

## 具体描述（规则原文，玩家不可见）。
@export var description_specific: String = ""
## 局外简介（先写着、暂不应用）。
@export var description_out_battle: String = ""
