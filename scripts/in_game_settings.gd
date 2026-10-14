extends Resource
class_name InGameSettings

## 局内界面：阶段背景、角色区域与敌人区域的位置与贴图。
## 仅供项目配置/Inspector 调整，不提供游戏内玩家设置。
##
## 坐标口径与其他界面一致：**设计分辨率 1920×1080 的左上角为原点**（见 05_ui_hud.md），
## 位置一律指节点的左上角。全部数值都在这里，脚本里不写死。
##
## **当前只搭布局骨架**：回合的阶段循环（见 01_core_loop.md）与出牌尚未实现。

@export_group("背景")
## 阶段背景。每个关卡阶段都有自己的背景（见 12_levels.md、11_assets.md）。
## 现在固定用第 0 关第 1 阶段那一张：**「地图界面选中的关卡」还没有在界面之间传递**，
## 等关卡与阶段能传进局内后，改为按当前关卡/阶段取图（7 关 × 5 阶段共 35 张）。
@export var background_texture: Texture2D

@export_group("角色（屏幕左侧）")
## 角色在局内的贴图。**这是暂定值**：角色的正式局内形象由该角色的
## `RoleDefinition.ingame_texture` 决定（见 14_roles.md），
## 等「角色选择界面的结果」传进局内后，改用 `show_role()` 按所选角色取图。
@export var character_texture: Texture2D
## 角色贴图区域左上角坐标。
@export var character_position: Vector2 = Vector2(120, 220)
## 角色贴图区域尺寸。贴图按比例居中缩放，换任何画布的立绘都不会被拉变形。
@export var character_size: Vector2 = Vector2(400, 600)

@export_group("敌人（屏幕右侧）")
## 敌人贴图。**敌人尚未制作**（见 10_enemy.md），留空表示右侧暂时空着。
@export var enemy_texture: Texture2D
## 敌人贴图区域左上角坐标。与角色区域关于屏幕竖直中线对称。
@export var enemy_position: Vector2 = Vector2(1400, 220)
## 敌人贴图区域尺寸。
@export var enemy_size: Vector2 = Vector2(400, 600)
