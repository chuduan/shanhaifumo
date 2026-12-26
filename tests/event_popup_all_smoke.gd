extends SceneTree

## 覆盖**全部关卡**的奇遇，而不只是第 0 关的鹿蜀。
##
## 为什么要有这个测试：此前只有 `event_popup_smoke.gd` 盯着鹿蜀一个事件，
## 其余 5 关的奇遇（dangkang / longchi / qitu / xixiyu / chenghuang）没有任何测试覆盖。它们一旦出问题，
## 表现是「弹窗确实显示了、但整屏只剩深色兜底、看不到标题和卡片」——
## 玩家看到的就是一块黑屏，而且不报错、不崩溃，很难发现。
##
## 这里逐个关卡把 stage 4 事件真的呈现在一个真实 `EventPopup` 实例上，并断言：
##   1. 弹窗可见且铺满整屏；
##   2. 内容栈 `ContentStack` 不是空的；
##   3. 标题文字非空；
##   4. 分支卡片数 == 该事件的分支数；
##   5. 内容栈的矩形落在视口内（bottom 对齐的栈不能跑到屏幕外）；
##   6. 底图缺失时必须显示兜底色，不能让弹窗看起来像坏了。

const MAP_SETTINGS := "res://data/map_settings.tres"
const EVENT_POPUP_SCENE := "res://scenes/EventPopup.tscn"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(MAP_SETTINGS) as MapSettings
	assert(settings != null, "缺少地图配置 %s" % MAP_SETTINGS)
	var popup_scene := load(EVENT_POPUP_SCENE) as PackedScene
	assert(popup_scene != null, "缺少奇遇弹窗场景 %s" % EVENT_POPUP_SCENE)

	var checked: Array[String] = []
	for map_definition in settings.maps:
		if map_definition == null:
			continue
		for level in map_definition.level_buttons:
			if level == null:
				continue
			for event_stage in level.events:
				if event_stage == null or event_stage.event == null:
					continue
				var event: EventDefinition = event_stage.event
				var label := "%s / 第%d关 / 阶段%d / %s" % [
					map_definition.map_id, level.level_number,
					event_stage.stage_number, event.event_id]
				assert(event.background_texture != null,
					"%s：六个关卡的奇遇都应接入全屏底图" % label)

				var popup := popup_scene.instantiate() as EventPopup
				assert(popup != null, "%s：弹窗场景根节点类型不对" % label)
				root.add_child(popup)
				await process_frame
				await process_frame
				popup.present_event(event, event_stage.stage_number, 0, 100)
				await process_frame
				await process_frame

				assert(popup.visible, "%s：奇遇弹窗没有显示出来" % label)
				assert(popup.current_step() == EventPopup.Step.BRANCH,
					"%s：应该从分支选择页开始" % label)
				assert(popup.size == root.get_visible_rect().size,
					"%s：弹窗应铺满整屏（实际 %s / 视口 %s）" % [
						label, popup.size, root.get_visible_rect().size])

				var stack := popup.get_node_or_null("ContentMargin/ContentStack") as VBoxContainer
				assert(stack != null, "%s：缺少内容栈 ContentMargin/ContentStack" % label)
				assert(stack.get_child_count() > 0,
					"%s：内容栈是空的——玩家只会看到一整屏深色兜底，看不到任何文字与卡片" % label)

				var title := stack.get_node_or_null("TitleLabel") as Label
				assert(title != null, "%s：缺少标题 TitleLabel" % label)
				assert(not title.text.strip_edges().is_empty(),
					"%s：标题文字为空，会被看成一块黑屏" % label)

				var option_list := stack.get_node_or_null("OptionList") as VBoxContainer
				assert(option_list != null, "%s：缺少分支卡片列表 OptionList" % label)
				assert(option_list.get_child_count() == event.branches.size(),
					"%s：分支卡片数应等于事件分支数（期望 %d，实际 %d）" % [
						label, event.branches.size(), option_list.get_child_count()])
				assert(option_list.get_child_count() > 0,
					"%s：一个分支卡片都没有" % label)

				var content_rect := stack.get_global_rect()
				assert(content_rect.size.y > 0.0, "%s：内容栈高度为 0" % label)
				assert(root.get_visible_rect().encloses(content_rect),
					"%s：内容栈 %s 超出了视口 %s" % [label, content_rect,
						root.get_visible_rect()])

				var fill := popup.get_node_or_null("BackgroundFill") as ColorRect
				var background := popup.get_node_or_null("Background") as TextureRect
				assert(fill != null and background != null,
					"%s：缺少整屏底图 / 兜底色节点" % label)
				if event.background_texture == null:
					assert(fill.visible, "%s：缺底图时应显示宣纸兜底层" % label)
					assert(fill.color.get_luminance() > 0.5,
						"%s：缺底图的兜底色必须是浅色（实际 %s）——近乎纯黑会让文字和卡片都看不见"
						% [label, fill.color])
					assert(not background.visible, "%s：缺底图时不该再显示空的底图层" % label)
				else:
					assert(not fill.visible, "%s：有底图时不该再叠一层兜底色" % label)
					assert(background.visible and background.texture != null,
						"%s：有底图时应当显示底图" % label)
					assert(background.texture == event.background_texture,
						"%s：显示的底图应来自该事件的 background_texture" % label)

				# 底图全部接入后仍保留宣纸兜底的回归：去掉底图的副本必须回退到浅色宣纸。
				var bare_event := event.duplicate(false) as EventDefinition
				assert(bare_event != null, "%s：复制事件定义失败" % label)
				bare_event.background_texture = null
				popup.present_event(bare_event, event_stage.stage_number, 0, 100)
				await process_frame
				await process_frame
				assert(fill.visible, "%s：缺底图时应显示宣纸兜底层" % label)
				assert(fill.color.get_luminance() > 0.5,
					"%s：缺底图的兜底色必须是浅色（实际 %s）" % [label, fill.color])
				assert(not background.visible, "%s：缺底图时不该再显示空的底图层" % label)

				checked.append("%s（%d 个分支）" % [label, event.branches.size()])
				popup.queue_free()
				await process_frame
				await process_frame

	assert(checked.size() >= 6,
		"应覆盖 6 个关卡各自的奇遇（实际 %d 个）" % checked.size())
	for line in checked:
		print("  已检查：%s" % line)
	print("Event popup all-levels smoke test passed.")
	quit()
