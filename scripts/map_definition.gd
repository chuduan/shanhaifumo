extends Resource
class_name MapDefinition

## 地图界面里的一张地图：标识、背景、由哪只鱼进入，以及自己的关卡按钮列表。

## 进入这张地图时点击的那只阴阳鱼。
enum EntryFish {
	DARK,
	LIGHT,
}

## 地图的稳定标识，用作节点名与调试信息。
@export var map_id: String = ""
## 该地图的背景贴图。
@export var background_texture: Texture2D
## 进入这张地图要点击的鱼。
@export var entry_fish: EntryFish = EntryFish.DARK
## 这张地图自己的关卡按钮；增删条目即可增删按钮，不需要改脚本。
@export var level_buttons: Array[LevelButtonDefinition] = []
