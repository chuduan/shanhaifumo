extends SceneTree

## 从 `data/cards/*.tres` 自动生成《卡牌实现方式》的自动区段。
##
## 用法（仓库根目录）：
##   godot --headless --path . --script res://tools/generate_card_implementation.gd
##
## 规则（见《项目审查问题整改与文档基线统一任务》C4）：
## - 只重写 `AUTO-GENERATED:BEGIN` 与 `AUTO-GENERATED:END` 之间的内容；
## - `MANUAL:BEGIN` 与 `MANUAL:END` 之间的人工补充**原样保留**，重生成不覆盖；
## - 人工 Bug 修复日志不写在本文件，写 `docs/bug解决.md`（C10）。

const CARDS_DIR := "res://data/cards"
const OUTPUT_PATH := "res://docs/bible/16_cards_implementation.md"

const AUTO_BEGIN := "<!-- AUTO-GENERATED:BEGIN -->"
const AUTO_END := "<!-- AUTO-GENERATED:END -->"
const MANUAL_BEGIN := "<!-- MANUAL:BEGIN -->"
const MANUAL_END := "<!-- MANUAL:END -->"

const MANUAL_SEED := """- （人工补充区：这里写自动生成覆盖不到的内容，例如「为什么这张卡的实现与卡面描述不一致」。
  重生成时本区**原样保留**；Bug 修复记录请写 `docs/bug解决.md`。）"""

