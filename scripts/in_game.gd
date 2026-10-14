extends Control

## 局内界面：阶段背景 + 屏幕左侧的出场角色 + 屏幕右侧的敌人区域。
##
## **当前只搭布局骨架**：回合的阶段循环与出牌尚未实现——阶段划分见 01_core_loop.md、
## 时序见 04_combat.md、一关的五个阶段见 12_levels.md。
## 布局与贴图全部来自 data/in_game_settings.tres（见 05_ui_hud.md 的「局内界面约定」）。

@export var in_game_settings: InGameSettings

var _background: TextureRect
var _character: TextureRect
var _enemy: TextureRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if in_game_settings == null:
		push_error("InGame requires an InGameSettings resource.")
		return
	_build_background()
	_character = _create_sprite_area("Character", in_game_settings.character_position,
		in_game_settings.character_size)
	_character.texture = in_game_settings.character_texture
	_enemy = _create_sprite_area("Enemy", in_game_settings.enemy_position,
		in_game_settings.enemy_size)
	_enemy.texture = in_game_settings.enemy_texture


## 显示指定角色的局内形象：取该角色的 `ingame_texture`（见 14_roles.md）。
## 这是**预留的接线口**——「角色选择界面的结果」传入局内后就调用它；
## 角色为 null 或该角色还没有局内贴图时，角色区域留空。
func show_role(role: RoleDefinition) -> void:
	if _character == null:
		return
	_character.texture = role.ingame_texture if role != null else null


func _build_background() -> void:
	_background = TextureRect.new()
	_background.name = "Background"
	_background.texture = in_game_settings.background_texture
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	# 背景是装饰，必须忽略鼠标，否则会吃掉上层控件的点击。
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)


## 角色与敌人都是「保持比例、居中」的区域：以后换成任何画布的立绘都不会被拉变形。
func _create_sprite_area(node_name: String, position: Vector2, size: Vector2) -> TextureRect:
	var area := TextureRect.new()
	area.name = node_name
	area.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	area.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.position = position
	area.size = size
	add_child(area)
	return area
