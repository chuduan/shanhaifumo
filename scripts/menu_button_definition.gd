extends Resource
class_name MenuButtonDefinition

## 主界面上的一个按钮：稳定标识、文案与点击行为。

## 按钮点击后执行的行为。
## **新成员一律追加在末尾**：枚举值以整数存进 `.tres`，插在中间会改变既有按钮的行为。
enum MenuAction {
	NONE,          ## 什么都不做
	START_GAME,    ## 切到 `target_scene_path`（主界面的「开始」）
	QUIT,          ## 退出应用
	CLOSE_MENU,    ## 关闭 ESC 菜单、继续游戏
	CHANGE_SCENE,  ## 切到 `target_scene_path`（通用跳转，例如菜单里的「返回主菜单」）
}

## 按钮的稳定标识，同时用作场景中的节点名；改名会影响 NodePath 引用。
@export var button_id: String = ""
## 按钮上显示的文字。
@export var text: String = ""
## 点击按钮后执行的行为。
@export var action: MenuAction = MenuAction.NONE
## 仅当 action 为 START_GAME 或 CHANGE_SCENE 时使用：目标场景路径；留空表示暂不跳转。
@export var target_scene_path: String = ""
