extends SceneTree

## 新手教程冒烟测试：教程配置完整性、**固定牌序**（前几阶段去随机）、教程模式门槛、
## 教程内死亡复活，以及「仅首次」标记的读写。
## 运行：godot --headless --script res://tests/tutorial_smoke.gd

const SETTINGS_PATH := "res://data/tutorial_settings.tres"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"
const MAP_SETTINGS := "res://data/map_settings.tres"
const ROLE_IDS := ["yunlan", "yinian", "wuji", "wangyinshaonian"]
const ROLE_STEP_COUNTS := {
	"yunlan": 12,
	"yinian": 11,
	"wuji": 12,
	"wangyinshaonian": 12,
}
const COMMON_EVENT_TEXT := "第 4 小关是奇遇：先选择遭遇分支，再选择一项效果；确认后进入首领战。"
const YINIAN_AWAKEN_SOURCE_TEXT := "神路线按卡牌直接伤害与实际格挡累计，魔路线按卡牌直接伤害与实际生命损失累计；每 10 点 +3%。持续伤害、反噬与自伤不计。"
const YINIAN_ULTIMATE_TEXT := "觉醒达到 50% 后解锁秘技；秘技只能选择与路线对应的类别：伏魔罗刹（魔）对应罗刹焚世炎，法天象地（神）对应九转轮回身 / 净世无量劫。九转轮回身每场战斗只能使用一次；罗刹焚世炎需觉醒达到 50% 且本场累计造成 200 伤害，释放后累计伤害清零并重新累计；净世无量劫释放后清零三项进度并重新累计。"
const RETIRED_COPY := ["两个选项代价不同", "觉醒不是靠输出", "需要当前有炁"]
const ANCHORS := ["pollution", "pollution_value", "progress", "piles", "draw_pile",
	"discard_pile", "exhaust_pile", "hand", "hand_card", "energy", "secondary_energy",
	"extracted", "ultimate", "end_turn", "enemy", "enemy_intent"]


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var settings := load(SETTINGS_PATH) as TutorialSettings
	assert(settings != null, "应有 data/tutorial_settings.tres")

	# ---- 教程关 = 山经第 0 关；前几阶段固定牌序，首领关恢复随机 ----
	assert(settings.tutorial_level_number == 0, "教程关应是山经第 0 关")
	assert(settings.is_ordered_draw_stage(1), "第 1 小关应固定牌序")
	assert(settings.is_ordered_draw_stage(2), "第 2 小关应固定牌序")
	assert(settings.is_ordered_draw_stage(3), "第 3 小关应固定牌序")
	assert(not settings.is_ordered_draw_stage(5), "第 5 小关（首领）应恢复随机抽牌")

	# ---- 死亡复活与嘲讽文案 ----
	assert(settings.revive_limit == 3, "教程内默认可复活 3 次")
	assert(settings.can_revive(1) and settings.can_revive(3), "前 3 次死亡应可复活")
	assert(not settings.can_revive(4), "第 4 次死亡不应再复活")
	assert(settings.death_taunts.size() == 4, "应有 4 条死亡文案（文档原话）")
	for index in 4:
		assert(not settings.death_taunt(index + 1).is_empty(), "第 %d 条死亡文案不该为空" % (index + 1))
	assert(settings.death_taunt(9) == settings.death_taunt(4), "超出次数时取最后一条")

	# ---- 浅宣纸 + 墨金视觉：参数完整，且确实比旧深色 UI 更轻、更细、更窄 ----
	assert(settings.paper_color.r >= 0.8 and settings.paper_color.g >= 0.75,
		"提示层应使用浅宣纸底，而不是近黑底")
	assert(settings.ink_color.r <= 0.3 and settings.ink_color.g <= 0.3,
		"正文应使用深墨色")
	assert(settings.dim_color.a < 0.62, "压暗应比旧值 0.62 更柔")
	assert(settings.highlight_width > 0.0 and settings.highlight_width < 5.0,
		"高亮应比旧值 5px 更细")
	assert(settings.bubble_min_width > 0.0
		and settings.bubble_max_width >= settings.bubble_min_width
		and settings.bubble_max_width < 1180.0, "气泡应收窄且宽度范围有效")
	assert(settings.content_margin > 0 and settings.screen_margin > 0.0,
		"气泡内容与屏幕安全边距必须明确")
	assert(settings.body_font_size > 0 and settings.button_font_size > 0,
		"正文和按钮字号必须明确")
	assert(settings.next_button_text == "下一步", "下一步按钮文案应来自配置")
	assert(settings.continue_button_text == "继续", "继续按钮文案应来自配置")
	assert(not settings.condition_hint_text.is_empty()
		and not settings.condition_done_hint_text.is_empty(), "条件提示文案必须明确")
	assert(settings.death_panel_size.x > 0.0 and settings.death_panel_size.y > 0.0,
		"死亡弹窗尺寸必须明确")
	assert(settings.death_paper_color.r >= 0.8 and settings.death_ink_color.r <= 0.3,
		"死亡弹窗也应使用浅宣纸与深墨色")

	# ---- 通用提示：每条都有标题与文字，锚点可解析，且按小关分发 ----
	assert(settings.common_steps.size() == 7, "通用提示应保留 7 条")
	for step in settings.common_steps:
		assert(step != null)
		assert(not step.title.is_empty(), "通用提示 %s 缺少标题" % step.step_id)
		assert(not step.text.is_empty(), "通用提示 %s 缺少文字" % step.step_id)
		assert(step.anchor.is_empty() or _anchors_ok(step.anchor),
			"通用提示 %s 的锚点 %s 有不认识的段" % [step.step_id, step.anchor])
		assert(step.stage >= 0 and step.stage <= 5,
			"通用提示 %s 的 stage 越界：%d" % [step.step_id, step.stage])
		_assert_copy_current(step)

	# 关卡介绍按阶段出现：1 讲总览/意图/污染/复活，3 精英，4 奇遇，5 首领
	for stage in [1, 3, 4, 5]:
		assert(not settings.steps_for_stage(stage).is_empty(),
			"第 %d 小关应至少有一条通用提示" % stage)
	var stage1_ids: Array[String] = []
	for step in settings.steps_for_stage(1):
		stage1_ids.append(step.step_id)
	assert(stage1_ids.has("common_stages") and stage1_ids.has("common_pollution"),
		"第 1 小关应讲关卡总览与污染值（实际 %s）" % [stage1_ids])
	var stage3_ids: Array[String] = []
	for step in settings.steps_for_stage(3):
		stage3_ids.append(step.step_id)
	assert(stage3_ids == ["common_elite"], "第 3 小关只应播精英提示（实际 %s）" % [stage3_ids])
	var stage4_ids: Array[String] = []
	for step in settings.steps_for_stage(4):
		stage4_ids.append(step.step_id)
	assert(stage4_ids == ["common_event"], "第 4 小关只应播奇遇提示（实际 %s）" % [stage4_ids])
	var stage5_ids: Array[String] = []
	for step in settings.steps_for_stage(5):
		stage5_ids.append(step.step_id)
	assert(stage5_ids == ["common_boss"], "第 5 小关只应播首领提示（实际 %s）" % [stage5_ids])

	# ---- 已知错误文案必须精确修正，而不是只检查非空 ----
	var event_step := _step_with_id(settings, "common_event")
	assert(event_step != null and event_step.text == COMMON_EVENT_TEXT,
		"奇遇应说明先选分支、再选效果")
	var awaken_source_step := _step_with_id(settings, "yinian_awaken_source")
	assert(awaken_source_step != null and awaken_source_step.text == YINIAN_AWAKEN_SOURCE_TEXT,
		"一念觉醒应按路线说明直接伤害、实际格挡 / 生命损失及排除项")
	var yinian_ultimate_step := _step_with_id(settings, "yinian_ultimate")
	assert(yinian_ultimate_step != null and yinian_ultimate_step.text == YINIAN_ULTIMATE_TEXT,
		"一念秘技应说明 50% 解锁、二选一与 3 回合冷却")

	# ---- 四个角色各有专属提示与教程卡组 ----
	assert(settings.role_steps.size() == ROLE_IDS.size(), "四个角色都应有教程分组")
	for role_id in ROLE_IDS:
		var group := settings.role_group(role_id)
		assert(group != null, "%s 缺少教程分组" % role_id)
		assert(group.deck != null, "%s 缺少教程专用卡组" % role_id)
		assert(group.deck.passive_card != null, "%s 的教程卡组应带 1 张被动卡" % role_id)
		assert(group.deck.total_count() >= 8,
			"%s 的教程卡组太少（%d 张）" % [role_id, group.deck.total_count()])
		# 有序抽牌要求每张 count = 1，entries 顺序才是唯一牌序
		for entry in group.deck.entries:
			assert(entry != null and entry.count == 1,
				"%s 的教程卡组每张都应是 count = 1" % role_id)
		assert(group.steps.size() == int(ROLE_STEP_COUNTS[role_id]),
			"%s 的专属提示应保留 %d 条（实际 %d）" % [
				role_id, int(ROLE_STEP_COUNTS[role_id]), group.steps.size()])
		for step in group.steps:
			assert(not step.title.is_empty(),
				"%s 的提示 %s 缺少标题（角色介绍要写清在讲什么）" % [role_id, step.step_id])
			assert(not step.text.is_empty(), "%s 的提示 %s 缺少文字" % [role_id, step.step_id])
			assert(step.anchor.is_empty() or _anchors_ok(step.anchor),
				"%s 的提示 %s 锚点有不认识的段：%s" % [role_id, step.step_id, step.anchor])
			assert(step.stage == 0,
				"%s 的专属提示 %s 应在本局首战播（stage 应为 0）" % [role_id, step.step_id])
			_assert_copy_current(step)

	# ---- 条件枚举：新成员只能追加，旧值不能变（.tres 按整数存值）----
	assert(TutorialStep.Condition.NONE == 0 and TutorialStep.Condition.EXTRACT == 1)
	assert(TutorialStep.Condition.CARD_PLAYED == 2 and TutorialStep.Condition.PASSIVE == 3)
	assert(TutorialStep.Condition.ULTIMATE == 4 and TutorialStep.Condition.AIMED == 5)

	# ---- 出牌必须拆两步：先「点一张手牌」（等 AIMED），再「点敌人释放」（等 CARD_PLAYED）----
	for role_id in ROLE_IDS:
		var group := settings.role_group(role_id)
		assert(group != null)
		var has_aim := false
		var has_play := false
		for step in group.steps:
			if step.advance_mode != TutorialStep.AdvanceMode.CONDITION:
				continue
			if step.condition == TutorialStep.Condition.AIMED:
				has_aim = true
			elif step.condition == TutorialStep.Condition.CARD_PLAYED:
				has_play = true
		assert(has_aim, "%s 应有「点一张手牌」这一步（等 AIMED）" % role_id)
		assert(has_play, "%s 应有「点敌人释放」这一步（等 CARD_PLAYED）" % role_id)

	# ---- 固定牌序：同一套教程卡组连开两局，手牌顺序完全一致，且等于卡组顺序 ----
	for role_id in ROLE_IDS:
		var role := _role(role_id)
		assert(role != null, "角色列表里应有 %s" % role_id)
		var deck := settings.deck_for_role(role_id)
		var first := _first_hand(role, deck, true)
		var second := _first_hand(role, deck, true)
		assert(not first.is_empty(), "%s 的教程卡组应能抽到牌" % role_id)
		assert(first == second, "%s 的有序抽牌应每次都一样：%s vs %s" % [role_id, first, second])
		var expanded := deck.expand()
		for index in first.size():
			assert(first[index] == expanded[index].card_id,
				"%s 的有序抽牌应按卡组顺序：第 %d 张应为 %s（实际 %s）" % [
					role_id, index + 1, expanded[index].card_id, first[index]])

	# ---- 教程模式：用教程卡组、不要求先编辑卡组；非教程模式恢复原门槛 ----
	var yunlan := _role("yunlan")
	var yunlan_deck := settings.deck_for_role("yunlan")
	var session := GameSession.new()
	session.tutorial_mode = true
	assert(session.deck_for_role(yunlan) == yunlan_deck, "教程模式应使用教程专用卡组")
	assert(session.is_deck_ready(yunlan), "教程模式不该因为「还没编辑卡组」而拦住开打")
	session.tutorial_mode = false
	assert(session.deck_for_role(yunlan) != yunlan_deck, "非教程模式不该返回教程卡组")
	assert(session.is_deck_ready(yunlan), "云岚的默认十张卡应能直接开打（决策 #95 修订）")

	# ---- 关卡判定：只有第 0 关算教程关 ----
	var levels := _levels()
	assert(levels.size() >= 2, "地图配置里应至少有两个关卡")
	var tutorial_level := _level_with_number(levels, 0)
	assert(tutorial_level != null, "地图里应有第 0 关")
	var normal_level := _level_with_number(levels, 1)
	assert(normal_level != null, "地图里应有第 1 关")
	session.selected_level = tutorial_level
	assert(session.is_tutorial_level(), "第 0 关应判定为教程关")
	session.selected_level = normal_level
	assert(not session.is_tutorial_level(), "第 1 关不该被当成教程关")

	# ---- 死亡复活：拦截器说救回来了就不结束战斗；说不救才败北 ----
	var battle_role := _role("yunlan")
	var battle := Battle.new()
	battle.force_ordered_draw = true
	battle.start(battle_role, PackedStringArray(["changyou"]), -1, yunlan_deck)
	var deaths := [0]
	battle.defeat_interceptor = func() -> bool:
		deaths[0] += 1
		if not settings.can_revive(deaths[0]):
			return false
		battle.revive_player(settings.revive_pollution)
		return true
	for death in range(1, settings.revive_limit + 1):
		battle.pollution = battle.pollution_max
		var ended := battle._check_combat_end()
		assert(not ended, "第 %d 次死亡应复活而不是结束战斗" % death)
		assert(battle.pollution == 0, "复活后污染应清零（实际 %d）" % battle.pollution)
		assert(battle.phase != Battle.Phase.FINISHED, "复活后战斗应继续")
	battle.pollution = battle.pollution_max
	assert(battle._check_combat_end(), "第 4 次死亡应结束战斗")
	assert(battle.phase == Battle.Phase.FINISHED, "第 4 次死亡后应进入结束阶段")

	# ---- 没有拦截器时，污染满**立刻**败北（正式战斗行为不变）----
	var plain := Battle.new()
	plain.start(battle_role, PackedStringArray(["changyou"]), -1, yunlan_deck)
	plain.pollution = plain.pollution_max
	assert(plain._check_combat_end(), "没有教程拦截时污染满应立即结束战斗")

	# ---- 「仅首次」标记：读写走**内存覆盖**，绝不碰玩家的真实存档（决策 #244）----
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "应有 SaveManager autoload")
	var disk_before := _progress_snapshot()
	saves.set_tutorial_seen(false)
	assert(not saves.is_tutorial_seen(), "覆盖为 false 后应读到「没看过」")
	saves.mark_tutorial_seen()
	assert(saves.is_tutorial_seen(), "标记后应读到「已看过」")
	assert(_progress_snapshot() == disk_before,
		"用内存覆盖读写教程标记时，不该改动 settings.cfg 的 [progress] 段")
	saves.set_tutorial_seen(null)
	assert(saves.is_tutorial_seen() == bool(disk_before.get("tutorial_seen", false)),
		"清掉覆盖后应回到存档里的真实值")

	# ---- 设置界面提供「重新观看新手教程」入口（决策 #244）----
	# 只断言入口存在、不点按钮：点它会真的清存档标记。
	var overlay := SettingsOverlay.new()
	root.add_child(overlay)
	await process_frame
	assert(overlay.find_child("Nav_misc", true, false) != null, "设置导航应有「游戏设置」页")
	assert(overlay.find_child("ResetTutorialButton", true, false) != null,
		"「游戏设置」页应有「重新观看新手教程」按钮")
	var nav := overlay.find_child("NavList", true, false) as VBoxContainer
	assert(nav != null, "设置应有左侧导航")
	var first_nav := nav.get_child(0) as Button
	assert(first_nav != null and first_nav.name == "Nav_misc",
		"「游戏设置」应排在导航第一位（实际首位 %s）" % (first_nav.name if first_nav else "-"))
	assert(first_nav.text == "游戏设置",
		"导航第一项文案应为「游戏设置」（实际 %s）" % first_nav.text)
	# 默认就停在「游戏设置」页（决策 #246）：高亮与右侧页面必须一致
	assert(String(overlay.get("_active_section")) == "misc",
		"设置默认页应是 misc（实际 %s）" % String(overlay.get("_active_section")))
	var misc_page := overlay.find_child("ContentBox_misc", true, false) as Control
	var audio_page := overlay.find_child("ContentBox_audio", true, false) as Control
	var video_page := overlay.find_child("ContentBox_video", true, false) as Control
	assert(misc_page != null and audio_page != null and video_page != null, "三页都应存在")
	assert(misc_page.visible, "默认应显示「游戏设置」页")
	assert(not audio_page.visible and not video_page.visible,
		"默认不该同时显示音效 / 画面页")
	assert(saves.has_method("reset_tutorial_seen"), "SaveManager 应提供重置教程标记的入口")
	overlay.free()

	# 拆掉 battle ↔ 拦截 lambda 的循环引用、释放没进树的 GameSession，避免退出时报泄漏。
	battle.defeat_interceptor = Callable()
	session.free()

	print("Tutorial smoke test passed.")
	quit()