const KIND_LABELS := {
	CardEffectDefinition.Kind.DAMAGE: "造成伤害",
	CardEffectDefinition.Kind.APPLY_BLEED: "施加流血",
	CardEffectDefinition.Kind.GAIN_ENERGY: "获得能量",
	CardEffectDefinition.Kind.GAIN_NEXT_TURN_ENERGY: "获得下回合能量",
	CardEffectDefinition.Kind.REDUCE_POLLUTION: "降低污染值",
	CardEffectDefinition.Kind.GAIN_PLAYER_SHIELD: "获得护盾",
	CardEffectDefinition.Kind.APPLY_DAMAGE_REDUCTION: "获得伤害减免",
	CardEffectDefinition.Kind.REMOVE_PLAYER_WEAK: "移除虚弱（已废弃）",
	CardEffectDefinition.Kind.GAIN_TEMPORARY_ENERGY: "获得临时能量",
	CardEffectDefinition.Kind.APPLY_PLAYER_ATTRIBUTE_BUFF: "获得属性增益",
	CardEffectDefinition.Kind.REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS: "随机清除自身负面状态",
	CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES: "对全体敌人造成伤害",
	CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL: "对全体敌人按最大生命百分比造成伤害",
	CardEffectDefinition.Kind.DAMAGE_DIRECT: "直接造成伤害",
	CardEffectDefinition.Kind.GAIN_STRENGTH: "获得力量",
	CardEffectDefinition.Kind.GAIN_AGILITY: "获得敏捷",
	CardEffectDefinition.Kind.GAIN_RETAINED_SHIELD: "获得跨回合保留护盾",
	CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_MAX_HEALTH: "按最大生命百分比获得护盾",
	CardEffectDefinition.Kind.HEAL_PERCENT_LOST: "按已损生命回复",
	CardEffectDefinition.Kind.RECORD_STORED_BLOOD: "记录存血",
	CardEffectDefinition.Kind.HEAL_STORED_BLOOD: "消耗存血回复",
	CardEffectDefinition.Kind.APPLY_ENEMY_STAT_REDUCTION: "降低敌人属性",
	CardEffectDefinition.Kind.APPLY_ENEMY_DAMAGE_REDUCTION: "降低敌人伤害",
	CardEffectDefinition.Kind.APPLY_ENEMY_SHIELD_REDUCTION: "降低敌人护盾",
	CardEffectDefinition.Kind.APPLY_BURN_ALL: "对全体敌人施加灼烧",
	CardEffectDefinition.Kind.DETONATE_BURN: "引爆灼烧",
	CardEffectDefinition.Kind.APPLY_TIMED_DAMAGE_REDUCTION: "获得限时伤害减免",
	CardEffectDefinition.Kind.STUN_BY_TIER: "按阶级眩晕",
	CardEffectDefinition.Kind.EXTRA_CAST_NEXT: "下张牌额外释放",
	CardEffectDefinition.Kind.SUMMON_CLONE: "召唤残影",
	CardEffectDefinition.Kind.ECHO_DAMAGE_AT_ROUND_END: "回合末回响伤害",
	CardEffectDefinition.Kind.TRIGGER_ON_ENEMY_CHANGE: "敌人变化时触发",
	CardEffectDefinition.Kind.REMOVE_NEGATIVE_AND_HEAL: "清除负面并回复",
	CardEffectDefinition.Kind.STEAL_STAT: "窃取属性",
	CardEffectDefinition.Kind.ENABLE_REFLECT: "获得反伤能力",
	CardEffectDefinition.Kind.APPLY_THUNDER_DORMANCY: "施加惊雷启蛰",
	CardEffectDefinition.Kind.DAMAGE_SELF: "对自己造成伤害",
	CardEffectDefinition.Kind.APPLY_STATUS: "施加状态",
	CardEffectDefinition.Kind.APPLY_ENEMY_STATUS: "对敌人施加状态",
	CardEffectDefinition.Kind.REDUCE_POLLUTION_PERCENT_MAX: "按最大污染百分比回复",
	CardEffectDefinition.Kind.XIANSHI_DRAW_CHOOSE: "抽牌后选择弃牌",
	CardEffectDefinition.Kind.BUFF_NEXT_EFFECTS: "本回合后续效果增强",
	CardEffectDefinition.Kind.DRAW_CARDS: "抽牌",
	CardEffectDefinition.Kind.SKIP_ENEMY_TURN: "跳过敌人回合",
	CardEffectDefinition.Kind.CONDITIONAL_DAMAGE: "条件伤害",
	CardEffectDefinition.Kind.DAMAGE_BY_STATUS_LAYERS: "按状态层数造成伤害",
	CardEffectDefinition.Kind.MODIFY_CARDS_PER_TURN: "改变本回合出牌数",
	CardEffectDefinition.Kind.DAMAGE_ALL_IF_HP_HIGH: "生命高于敌方时全体伤害",
	CardEffectDefinition.Kind.COIN_STATUS: "抛硬币施加状态",
	CardEffectDefinition.Kind.COIN_DAMAGE_OR_SHIELD: "抛硬币伤害或护盾",
	CardEffectDefinition.Kind.DAMAGE_IF_TARGET_NEGATIVE: "目标带负面时额外伤害",
	CardEffectDefinition.Kind.GAIN_ENERGY_IF_LOW: "低能量时获得能量",
	CardEffectDefinition.Kind.RAKSHA_BURN: "罗刹焚世炎",
	CardEffectDefinition.Kind.NINE_LIVES_DEFENSE: "九转轮回身",
	CardEffectDefinition.Kind.APPLY_STATUS_BY_LAST_DAMAGE: "按上张牌伤害叠状态",
	CardEffectDefinition.Kind.APPLY_STATUS_BY_TARGET_STATUS: "按目标状态叠状态",
	CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_CURRENT_HEALTH: "按当前生命百分比获得护盾",
}


func _initialize() -> void:
	var cards := _load_cards()
	if cards.is_empty():
		push_error("没有在 %s 找到任何卡牌资源。" % CARDS_DIR)
		quit(1)
		return

	var auto_body := _render_auto_body(cards)
	var manual_body := _read_manual_body()
	var text := _compose_document(auto_body, manual_body)

	var file := FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if file == null:
		push_error("无法写入 %s（错误码 %d）。" % [OUTPUT_PATH, FileAccess.get_open_error()])
		quit(1)
		return
	file.store_string(text)
	file.close()

	print("Card implementation doc generated: %d cards -> %s" % [cards.size(), OUTPUT_PATH])
	quit(0)


