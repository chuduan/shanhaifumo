extends Resource
class_name LevelButtonDefinition

## 地图界面上的一个关卡按钮：编号、位置与点击行为。

## 按钮的稳定标识，同时用作场景中的节点名；改名会影响 NodePath 引用。
@export var button_id: String = ""
## 关卡编号，直接作为按钮上的数字文本显示。
@export var level_number: int = 0
## 关卡名（画在专属贴图上；占位按钮只用作悬浮提示与文档）。
@export var display_name: String = ""
## 所属的山海经分卷名（南山经 / 西山经 …）。纯说明性质，显示在悬浮提示里。
@export var scripture_name: String = ""
## 按钮在视口内的**圆心**坐标，单位：像素，原点为设计分辨率 1920×1080 的左上角。
@export var button_position: Vector2 = Vector2.ZERO
## 专属按钮贴图；留空表示用 `MapSettings.button_texture_*` 的通用占位圆圈。
## 贴图里通常已经画好关卡名，此时把 `hide_number` 置真，别再叠一个数字。
@export var texture_normal: Texture2D
## 专属按钮的显示尺寸；`ZERO` 表示用 `MapSettings.button_size`（占位圆圈）。
@export var button_size: Vector2 = Vector2.ZERO
## 贴图里已经画好关卡名时置真：不生成数字 `Label`（否则会和贴图上的字重叠）。
@export var hide_number: bool = false
## 点击后跳转的目标场景路径；留空表示暂不跳转。
@export var target_scene_path: String = ""
## 已配置阶段的敌人编号；未配置的阶段保持空缺，不推断敌人阵容。
@export var encounters: Array[LevelEncounterDefinition] = []
## 关卡中的非战斗事件阶段。
@export var events: Array[LevelEventDefinition] = []