## 首手手牌（按 `ordered` 决定是否走有序抽牌）。
func _first_hand(role: RoleDefinition, deck: DeckDefinition, ordered: bool) -> Array[String]:
	var battle := Battle.new()
	battle.force_ordered_draw = ordered
	battle.start(role, PackedStringArray(), -1, deck)
	var ids: Array[String] = []
	for card in battle.piles.hand.get_cards():
		ids.append(card.card_id)
	return ids


## 锚点字段（可能是 `a|b`）每一段都要在白名单里。
func _anchors_ok(field: String) -> bool:
	for part in field.split("|", false):
		if not ANCHORS.has(part.strip_edges()):
			return false
	return true


## `settings.cfg` 里 `[progress]` 段的快照（用来证明测试没写盘）。
func _progress_snapshot() -> Dictionary:
	var saves := root.get_node_or_null("SaveManager")
	assert(saves != null, "应有 SaveManager autoload")
	var cfg: ConfigFile = saves.load_settings()
	var snapshot := {}
	if cfg.has_section(saves.SECTION_PROGRESS):
		for key in cfg.get_section_keys(saves.SECTION_PROGRESS):
			snapshot[key] = cfg.get_value(saves.SECTION_PROGRESS, key)
	return snapshot


func _step_with_id(settings: TutorialSettings, step_id: String) -> TutorialStep:
	for step in settings.common_steps:
		if step != null and step.step_id == step_id:
			return step
	for group in settings.role_steps:
		if group == null:
			continue
		for step in group.steps:
			if step != null and step.step_id == step_id:
				return step
	return null


func _assert_copy_current(step: TutorialStep) -> void:
	for retired in RETIRED_COPY:
		assert(not step.text.contains(retired),
			"%s 仍含旧错误文案「%s」" % [step.step_id, retired])


func _role(role_id: String) -> RoleDefinition:
	var settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(settings != null, "应有 data/role_select_settings.tres")
	for role in settings.roles:
		if role != null and role.role_id == role_id:
			return role
	return null


func _levels() -> Array[LevelButtonDefinition]:
	var levels: Array[LevelButtonDefinition] = []
	var maps := load(MAP_SETTINGS) as MapSettings
	assert(maps != null, "应有 data/map_settings.tres")
	for map in maps.maps:
		if map == null:
			continue
		for level in map.level_buttons:
			if level != null:
				levels.append(level)
	return levels


func _level_with_number(levels: Array[LevelButtonDefinition],
		number: int) -> LevelButtonDefinition:
	for level in levels:
		if level.level_number == number:
			return level
	return null