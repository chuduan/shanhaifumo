extends SceneTree

## 角色选择界面冒烟测试：配置结构、场景节点、布局、切换角色与秘技按钮的明暗交互。
## 运行：godot --headless --script res://tests/role_select_smoke.gd

const ROLE_SELECT_SCENE := "res://scenes/RoleSelect.tscn"
const FISH_MAP_SCENE := "res://scenes/MapScreen.tscn"
const IN_GAME_SCENE := "res://scenes/InGame.tscn"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load("res://data/role_select_settings.tres") as RoleSelectSettings
	assert(settings != null)

	# ---- 角色列表：前两位是已制作完成的云岚与无极，其余 2 位仍是占位 ----
	assert(settings.roles.size() == 4)
	var yunlan := settings.roles[0]
	assert(yunlan.role_id == "yunlan", "第 1 位应该是云岚（role_id = yunlan）")
	assert(not yunlan.is_placeholder(), "云岚已经制作，不该再被当成占位角色")
	var ultimate_definition_script := load("res://scripts/ultimate_definition.gd") as Script
	assert(ultimate_definition_script != null and ultimate_definition_script.can_instantiate(),
		"项目应提供可实例化的 UltimateDefinition 秘技资源类")
	assert(_has_property(yunlan, "ultimates"),
		"RoleDefinition 应提供秘技资源列表")
	assert(yunlan.has_method("ultimate_for"),
		"RoleDefinition 应提供按 ID 查找秘技的方法")
	# 云岚的文案与三张贴图都必须接上（草案见 docs/setting/roles.md）
	assert(yunlan.display_name == "云岚")
	assert(yunlan.pollution_max_text == "100")
	var yunlan_ultimate := yunlan.ultimate_for("yunlan_ultimate")
	assert(yunlan_ultimate.ultimate_name == "无尽炁海")
	assert(yunlan_ultimate.ultimate_temporary_energy_multiplier == 1)
	# 抽牌数是**角色属性**：云岚 4，占位角色未设置（0）
	assert(yunlan.draw_count == 4, "云岚的抽牌数应是 4")
	assert(yunlan.intro_text == "炁功师｜隐观天骄")
	assert(yunlan.tagline_text == "“炁纳己身，自合天地”")
	assert(yunlan.description_text == "古观的炁道传人，不依仗符箓兵器，唯修自身周天炁机。观天地流转之象，练吐纳归元之法，引外炁入丹田，循经脉周行不息，身即是炉，息即是道，随心引炁攻守，与天地灵息同频共振。")
	assert(not yunlan.ability_text.is_empty())
	assert(yunlan.energy_texture != null, "云岚缺少能量图标")
	assert(yunlan.energy_texture.get_size() == Vector2(1536, 1536),
		"云岚的能量图标应是新图（1536×1536），实际 %s" % yunlan.energy_texture.get_size())
	assert(yunlan.poster_texture != null, "云岚缺少海报")
	assert(yunlan.silhouette_texture != null, "云岚缺少剪影")
	assert(yunlan_ultimate.ultimate_texture != null, "云岚缺少秘技图案")
	assert(yunlan.ingame_texture != null, "云岚缺少局内形象贴图")
	# 卡组数量是**角色属性**（决策 #103）：云岚 10 种非被动卡
	assert(yunlan.required_active_card_count == 10, "云岚的卡组数量应是 10")
	assert(yunlan.max_cards_per_turn == 3, "云岚每回合最多打出 3 张牌（设定：出牌数 3）")
	assert(yunlan.secondary_energy_name.is_empty(), "云岚只有一种能量（炁）")

	# ---- 第 2 位：无极（wuji）----
	var wuji := settings.roles[1]
	assert(wuji.role_id == "wuji", "第 2 位应该是无极（role_id = wuji）")
	assert(not wuji.is_placeholder(), "无极已有设定，不该被当成占位角色")
	assert(wuji.display_name == "无极")
	assert(wuji.pollution_max == 100 and wuji.pollution_max_text == "100")
	assert(wuji.draw_count == 8, "无极的抽牌数应是 8")
	assert(wuji.required_active_card_count == 8, "无极的卡组数量应是 8")
	assert(wuji.energy_name == "阴", "无极的主能量叫「阴」")
	assert(wuji.secondary_energy_name == "阳", "无极的第二种能量叫「阳」")
	assert(wuji.starting_energy == 1 and wuji.secondary_starting_energy == 1,
		"无极开局各有 1 点阴与阳")
	assert(wuji.energy_per_turn == 0 and wuji.secondary_energy_per_turn == 0,
		"无极的能量不随回合回复（靠进度换）")
	assert(wuji.max_cards_per_turn == 3, "无极每回合最多打出 3 张牌")
	assert(wuji.intro_text == "符道师｜符宗天骄")
	assert(wuji.tagline_text == "“八卦分阴阳，五行定符章”")
	assert(wuji.description_text == "身为符宗天骄，他的符道根植八卦、阴阳、五行之理。以阴阳分判炁机消长，八卦推演万象变化，五行流转调和生克，将天地本源道理刻入符纸纹络之间。一纸符箓便是一套小天地法则，可引五行之力、布阴阳卦阵，借卦象之变拘御灵息，是符宗里精通易理符文的传人。")
	assert(wuji.silhouette_texture != null, "无极缺少剪影")
	assert(wuji.ingame_texture != null, "无极缺少局内形象贴图")
	assert(wuji.poster_texture != null, "无极海报应已接入")
	assert(wuji.poster_texture.get_size() == Vector2(1920, 1080),
		"无极海报应为 1920×1080（实际 %s）" % wuji.poster_texture.get_size())
	var wuji_ultimate := wuji.ultimate_for("baguaguidao")
	assert(wuji_ultimate.ultimate_texture != null, "无极秘技图标应已接入")
	assert(wuji_ultimate.ultimate_texture
		== load("res://assets/textures/roles/baguaguidao.png"),
		"八卦归道应使用新接的秘技图标")
	assert(wuji_ultimate.ultimate_name == "八卦归道", "无极的秘技名称应已配置")
	assert(wuji_ultimate.ultimate_effects.size() == 5, "八卦归道应配置五项结算效果")
	assert(wuji_ultimate.unlock_description.contains("所有卦的阴形态与阳形态各使用1次"),
		"无极秘技说明应包含解封条件")
	assert(wuji.energy_texture != null, "无极的能量图案应是整条阴阳鱼（决策 #140）")
	assert(wuji.energy_kind_textures.size() == 2, "无极应有阴 / 阳两条鱼的图标")
	assert(not wuji.card_frame_textures.is_empty(), "无极已有自己的卡牌卡面")
	assert(wuji.deck == null, "无极还没有卡组")

	# 其余 2 个仍是占位：文案与贴图全空
	assert(settings.roles[2].role_id == "wangyinshaonian")
	assert(settings.roles[2].display_name == "荧惑", "第 3 位显示名应为荧惑（决策 #316）")
	assert(settings.roles[2].poster_texture != null
		and settings.roles[2].poster_texture.get_size() == Vector2(1920, 1080),
		"荧惑海报应换成新贴图并放大到 1920×1080")
	assert(settings.roles[2].ability_text == "电量掌控：出牌不限次数，优先消耗回合电量；总电量低于 20 时，主动与持续伤害减半（最低 1）。三套卡组分别绑定电子包浆、断网重连、弹幕护体。",
		"网瘾少年能力文案应与确认稿一致")
	assert(settings.roles[3].role_id == "yinian")
	var yinian := settings.roles[3]
	assert(yinian.poster_texture != null, "一念海报应已接入")
	assert(yinian.poster_texture.get_size() == Vector2(1920, 1080),
		"一念海报应为 1920×1080（实际 %s）" % yinian.poster_texture.get_size())
	assert(yinian.intro_text == "武僧｜禅院天骄")
	assert(yinian.tagline_text == "“一念神魔，斩妄渡生”")
	assert(yinian.description_text == "他于禅院修行，同修佛法与罗刹法门。佛法修慈悲定力，守本心澄明，持禅念以渡迷途；罗刹法承杀伐道果，燃嗔怒之力，斩世间顽妄。佛性安住灵台，罗刹藏于骨血，一念之间，慈悲与凶煞共生，他不执单一善恶，以佛心驾驭罗刹之力，诛恶而存善，在两种相悖的修行里寻自己的禅道。")
	for index in range(2, settings.roles.size()):
		var role := settings.roles[index]
		assert(not role.is_placeholder(), "角色 %s 应是可玩角色" % role.role_id)
		assert(role.poster_texture != null and role.silhouette_texture != null,
			"角色 %s 应配齐海报与剪影" % role.role_id)

	# ---- 单贴图按钮：返回 / 切换角色 / 卡组编辑 / 开始战斗只配普通态贴图，画布与显示尺寸一致 ----
	var single_groups := {
		"back": [settings.back_texture_normal, settings.back_button_size],
		"prev": [settings.prev_texture_normal, settings.prev_button_size],
		"next": [settings.next_texture_normal, settings.next_button_size],
		"deck_edit": [settings.deck_edit_texture_normal, settings.deck_edit_button_size],
		"start_battle": [settings.start_battle_texture_normal, settings.start_battle_button_size],
	}
	for name in single_groups:
		var entry: Array = single_groups[name]
		var normal: Texture2D = entry[0]
		var button_size: Vector2 = entry[1]
		assert(normal != null, "%s 缺少普通态贴图" % name)
		# 画布尺寸必须与显示尺寸一致，否则会被拉伸变形。
		assert(normal.get_size() == button_size,
			"%s 贴图画布应与按钮尺寸一致（实际 %s，期望 %s）" % [
				name, str(normal.get_size()), str(button_size)])

	# ---- 单态贴图 ----
	assert(settings.description_panel_texture != null)
	assert(settings.description_panel_texture.get_size() == settings.description_panel_size)
	assert(settings.role_slot_frame_texture != null)
	assert(settings.role_slot_frame_texture.get_size() == settings.slot_size)
	assert(settings.pollution_sinan_settings != null, "缺少污染值司南设置")
	var sinan_settings := settings.pollution_sinan_settings
	assert(sinan_settings.disc_texture != null and sinan_settings.handle_texture != null,
		"污染值司南需要圆盘与司南柄两张贴图")
	assert(settings.ultimate_backdrop_texture != null)
	assert(settings.ultimate_backdrop_texture.get_size() == settings.ultimate_button_size)
	assert(settings.poster_fallback_texture != null)


	# ---- 秘技按钮：不用三态，靠明暗变化 ----
	assert(settings.ultimate_color(false, false) == settings.ultimate_normal_modulate)
	assert(settings.ultimate_color(false, true) == settings.ultimate_hover_modulate)
	assert(settings.ultimate_color(true, false) == settings.ultimate_pressed_modulate)
	# 悬停要更亮、按下要更暗，三个值必须互不相同，否则看不出交互。
	assert(settings.ultimate_hover_modulate != settings.ultimate_normal_modulate)
	assert(settings.ultimate_pressed_modulate != settings.ultimate_normal_modulate)
	assert(settings.ultimate_hover_modulate.r > settings.ultimate_normal_modulate.r)
	assert(settings.ultimate_pressed_modulate.r < settings.ultimate_normal_modulate.r)

	# ---- 布局：三态按钮是矩形（拉不变形），秘技与角色方框是正方形（宽高必须相等） ----
	assert(is_equal_approx(settings.ultimate_button_size.x, settings.ultimate_button_size.y))
	# 方框贴图与剪影都是正方形，所以方框也必须等宽高，否则方形会被压成长方形
	assert(is_equal_approx(settings.slot_size.x, settings.slot_size.y),
		"方框应为正方形：role_slot_frame.png 与角色剪影都是正方形画布")

	# 三个方框：数量、同宽高、同一行
	assert(settings.slot_positions.size() == 3)
	for position in settings.slot_positions:
		assert(is_equal_approx(position.y, settings.slot_positions[0].y))
	for index in range(1, settings.slot_positions.size()):
		assert(settings.slot_positions[index].x > settings.slot_positions[index - 1].x)
	assert(settings.slot_unselected_opacity > 0.0 and settings.slot_unselected_opacity < 1.0)

	# ---- 跳转：卡组编辑与开始战斗有目标，秘技按钮可显示配置文案 ----
	assert(settings.back_target_scene_path == FISH_MAP_SCENE)
	assert(settings.deck_edit_target_scene_path == "res://scenes/DeckEditor.tscn")
	assert(settings.start_battle_target_scene_path == IN_GAME_SCENE,
		"开始战斗应进入局内界面")

	# ---- 描述面板顶部一行：名字 → 污染值图标 → 污染值上限 → 秘技按钮 ----
	# 顺序由 x 递增保证；秘技必须**完全落在面板内**（它是面板右上角的一部分）。
	var panel_rect := Rect2(Vector2.ZERO, settings.description_panel_size)
	var ultimate_rect := Rect2(settings.ultimate_button_offset, settings.ultimate_button_size)
	assert(panel_rect.encloses(ultimate_rect), "秘技按钮应完全落在描述面板内")
	assert(settings.name_offset.x < settings.pollution_icon_offset.x)
	assert(settings.pollution_icon_offset.x + settings.pollution_icon_size.x
		< settings.pollution_max_offset.x)
	assert(settings.pollution_max_offset.x < settings.ultimate_button_offset.x)
	# 秘技按钮仍应比污染值图标大（决策 #308 放大污染值图标后，原「明显大于 ×1.4」改为只要求更大）
	assert(settings.ultimate_button_size.x > settings.pollution_icon_size.x)
	# 简介排在秘技按钮下方，不会跑到按钮底下
	assert(settings.intro_offset.y >= settings.ultimate_button_offset.y
		+ settings.ultimate_button_size.y)

	# ---- 卡组编辑 / 开始战斗的新美术自带文字，秘技本来就不带文字：都不再生成 Label ----
	assert(settings.deck_edit_label_text.is_empty(), "卡组编辑文字已烘焙在贴图内，配置应留空")
	assert(settings.start_battle_label_text.is_empty(), "开始战斗文字已烘焙在贴图内，配置应留空")
	assert(settings.ultimate_label_text.is_empty(), "秘技按钮不应带文字")

	# ---- 场景 ----
	var scene := load(ROLE_SELECT_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	assert(screen.name == "RoleSelect")
	root.add_child(screen)
	current_scene = screen
	await process_frame
	await process_frame

	# 设计空间与其他界面一致
	assert(screen.size == Vector2(1920, 1080))

	var background := screen.get_node_or_null("Background") as TextureRect
	var panel := screen.get_node_or_null("DescriptionPanel") as TextureRect
	assert(background != null)
	assert(panel != null)
	assert(panel.texture == settings.description_panel_texture)
	assert(panel.position == settings.description_panel_position)
	assert(panel.size == settings.description_panel_size)

	var back := screen.get_node_or_null("BackButton") as TextureButton
	var prev := screen.get_node_or_null("PrevButton") as TextureButton
	var next := screen.get_node_or_null("NextButton") as TextureButton
	var deck := screen.get_node_or_null("DeckEditButton") as TextureButton
	var start_battle := screen.get_node_or_null("StartBattleButton") as TextureButton
	# 秘技在描述面板内，所以按面板查找
	var ultimate := panel.get_node_or_null("UltimateButton") as TextureButton
	assert(back != null)
	assert(prev != null)
	assert(next != null)
	assert(deck != null)
	assert(start_battle != null)
	assert(ultimate != null)
	var audio := root.get_node_or_null("AudioManager")
	assert(audio != null, "项目应注册 AudioManager 单例")
	assert(audio.button_sfx_id(back) == "menu_button",
		"返回按钮应播默认菜单音（实际 %s）" % audio.button_sfx_id(back))
	assert(audio.button_sfx_id(start_battle) == "start_battle",
		"开始战斗按钮应播 start_battle（实际 %s）" % audio.button_sfx_id(start_battle))
	assert(audio.button_sfx_id(ultimate) == "ultimate_click",
		"角色选择秘技按钮应播 ultimate_click（实际 %s）" % audio.button_sfx_id(ultimate))
	assert(ultimate.tooltip_text.contains(yunlan.ultimate_for("yunlan_ultimate").ultimate_name),
		"秘技按钮提示应包含默认选择的秘技名称")
	var ultimate_chooser := screen.get_node_or_null("UltimateChooserPanel") as Panel
	var ultimate_description := screen.get_node_or_null("UltimateDescriptionPanel") as Panel
	assert(ultimate_chooser != null and ultimate_description != null,
		"角色选择页应创建秘技选择框与悬浮介绍框")
	assert(not ultimate_chooser.visible and not ultimate_description.visible,
		"秘技选择框初始应隐藏")
	var run_session := root.get_node_or_null("RunSession") as GameSession
	assert(run_session != null)
	var alternate_ultimate := UltimateDefinition.new()
	alternate_ultimate.ultimate_id = "role_select_smoke_ultimate"
	alternate_ultimate.ultimate_name = "测试秘技"
	alternate_ultimate.ultimate_texture = load("res://assets/textures/roles/yunlan_energy.png")
	alternate_ultimate.ultimate_description = "测试效果说明。"
	alternate_ultimate.unlock_description = "测试解封方式"
	yunlan.ultimates.append(alternate_ultimate)
	ultimate.pressed.emit()
	await process_frame
	assert(ultimate_chooser.visible, "点击秘技按钮应展开选择框")
	var ultimate_icon_grid := ultimate_chooser.get_node_or_null("IconGrid") as GridContainer
	assert(ultimate_icon_grid != null)
	assert(ultimate_icon_grid.get_child_count() == 3,
		"选择框应显示云岚原生两项秘技与临时追加的测试秘技")
	assert(ultimate_chooser.global_position.x + ultimate_chooser.size.x
		<= ultimate.global_position.x,
		"秘技选择框应从秘技按钮向左展开")
	var alternate_icon := ultimate_icon_grid.get_child(2) as TextureButton
	assert(str(alternate_icon.get_meta("ultimate_id")) == alternate_ultimate.ultimate_id)
	alternate_icon.mouse_entered.emit()
	assert(ultimate_description.visible, "悬浮秘技图标应出现介绍框")
	assert((ultimate_description.get_node("UltimateName") as Label).text
		== alternate_ultimate.ultimate_name)
	assert((ultimate_description.get_node("UltimateEffect") as Label).text
		== alternate_ultimate.ultimate_description)
	assert((ultimate_description.get_node("UnlockCondition") as Label).text
		== "解封条件：测试解封方式")
	assert((ultimate_description.get_theme_stylebox("panel") as StyleBoxFlat)
		.corner_radius_top_left > 0, "秘技介绍框应使用圆角矩形样式")
	alternate_icon.pressed.emit()
	assert(not ultimate_chooser.visible, "选中秘技后应关闭选择框")
	assert(run_session.selected_ultimate_for(yunlan) == alternate_ultimate,
		"选择结果应按角色写入 GameSession")
	assert(ultimate.texture_normal == alternate_ultimate.ultimate_texture,
		"主秘技按钮应更新为已选秘技图标")
	ultimate.pressed.emit()
	await process_frame
	var outside_click := InputEventMouseButton.new()
	outside_click.button_index = MOUSE_BUTTON_LEFT
	outside_click.pressed = true
	outside_click.position = Vector2(960, 540)
	screen.call("_input", outside_click)
	assert(not ultimate_chooser.visible, "点击选择框外应关闭选择框")
	ultimate.pressed.emit()
	await process_frame
	(ultimate_chooser.get_node("IconGrid") as GridContainer).get_child(0).pressed.emit()
	assert(run_session.selected_ultimate_for(yunlan) == yunlan.ultimate_for("yunlan_ultimate"),
		"应能切回角色列表中的另一秘技")
	yunlan.ultimates.erase(alternate_ultimate)
	assert(run_session.select_ultimate(yunlan, "yunlan_ultimate"))
	var no_ultimate_role := RoleDefinition.new()
	no_ultimate_role.role_id = "role_select_no_ultimate"
	no_ultimate_role.display_name = "无秘技测试角色"
	var no_ultimate_index := settings.roles.size()
	settings.roles.append(no_ultimate_role)
	screen.select_role(no_ultimate_index)
	await process_frame
	ultimate.pressed.emit()
	assert(not ultimate_chooser.visible,
		"没有秘技配置的占位角色不应展开空选择框")
	settings.roles.remove_at(no_ultimate_index)
	screen.select_role(0)
	await process_frame

	# 除秘技以外的按钮挂在根上，坐标是画布坐标；秘技挂在面板下，坐标相对面板。
	for pair in [[back, settings.back_button_position, settings.back_button_size],
			[prev, settings.prev_button_position, settings.prev_button_size],
			[next, settings.next_button_position, settings.next_button_size],
			[deck, settings.deck_edit_button_position, settings.deck_edit_button_size],
			[start_battle, settings.start_battle_button_position,
				settings.start_battle_button_size],
			[ultimate, settings.ultimate_button_offset, settings.ultimate_button_size]]:
		var button: TextureButton = pair[0]
		assert(button.position == pair[1], "%s 坐标与配置不符" % button.name)
		assert(button.size == pair[2], "%s 尺寸与配置不符" % button.name)
	assert(ultimate.get_parent() == panel, "秘技按钮应是描述面板的子节点，坐标随面板走")
	# 画布坐标 = 面板原点 + 面板内偏移，确认换算没写反
	assert(panel.position + ultimate.position == settings.description_panel_position
		+ settings.ultimate_button_offset)

	# 返回/切换/卡组编辑/开始战斗改成单贴图 SmartButton；秘技仍是单态贴图（单贴图按钮改造）
	for smart_button in [back, prev, next, deck, start_battle]:
		assert(smart_button is SmartButton,
			"%s 应改成单贴图 SmartButton" % smart_button.name)
		assert(smart_button.texture_hover == null and smart_button.texture_pressed == null,
			"%s 不该再设悬停 / 按下态贴图" % smart_button.name)
	assert(back.texture_normal == settings.back_texture_normal)
	assert(prev.texture_normal == settings.prev_texture_normal)
	assert(next.texture_normal == settings.next_texture_normal)
	assert(deck.texture_normal == settings.deck_edit_texture_normal)
	assert(start_battle.texture_normal == settings.start_battle_texture_normal)
	assert(ultimate.texture_hover == null, "秘技按钮不应有三态贴图")
	assert(ultimate.texture_pressed == null, "秘技按钮不应有三态贴图")
	assert(ultimate.modulate == settings.ultimate_normal_modulate)

	# 秘技按钮的命中区跟随**当前角色**的图案：ClickMask 会把贴图缩放到按钮尺寸再取样，
	# 所以掩码尺寸恒等于按钮尺寸，图案画布与按钮不同也不会错位。
	var ultimate_side := int(settings.ultimate_button_size.x)
	var ultimate_mask := ultimate.texture_click_mask
	assert(ultimate_mask != null, "秘技按钮缺少命中掩码")
	assert(ultimate_mask.get_size().x == ultimate_side and ultimate_mask.get_size().y == ultimate_side,
		"秘技掩码尺寸应等于按钮尺寸，否则命中区会错位")
	# 图案确实用的是云岚自己的贴图，而不是圆形底衬
	assert(ultimate.texture_normal == yunlan_ultimate.ultimate_texture, "秘技按钮应显示当前角色的秘技图案")
	# 云岚的秘技图案是圆形透明边：掩码应接近圆面积 / 正方形面积（π/4 ≈ 0.785），
	# 四角空白处不应响应点击。
	var yunlan_ratio := float(ultimate_mask.get_true_bit_count()) / float(ultimate_side * ultimate_side)
	assert(yunlan_ratio > 0.74 and yunlan_ratio < 0.81,
		"云岚的秘技图案是圆形透明边，掩码应接近圆面积（实测 %.3f）" % yunlan_ratio)

	# 返回 / 切换 / 卡组编辑 / 开始战斗是图标按钮：贴图透明边距**有意**保留为额外的点击余量
	# （它们不与任何控件相邻重叠，放大一点更好点），所以这几类不加掩码。
	for plain in [back, prev, next, deck, start_battle]:
		assert(plain.texture_click_mask == null,
			"%s 是图标按钮，应保留透明边距作点击余量" % plain.name)

	# 卡组编辑 / 开始战斗的文字已烘焙在贴图内，秘技不带文字：都不应再生成叠加 Label
	assert(deck.get_node_or_null("ButtonLabel") == null,
		"卡组编辑的新贴图自带文字，不应再叠加 ButtonLabel")
	assert(start_battle.get_node_or_null("ButtonLabel") == null,
		"开始战斗的新贴图自带文字，不应再叠加 ButtonLabel")
	assert(ultimate.get_node_or_null("ButtonLabel") == null, "秘技按钮不应再有文字")

	# ---- 起始状态：第 0 个角色、左右方框淡化、内容为空 ----
	assert(screen.get_current_index() == 0)
	assert(screen.get_current_role() == settings.roles[0])
	assert(is_equal_approx(screen.get_slot_opacity(0), settings.slot_unselected_opacity))
	assert(is_equal_approx(screen.get_slot_opacity(1), 1.0))
	assert(is_equal_approx(screen.get_slot_opacity(2), settings.slot_unselected_opacity))

	var slots := screen.get_node_or_null("RoleSlots")
	assert(slots != null)
	assert(slots.get_child_count() == 3)
	for index in 3:
		var slot := slots.get_node_or_null("Slot%d" % index) as Control
		assert(slot != null)
		assert(slot.position == settings.slot_positions[index])
		assert(slot.size == settings.slot_size)
		var frame := slot.get_node_or_null("Frame") as TextureRect
		var silhouette := slot.get_node_or_null("Silhouette") as TextureRect
		assert(frame != null and frame.texture == settings.role_slot_frame_texture)
		assert(silhouette != null)
		# 中间方框是当前角色（云岚），要显示它的剪影；右边是「下一个」= 无极，也有剪影；
		# 左边是「上一个」= 占位角色（循环到列表末尾），里面为空。
		if index == 1:
			assert(silhouette.texture == yunlan.silhouette_texture,
				"中间方框应显示云岚的剪影（%s）" % yunlan.role_id)
		elif index == 2:
			assert(silhouette.texture == wuji.silhouette_texture,
				"右侧方框应显示无极的剪影（%s）" % wuji.role_id)
		else:
			assert(silhouette.texture != null, "新角色应有剪影")

	# 描述面板的四段文字都来自当前角色（云岚）
	assert((panel.get_node_or_null("NameLabel") as Label).text == yunlan.display_name)
	assert((panel.get_node_or_null("PollutionMaxLabel") as Label).text == yunlan.pollution_max_text)
	assert((panel.get_node_or_null("IntroLabel") as Label).text == yunlan.intro_text)
	assert((panel.get_node_or_null("AbilityLabel") as Label).text == yunlan.ability_text)
	assert((panel.get_node_or_null("TaglineLabel") as Label).text == yunlan.tagline_text)
	assert((panel.get_node_or_null("DescriptionLabel") as Label).text == yunlan.description_text)
	# 简介与能力是长文本，必须折行，否则会一直排到秘技按钮底下
	for wrapped_name in ["IntroLabel", "AbilityLabel", "TaglineLabel", "DescriptionLabel"]:
		var wrapped := panel.get_node_or_null(wrapped_name) as Label
		assert(wrapped.autowrap_mode != TextServer.AUTOWRAP_OFF,
			"%s 必须折行，以免文字排到秘技按钮底下" % wrapped_name)
		assert(is_equal_approx(wrapped.custom_minimum_size.x,
			settings.description_text_wrap_width))
	# 名字与数字是短文本，不折行
	assert((panel.get_node_or_null("NameLabel") as Label).autowrap_mode == TextServer.AUTOWRAP_OFF)
	# 污染值图标（相当于"生命值"，但满值即失败）
	var pollution_icon := panel.get_node_or_null("PollutionIcon") as SinanCompass
	assert(pollution_icon != null, "描述面板缺少污染值司南")
	assert(pollution_icon.sinan_settings == settings.pollution_sinan_settings)
	assert(pollution_icon.position == settings.pollution_icon_offset)
	assert(pollution_icon.size == settings.pollution_icon_size)
	assert(pollution_icon.is_auto_spinning(), "局外污染值司南应缓慢自转")
	# 当前角色有海报就用它，没有才回落到兜底背景
	assert(background.texture == yunlan.poster_texture, "整屏背景应使用云岚的海报")

	# ---- 切换角色：循环、方框淡化规则不变 ----
	next.pressed.emit()
	await process_frame
	assert(screen.get_current_index() == 1)
	next.pressed.emit()
	await process_frame
	assert(screen.get_current_index() == 2)
	next.pressed.emit()
	await process_frame
	assert(screen.get_current_index() == 3)
	# 末尾再下一个应回绕到第一个
	next.pressed.emit()
	await process_frame
	assert(screen.get_current_index() == 0)
	# 第一个再上一个应回绕到最后一个
	prev.pressed.emit()
	await process_frame
	assert(screen.get_current_index() == 3)
	prev.pressed.emit()
	await process_frame
	assert(screen.get_current_index() == 2)
	# 越过任意下标也要正确回绕：2 的上一个回绕到 3，9 取模后落到 1
	screen.select_role(-1)
	assert(screen.get_current_index() == 3)
	screen.select_role(9)
	assert(screen.get_current_index() == 1)
	for index in 3:
		var expected: float = 1.0 if index == 1 else settings.slot_unselected_opacity
		assert(is_equal_approx(screen.get_slot_opacity(index), expected),
			"切换后第 %d 个方框的淡化规则不对" % index)

	# ---- 所有角色：四段文案按顺序向下排、字号不变、圆角简介框自动扩大到能装下 ----
	for index in settings.roles.size():
		screen.select_role(index)
		await process_frame
		_assert_description_layout(screen, settings)

	# ---- 切到占位角色后，角色专属内容要整体回落，不能残留云岚的东西 ----
	# 第 3 位（下标 2）仍是占位角色
	screen.select_role(2)
	await process_frame
	assert(screen.get_current_index() == 2)
	var third_role: RoleDefinition = screen.get_current_role()
	assert(third_role.role_id == "wangyinshaonian", "第 3 位应是网瘾少年")
	assert((panel.get_node_or_null("NameLabel") as Label).text == third_role.display_name)
	assert((panel.get_node_or_null("PollutionMaxLabel") as Label).text == third_role.pollution_max_text)
	var teen_ability := panel.get_node_or_null("AbilityLabel") as Label
	assert(teen_ability.text == third_role.ability_text, "选人面板应显示网瘾少年的能力文案")
	assert(teen_ability.position.y + teen_ability.get_combined_minimum_size().y <= panel.size.y,
		"网瘾少年的完整能力文案不应溢出描述面板（实际底边 %.1f / 面板 %.1f）" % [
			teen_ability.position.y + teen_ability.get_combined_minimum_size().y, panel.size.y])
	assert(background.texture == third_role.poster_texture, "有海报时应显示角色海报")
	# 掩码也要跟着重建：圆形底衬是「圆画在正方形里」，内切圆占 π/4 ≈ 78.5%
	var fallback_mask := ultimate.texture_click_mask
	assert(fallback_mask.get_size().x == ultimate_side,
		"回落到圆形底衬后掩码也要重建成按钮尺寸")
	var fallback_ratio := float(fallback_mask.get_true_bit_count()) / float(ultimate_side * ultimate_side)
	assert(fallback_ratio > 0.76 and fallback_ratio < 0.81,
		"圆形底衬的掩码应是内切圆（实测占比 %.3f）" % fallback_ratio)

	# ---- 云岚自带默认十张卡（决策 #255）：不编辑也能直接开打 ----
	var session := root.get_node_or_null("RunSession") as GameSession
	assert(session != null)
	session.clear_level()
	screen.select_role(0)
	await process_frame
	assert(screen.get_current_role().role_id == "yunlan")
	assert(session.is_deck_ready(screen.get_current_role()),
		"云岚的默认十张卡应算卡组就绪")
	assert(not start_battle.disabled, "默认卡组完整时「开始战斗」应可点")
	assert(start_battle.modulate == Color.WHITE, "可点的「开始战斗」不该是灰的")

	# 存一份只选了一半的卡组：仍然不可点
	var deck_settings := load("res://data/deck_editor_settings.tres") as DeckEditorSettings
	var partial_deck := DeckDefinition.new()
	partial_deck.deck_id = "yunlan"
	partial_deck.entries = []
	var partial_entry := DeckEntryDefinition.new()
	partial_entry.card = _deck_card(deck_settings, "hand_thunder")
	partial_entry.count = 1
	partial_deck.entries.append(partial_entry)
	partial_deck.passive_card = _deck_card(deck_settings, "qi_body_origin_flow")
	assert(session.save_deck_for_role(screen.get_current_role(), partial_deck))
	screen.select_role(0)
	await process_frame
	assert(start_battle.disabled, "卡组张数不足时仍应灰色不可点")
	assert(not session.is_deck_ready(screen.get_current_role()),
		"编辑过的卡组不完整时不该算就绪")
	assert(start_battle.tooltip_text == settings.deck_incomplete_tooltip_text,
		"灰色按钮要提示先去卡组编辑")
	# 灰按钮还要「看起来是灰的」+ 悬浮时主文字下方出现一行小字（决策 #101）：
	# 三态贴图没有禁用态，不禁用时不自己压暗就会和可点时一样亮。
	assert(start_battle.modulate == settings.start_battle_disabled_modulate,
		"「开始战斗」禁用时应压暗（实际 %s）" % str(start_battle.modulate))
	var start_hint := start_battle.get_node(ButtonHint.HINT_NODE_NAME) as Label
	assert(start_hint != null, "「开始战斗」应挂悬浮提示")
	assert(not start_hint.visible, "没悬浮时不该显示提示")
	assert(start_hint.text == settings.deck_incomplete_hint_text,
		"卡组没编辑完成时提示应说明要选多少张")
	start_battle.mouse_entered.emit()
	assert(start_hint.visible, "悬浮灰按钮应显示小字提示")
	assert(start_hint.position.y > (start_battle.size.y * 0.5),
		"提示应落在按钮主文字下方（实际 y=%.1f）" % start_hint.position.y)
	assert(start_hint.get_global_rect().end.x <= start_battle.get_global_rect().end.x,
		"提示不该溢出按钮右边界")
	start_battle.mouse_exited.emit()
	assert(not start_hint.visible, "移出后提示应消失")

	# 存一份完整的卡组（1 张被动 + 10 种主动）：可以开打
	assert(session.save_deck_for_role(screen.get_current_role(),
		_complete_deck(deck_settings)))
	screen.select_role(0)
	await process_frame
	assert(session.is_deck_ready(screen.get_current_role()),
		"1 张被动卡 + 10 种非被动卡应算编辑完成")
	assert(not start_battle.disabled, "卡组编辑完成后「开始战斗」应可点")
	assert(start_battle.modulate == Color.WHITE, "可点的「开始战斗」不该还是灰的")
	assert(not (start_battle.get_node(ButtonHint.HINT_NODE_NAME) as Label).visible,
		"可点时不该显示提示小字")

	# ---- 卡组数量**按角色**（决策 #103）：同一个 10 种非被动卡的卡组，
	# 云岚算编辑完成、无极（要求 8 种）不算；8 种的卡组则反过来 ----
	assert(session.required_active_card_count(yunlan) == 10)
	assert(session.required_active_card_count(wuji) == 8,
		"无极的卡组数量应是 8 种非被动卡")
	var eight_deck := _complete_deck(deck_settings, 8)
	assert(session.save_deck_for_role(wuji, eight_deck))
	assert(session.is_deck_ready(wuji), "8 种非被动卡应满足无极的要求")
	assert(session.save_deck_for_role(yunlan, _complete_deck(deck_settings, 10)))
	assert(session.is_deck_ready(yunlan))
	# 同一套 10 种卡组塞给无极就不达标（它要 8 种）
	assert(session.save_deck_for_role(wuji, _complete_deck(deck_settings, 10)))
	assert(not session.is_deck_ready(wuji), "10 种不符合无极的 8 种要求")

	# ---- 一念：确认路线被动卡后才开放秘技选择，且只显示对应路线 ----
	session.clear_level()
	var yinian_index := -1
	for index in settings.roles.size():
		if settings.roles[index] == yinian:
			yinian_index = index
	assert(yinian_index >= 0)
	screen.select_role(yinian_index)
	await process_frame
	assert(ultimate.disabled, "一念未确认被动卡时秘技按钮应禁用")
	assert(ultimate.modulate == settings.ultimate_disabled_modulate,
		"锁定的秘技按钮应套用禁用着色")
	assert(ultimate.tooltip_text == settings.ultimate_passive_required_tooltip_text,
		"锁定的秘技按钮应提示先确认被动卡")
	ultimate.pressed.emit()
	await process_frame
	assert(not ultimate_chooser.visible, "锁定状态下点击秘技按钮不应展开选择框")
	var fati_passive := load("res://data/cards/yinian_passive_fati.tres") as CardDefinition
	session.select_passive_card(yinian, fati_passive)
	screen.select_role(yinian_index)
	await process_frame
	assert(not ultimate.disabled, "确认神路线被动卡后秘技按钮应可用")
	assert(ultimate.modulate == settings.ultimate_normal_modulate,
		"解锁后的秘技按钮应恢复正常着色")
	assert(ultimate.tooltip_text.contains("九转轮回身"),
		"神路线默认秘技提示应显示九转轮回身")
	ultimate.pressed.emit()
	await process_frame
	assert(ultimate_chooser.visible, "解锁后点击秘技按钮应展开选择框")
	assert(ultimate_icon_grid.get_child_count() == 2,
		"神路线选择框应只显示九转轮回身与净世无量劫")
	var icon_ids: Array[String] = []
	for icon in ultimate_icon_grid.get_children():
		icon_ids.append(str(icon.get_meta("ultimate_id")))
	assert(icon_ids.has("yinian_jiushi") and icon_ids.has("yinian_jingshi_wuliangjie"))
	assert(not icon_ids.has("yinian_luocha"), "神路线选择框不应显示魔路线秘技")
	var jingshi_icon := ultimate_icon_grid.get_node_or_null(
		"UltimateIcon_yinian_jingshi_wuliangjie") as TextureButton
	assert(jingshi_icon != null)
	jingshi_icon.pressed.emit()
	assert(session.selected_ultimate_for(yinian).ultimate_id == "yinian_jingshi_wuliangjie",
		"点击路线内秘技应保存为该路线选择")
	assert(not ultimate_chooser.visible, "选中秘技后应关闭选择框")
	var luocha_passive := load("res://data/cards/yinian_passive_luocha.tres") as CardDefinition
	session.select_passive_card(yinian, luocha_passive)
	screen.select_role(yinian_index)
	await process_frame
	assert(session.selected_ultimate_for(yinian).ultimate_id == "yinian_luocha",
		"切回魔路线后旧神路线选择应失效并回退到罗刹焚世炎")
	assert(ultimate.tooltip_text.contains("罗刹焚世炎"),
		"魔路线默认秘技提示应显示罗刹焚世炎")
	ultimate.pressed.emit()
	await process_frame
	assert(ultimate_icon_grid.get_child_count() == 1,
		"魔路线选择框应只显示一个秘技")
	assert(str(ultimate_icon_grid.get_child(0).get_meta("ultimate_id")) == "yinian_luocha",
		"魔路线唯一选项应为罗刹焚世炎")
	var tutorial_session := GameSession.new()
	tutorial_session.tutorial_mode = true
	assert(tutorial_session.can_select_ultimate(yinian),
		"教程模式的固定被动卡应视为已确认，不锁秘技选择")
	tutorial_session.free()

	session.clear_level()

	print("Role select smoke test passed.")
	quit()


## 当前角色的四段文案必须按 Intro → Tagline → Description → Ability 依次向下排；
## 字号必须保持配置值（不靠缩小字号塞文字），简介框高度必须能容纳最后一段与底部留白。
func _assert_description_layout(screen: Control, settings: RoleSelectSettings) -> void:
	var panel := screen.get_node_or_null("DescriptionPanel") as TextureRect
	assert(panel != null, "角色选择界面缺少描述面板")
	var entries: Array = [
		["IntroLabel", settings.intro_font_size],
		["TaglineLabel", settings.tagline_font_size],
		["DescriptionLabel", settings.description_font_size],
		["AbilityLabel", settings.ability_font_size],
	]
	var previous_bottom := -1.0e20
	var has_visible := false
	for entry in entries:
		var label := panel.get_node_or_null(String(entry[0])) as Label
		assert(label != null, "描述面板缺少 %s" % String(entry[0]))
		if label.text.strip_edges().is_empty():
			assert(not label.visible, "空文案标签应隐藏，避免占位：%s" % String(entry[0]))
			continue
		assert(label.visible, "有文案的标签应可见：%s" % String(entry[0]))
		assert(label.get_theme_font_size("font_size") == int(entry[1]),
			"%s 字号应保持配置值 %d（实际 %d）" % [
				String(entry[0]), int(entry[1]), label.get_theme_font_size("font_size")])
		if has_visible:
			assert(is_equal_approx(label.position.y,
				previous_bottom + settings.description_text_gap),
				"%s 应排在上一段下方并留出间距（实际 y=%.1f，上一段底边=%.1f）" % [
					String(entry[0]), label.position.y, previous_bottom])
		has_visible = true
		previous_bottom = label.position.y + label.size.y
	assert(has_visible, "至少应有一段可见的角色文案")
	assert(panel.size.y >= previous_bottom + settings.description_panel_bottom_padding - 0.5,
		"简介框应容纳最后一段文字与底部留白（实际框高 %.1f，需要至少 %.1f）" % [
			panel.size.y, previous_bottom + settings.description_panel_bottom_padding])
	var slot_top := INF
	for slot_position in settings.slot_positions:
		slot_top = minf(slot_top, slot_position.y)
	assert(panel.position.y + panel.size.y
		<= slot_top - settings.description_panel_slot_gap + 0.5,
		"简介框不应压到下方角色方框（框底 %.1f，方框顶 %.1f）" % [
			panel.position.y + panel.size.y, slot_top])
	assert(is_equal_approx(panel.size.x, settings.description_panel_size.x),
		"简介框只纵向扩大，宽度应保持不变")


func _deck_card(settings: DeckEditorSettings, card_id: String) -> CardDefinition:
	for card in settings.cards:
		if card != null and card.card_id == card_id:
			return card
	assert(false, "缺少卡牌资源：%s" % card_id)
	return null


func _has_property(object: Object, property_name: String) -> bool:
	for property_info in object.get_property_list():
		if str(property_info.name) == property_name:
			return true
	return false


## 一份符合要求的卡组：1 张被动卡 + `active_count` 种非被动卡，每种 1 张。
func _complete_deck(settings: DeckEditorSettings, active_count := 10) -> DeckDefinition:
	var deck := DeckDefinition.new()
	deck.deck_id = "yunlan"
	deck.entries = []
	deck.passive_card = _deck_card(settings, "qi_body_origin_flow")
	var selected := 0
	for card in settings.cards:
		if card == null or card.is_passive or selected >= active_count:
			continue
		var entry := DeckEntryDefinition.new()
		entry.card = card
		entry.count = 1
		deck.entries.append(entry)
		selected += 1
	assert(selected == active_count, "卡池里应有 %d 种非被动卡" % active_count)
	return deck