func _load_cards() -> Array:
	var cards: Array = []
	var dir := DirAccess.open(CARDS_DIR)
	if dir == null:
		return cards
	for file_name in dir.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var card := load("%s/%s" % [CARDS_DIR, file_name]) as CardDefinition
		if card != null:
			cards.append(card)
	cards.sort_custom(func(a: CardDefinition, b: CardDefinition) -> bool:
		return a.card_id < b.card_id
	)
	return cards


func _compose_document(auto_body: String, manual_body: String) -> String:
	var parts: PackedStringArray = []
	parts.append("# 16 卡牌实现方式（自动生成 + 人工补充）")
	parts.append("")
	parts.append("> **自动区**由 `tools/generate_card_implementation.gd` 读取 `data/cards/*.tres` 生成，")
	parts.append("> 重生成命令（仓库根目录）：")
	parts.append(">")
	parts.append("> ```")
	parts.append("> godot --headless --path . --script res://tools/generate_card_implementation.gd")
	parts.append("> ```")
	parts.append(">")
	parts.append("> **每次改卡后重新生成并给项目所有者过目**，用于核对「卡面描述 vs 实际实现」。")
	parts.append("> 人工补充写在 `MANUAL` 区，重生成**不会覆盖**；Bug 修复记录写 [`../bug解决.md`](../bug解决.md)，不写进本文件。")
	parts.append("")
	parts.append(AUTO_BEGIN)
	parts.append(auto_body.strip_edges(false, true))
	parts.append(AUTO_END)
	parts.append("")
	parts.append("## 人工补充")
	parts.append("")
	parts.append(MANUAL_BEGIN)
	parts.append(manual_body.strip_edges(false, true))
	parts.append(MANUAL_END)
	parts.append("")
	return "\n".join(parts)


func _render_auto_body(cards: Array) -> String:
	var lines: PackedStringArray = []
	for card: CardDefinition in cards:
		lines.append("## %s（%s）" % [card.display_name, card.card_id])
		if card.role_id != "":
			lines.append("")
			lines.append("- 归属角色：`%s`；目标：`%s`；被动：%s" % [
				card.role_id, _target_label(card.target), "是" if card.is_passive else "否"
			])
		lines.append("")
		if card.effects.is_empty():
			lines.append("- （无效果）")
			lines.append("")
			continue
		for index in card.effects.size():
			var effect := card.effects[index]
			if effect == null:
				lines.append("- 效果 %d：空" % (index + 1))
				continue
			lines.append("- `%s`：%s | %s" % [
				_mode_label(effect.mode, card.role_id),
				_describe(effect),
				_coefficients(effect),
			])
		if card.is_passive:
			lines.append("")
			lines.append("- 被动卡：不进战斗牌堆，效果在结算阶段触发。")
		lines.append("")
	return "\n".join(lines)


func _mode_label(mode: int, role_id: String) -> String:
	match mode:
		CardEffectDefinition.Mode.YANG:
			return "阳"
		CardEffectDefinition.Mode.YIN:
			return "阴"
		CardEffectDefinition.Mode.BOTH:
			return "阴阳"
		_:
			return "通用" if role_id == "" else "%s·通用" % role_id


func _target_label(target: int) -> String:
	match target:
		CardDefinition.Target.ENEMY:
			return "敌人"
		_:
			return "无"


