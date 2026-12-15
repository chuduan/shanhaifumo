extends SceneTree

## ESC 菜单冒烟测试：配置结构、autoload 注册、遮罩与面板落位，以及**按 Esc 开关菜单**。
## 运行：godot --headless --script res://tests/esc_menu_smoke.gd

const ESC_MENU_SCENE := "res://scenes/EscMenu.tscn"
const ESC_MENU_SETTINGS := "res://data/esc_menu_settings.tres"
const MENU_SETTINGS := "res://data/menu_settings.tres"
const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"
const BUTTON_ASSET_DIR := "res://assets/textures/mainmenu/"
const VIEWPORT := Vector2(1920, 1080)


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(ESC_MENU_SETTINGS) as EscMenuSettings
	assert(settings != null)

	# ---- 面板是**九宫格**贴图，且**不占满整屏** ----
	assert(settings.panel_texture != null, "菜单面板缺少贴图")
	assert(settings.panel_size.x < VIEWPORT.x and settings.panel_size.y < VIEWPORT.y,
		"菜单不应占满整个屏幕")
	# 九宫格边距必须比面板本身小，否则中间区没有可拉伸的余地
	assert(settings.panel_patch_margin > 0, "九宫格边距应大于 0")
	assert(settings.panel_patch_margin * 2 < settings.panel_size.y,
		"九宫格边距应小于面板高度的一半")
	# 实际按钮 = 配置按钮 + 「山海录」「设置」两个插入项，面板要放得下它们
	var menu_button_count := settings.buttons.size() + 2
	var column_height := menu_button_count * settings.button_size.y \
		+ (menu_button_count - 1) * settings.button_separation
	var required_panel_height := column_height + settings.panel_content_padding * 2.0
	assert(required_panel_height <= VIEWPORT.y * settings.panel_max_height_ratio,
		"按钮列连同上下的留白应放得进屏幕高度上限")

	# ---- 遮罩：半透明，能把当前场景压暗 ----
	assert(settings.dim_color.a > 0.0 and settings.dim_color.a < 1.0, "遮罩应是半透明")

	var menu_settings := load(MENU_SETTINGS) as MenuSettings
	assert(menu_settings != null, "应能加载主界面设置（用于核对主界面按钮未被改动）")
	# ---- 按钮：ESC 菜单专用羊皮纸匾额（单贴图 SmartButton；浅底要用深墨字）----
	var esc_button_texture: Texture2D = load(BUTTON_ASSET_DIR + "esc_menu_button.png")
	assert(esc_button_texture != null, "缺少 ESC 菜单按钮贴图 esc_menu_button.png")
	assert(settings.button_texture_normal == esc_button_texture,
		"ESC 菜单按钮应使用自己的羊皮纸按钮贴图")
	assert(settings.button_texture_normal.get_size() == settings.button_size,
		"ESC 按钮贴图画布应与 button_size 一致（实际 %s / %s）" % [
			str(settings.button_texture_normal.get_size()), str(settings.button_size)])
	assert(settings.button_text_color.v < 0.5,
		"羊皮纸按钮底较浅，按钮文字必须是深色（实际 %s）" % str(settings.button_text_color))

	# ---- 三个按钮：返回（继续游戏）/ 返回主菜单 / 退出游戏 ----
	assert(settings.buttons.size() == 3, "菜单目前应有三个按钮")
	var resume := settings.buttons[0]
	var go_main_menu := settings.buttons[1]
	var quit := settings.buttons[2]
	assert(resume.action == MenuButtonDefinition.MenuAction.CLOSE_MENU, "「返回」应是关闭菜单、继续游戏")
	assert(resume.target_scene_path.is_empty(), "「返回」不该有目标场景")
	assert(go_main_menu.action == MenuButtonDefinition.MenuAction.CHANGE_SCENE)
	assert(go_main_menu.target_scene_path == MAIN_MENU_SCENE, "「返回主菜单」应回主界面")
	assert(quit.action == MenuButtonDefinition.MenuAction.QUIT)

	# 枚举序号不能变：既有的 .tres 按**整数**存 action，插在中间会静默改变既有按钮的行为
	assert(MenuButtonDefinition.MenuAction.START_GAME == 1)
	assert(MenuButtonDefinition.MenuAction.QUIT == 2)
	assert(MenuButtonDefinition.MenuAction.CLOSE_MENU == 3)
	assert(MenuButtonDefinition.MenuAction.CHANGE_SCENE == 4)
	# 主界面自己的按钮不受影响（决策 #252：主界面只剩「开始游戏」）
	assert(menu_settings.buttons.size() == 1, "主界面应只剩一个按钮")
	assert(menu_settings.buttons[0].action == MenuButtonDefinition.MenuAction.START_GAME)

	# ---- 注册成 autoload，才可能「任何场景下」都能开 ----
	assert(ProjectSettings.get_setting("autoload/EscMenu") == "*" + ESC_MENU_SCENE,
		"EscMenu 应注册为 autoload")
	var menu := root.get_node_or_null("EscMenu")
	assert(menu != null, "autoload EscMenu 不在场景树里")
	assert(menu is CanvasLayer, "ESC 菜单应是 CanvasLayer，才能盖在所有界面上")

	# ---- 遮罩铺满整屏、面板居中且不占满 ----
	var dim := menu.get_node_or_null("Dim") as ColorRect
	var panel := menu.get_node_or_null("Panel") as NinePatchRect
	assert(dim != null, "缺少压暗层")
	assert(panel != null, "缺少菜单面板（应为 NinePatchRect：放大时边框不拉伸）")
	assert(dim.color == settings.dim_color)
	assert(dim.size == VIEWPORT, "压暗层应铺满整屏")
	assert(dim.mouse_filter == Control.MOUSE_FILTER_STOP, "压暗层要挡住下面的界面，别让点击穿透")
	assert(panel.texture == settings.panel_texture)
	assert(panel.patch_margin_left == settings.panel_patch_margin, "面板应使用配置的九宫格边距")
	assert(panel.patch_margin_top == settings.panel_patch_margin)
	assert(panel.size.x == settings.panel_size.x, "面板宽度应等于配置宽度")
	assert(panel.size.y >= required_panel_height,
		"面板高度应按按钮列长高（5 个按钮曾溢出到面板外）")
	assert(panel.size.y <= VIEWPORT.y * settings.panel_max_height_ratio,
		"面板高度不应超过屏幕高度上限")
	assert(panel.position == ((VIEWPORT - panel.size) / 2.0).floor(), "面板应屏幕居中")

	# ---- 三个按钮的节点 ----
	var button_list := menu.get_node_or_null("Panel/Center/ButtonList") as VBoxContainer
	assert(button_list != null, "缺少按钮列")
	assert(button_list.get_child_count() == 5)
	# 整列按钮必须落在面板内部——「按钮跑到面板外」就是这个缺陷，留作回归点。
	await process_frame
	var column_top := button_list.global_position.y - panel.global_position.y
	assert(column_top >= 0.0, "按钮列顶部不应超出面板")
	assert(column_top + button_list.size.y <= panel.size.y + 0.5, "按钮列底部不应超出面板")
	# 顺序：返回（配置按钮 0）→ 设置（插在之后）→ 其余配置按钮
	var shanhai_lu_button := button_list.get_child(1) as TextureButton
	assert(shanhai_lu_button != null and shanhai_lu_button.name == "ShanhaiLuButton",
		"「山海录」应在「设置」上方")
	var shanhai_lu_label := shanhai_lu_button.get_node_or_null("ButtonLabel") as Label
	assert(shanhai_lu_label != null and shanhai_lu_label.text == "山海录",
		"山海录按钮文字应为「山海录」")
	var settings_button := button_list.get_child(2) as TextureButton
	assert(settings_button != null and settings_button.name == "SettingsButton",
		"「设置」应紧跟「返回」之后")
	assert(settings_button is SmartButton, "设置按钮应是单贴图 SmartButton")
	var settings_label := settings_button.get_node_or_null("ButtonLabel") as Label
	assert(settings_label != null and settings_label.text == "设置", "设置按钮应有文字")
	var definition_index := 0
	for index in button_list.get_child_count():
		if index == 1 or index == 2:
			continue
		var button := button_list.get_child(index) as TextureButton
		assert(button != null)
		assert(button.name == settings.buttons[definition_index].button_id)
		assert(button is SmartButton, "%s 应改成单贴图 SmartButton" % button.name)
		var label := button.get_node_or_null("ButtonLabel") as Label
		assert(label != null, "%s 缺少文字" % button.name)
		assert(label.text == settings.buttons[definition_index].text)
		definition_index += 1

	# ---- 初始关闭；按 Esc 开关；打开时暂停游戏 ----
	assert(not menu.is_open(), "菜单应初始关闭")
	assert(not paused, "初始不该处于暂停")
	# 注意：父节点隐藏时子节点的 visible 属性仍为 true，要问「在树上可见吗」
	assert(not dim.is_visible_in_tree(), "关闭时遮罩不该显示")

	_press_escape()
	await create_timer(0.2).timeout
	assert(menu.is_open(), "按 Esc 应打开菜单")
	assert(paused, "菜单打开时应暂停游戏")
	assert(dim.is_visible_in_tree(), "打开时遮罩应显示")

	_press_escape()
	await create_timer(0.2).timeout
	assert(not menu.is_open(), "再按一次 Esc 应关闭菜单")
	assert(not paused, "关闭菜单后应恢复运行")

	# ---- 「返回」= 继续游戏 ----
	menu.open()
	assert(paused)
	_find_button(menu, "ResumeButton").pressed.emit()
	await process_frame
	assert(not menu.is_open(), "「返回」应关闭菜单")
	assert(not paused, "「返回」应继续游戏（取消暂停）")

	# ---- 「返回主菜单」：先收起菜单再切场景（它是 autoload，不关掉会跟着新场景留着）----
	menu.open()
	assert(paused)
	_find_button(menu, "MainMenuButton").pressed.emit()
	for index in 4:
		await process_frame
	assert(not menu.is_open(), "切场景前应先收起菜单")
	assert(not paused, "切场景前应先取消暂停")
	assert(current_scene != null, "应已切到主界面")
	assert(current_scene.scene_file_path == MAIN_MENU_SCENE,
		"「返回主菜单」应切到主界面，实际 %s" % current_scene.scene_file_path)

	# ---- 已经在主界面时「返回主菜单」隐藏、面板按可见按钮收矮（决策 #252）----
	var main_menu_button := _find_button(menu, "MainMenuButton")
	assert(not menu._should_show(go_main_menu),
		"已在主界面时不该显示「返回主菜单」")
	assert(menu._should_show(resume), "「返回」在主界面仍应显示")
	assert(menu._should_show(quit), "「退出游戏」在主界面仍应显示")
	menu.open()
	await process_frame
	assert(not main_menu_button.visible, "打开菜单时「返回主菜单」应被隐藏")
	var visible_button_count := 0
	for child in button_list.get_children():
		if child.visible:
			visible_button_count += 1
	assert(visible_button_count == 4,
		"主界面上的 ESC 菜单应剩 4 个按钮（实际 %d）" % visible_button_count)
	var required_4: float = menu.button_column_height() + settings.panel_content_padding * 2.0
	var expected_4: float = clampf(required_4, settings.panel_size.y,
		maxf(VIEWPORT.y * settings.panel_max_height_ratio, settings.panel_size.y))
	assert(is_equal_approx(panel.size.y, expected_4),
		"面板高度应按可见按钮重算（实际 %.1f，期望 %.1f）" % [panel.size.y, expected_4])
	menu.close()

	# ---- 暂停状态不是菜单按下的，菜单就不该顺手取消它 ----
	paused = true
	menu.open()
	menu.close()
	assert(paused, "暂停不是菜单造成的，菜单关闭时不该取消它")
	paused = false

	print("Esc menu smoke test passed.")

	# ---- 「退出游戏」：按下后进程应结束；若退出没生效才会走到下面的断言 ----
	_find_button(menu, "QuitGameButton").pressed.emit()
	await create_timer(0.5).timeout
	assert(false, "按下「退出游戏」后进程仍在运行（quit 未生效）")


func _find_button(menu: Node, button_id: String) -> TextureButton:
	var button := menu.get_node_or_null("Panel/Center/ButtonList/" + button_id) as TextureButton
	assert(button != null, "找不到按钮 %s" % button_id)
	return button


## 注入一次真实的 Esc 按键（按下 + 抬起），走的是引擎的输入分发，不直接调处理函数。
func _press_escape() -> void:
	var down := InputEventKey.new()
	down.keycode = KEY_ESCAPE
	down.physical_keycode = KEY_ESCAPE
	down.pressed = true
	Input.parse_input_event(down)

	var up := InputEventKey.new()
	up.keycode = KEY_ESCAPE
	up.physical_keycode = KEY_ESCAPE
	up.pressed = false
	Input.parse_input_event(up)