func _describe(effect: CardEffectDefinition) -> String:
	var label: String = KIND_LABELS.get(effect.kind, "未知效果(%d)" % effect.kind)
	var parts: PackedStringArray = [label]
	match effect.kind:
		CardEffectDefinition.Kind.DAMAGE:
			parts.append("%d 点" % effect.amount)
			if effect.hit_count > 1:
				parts.append("× %d 段" % effect.hit_count)
		CardEffectDefinition.Kind.DAMAGE_SELF:
			parts.append("%d 点（负数为回复）" % effect.amount)
		CardEffectDefinition.Kind.APPLY_STATUS, \
		CardEffectDefinition.Kind.APPLY_ENEMY_STATUS:
			parts.append("`%s` × %d" % [effect.status_id, effect.amount])
		CardEffectDefinition.Kind.GAIN_ENERGY, \
		CardEffectDefinition.Kind.GAIN_NEXT_TURN_ENERGY, \
		CardEffectDefinition.Kind.GAIN_TEMPORARY_ENERGY:
			parts.append("%d 点（%s / %s）" % [
				effect.amount, _energy_mode_label(effect.energy_mode), _energy_pool_label(effect.energy_pool)
			])
		CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL, \
		CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_MAX_HEALTH, \
		CardEffectDefinition.Kind.HEAL_PERCENT_LOST:
			parts.append("%d%%" % effect.amount)
		CardEffectDefinition.Kind.STEAL_STAT:
			parts.append("%d" % effect.amount)
		_:
			if effect.amount != 0:
				parts.append("%d" % effect.amount)
	if effect.duration_turns > 0:
		parts.append("持续 %d 回合" % effect.duration_turns)
	if effect.amount2 != 0:
		parts.append("第二数值 %d" % effect.amount2)
	if effect.apply_to_all:
		parts.append("作用于全体")
	return "，".join(parts)


func _coefficients(effect: CardEffectDefinition) -> String:
	var parts: PackedStringArray = []
	parts.append("amount=%d" % effect.amount)
	if effect.inject_bonus != 0:
		parts.append("inject_bonus=%d" % effect.inject_bonus)
	if effect.inject_threshold != 0:
		parts.append("inject_threshold=%d" % effect.inject_threshold)
	if effect.hit_count > 1:
		parts.append("hit_count=%d" % effect.hit_count)
	if effect.inject_hits_per_point != 0:
		parts.append("inject_hits_per_point=%d" % effect.inject_hits_per_point)
	if effect.duration_turns != 0:
		parts.append("duration_turns=%d" % effect.duration_turns)
	if effect.amount2 != 0:
		parts.append("amount2=%d" % effect.amount2)
	if effect.inject_bonus2 != 0:
		parts.append("inject_bonus2=%d" % effect.inject_bonus2)
	if effect.damage_source != CardEffectDefinition.DamageSource.FLAT:
		parts.append("damage_source=%s" % _damage_source_label(effect.damage_source))
	return " ".join(parts)


func _energy_mode_label(mode: int) -> String:
	match mode:
		CardEffectDefinition.EnergyMode.TEMPORARY:
			return "临时"
		CardEffectDefinition.EnergyMode.NEXT_TURN:
			return "下回合"
		_:
			return "常驻"


func _energy_pool_label(pool: int) -> String:
	match pool:
		CardEffectDefinition.EnergyPool.SECONDARY:
			return "第二池"
		CardEffectDefinition.EnergyPool.BOTH:
			return "两池"
		_:
			return "主池"


func _damage_source_label(source: int) -> String:
	match source:
		CardEffectDefinition.DamageSource.PERCENT_LOST_HP:
			return "已损生命百分比"
		CardEffectDefinition.DamageSource.PERCENT_STORED_BLOOD:
			return "存血百分比"
		_:
			return "固定值"


func _read_manual_body() -> String:
	var file := FileAccess.open(OUTPUT_PATH, FileAccess.READ)
	if file == null:
		return MANUAL_SEED
	var text := file.get_as_text()
	file.close()
	var begin := text.find(MANUAL_BEGIN)
	var end := text.find(MANUAL_END)
	if begin == -1 or end == -1 or end <= begin:
		return MANUAL_SEED
	return text.substr(begin + MANUAL_BEGIN.length(), end - begin - MANUAL_BEGIN.length()).strip_edges()