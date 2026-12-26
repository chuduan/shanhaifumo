extends RefCounted
class_name Battle

## 战斗阶段机、牌堆、敌人状态与数值结算；所有可调战斗数值存于 data 资源。

const COMBAT_RULES: CombatRules = preload("res://data/combat_rules.tres")
const IN_GAME_SETTINGS: InGameSettings = preload("res://data/in_game_settings.tres")

## 被动卡 id（见 [`09_cards.md`] 的云岚卡池）。被动卡不进牌堆，只按 id 挂效果。
const PASSIVE_QI_BODY_ORIGIN_FLOW := "qi_body_origin_flow"
const PASSIVE_FIVE_CALAMITIES := "five_calamities_of_malignant_qi"
const PASSIVE_YINYANG_WUJI := "yinyangwuji"
const PASSIVE_DAOHE_WUXING := "daohewuxing"
const WANGYIN_ROLE_ID := "wangyinshaonian"
const WANGYIN_CARD_SCRIPT := preload("res://scripts/wangyin_card_definition.gd")

## 风压档位名（下标即 `wind_pressure`）。
const WIND_PRESSURE_NAMES: Array[String] = ["微风", "劲风", "狂风"]
## 风压的来源敌人（山挥）：它死亡后风压消散。
const SHANHUI_ENEMY_ID := "shanhui"
## 䖺䗤（旱兆的来源）：它倒下后清空玩家的旱兆层数。
const TIAORONG_ENEMY_ID := "tiaorong"
## 蜚的绝境场地名（下标即 `fei_field`）。
const FEI_FIELD_NAMES: Array[String] = ["无场地", "竭水之域", "死草之域", "大疫之域"]
## 场地的来源敌人（蜚）：它倒下后场地与场地状态一并清除。
const FEI_ENEMY_ID := "fei"
## 诸怀本体与三个器官的敌人 id（器官全部清空时解除本体的「无实体」）。
const ZHUHUAI_ENEMY_ID := "zhuhuai"
const ZHUHUAI_ORGAN_IDS: Array[String] = [
	"zhuhuai_horn", "zhuhuai_eye", "zhuhuai_ear"]
## 鼓 / 钦䲹（双神共战）：死亡后战场留下减益，两者都存活时才判定「帝乃戮之」。
const GU_ENEMY_ID := "gu"
const QINPEI_ENEMY_ID := "qinpei"

## 阶段改变时发出（参数是 `Phase`）。
signal phase_changed(next_phase: int)
## 一条战斗日志。
signal logged(message: String)
## 手牌变化（界面据此刷新手牌与牌堆数字）。
signal hand_changed()
signal enemy_states_changed()
signal pollution_changed()
signal player_status_changed
## 一念 50% 神魔进化完成。
signal yinian_evolved
## 现世本我：需要玩家从抽到的两张里选择弃牌。
signal xianshi_choice_required(cards: Array)
signal play_choice_required(cards: Array)
## 每个伤害段/格挡段/回血都会发一次；interval/lifetime 为 0 时用设置默认值。
signal combat_number(kind: String, target: String, index: int, amount: int, interval: float, lifetime: float)
## 玩家攻击对某个敌人造成的一次完整结算（视觉层专用）。
## 每次 `_damage_enemy()` / `_damage_enemy_direct()` 只发一次，绝不按 block/damage 拆成两次；
## 持续伤害（流血、灼烧、旱兆等）不发。`amount` 是护盾扣除前的原始伤害，
## `health_loss` 是实际掉血，`hit_index/hit_total` 由多段攻击循环传入，供连击档位判定。
signal enemy_hit_visual(index: int, amount: int, absorbed: int, health_loss: int, hit_index: int, hit_total: int)
## 敌人攻击命中玩家的一次完整结算（视觉 / 音效层专用）。
## 每次 `_apply_enemy_action()` 的伤害段发一次；护盾完全吸收也算命中，多段攻击每段一次。
## 持续伤害（流血、中毒、缠绞等）不发；`index` 是攻击者下标。
signal player_hit_visual(index: int, amount: int, absorbed: int, health_loss: int, hit_index: int, hit_total: int)
## 玩家实际获得护盾时发出；实际增加量 > 0 才发。
signal player_shield_gained(amount: int)
## 一张卡真正打出并完成结算后发出；只供视觉层使用，不改结算。
signal card_resolved(card: CardDefinition)
## 「进度」变化（造成 / 受到伤害累积、或攒够阈值换能量）时发出，界面据此刷新 HUD。
signal progress_changed()
## 秘技释放条件 / 冷却进度变化；界面据此刷新按钮计数与悬浮。
signal ultimate_progress_changed()
signal combat_ended(victory: bool)

## 一局战斗的全部阶段，顺序与 [`01_core_loop.md`] 一致。
enum Phase {
	NOT_STARTED,
	## 玩家回合
	PLAYER_TURN_START,
	PLAYER_DRAW,
	PLAYER_PLAY,
	PLAYER_RESOLVE,
	PLAYER_DISCARD,
	## 敌人回合
	ENEMY_TURN_START,
	ENEMY_ACT,
	ENEMY_TURN_END,
	## 已结束
	FINISHED,
}

enum CombatResult {
	NONE,
	VICTORY,
	DEFEAT,
}

## 四个牌堆（规则见 [`09_cards.md`]）。
var piles := CardPiles.new()

## **有序抽牌**开关：`true` 时本场从抽牌堆按顺序取牌（卡组顺序即牌序）。
## 只有新手教程关的前几阶段会打开它；正式战斗保持随机抽牌。
## 必须在 `start()` **之前**设置，`start()` 会把它带进 `piles.start_battle()`。
var force_ordered_draw: bool = false

## **死亡拦截**：污染值满时先调用它，返回 `true` 表示「已复活、别结束战斗」。
## 新手教程用它实现「教程内死亡清空污染并复活」；正式战斗里它无效（Callable 为空），
## 所以败北流程与原先完全一致。
var defeat_interceptor: Callable

## 当前角色（取自它的抽牌数、能量、卡组）。
var role: RoleDefinition
## 本场难度（开战时传入）；null = 普通（倍率 1.0）。
var difficulty: DifficultyLevelDefinition
var _difficulty_damage_multiplier: float = 1.0
var _difficulty_health_multiplier: float = 1.0

## 当前能量。开局 = `RoleDefinition.starting_energy`，此后每个玩家回合开始时 +`energy_per_turn`；
## 成功释放目标卡时会扣除已提取并注入的炁，普通出牌不另收费用。
var energy: int = 0
## 当前能量中的临时部分；使用或回合结束时会消失。
var temporary_energy: int = 0
## **第二种能量**（无极 = 「阳」）。与 `energy` **分开计数**：开局 =
## `RoleDefinition.secondary_starting_energy`，此后每回合 +`secondary_energy_per_turn`。
## 角色只有一种能量时它恒为 0（见 `has_secondary_energy()`）。
var secondary_energy: int = 0

## 本回合已经打出的**非被动卡**张数；玩家回合开始时清零。
var cards_played_this_turn: int = 0
## 网瘾少年当前打出技能的低电伤害状态，仅在该次技能效果结算期间有效。
var _wangyin_low_battery_resolution: bool = false
## 本回合跳过敌方行动（一次性）。
var _skip_enemy_turn_once: bool = false
## 一键三连：卡牌 id → 档位（0/1/2 对应 0/20/40 电，3/6/12 伤害）。
var _sanjian_tier: Dictionary = {}
## 网瘾三被动：包浆层数 / 弹幕点数 / 单技能计数 / 满层待触发。
var _wy_baojang: int = 0
var _wy_barrage: int = 0
var _wy_skill_baojang: int = 0
var _wy_skill_barrage: int = 0
var _wy_baojang_pending: bool = false
## 断网重连：累计消耗 / 缓存层数 / 缓存剩余回合 / 单技能计数。
var _wy_spent_accum: int = 0
## 本场累计**实际支付**的电量；只用于「断网重连·全服掉线」的 200 点解锁，不被缓存消耗。
var _wy_total_spent: int = 0
var _wy_cache: int = 0
var _wy_cache_turns: int = 0
var _wy_skill_cache: int = 0
## 每场一次的致命保护是否已用。
var _wy_reconnect_used: bool = false
## 本轮网瘾：缓存本回合已获得层数 / 种子本回合增伤 / 滤芯回田本回合包浆标记。
var _wy_cache_gained_this_turn: int = 0
var _wy_seed_bonus_this_turn: int = 0
var _wy_lvxin_baojang_this_turn: bool = false
## 最近一次卡牌结算保存的形态（供卡牌特效按形态取名）。
var _last_resolved_cast_mode: String = "none"
## 本张牌从「蓄势」获得的攻防加值；只在本张牌结算期间存在。
var _card_stored_charge_bonus: int = 0
## 净世无量劫：本场累计造成伤害 / 格挡伤害 / 觉醒后施加的梵音。
var _jingshi_damage_dealt: int = 0
var _jingshi_damage_blocked: int = 0
var _jingshi_fanin: int = 0
## 云岚「云流绝炁」：本场累计打出的高注入主动卡张数（注入点数 ≥ 条件的注入阈值）；释放后清零。
var _yunlan_high_injection_plays: int = 0
## 一念：觉醒值（0-100）、伤害累计余数、路线（god/demon）、已发放阶段。
var _yinian_awaken: int = 0
var _yinian_accum: int = 0
var _yinian_route: String = ""
var _yinian_stage_given: int = 0
var _nine_lives_turns: int = 0
var _nine_lives_bonus: int = 0
## 一念阶段标记：神 75% 每回合属性削减；100% 终极形态。
var _yinian_god_reduction: bool = false
var _yinian_final_form: bool = false
var _yinian_final_god: bool = false
## 现世本我：待选择的牌与等待标记。
var _xianshi_cards: Array[CardDefinition] = []
var awaiting_xianshi: bool = false
var awaiting_play_choice: bool = false
var _play_choice_cards: Array[CardDefinition] = []
var _play_choice_chosen: CardDefinition
var _play_choice_source: String = "draw"
## 三选一选中的牌是「加入手牌」还是「直接打出」（来自 `CardDefinition.choice_to_hand`）。
var _play_choice_to_hand: bool = false
var _current_cast_card: CardDefinition
## 最近一次出牌实际支付的电量。
var _last_paid_amount: int = 0
## 假嘟：敌人额外行动一次（待触发）。
var _extra_enemy_action_pending: bool = false
var _wangyin_card_ready_rounds: Dictionary = {}

## 当前轮数，从 1 开始。
var round_number: int = 1

## 当前阶段。
var phase: Phase = Phase.NOT_STARTED

## 本次战斗造成的伤害总量。
var total_damage: int = 0

## 最近一次出牌造成的伤害。
var last_damage: int = 0
## 当前遭遇中的敌人状态。
var enemy_states: Array[BattleEnemyState] = []
## 玩家当前污染值与上限。
var pollution: int = 0
var pollution_max: int = 0
## 玩家劳役层数，猾褢被动与行动直接施加于玩家。
## 玩家状态栏（决策 #162）：状态从这里增删；下面的 `player_*` 是兼容旧代码的别名属性。
var player_status_bag: StatusBag = StatusBag.new()
const STATUS_CATALOG: StatusCatalog = preload("res://data/status_catalog.tres")

var player_labor: int:
	get: return player_status_bag.value_of("labor")
	set(value): _set_player_status("labor", value)
## 玩家虚弱剩余的玩家回合数。
var player_weak_turns: int:
	get: return player_status_bag.value_of("weak")
	set(value): _set_player_status("weak", value)
## 玩家流血层数，在玩家回合结算阶段按层数增加污染。
var player_bleed: int:
	get: return player_status_bag.value_of("bleed")
	set(value): _set_player_status("bleed", value)
## 待生效的眴目：敌人行动施加，下一个玩家回合开始时把「能量枯竭」压到该值。
var player_action_limit_pending: int:
	get: return player_status_bag.value_of("dazzle")
	set(value): _set_player_status("dazzle", value)
## 眴目生效的本玩家回合出牌硬上限；不受能量枯竭归零后超额出牌规则影响。
var _player_action_limit_this_turn: int = 0
## 「中毒」层数（三足鳖、相繇、玄蛇等）：玩家回合开始受到「层数」点伤害（按污染值结算），
## 然后层数 -1；不触发「玩家实际受伤」类效果。
var player_poison: int:
	get: return player_status_bag.value_of("poison")
	set(value): _set_player_status("poison", value)
## 「缠绞」层数（玄蛇）：玩家回合结束受到「层数」点伤害（按污染值结算），层数不自动减少。
var player_tangle: int:
	get: return player_status_bag.value_of("tangle")
	set(value): _set_player_status("tangle", value)
## 「旱兆」层数（䖺䗤）：玩家降低污染值时先被层数抵消，抵消多少消耗多少。
var player_drought: int:
	get: return player_status_bag.value_of("drought")
	set(value): _set_player_status("drought", value)
## 「恐惧」（朱獳「恐鸣」）：持有期间无法打出能造成伤害的牌；玩家回合结束消失。
var player_fear: bool:
	get: return player_status_bag.has("fear")
	set(value): _set_player_status("fear", 1 if value else 0)
## 「脆弱」层数（蜚「死草之域」、钦䲹死后的大兵）：玩家获得的护盾量 -50%，每回合结束 -1 层。
var player_fragile: int:
	get: return player_status_bag.value_of("fragile")
	set(value): _set_player_status("fragile", value)
## 「灼烧」层数（鼓「旱魃吐息」、鼓死后的大旱）：玩家回合结束受到「层数」点伤害（按污染值结算），
## 然后层数 -1。
var player_burn: int:
	get: return player_status_bag.value_of("burn")
	set(value): _set_player_status("burn", value)
## 蜚的绝境场地：0 无 / 1 竭水之域 / 2 死草之域 / 3 大疫之域（由「独眼换域」切换）。
var fei_field: int = 0
## 蜚本回合刚换过场地：换场回合不再额外施加每回合的 1 层。
var fei_just_shifted: bool = false

## 上一个玩家回合是否处于恐惧（朱獳「自詨」在敌人行动时判定）。
var player_feared_last_turn: bool = false
## 玩家护盾值，在下一玩家回合开始时清除。
var player_shield: int:
	get: return player_status_bag.value_of("shield")
	set(value): _set_player_status("shield", value)
## 战场风压档位：0 微风 / 1 劲风 / 2 狂风（山挥专属，山挥死亡后清除）。
var wind_pressure: int = 0
## 玩家伤害减免比例，在下一玩家回合开始时清除。
var player_damage_reduction_percent: int:
	get: return player_status_bag.value_of("damage_reduction")
	set(value): _set_player_status("damage_reduction", value)
## 玩家造成伤害与获得护盾的增幅，在下一玩家回合开始时清除。
var player_attribute_buff_percent: int:
	get: return player_status_bag.value_of("attribute_buff")
	set(value): _set_player_status("attribute_buff", value)

# ---- 无极专属（决策 #112 / #114）----
## 「阴阳」标记：0 = 阳（每关开局），1 = 阴。打出注入阴 / 阳能量的卡后改变。
var yin_yang_state: int:
	get: return player_status_bag.value_of("yin_yang")
	set(value): _set_player_status("yin_yang", value)
## 「五行」标记：`CardDefinition.Element` 的值（0 = 无）。打出一张卡后改成该卡的五行。
var element_state: int:
	get: return player_status_bag.value_of("five_elements")
	set(value): _set_player_status("five_elements", value)
## 力量：每点使攻击牌的每段**基础伤害** +1（兑·幻泽「夺取」可获得）。
var player_temporary_strength: int:
	get: return player_status_bag.value_of("temp_strength")
	set(value): _set_player_status("temp_strength", value)
var player_strength: int:
	get: return player_status_bag.value_of("strength")
	set(value): _set_player_status("strength", value)
## 敏捷：每点使生成的护盾 +1，**先于百分比增减**（决策 #112）。
var player_agility: int:
	get: return player_status_bag.value_of("agility")
	set(value): _set_player_status("agility", value)
## 「土生金」剩余回合数：>0 时造成的伤害 +4%（**每层不叠加**，层数 = 持续回合数，决策 #137）。
var earth_metal_turns: int = 0
## 「金生水」剩余回合数：>0 时受到的伤害 -4%（同上，层数 = 持续回合数）。
var metal_water_turns: int = 0
## 存血：坤·黄裳记录的本回合损失的生命值。
var stored_blood: int:
	get: return player_status_bag.value_of("stored_blood")
	set(value): _set_player_status("stored_blood", value)
var _storing_blood: bool = false
## 跨回合保留的那部分护盾：玩家回合开始清盾时它会留下（决策 #112）。
var retained_shield: int:
	get: return player_status_bag.value_of("eternal_shield")
	set(value): _set_player_status("eternal_shield", value)
## 「伤害减免」剩余回合数；>0 时不在玩家回合开始清除。
var player_damage_reduction_turns: int:
	get: return player_status_bag.turns_of("damage_reduction")
	set(value): player_status_bag.set_turns("damage_reduction", value)
## 巽·申命：下一张卡额外打出一次；额外那一次会「附带」这么多点阴。
var extra_cast_pending: bool = false
var extra_cast_yin_bonus: int = 0
## 风像残影：当前生命、最大生命与复制效能（0 = 没有残影）。
var clone_health: int = 0
var clone_max_health: int = 0
var clone_efficiency_percent: int = 0
## 本轮已经打出的伤害总量（乾·潜龙在敌人回合结束时按比例回响）。
var damage_dealt_this_round: int = 0
## 「惊雷启蛰·计数」剩余回合；归零时移除所有敌人的惊雷启蛰。
var thunder_count_turns: int:
	get: return player_status_bag.value_of("thunder_count")
	set(value): _set_player_status("thunder_count", value)
## 黄裳：剩余回合内「受到的污染值」转为存血。
var yellow_robe_turns: int:
	get: return player_status_bag.value_of("huangshang")
	set(value): _set_player_status("huangshang", value)
## 水镜：剩余回合内损失护盾时反击来源。
var water_mirror_turns: int:
	get: return player_status_bag.value_of("water_mirror")
	set(value): _set_player_status("water_mirror", value)
## 申命：还能让几张打出的卡额外打一次。
var shenming_layers: int:
	get: return player_status_bag.value_of("shenming")
	set(value): _set_player_status("shenming", value)
## 潜龙·守：本轮受伤的 X% 转化为所有敌人的潜龙·攻。
var hidden_dragon_guard_percent: int:
	get: return player_status_bag.value_of("hidden_dragon_guard")
	set(value): _set_player_status("hidden_dragon_guard", value)

## 内部：防止「惊雷启蛰」在它自己造成的伤害里无限递归。
var _triggering_enemy_change: bool = false
## 内部：当前这条效果是否强制作用于全体敌人（`CardEffectDefinition.apply_to_all`）。
var _huangquan_settling: bool = false
var _last_effect_damage: int = 0
var _effect_force_all: bool = false
## 「阴阳无极·相合」给**本张卡**的临时增强百分比，结算完这张卡后清零。
var _effect_bonus_percent: int = 0
var _cast_bonus_percent: int = 0
## 上一张带五行标记的卡的五行（「道合五行」用）；0 = 还没有。
var last_card_element: int = 0
## 玩家属性增幅的剩余回合数；>0 时不在玩家回合开始清除（「生金」用，万炁归元仍是 0）。
var player_attribute_buff_turns: int:
	get: return player_status_bag.turns_of("attribute_buff")
	set(value): player_status_bag.set_turns("attribute_buff", value)
## 下个玩家回合开始时获得的炁。
var pending_energy: int = 0
## 鹿蜀奇遇带来的力量（跨战斗保留至本关结束）与荆棘（本场战斗）。
var event_strength: int = 0
var event_thorns: int = 0
## 赤尾引火：本局内每段命中施加的灼烧层数。
var run_burn_per_hit: int = 0
## 白首夺髓的一次性污染保护。
var event_pollution_protection_value: int = 0
var event_double_opening_attacks: bool = false
var _skip_first_player_turn: bool = false
## 五关奇遇的本场战斗修饰与回合触发状态。
var _event_enemy_first_attack_bonus: int = 0
var _event_first_turn_end_health_loss: int = 0
var _shiyi_triggered_this_turn: bool = false
var _player_burn_source_index: int = -1

## **能量枯竭**的层数 = 本回合还剩几张正常出牌额度（见 [`02_entities.md`] 的状态约定）。
## 开局与每个玩家回合开始时重置为角色的**出牌数**（`RoleDefinition.max_cards_per_turn`），
## 每成功打出一张非被动卡减 1；归零后仍能出牌，但每张超额卡受到最大污染值 5% 的伤害。
## 角色没有出牌数时不拥有此状态。
## **不可移除**：它不在 `CombatRules.negative_player_status_ids` 里，所以「静炁凝神」不会选中它。
var player_energy_depletion: int:
	get: return player_status_bag.value_of("energy_depletion")
	set(value): _set_player_status("energy_depletion", value)

## **进度**：造成或受到 1 点**实际伤害**累积 `role.progress_per_damage` 点，攒够
## `role.progress_per_energy` 点自动换 1 点能量（余数保留，见 [`03_rules.md`]）。
## **每场战斗从 0 开始**（`start()` / `_finish_combat()` 都清零）；阈值为 0 的角色不启用。
var progress: int:
	get: return player_status_bag.value_of("progress")
	set(value): _set_player_status("progress", value)

## 本场战斗装配的**被动卡**（来自卡组的 `passive_card`，不进入牌堆）。
var passive_card: CardDefinition
## **开局卡组快照**（决策 #265）：开战时带入的整套牌——被动卡（若有）置首，
## 随后是 `DeckDefinition.expand()` 展开后的全部主动卡（同卡按张数重复，保持卡组条目顺序）。
## 战斗中抽牌 / 弃牌 / 进化 / 神魔替换都不会改写它；供局内「卡组」查看弹层只读展示。
var opening_deck_cards: Array[CardDefinition] = []
## 「煞炁五劫」的进度：已使用炁对 `calamities_qi_per_strike` 的余数（0 到 阈值-1）。
var passive_qi_progress: int = 0
## 「炁体源流」本回合锁定的增伤 / 减伤值：**玩家回合开始、拿到本回合的炁之后计算一次**，
## 之后整个玩家回合都不再变（出炁、提取、注入都不影响）。见 `_refresh_passive_qi_snapshot()`。
var passive_damage_bonus_value: int = 0
var passive_damage_reduction_value: int = 0

var _encounter_active: bool = false
var _combat_result: CombatResult = CombatResult.NONE
var _active_target_index: int = -1

## 正在瞄准的卡（`begin_aim()` 之后、`release_aim()` / `cancel_aim()` 之前）。
## 它**仍然属于手牌**，所以四个牌堆的张数守恒不会被破坏。
var _aimed_card: CardDefinition
## 已提取、尚未因卡牌使用而消耗的炁。
var _extracted_points: int = 0
var _extracted_temporary_points: int = 0
var _extracted_energy_temporary_flags: Array[bool] = []
## 每个已提取点来自哪一池能量（0 = 主能量，1 = 第二种能量），与提取顺序一一对应。
var _extracted_energy_kinds: Array[int] = []
var _ultimate_used_round: int = -1
## 本场战斗已使用过的「每场一次」秘技 ID（`UltimateDefinition.once_per_battle`）。
var _ultimate_used_once_ids: Dictionary = {}
## 开发者控制台临时解锁的秘技 ID；只在本场战斗绕过解封条件，不改真实进度。
var _dev_unlocked_ultimate_id: String = ""
## 瞄准态开始的时刻（`Time.get_ticks_msec()`），供看门狗判断是否卡在「举着一张牌」。
var _aim_started_msec: int = 0
## 出牌结算的重入闸门：结算期间再次进入 `play_card()` / `release_aim()` 直接拒绝，
## 防止信号回调递归导致界面假死（见 04_combat.md「出牌流程防护」）。
var _is_settling: bool = false
## 结算开始时刻（`Time.get_ticks_msec()`），供结算看门狗判断是否卡在「正在结算」。
var _settling_started_msec: int = 0
## 却邪步的层数（按敌人下标），叠到上限触发沉默后清零；与 `stat_reduction` 分开记。
var _qiesha_layers: Dictionary = {}


## **战斗开始**（[`04_combat.md`] 生命周期第 1 步）：
## 卡组里的卡全部进抽牌堆、其余三堆清空 → 取开局能量 → 进入第一轮玩家回合。
## `starting_energy_override` 非负时覆盖角色的开局能量；
## `starting_pollution_override` 非负时覆盖开局污染值（污染值像炁一样跨战斗保留）。
func start(new_role: RoleDefinition,
		enemy_ids: PackedStringArray = PackedStringArray(),
		starting_energy_override: int = -1,
		deck_override: DeckDefinition = null,
		starting_pollution_override: int = -1,
		event_option: EventOptionDefinition = null,
		new_run_burn_per_hit: int = 0,
		starting_event_strength_override: int = -1,
		new_difficulty: DifficultyLevelDefinition = null) -> bool:
	difficulty = new_difficulty
	_difficulty_damage_multiplier = difficulty.enemy_damage_multiplier \
		if difficulty != null else 1.0
	_difficulty_health_multiplier = difficulty.enemy_health_multiplier \
		if difficulty != null else 1.0
	var starting_deck := deck_override
	if starting_deck == null and new_role != null:
		starting_deck = new_role.deck
	if not enemy_ids.is_empty():
		if new_role == null or new_role.pollution_max <= 0 or starting_deck == null \
				or starting_deck.total_count() <= 0:
			push_error("已配置敌人遭遇需要有效角色生命上限与非空卡组。")
			return false
	var new_enemy_states: Array[BattleEnemyState] = []
	for enemy_id in enemy_ids:
		var behavior := EnemyBehavior.load_enemy(enemy_id)
		if behavior == null:
			push_error("遭遇中配置了不存在的敌人：%s" % enemy_id)
			return false
		var definition := behavior.get_combat_definition()
		if definition == null:
			return false
		new_enemy_states.append(BattleEnemyState.new(behavior, definition,
			_difficulty_health_multiplier))

	role = new_role
	enemy_states = new_enemy_states
	_encounter_active = not enemy_ids.is_empty()
	_combat_result = CombatResult.NONE
	pollution = 0
	pollution_max = role.pollution_max if role != null else 0
	if event_option != null:
		pollution_max = maxi(pollution_max + event_option.next_battle_pollution_max_delta, 1)
	if starting_pollution_override >= 0:
		pollution = starting_pollution_override
	player_status_bag.clear()
	player_labor = 0
	player_weak_turns = 0
	player_bleed = 0
	player_action_limit_pending = 0
	_player_action_limit_this_turn = 0
	player_poison = 0
	player_tangle = 0
	player_drought = 0
	player_fear = false
	player_feared_last_turn = false
	player_fragile = 0
	player_burn = 0
	fei_field = 0
	fei_just_shifted = false
	player_shield = 0
	wind_pressure = 0
	player_damage_reduction_percent = 0
	player_attribute_buff_percent = 0
	player_attribute_buff_turns = 0
	last_card_element = 0
	_cast_bonus_percent = 0
	yin_yang_state = 0
	element_state = 0
	player_strength = 0
	player_agility = 0
	stored_blood = 0
	_storing_blood = false
	retained_shield = 0
	player_damage_reduction_turns = 0
	extra_cast_pending = false
	clone_health = 0
	clone_max_health = 0
	clone_efficiency_percent = 0
	damage_dealt_this_round = 0
	thunder_count_turns = 0
	yellow_robe_turns = 0
	water_mirror_turns = 0
	shenming_layers = 0
	hidden_dragon_guard_percent = 0
	pending_energy = 0
	event_strength = starting_event_strength_override \
		if starting_event_strength_override >= 0 \
		else (event_option.next_battle_strength if event_option != null else 0)
	event_thorns = event_option.next_battle_thorns if event_option != null else 0
	run_burn_per_hit = maxi(new_run_burn_per_hit, 0)
	_skip_first_player_turn = event_option != null \
		and event_option.next_battle_skip_player_turn
	event_double_opening_attacks = event_option != null \
		and event_option.next_battle_double_opening_attacks
	event_pollution_protection_value = event_option.next_battle_pollution_protection_value \
		if event_option != null else 0
	_event_enemy_first_attack_bonus = event_option.next_battle_enemy_first_attack_bonus \
		if event_option != null else 0
	_event_first_turn_end_health_loss = event_option.next_battle_first_turn_end_health_loss \
		if event_option != null else 0
	_shiyi_triggered_this_turn = false
	_player_burn_source_index = -1
	_apply_event_starting_statuses(event_option)
	round_number = 1
	total_damage = 0
	last_damage = 0
	_last_resolved_cast_mode = "none"
	_reset_jingshi_progress()
	_yunlan_high_injection_plays = 0
	_aimed_card = null
	_extracted_points = 0
	_extracted_temporary_points = 0
	_extracted_energy_temporary_flags.clear()
	_extracted_energy_kinds.clear()
	temporary_energy = 0
	secondary_energy = role.secondary_starting_energy if role != null else 0
	_wangyin_low_battery_resolution = false
	_wangyin_card_ready_rounds.clear()
	_wy_baojang = 0
	_wy_barrage = 0
	_wy_skill_baojang = 0
	_wy_skill_barrage = 0
	_wy_baojang_pending = false
	_wy_spent_accum = 0
	_wy_total_spent = 0
	_wy_cache = 0
	_wy_cache_turns = 0
	_wy_skill_cache = 0
	_wy_reconnect_used = false
	_wy_cache_gained_this_turn = 0
	_wy_seed_bonus_this_turn = 0
	_wy_lvxin_baojang_this_turn = false
	cards_played_this_turn = 0
	player_energy_depletion = _cards_per_turn()
	_ultimate_used_round = -1
	_ultimate_used_once_ids.clear()
	_dev_unlocked_ultimate_id = ""
	_active_target_index = -1
	_aim_started_msec = 0
	_is_settling = false
	_settling_started_msec = 0
	_qiesha_layers.clear()
	passive_card = starting_deck.passive_card if starting_deck != null else null
	passive_qi_progress = 0
	progress = 0
	passive_damage_bonus_value = 0
	passive_damage_reduction_value = 0
	var deck: Array[CardDefinition] = []
	if starting_deck != null:
		deck = starting_deck.expand()
	# 开局卡组快照（决策 #265）：被动卡置首，其余按张数展开；之后牌堆怎么流转都不改它。
	opening_deck_cards.clear()
	if passive_card != null:
		opening_deck_cards.append(passive_card)
	opening_deck_cards.append_array(deck)
	piles.start_battle(deck, force_ordered_draw)
	energy = role.starting_energy if role != null else 0
	if starting_energy_override >= 0:
		energy = starting_energy_override
	if role != null and not role.uses_energy:
		# 不使用能量的角色（一念）不允许任何入口带入能量，HUD 只显示觉醒值。
		energy = 0
		temporary_energy = 0
		secondary_energy = 0
	for enemy_state in enemy_states:
		enemy_state.behavior.on_combat_start(enemy_state.definition)
		_apply_starting_statuses(enemy_state)
		if enemy_state.definition.starting_labor_gain > 0:
			_gain_labor(enemy_state.definition.starting_labor_gain)
	enemy_states_changed.emit()
	pollution_changed.emit()
	player_status_changed.emit()
	_log("战斗开始：卡组 %d 张全部进抽牌堆，开局%s %d 点、污染 %d/%d，敌人 %d 名。" % [
		deck.size(), _energy_name(), energy, pollution, pollution_max, enemy_states.size()])
	if has_secondary_energy():
		_log("战斗开始：开局%s %d 点。" % [
			secondary_energy_name(), secondary_energy])
	hand_changed.emit()
	_apply_event_start_health_loss(event_option)
	if _combat_result != CombatResult.NONE:
		return true
	_enter_phase(Phase.PLAYER_TURN_START)
	return true


## 出牌。**只允许在出牌阶段**，且这张牌必须在手牌里。
## 打出的牌进弃牌堆，效果**立刻结算**（[`01_core_loop.md`] 的「出牌即时生效」）。
## **带目标的卡不要用它**：先 `begin_aim()` → 瞄准 → `release_aim()`。
func play_card(card: CardDefinition) -> bool:
	if _is_settling:
		_log("上一张牌还在结算中，忽略这次出牌。")
		return false
	if phase != Phase.PLAYER_PLAY:
		_log("现在不是出牌阶段，不能出牌。")
		return false
	if not can_play_more_cards():
		_log("本回合已达到行动次数上限，不能再出牌了。")
		return false
	if card == null or not piles.hand.has_card(card):
		_log("这张牌不在手牌里，不能出牌。")
		return false
	if not can_play_card(card):
		_log("电量不足或卡牌仍在冷却，不能打出「%s」。" % card.display_name)
		return false
	if player_fear and _card_can_damage(card):
		_log("恐惧：本回合无法打出能造成伤害的牌。")
		return false
	if _has_downed_enemy() and _card_can_damage(card):
		_log("%s 正在倒地，本回合只能进行非攻击行动。" % _downed_enemy_name())
		return false
	if card.needs_target_for_mode(_mode_name_for(card)):
		_log("「%s」需要指定目标，不能直接打出。" % card.display_name)
		return false
	if not piles.play_card(card):
		return false
	_is_settling = true
	_current_cast_card = card
	_settling_started_msec = Time.get_ticks_msec()
	if COMBAT_RULES != null and COMBAT_RULES.log_card_resolution:
		_log("出牌诊断：%s（阶段 %d，能量 %d/%d，污染 %d）。" % [
			card.card_id, phase, energy, secondary_energy, pollution])
	_wangyin_low_battery_resolution = _pay_wangyin_card_cost(card)
	var injected := _extracted_points
	_note_yunlan_high_injection_play(card, injected)
	_record_wuji_secret_technique_form(card)
	var overplayed := _consume_energy_depletion()
	if overplayed and _apply_energy_depletion_overplay_damage():
		_finish_card_resolution()
		return true
	last_damage = 0
	_log("打出「%s」（注入 %d 点%s）。" % [
		card.display_name, injected, _energy_name()])
	_apply_effects(card, injected)
	# 结算完这张牌后，把「阴阳 / 五行」状态推进到这张牌所用的形态；
	# 之后不出新牌就一直沿用（无注入或阴阳同点时不改变状态）。
	_apply_card_state_markers(card)
	_spend_qi_for_passive(injected)
	_clear_extracted_energy()
	_finish_card_resolution()
	hand_changed.emit()
	return true


## **拿起**一张手牌：它**留在手牌里**（四堆守恒不破），只是界面把它浮到屏幕中央。
## 带目标的卡要在瞄准后 `release_aim(目标)`；不需要目标的卡也是拿起后再单击释放（`release_aim()`）。
## 已提取的能量保留为待注入状态；使用卡牌时注入，取消后仍可继续携带。
func begin_aim(card: CardDefinition) -> bool:
	if _is_settling:
		_log("上一张牌还在结算中，暂时不能拿起新的牌。")
		return false
	if phase != Phase.PLAYER_PLAY:
		_log("现在不是出牌阶段，不能出牌。")
		return false
	# 先判次数上限再拿起：否则牌被举到中场后 `release_aim()` 才拒绝，界面会卡在瞄准态。
	if not can_play_more_cards():
		_log("本回合已达到行动次数上限，不能再出牌了。")
		return false
	if card == null or not piles.hand.has_card(card):
		_log("这张牌不在手牌里，不能出牌。")
		return false
	if not can_play_card(card):
		_log("电量不足或卡牌仍在冷却，不能使用「%s」。" % card.display_name)
		return false
	if player_fear and _card_can_damage(card):
		_log("恐惧：本回合无法打出能造成伤害的牌。")
		return false
	if _has_downed_enemy() and _card_can_damage(card):
		_log("%s 正在倒地，本回合只能进行非攻击行动。" % _downed_enemy_name())
		return false
	if not card.needs_target_for_mode(_mode_name_for(card)):
		_log("拿起「%s」（待注入 %d 点%s）：再次单击释放。" % [
			card.display_name, _extracted_points, _energy_name()])
	else:
		_log("拿起「%s」（待注入 %d 点%s，预计伤害 %d）：移动到目标上释放。" % [
			card.display_name, _extracted_points, _energy_name(), aimed_damage()])
	_aimed_card = card
	_aim_started_msec = Time.get_ticks_msec()
	return true


## 从当前能量中提取 1 点，等待注入下一张瞄准的卡。
## `kind` 0 = 主能量（云岚的炁 / 无极的阴），1 = 第二种能量（无极的阳）——两池**分开计数**。
func extract_point(kind: int = 0) -> bool:
	if phase != Phase.PLAYER_PLAY or _aimed_card != null:
		return false
	if role != null and (role.role_id == WANGYIN_ROLE_ID or not role.uses_energy):
		return false
	# 没有「阴阳无极」被动卡时，阴 / 阳**不能同时提取**：切换种类会先退回另一种已提取的点数（决策 #137）。
	if not has_passive_card(PASSIVE_YINYANG_WUJI):
		var other_kind := 1 - kind
		if _extracted_energy_kinds.has(other_kind):
			while cancel_extraction(other_kind):
				pass
			_log("没有「阴阳无极」：已退回全部%s，改为提取%s。" % [
				energy_name_of_kind(other_kind), energy_name_of_kind(kind)])
	if kind == 1:
		if secondary_energy <= 0:
			_log("没有%s可提取了。" % secondary_energy_name())
			return false
		secondary_energy -= 1
		_extracted_points += 1
		_extracted_energy_temporary_flags.append(false)
		_extracted_energy_kinds.append(1)
		_log("提取 1 点%s（待注入 %d 点）。" % [secondary_energy_name(), _extracted_points])
		return true
	if energy <= 0:
		_log("没有%s可提取了。" % _energy_name())
		return false
	energy -= 1
	_extracted_points += 1
	var extracted_temporary := temporary_energy > 0
	_extracted_energy_temporary_flags.append(extracted_temporary)
	_extracted_energy_kinds.append(0)
	if extracted_temporary:
		temporary_energy -= 1
		_extracted_temporary_points += 1
	_log("提取 1 点%s（待注入 %d 点）。" % [_energy_name(), _extracted_points])
	return true


## 退还 1 点已提取、尚未注入卡牌的能量。
## `kind` 指定要退还给哪一池；**必须与当初提取的那一点同池**，否则会凭空造能量。
func cancel_extraction(kind: int = 0) -> bool:
	if _aimed_card != null or _extracted_points <= 0:
		return false
	if not _extracted_energy_kinds.has(kind):
		return false
	var restore_index := _extracted_energy_kinds.rfind(kind)
	_extracted_energy_kinds.remove_at(restore_index)
	var restored_temporary: bool = _extracted_energy_temporary_flags[restore_index]
	_extracted_energy_temporary_flags.remove_at(restore_index)
	_extracted_points -= 1
	if kind == 1:
		secondary_energy += 1
		_log("取消提取，退回 1 点%s（剩余待注入 %d 点）。" % [
			secondary_energy_name(), _extracted_points])
		return true
	energy += 1
	if restored_temporary:
		temporary_energy += 1
		_extracted_temporary_points -= 1
	_log("取消提取，退回 1 点%s（剩余待注入 %d 点）。" % [
		_energy_name(), _extracted_points])
	return true


## 退还全部已提取、尚未注入的能量（阴 / 阳两池都退）；返回实际退还的点数。
func cancel_all_extractions() -> int:
	var returned := 0
	while cancel_extraction(0):
		returned += 1
	while cancel_extraction(1):
		returned += 1
	return returned


## **取消瞄准**：卡牌留在手牌，已提取的炁保留并可继续携带。
func cancel_aim() -> void:
	if _aimed_card == null:
		return
	var card := _aimed_card
	_aimed_card = null
	_aim_started_msec = 0
	_log("取消使用「%s」，保留待注入的 %d 点%s。" % [
		card.display_name, _extracted_points, _energy_name()])


## 瞄准态已经持续了多少秒（没有瞄准时为 0）；供 `InGame` 的看门狗判断是否卡住。
func aim_stuck_seconds() -> float:
	if _aimed_card == null or _aim_started_msec <= 0:
		return 0.0
	return float(Time.get_ticks_msec() - _aim_started_msec) / 1000.0


## 看门狗判定：瞄准是否已超过 `CombatRules.aim_stuck_watchdog_seconds`。
## 只做判断、不改状态——由 `InGame` 调 `_cancel_aim()`，才能把卡退回手牌、炁飞回轨道。
func aim_watchdog_expired() -> bool:
	if _aimed_card == null or COMBAT_RULES == null:
		return false
	var limit := COMBAT_RULES.aim_stuck_watchdog_seconds
	if limit <= 0.0:
		return false
	return aim_stuck_seconds() >= limit


## 结算后的自净：能量 / 污染不允许为负，能量再夹一次上限。
## 正常流程用不到；放在这里是兜底——某张卡把数值写成负数时，
## 界面不会因为「负数能量」卡在无法出牌的死状态（见 docs/bug解决.md）。
func _sanitize_player_resources() -> void:
	energy = maxi(energy, 0)
	secondary_energy = maxi(secondary_energy, 0)
	player_energy_depletion = maxi(player_energy_depletion, 0)
	pollution = maxi(pollution, 0)
	_clamp_energy_to_max()


## **使用拿起的卡**：进弃牌堆、注入全部已提取的炁并结算效果。
## 带目标的卡必须给一个存活敌人；不需要目标的卡传 `null` 即可。
func release_aim(target: Node = null, target_index: int = -1) -> bool:
	if _is_settling:
		_log("上一张牌还在结算中，忽略这次释放。")
		return false
	if _aimed_card == null:
		return false
	if _play_choice_chosen != null and _aimed_card == _play_choice_chosen:
		var choice_needs_target := _aimed_card.needs_target_for_mode(_mode_name_for(_aimed_card))
		if choice_needs_target and _encounter_active and not _is_live_enemy(target_index):
			return false
		var choice_card := _aimed_card
		_aimed_card = null
		_active_target_index = target_index
		# 三选一：打出前能量枯竭 +1，随后按正常出牌消耗 1 层。
		player_energy_depletion += 1
		var depletion_before_consume := player_energy_depletion
		var choice_overplayed := _consume_energy_depletion()
		# 无出牌次数上限的角色不会走上面的扣层逻辑，这里保证仍消耗 1 层。
		if player_energy_depletion == depletion_before_consume:
			player_energy_depletion = maxi(player_energy_depletion - 1, 0)
			choice_overplayed = false
		player_status_changed.emit()
		if choice_overplayed and _apply_energy_depletion_overplay_damage():
			_return_unchosen_choice_cards(choice_card)
			_play_choice_chosen = null
			_active_target_index = -1
			return true
		# 选中的卡按「正常出牌」完整结算（决策 #305）：先入弃牌堆、放回没选中的牌，
		# 再补结算闸门与 `_current_cast_card`——次序与 `play_card` 一致。
		# 否则现世本我族卡（往生溯回把自己从弃牌堆选出来打）会因
		# `_current_cast_card` 为空落回基础「抽2选1弃」分支；且嵌套三选一会清空
		# `_play_choice_cards`，外层未选中的牌必须在此之前归还，否则直接丢失。
		piles.discard_pile.add_card(choice_card)
		_return_unchosen_choice_cards(choice_card)
		_is_settling = true
		_current_cast_card = choice_card
		_settling_started_msec = Time.get_ticks_msec()
		_apply_card_state_markers(choice_card)
		_apply_effects(choice_card, 0)
		_active_target_index = -1
		_finish_card_resolution()
		_play_choice_chosen = null
		hand_changed.emit()
		player_status_changed.emit()
		return true
	if not can_play_more_cards():
		_log("本回合已达到行动次数上限，不能再出牌了。")
		cancel_aim()
		return false
	var needs_target := _aimed_card.needs_target_for_mode(_mode_name_for(_aimed_card))
	if needs_target and _encounter_active and not _is_live_enemy(target_index):
		_log("释放失败：必须指定一名仍在战斗中的敌人。")
		return false
	var card := _aimed_card
	if not can_play_card(card):
		_log("电量不足或卡牌仍在冷却，不能释放「%s」。" % card.display_name)
		# 牌不能打出去就退回手牌，别让界面一直停在瞄准态。
		cancel_aim()
		return false
	if not piles.play_card(card):
		cancel_aim()
		return false
	_is_settling = true
	_current_cast_card = card
	_settling_started_msec = Time.get_ticks_msec()
	if COMBAT_RULES != null and COMBAT_RULES.log_card_resolution:
		_log("出牌诊断：%s（阶段 %d，能量 %d/%d，污染 %d）。" % [
			card.card_id, phase, energy, secondary_energy, pollution])
	_wangyin_low_battery_resolution = _pay_wangyin_card_cost(card)
	var injected := _extracted_points
	_note_yunlan_high_injection_play(card, injected)
	_aimed_card = null
	_aim_started_msec = 0
	_record_wuji_secret_technique_form(card)
	var overplayed := _consume_energy_depletion()
	if overplayed and _apply_energy_depletion_overplay_damage():
		_active_target_index = -1
		_finish_card_resolution()
		return true
	_active_target_index = target_index
	last_damage = 0
	_log("对%s释放「%s」（注入 %d 点）。" % [
		_target_label(target), card.display_name, injected])
	_apply_effects(card, injected)
	_apply_card_state_markers(card)
	_active_target_index = -1
	_spend_qi_for_passive(injected)
	_clear_extracted_energy()
	_finish_card_resolution()
	hand_changed.emit()
	return true


## 正在瞄准的卡；没有在瞄准时为 null。
func aimed_card() -> CardDefinition:
	return _aimed_card


## 拿起的这张卡是否需要玩家指定敌人目标（不需要的卡单击一次拿起、再单击即释放）。
func aimed_card_needs_target() -> bool:
	return _aimed_card != null \
		and _aimed_card.needs_target_for_mode(_mode_name_for(_aimed_card))


## 已提取、尚未注入卡牌的点数。
func extracted_points() -> int:
	return _extracted_points


## 如果现在释放，会打出多少伤害（准星上显示的就是这个数）。
## 只统计 `DAMAGE` 类效果，包含注入加成与多段命中。
func aimed_damage() -> int:
	if _aimed_card == null:
		return 0
	return damage_of(_aimed_card, _extracted_points)


## 一张卡在给定注入点数下的伤害合计。
func damage_of(card: CardDefinition, injected: int) -> int:
	if card == null:
		return 0
	var total := 0
	for effect in card.effects:
		if effect == null:
			continue
		if effect.kind == CardEffectDefinition.Kind.DAMAGE:
			var amount := _player_damage_after_modifiers(
				_effect_value(effect, injected))
			var hits := maxi(
				effect.hit_count + effect.inject_hits_per_point * injected, 1)
			total += amount * hits
	return total


## 恐惧期间能否打出：只要这张卡带有能造成伤害的效果就不行。
func _card_can_damage(card: CardDefinition) -> bool:
	if card == null:
		return false
	for effect in card.effects:
		if effect == null:
			continue
		match effect.kind:
			CardEffectDefinition.Kind.DAMAGE, \
			CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES, \
			CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL, \
			CardEffectDefinition.Kind.DAMAGE_DIRECT:
				return true
	return false


## 结束出牌阶段（界面的「回合结束」按钮）。
## 之后自动推进；**弃牌阶段有手牌时会停下来等选择**（见 `is_discard_selectable()`）。
func end_turn() -> void:
	if phase != Phase.PLAYER_PLAY:
		_log("当前阶段不能结束回合。")
		return
	if _aimed_card != null:
		# 结束回合时还在瞄准：按取消使用处理，保留炁，随后统一退还未使用的提取点数。
		cancel_aim()
	cancel_all_extractions()
	_enter_phase(Phase.PLAYER_RESOLVE)


## 是否正在等玩家选择要丢弃的手牌（界面据此显示弃牌界面并收下选择）。
func is_discard_selectable() -> bool:
	return phase == Phase.PLAYER_DISCARD


## 确认弃牌：把 `indices`（手牌下标）指定的牌丢进弃牌堆，然后结束弃牌阶段。
## **可以一张都不选**——弃牌是可选操作（[`01_core_loop.md`] 不变量 1）。
func confirm_discard(indices: Array = []) -> bool:
	if phase != Phase.PLAYER_DISCARD:
		_log("当前阶段不能弃牌。")
		return false
	var hand := piles.hand.get_cards()
	var sorted_indices := indices.duplicate()
	sorted_indices.sort()
	sorted_indices.reverse()
	var discarded := 0
	for raw_index in sorted_indices:
		var index := int(raw_index)
		if index < 0 or index >= hand.size():
			continue
		if piles.discard_card(hand[index]):
			discarded += 1
	_log("弃牌阶段：丢弃 %d 张手牌，剩余 %d 张。" % [discarded, piles.hand.size()])
	hand_changed.emit()
	_end_discard_phase()
	return true


## 弃牌阶段的收尾：到期护盾、剩余临时炁，然后进入敌人回合。
func _end_discard_phase() -> void:
	_expire_temporary_energy()
	if role != null and role.role_id == WANGYIN_ROLE_ID:
		secondary_energy = 0
		player_status_changed.emit()
	_enter_phase(Phase.ENEMY_TURN_START)


## 是否正在等玩家出牌（界面据此决定「回合结束」按钮能不能点）。
func is_playable() -> bool:
	return phase == Phase.PLAYER_PLAY


## 角色是否还有**第二种能量**（无极的「阳」）。没有时第二种能量恒为 0，界面也不显示它。
func has_secondary_energy() -> bool:
	return role != null and not role.secondary_energy_name.is_empty()


## 第二种能量的叫法；角色没有第二种能量时返回「能量」。
func secondary_energy_name() -> String:
	if role != null and not role.secondary_energy_name.is_empty():
		return role.secondary_energy_name
	return "能量"


## 进度的叫法（角色可自定义，例如「妖力」）；角色没配时叫「进度」。
func progress_name() -> String:
	if role != null and not role.progress_name.is_empty():
		return role.progress_name
	return "进度"


## 多少点进度换 1 点能量；`0` = 这个角色不启用进度。
func progress_threshold() -> int:
	if role == null:
		return 0
	return maxi(role.progress_per_energy, 0)


## HUD 用的进度文本（例如「3/10」）；角色不启用进度时返回空串。
func progress_ratio_text() -> String:
	var threshold := progress_threshold()
	if threshold <= 0:
		return ""
	return "%d/%d" % [progress, threshold]


## 某一池能量当前的点数：`kind` 0 = 主能量（云岚的炁 / 无极的阴），1 = 第二种能量（无极的阳）。
func energy_of_kind(kind: int) -> int:
	return secondary_energy if kind == 1 else energy


## 某一池能量里**已提取、尚未注入**的点数。
func extracted_points_of_kind(kind: int) -> int:
	return _extracted_energy_kinds.count(kind)


## 某种能量的叫法：`kind` 0 = 主能量，1 = 第二种能量。
func energy_name_of_kind(kind: int) -> String:
	return secondary_energy_name() if kind == 1 else _energy_name()


## 第 `index` 个已提取的点数属于哪一池（0 = 主能量，1 = 第二种能量）。
func extracted_kind_at(index: int) -> int:
	if index < 0 or index >= _extracted_energy_kinds.size():
		return 0
	return _extracted_energy_kinds[index]


## 手牌卡面该显示**哪一路描述**（决策 #137）：有已提取的点数就按提取的种类（阴 / 阳 / 阴阳），
## 一点都没提取就按玩家当前的阴阳状态。云岚的卡（没有阴阳标记）返回 `default`。
func card_display_mode(definition: CardDefinition) -> String:
	if definition != null and definition.role_id == "yinian":
		if _yinian_awaken < 50:
			return "default"
		var route := _yinian_route_id()
		if route == "god":
			return "yang"
		if route == "demon":
			return "yin"
		return "default"
	if definition == null or definition.polarity == CardDefinition.Polarity.NONE:
		return "default"
	var yin_points := extracted_points_of_kind(0)
	var yang_points := extracted_points_of_kind(1)
	if yin_points > 0 and yang_points > 0:
		return "both"
	if yin_points > 0:
		return "yin"
	if yang_points > 0:
		return "yang"
	return "yin" if yin_yang_state == 1 else "yang"


## 本回合是否允许打出非被动卡；能量枯竭归零后仍可出牌，但会受到伤害。
func can_play_more_cards() -> bool:
	return _player_action_limit_this_turn <= 0 \
		or cards_played_this_turn < _player_action_limit_this_turn


## 卡牌是否能支付网瘾少年的电量成本，且不在卡牌冷却中。
func can_play_card(card: CardDefinition) -> bool:
	if card != null and String(card.get("role_action_id")) == "chanxin_skip" \
			and cards_played_this_turn > 0:
		return false
	if card == null or role == null or role.role_id != WANGYIN_ROLE_ID:
		return card != null
	if card.get_script() != WANGYIN_CARD_SCRIPT:
		return true
	if bool(card.get("requires_pollution")) and pollution <= 0:
		return false
	var battery_cost := maxi(int(card.get("battery_cost")), 0)
	var ready_round := int(_wangyin_card_ready_rounds.get(card.card_id, 0))
	return energy + secondary_energy >= battery_cost \
		and round_number >= ready_round


## 支付网瘾少年的卡牌电量：先扣回合电量，再扣常规电量；返回支付后是否低于 20。
## 抛硬币：返回 0 或 1（0=反面，1=正面）。
func _coin_flip() -> int:
	return randi() % 2


## 卡面显示用的当前实际耗电（不扣费）。
## 一键三连的当前档位与耗电/伤害。
func sanjian_tier(card: CardDefinition) -> int:
	if card == null:
		return 0
	return int(_sanjian_tier.get(card.card_id, 0))


func cycle_sanjian_tier(card: CardDefinition) -> int:
	if card == null:
		return 0
	if player_status_bag.value_of("yanglongxia") > 0:
		return sanjian_tier(card)
	var tier := (sanjian_tier(card) + 1) % 3
	_sanjian_tier[card.card_id] = tier
	player_status_changed.emit()
	return tier


func _sanjian_cost(card: CardDefinition) -> int:
	if player_status_bag.value_of("yanglongxia") > 0:
		return 0
	return [0, 20, 40][sanjian_tier(card)]


func preview_battery_cost(card: CardDefinition) -> int:
	if card == null:
		return 0
	var raw_cost = card.get("battery_cost")
	var cost := maxi(int(raw_cost), 0) if raw_cost != null else 0
	if role == null or role.role_id != WANGYIN_ROLE_ID:
		return cost
	if String(card.get("role_action_id")) == "sanjian":
		return _sanjian_cost(card)
	if player_status_bag.value_of("yanglongxia") > 0:
		return 0
	if player_status_bag.value_of("shengdian") > 0:
		return floori(float(cost) * 0.5)
	return cost


func _record_wuji_secret_technique_form(card: CardDefinition) -> void:
	var run_session := _run_session()
	if run_session == null:
		return
	run_session.record_wuji_secret_technique_form(
		role.role_id, card.card_id, _mode_name_for(card))
	ultimate_progress_changed.emit()

func _cards_per_turn() -> int:
	if role == null:
		return 0
	return role.max_cards_per_turn


## 支付网瘾卡电量：先扣本回合电量、再扣普通电量；返回是否进入低电。
func _pay_wangyin_card_cost(card: CardDefinition) -> bool:
	if role == null or role.role_id != WANGYIN_ROLE_ID \
			or card.get_script() != WANGYIN_CARD_SCRIPT:
		return false
	var before_total := energy + secondary_energy
	var remaining_cost := maxi(int(card.get("battery_cost")), 0)
	if String(card.get("role_action_id")) == "sanjian":
		remaining_cost = _sanjian_cost(card)
	var free_layers := player_status_bag.value_of("yanglongxia")
	if free_layers > 0:
		remaining_cost = 0
		player_status_bag.set_value("yanglongxia", free_layers - 1, 0,
			STATUS_CATALOG.find("yanglongxia"))
		_log("养龙虾：本次出牌免费（剩余 %d 张）。" % maxi(free_layers - 1, 0))
	elif player_status_bag.value_of("shengdian") > 0:
		remaining_cost = floori(float(remaining_cost) * 0.5)
		player_status_bag.set_value("shengdian", 0, 0, STATUS_CATALOG.find("shengdian"))
		_log("省电模式：本次消耗减半为 %d。" % remaining_cost)
	var turn_spent := mini(secondary_energy, remaining_cost)
	secondary_energy -= turn_spent
	remaining_cost -= turn_spent
	# 主电量池内的临时电量优先消耗，再消耗永久电量。
	var temporary_spent := mini(temporary_energy, remaining_cost)
	temporary_energy -= temporary_spent
	energy -= remaining_cost
	var cooldown_rounds := maxi(int(card.get("cooldown_rounds")), 0)
	if cooldown_rounds > 0:
		_wangyin_card_ready_rounds[card.card_id] = round_number + cooldown_rounds
	_last_paid_amount = before_total - (energy + secondary_energy)
	_wy_total_spent += _last_paid_amount
	ultimate_progress_changed.emit()
	if passive_card != null \
			and String(passive_card.get("role_action_id")) == "wangyin_passive_duanwang":
		# 每张牌单独计「本次技能获得了几层」，不能沿用上一张牌结算后的残留值。
		_wy_skill_cache = 0
		_wy_spent_accum += _last_paid_amount
		while _wy_spent_accum >= 25 and _wy_cache < 3 and _wy_skill_cache < 2 \
				and _wy_cache_gained_this_turn < 2:
			_wy_spent_accum -= 25
			_wy_skill_cache += 1
			_wy_cache += 1
			_wy_cache_gained_this_turn += 1
			_wy_cache_turns = 2
			_log("断网重连：获得 1 层缓存（%d 层）。" % _wy_cache)
	player_status_changed.emit()
	return energy + secondary_energy < 20


## 网瘾：主动伤害的低电修正（支付后总电量 <20 时减半）。
func _apply_wangyin_low_battery_damage(amount: int) -> int:
	if not _wangyin_low_battery_resolution or amount <= 0:
		return amount
	return maxi(floori(float(amount) * 0.5), 1)


## 网瘾：持续伤害也按当前总电量判断低电。
func _wangyin_dot_damage(amount: int) -> int:
	if role == null or role.role_id != WANGYIN_ROLE_ID or amount <= 0:
		return amount
	if energy + secondary_energy >= 20:
		return amount
	return maxi(floori(float(amount) * 0.5), 1)


func played_cards_this_turn() -> int:
	return cards_played_this_turn


## 角色的**出牌数**（每回合能打出的非被动卡张数）；0 表示不限制。

func cards_per_turn() -> int:
	return _cards_per_turn()


## 角色是否带「能量枯竭」这个状态——只有配了**出牌数**的角色才有（云岚、无极都有）。

func has_energy_depletion() -> bool:
	return _cards_per_turn() > 0


## 角色的出牌数（`RoleDefinition.max_cards_per_turn`，0 = 不限制）。

func _consume_energy_depletion() -> bool:
	cards_played_this_turn += 1
	if _cards_per_turn() <= 0:
		return false
	var overplayed := player_energy_depletion <= 0
	player_energy_depletion = maxi(player_energy_depletion - 1, 0)
	player_status_changed.emit()
	if overplayed:
		_log("能量枯竭：层数为 0，本张牌需先承受最大污染值 %d%% 的反噬。" % [
			COMBAT_RULES.energy_depletion_overplay_damage_percent])
	elif player_energy_depletion == 0:
		_log("能量枯竭：本回合已用尽；仍可出牌，但每张非被动牌都会受伤。")
	return overplayed


## 超额出牌反噬：最大污染值 5%，护盾先吸收。
## 返回 true 表示这次反噬结束了战斗（战败或已无敌人）；未结束时牌面效果应继续结算。
func _apply_energy_depletion_overplay_damage() -> bool:
	var damage := _event_modify_damage(floori(float(pollution_max)
		* float(maxi(COMBAT_RULES.energy_depletion_overplay_damage_percent, 0)) / 100.0),
		PackedStringArray(["self"]))
	if damage <= 0:
		return false
	var absorbed := mini(player_shield, damage)
	player_shield -= absorbed
	retained_shield = maxi(retained_shield - absorbed, 0)
	_note_jingshi_damage_blocked(absorbed)
	var pollution_damage := damage - absorbed
	_player_take_damage(pollution_damage, absorbed)
	pollution_changed.emit()
	player_status_changed.emit()
	_gain_progress(pollution_damage)
	if pollution_damage > 0:
		_notify_player_damaged(pollution_damage)
	# 反噬可能直接打满污染值；只有战斗真的结束才让调用方中止牌面效果，
	# 否则（含护盾完全吸收）必须继续结算 `_apply_effects()`。
	return _check_combat_end()


func can_use_ultimate() -> bool:
	if phase != Phase.PLAYER_PLAY or role == null or _aimed_card != null:
		return false
	var ultimate := _selected_ultimate()
	if ultimate == null:
		return false
	if _ultimate_is_used_up(ultimate):
		return false
	if ultimate.requires_energy and _current_non_temporary_energy() <= 0:
		return false
	if ultimate.ultimate_id == "yinyang_daozhuan" and _extracted_points <= 0:
		return false
	if not _ultimate_release_conditions_met(ultimate):
		return false
	return _ultimate_rounds_remaining(ultimate) <= 0


## 开发者控制台：让当前选中的秘技在本场战斗内满足解封条件。
## 不写入觉醒 / 电量 / 卦象 / 净世进度，也不跳过能量、冷却与已提取点要求。
func dev_unlock_selected_ultimate() -> bool:
	if role == null:
		return false
	var ultimate := _selected_ultimate()
	if ultimate == null:
		return false
	if ultimate.release_conditions.is_empty():
		_log("%s：无需解封。" % ultimate.ultimate_name)
		return false
	if _is_dev_ultimate_unlocked(ultimate):
		_log("%s：已由开发者控制台解锁（仅本场战斗）。" % ultimate.ultimate_name)
		return true
	_dev_unlocked_ultimate_id = ultimate.ultimate_id
	ultimate_progress_changed.emit()
	_log("开发者控制台：%s 的解封条件已满足（仅本场战斗）。" % ultimate.ultimate_name)
	return true


## 当前秘技是否由开发者控制台在本场临时解锁。
func _is_dev_ultimate_unlocked(ultimate: UltimateDefinition) -> bool:
	return ultimate != null and not _dev_unlocked_ultimate_id.is_empty() \
		and ultimate.ultimate_id == _dev_unlocked_ultimate_id


## 使用角色奥义：按当前选中的 UltimateDefinition 结算。
func activate_ultimate() -> bool:
	if not can_use_ultimate():
		return false
	var ultimate := _selected_ultimate()
	if ultimate == null:
		return false
	if ultimate.ultimate_id == "baguaguidao":
		var run_session := _run_session()
		if run_session == null:
			return false
		for effect in ultimate.ultimate_effects:
			if effect != null:
				_apply_effect(effect, 0)
		if not run_session.consume_wuji_secret_technique():
			return false
		_mark_ultimate_used_once(ultimate)
		_ultimate_used_round = round_number
		player_status_changed.emit()
		ultimate_progress_changed.emit()
		_log("八卦归道：秘技已使用，解封进度推进。")
		return true
	if ultimate.ultimate_id == "yinyang_daozhuan":
		for effect in ultimate.ultimate_effects:
			if effect != null:
				_apply_effect(effect, 0)
		_mark_ultimate_used_once(ultimate)
		_ultimate_used_round = round_number
		player_status_changed.emit()
		ultimate_progress_changed.emit()
		_log("%s：已提取能量属性倒转。" % ultimate.ultimate_name)
		return true
	if role.role_id == "yinian":
		for effect in ultimate.ultimate_effects:
			if effect != null:
				_apply_effect(effect, 0)
		if ultimate.ultimate_id == "yinian_jingshi_wuliangjie":
			_reset_jingshi_progress()
		elif ultimate.ultimate_id == "yinian_luocha":
			# 罗刹焚世炎：释放后累计造成伤害清零，需重新累计 200 才能再次解锁。
			# 放在效果结算之后，本次释放自身造成的伤害不计入下一轮充能。
			_jingshi_damage_dealt = 0
		_mark_ultimate_used_once(ultimate)
		_ultimate_used_round = round_number
		player_status_changed.emit()
		ultimate_progress_changed.emit()
		_log("%s：秘技已使用。" % ultimate.ultimate_name)
		return true
	# 通用秘技：效果列表非空时逐项结算（云岚「云流绝炁」走这里）。
	if not ultimate.ultimate_effects.is_empty():
		for effect in ultimate.ultimate_effects:
			if effect != null:
				_apply_effect(effect, 0)
		_mark_ultimate_used_once(ultimate)
		_ultimate_used_round = round_number
		if _uses_yunlan_high_injection_condition(ultimate):
			_yunlan_high_injection_plays = 0
		player_status_changed.emit()
		ultimate_progress_changed.emit()
		_log("%s：秘技已使用。" % ultimate.ultimate_name)
		if ultimate.ends_turn_after_use and phase != Phase.FINISHED:
			end_turn()
		return true
	var base_energy := _current_non_temporary_energy()
	var gained_energy := base_energy * ultimate.ultimate_temporary_energy_multiplier
	energy += gained_energy
	temporary_energy += gained_energy
	_mark_ultimate_used_once(ultimate)
	_ultimate_used_round = round_number
	ultimate_progress_changed.emit()
	_log("%s：获得 %d 点临时%s。" % [ultimate.ultimate_name, gained_energy, _energy_name()])
	return true


## 最近一次打出的牌所用形态；卡牌特效按它取形态名。
func last_resolved_cast_mode() -> String:
	return _last_resolved_cast_mode


## 该秘技是否已在本场战斗用完（仅 `once_per_battle` 秘技会进入此状态）。
func _ultimate_is_used_up(ultimate: UltimateDefinition) -> bool:
	return ultimate != null and ultimate.once_per_battle \
		and _ultimate_used_once_ids.has(ultimate.ultimate_id)


func _mark_ultimate_used_once(ultimate: UltimateDefinition) -> void:
	if ultimate != null and ultimate.once_per_battle:
		_ultimate_used_once_ids[ultimate.ultimate_id] = true


## 还要等几回合才能再次使用该秘技；有效冷却至少 1 回合（每回合最多一次）。
func _ultimate_rounds_remaining(ultimate: UltimateDefinition) -> int:
	if ultimate == null or _ultimate_used_round < 0:
		return 0
	var required := maxi(ultimate.ultimate_cooldown_rounds, 1)
	var elapsed := maxi(round_number - _ultimate_used_round, 0)
	return maxi(required - elapsed, 0)


func _ultimate_release_conditions_met(ultimate: UltimateDefinition) -> bool:
	if ultimate == null:
		return false
	if _is_dev_ultimate_unlocked(ultimate):
		return true
	for condition in ultimate.release_conditions:
		if condition == null:
			continue
		if _ultimate_condition_current(condition) < maxi(condition.required_value, 1):
			return false
	return true


func _ultimate_condition_current(condition: UltimateConditionDefinition) -> int:
	match condition.condition_kind:
		UltimateConditionDefinition.Kind.AWAKENING:
			return _yinian_awaken
		UltimateConditionDefinition.Kind.WUJI_TRIGRAMS:
			var run_session := _run_session()
			return run_session.wuji_secret_technique_completed_count() if run_session != null else 0
		UltimateConditionDefinition.Kind.DAMAGE_DEALT:
			return _jingshi_damage_dealt
		UltimateConditionDefinition.Kind.DAMAGE_BLOCKED:
			return _jingshi_damage_blocked
		UltimateConditionDefinition.Kind.FANIN_AFTER_AWAKENING:
			return _jingshi_fanin
		UltimateConditionDefinition.Kind.WANGYIN_PAID_ELECTRICITY:
			return _wy_total_spent
		UltimateConditionDefinition.Kind.YUNLAN_HIGH_INJECTION_PLAYS:
			return _yunlan_high_injection_plays
	return 0


## 该秘技是否以「云岚高注入出牌」为解封 / 再充能条件。
func _uses_yunlan_high_injection_condition(ultimate: UltimateDefinition) -> bool:
	if ultimate == null:
		return false
	for condition in ultimate.release_conditions:
		if condition != null \
				and condition.condition_kind == UltimateConditionDefinition.Kind.YUNLAN_HIGH_INJECTION_PLAYS:
			return true
	return false


## 当前选中秘技要求的高注入阈值（注入点数下限）；没配该条件时返回 0（不计数）。
func _yunlan_high_injection_threshold() -> int:
	var ultimate := _selected_ultimate()
	if ultimate == null:
		return 0
	for condition in ultimate.release_conditions:
		if condition != null \
				and condition.condition_kind == UltimateConditionDefinition.Kind.YUNLAN_HIGH_INJECTION_PLAYS:
			return maxi(condition.injection_threshold, 0)
	return 0


## 云岚高注入出牌计数：只统计玩家实际打出的主动卡，且本次注入点数达到阈值。
## 残影复制、额外打出与三选一强制牌都直接走 `_apply_effects()`，不经过这里（决策 #316）。
func _note_yunlan_high_injection_play(card: CardDefinition, injected: int) -> void:
	if role == null or role.role_id != "yunlan":
		return
	if card == null or card.is_passive:
		return
	var threshold := _yunlan_high_injection_threshold()
	if threshold <= 0 or injected < threshold:
		return
	_yunlan_high_injection_plays += 1
	ultimate_progress_changed.emit()


## 当前选中秘技的全部解封条件；每项带当前值（已夹到要求值）、要求值和剩余提示。
func ultimate_condition_rows(ultimate: UltimateDefinition) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if ultimate == null:
		return rows
	var missing_names: Array[String] = []
	var missing_form_labels: Array[String] = []
	var used_forms := 0
	var run_session := _run_session()
	if run_session != null:
		missing_names = run_session.wuji_secret_technique_missing_names()
		missing_form_labels = run_session.wuji_secret_technique_missing_form_labels()
		used_forms = run_session.wuji_secret_technique_used_form_count()
	for condition in ultimate.release_conditions:
		if condition == null:
			continue
		var required := maxi(condition.required_value, 1)
		var current := mini(maxi(_ultimate_condition_current(condition), 0), required)
		var label := condition.label_override
		var detail := ""
		match condition.condition_kind:
			UltimateConditionDefinition.Kind.AWAKENING:
				if label.is_empty():
					label = "觉醒"
				if current < required:
					detail = "还需觉醒 %d%%" % (required - current)
			UltimateConditionDefinition.Kind.WUJI_TRIGRAMS:
				if label.is_empty():
					label = "卦象"
				if current < required:
					if not missing_form_labels.is_empty():
						detail = "已记录 %d/16 形态；还需：%s" % [used_forms,
							"、".join(PackedStringArray(missing_form_labels))]
					else:
						detail = "还需打出%s卦" % "、".join(PackedStringArray(missing_names))
				else:
					detail = "八卦齐备"
			UltimateConditionDefinition.Kind.DAMAGE_DEALT:
				if label.is_empty():
					label = "造成伤害"
				if current < required:
					detail = "还需造成 %d 点伤害" % (required - current)
			UltimateConditionDefinition.Kind.DAMAGE_BLOCKED:
				if label.is_empty():
					label = "格挡伤害"
				if current < required:
					detail = "还需格挡 %d 点伤害" % (required - current)
			UltimateConditionDefinition.Kind.FANIN_AFTER_AWAKENING:
				if label.is_empty():
					label = "梵音"
				if current < required:
					if _yinian_awaken < 50:
						detail = "觉醒达到 50% 后开始累计"
					else:
						detail = "还需施加 %d 层梵音" % (required - current)
			UltimateConditionDefinition.Kind.WANGYIN_PAID_ELECTRICITY:
				if label.is_empty():
					label = "实际支付电量"
				if current < required:
					detail = "还需实际支付 %d 点电量" % (required - current)
			UltimateConditionDefinition.Kind.YUNLAN_HIGH_INJECTION_PLAYS:
				if label.is_empty():
					label = "高注入出牌"
				detail = "已打出 %d/%d 张注入 %d 点及以上的卡牌" % [
					current, required, maxi(condition.injection_threshold, 1)]
		rows.append({
			"kind": int(condition.condition_kind),
			"label": label,
			"current": current,
			"required": required,
			"met": current >= required,
			"detail": detail,
		})
	if _is_dev_ultimate_unlocked(ultimate):
		for row_index in rows.size():
			rows[row_index]["current"] = rows[row_index]["required"]
			rows[row_index]["met"] = true
			rows[row_index]["detail"] = "开发者控制台解锁（仅本场）"
	return rows


## 冷却显示快照：只有仍在冷却时才 active；有效冷却至少 1 回合。
func ultimate_cooldown_state(ultimate: UltimateDefinition) -> Dictionary:
	var required := maxi(ultimate.ultimate_cooldown_rounds, 1) if ultimate != null else 1
	var elapsed := 0
	if _ultimate_used_round >= 0:
		elapsed = clampi(round_number - _ultimate_used_round, 0, required)
	var remaining := maxi(required - elapsed, 0)
	return {
		"required": required,
		"elapsed": elapsed,
		"remaining": remaining,
		"active": _ultimate_used_round >= 0 and remaining > 0,
		"used_up": _ultimate_is_used_up(ultimate),
	}


## 不再用解锁/冷却计数表示的基础可用性提示；空串表示没有额外阻塞。
func ultimate_availability_hint(ultimate: UltimateDefinition) -> String:
	if ultimate == null:
		return ""
	if phase != Phase.PLAYER_PLAY:
		return "只能在出牌阶段使用。"
	if _aimed_card != null:
		return "瞄准卡牌时不能使用。"
	if _ultimate_is_used_up(ultimate):
		return "本场已使用，无法再次使用。"
	if ultimate.requires_energy and _current_non_temporary_energy() <= 0:
		return "当前没有可用的非临时能量。"
	if ultimate.ultimate_id == "yinyang_daozhuan" and _extracted_points <= 0:
		return "需要至少 1 点已提取能量。"
	return ""


## 当前选中的奥义（供界面读取释放特写等当前选择信息）。
func current_ultimate() -> UltimateDefinition:
	return _selected_ultimate()


## 当前选中的奥义（优先会话记录，否则角色的第一个）。
## 读取后再用本场实际被动卡的路线校验：会话选择与卡组路线不一致时，回退到本场路线的首个合法项。
func _selected_ultimate() -> UltimateDefinition:
	var route := passive_card.route_id if passive_card != null else ""
	var run_session := _run_session()
	var ultimate: UltimateDefinition = null
	if run_session != null:
		ultimate = run_session.selected_ultimate_for(role)
	elif role != null and not role.ultimates.is_empty():
		ultimate = role.ultimates[0]
	if ultimate != null and ultimate.matches_route(route):
		return ultimate
	if role != null:
		for candidate in role.ultimates:
			if candidate != null and candidate.matches_route(route):
				return candidate
	return null


func _run_session() -> GameSession:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("RunSession") as GameSession


func _current_non_temporary_energy() -> int:
	return maxi(energy - temporary_energy + _extracted_points - _extracted_temporary_points, 0)


func enemy_intent_action(index: int) -> EnemyCombatAction:
	var state := enemy_state(index)
	if state != null and state.behavior != null and state.behavior.stun_pending:
		return state.definition.action_for("stunned")
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive():
		return null
	var intent := enemy.behavior.get_intent()
	if intent.is_empty():
		return null
	return enemy.definition.action_for(intent)


func enemy_intent_damage_per_hit(index: int) -> int:
	var action := enemy_intent_action(index)
	if action == null or action.skip_action or player_labor < action.required_labor:
		return 0
	return _enemy_damage_after_modifiers(action, enemy_state(index))


func enemy_intent_display_value(index: int) -> String:
	var action := enemy_intent_action(index)
	if action == null:
		return ""
	match action.intent_type:
		EnemyCombatAction.IntentType.ATTACK:
			var damage_per_hit := enemy_intent_damage_per_hit(index)
			if damage_per_hit <= 0:
				return ""
			var hit_count := maxi(action.hit_count, 1)
			if hit_count > 1:
				return "（%d*%d）" % [damage_per_hit, hit_count]
			return str(damage_per_hit)
		EnemyCombatAction.IntentType.DEFENSE:
			return str(action.shield_gain) if action.shield_gain > 0 else ""
		EnemyCombatAction.IntentType.BUFF, EnemyCombatAction.IntentType.DEBUFF:
			return str(action.intent_value) if action.intent_value > 0 else ""
	return ""


## 手牌张数。
func hand_size() -> int:
	return piles.hand.size()


## 三个牌堆的当前张数，键与 `CardPiles.get_sizes()` 一致（`draw` / `discard` / `hand` / `exhaust`）。
func pile_sizes() -> Dictionary:
	return piles.get_sizes()


func is_victory() -> bool:
	return _combat_result == CombatResult.VICTORY


func is_defeat() -> bool:
	return _combat_result == CombatResult.DEFEAT


func has_encounter() -> bool:
	return _encounter_active


func enemy_state(index: int) -> BattleEnemyState:
	if index < 0 or index >= enemy_states.size():
		return null
	return enemy_states[index]


## 阶段的中文名（日志与界面提示用）。
static func phase_name(value: int) -> String:
	match value:
		Phase.PLAYER_TURN_START:
			return "玩家回合 · 回合开始阶段"
		Phase.PLAYER_DRAW:
			return "玩家回合 · 抽牌阶段"
		Phase.PLAYER_PLAY:
			return "玩家回合 · 出牌阶段"
		Phase.PLAYER_RESOLVE:
			return "玩家回合 · 结算阶段"
		Phase.PLAYER_DISCARD:
			return "玩家回合 · 弃牌阶段"
		Phase.ENEMY_TURN_START:
			return "敌人回合 · 回合开始阶段"
		Phase.ENEMY_ACT:
			return "敌人回合 · 敌人行动阶段"
		Phase.ENEMY_TURN_END:
			return "敌人回合 · 回合结束阶段"
		Phase.FINISHED:
			return "战斗结束"
		_:
			return "未开始"


## 进入某个阶段并执行该阶段的逻辑。**自动阶段会继续往下走，出牌阶段停下等玩家。**
func _enter_phase(next_phase: Phase) -> void:
	if _combat_result != CombatResult.NONE and next_phase != Phase.FINISHED:
		return
	phase = next_phase
	phase_changed.emit(phase)
	match phase:
		Phase.PLAYER_TURN_START:
			_player_turn_start()
		Phase.PLAYER_DRAW:
			_player_draw()
		Phase.PLAYER_PLAY:
			_log("第 %d 轮 · 出牌阶段：可以出牌了。" % round_number)
		Phase.PLAYER_RESOLVE:
			_player_resolve()
		Phase.PLAYER_DISCARD:
			_player_discard()
		Phase.ENEMY_TURN_START:
			_enemy_turn_start()
		Phase.ENEMY_ACT:
			_enemy_act()
		Phase.ENEMY_TURN_END:
			_enemy_turn_end()


## 第 1 轮**不再回复**：开局已经给过 `starting_energy`，第 1 轮再 +1 会变成 4 点。
## 规则见 [`03_rules.md`](03_rules.md) 的「已定的数值」。

## 玩家状态：回合开始通用递减（turns=0 的层数状态不受影响）。
func _tick_player_status_turns() -> void:
	player_status_bag.tick_turns_except(PackedStringArray(["huangquan_suit"]))


## 敌人状态：敌方回合结束递减；黄泉讼由自身结算逻辑管理，在这里跳过。
func _tick_enemy_status_turns() -> void:
	for enemy in enemy_states:
		if enemy == null or not enemy.is_alive():
			continue
		enemy.status_bag.tick_turns_except(PackedStringArray(["huangquan_suit"]))
	enemy_states_changed.emit()


func _player_turn_start() -> void:
	_tick_player_status_turns()
	_wy_cache_gained_this_turn = 0
	_wy_seed_bonus_this_turn = 0
	_wy_lvxin_baojang_this_turn = false
	_shiyi_triggered_this_turn = false
	if player_status_bag.has("jieyan"):
		var removed := _remove_random_player_negative_statuses(
			player_status_bag.value_of("jieyan"))
		if removed > 0:
			_log("解厌：本回合随机移除共 %d 层负面状态。" % removed)
			player_status_changed.emit()
	if player_status_bag.has("danqi"):
		var danqi_damage := _apply_pollution_increase(player_status_bag.value_of("danqi"))
		pollution_changed.emit()
		_log("瘅气：增加 %d 点污染（污染 %d/%d）。" % [danqi_damage, pollution, pollution_max])
		if _check_combat_end():
			return
	# 菩提固御：接下来两回合，每回合 +6 护盾（不含获得当回合）。
	if player_status_bag.has("puti_guard"):
		var puti_left := player_status_bag.value_of("puti_guard")
		if puti_left > 0:
			_gain_player_shield(6)
			player_status_bag.set_value("puti_guard", puti_left - 1, 0,
				STATUS_CATALOG.find("puti_guard"))
			_log("菩提固御：获得 6 点护盾（剩余 %d 回合）。" % (puti_left - 1))
	_effect_bonus_percent = 0
	# 一念·神 75%：每回合开始时对敌人施加 20% 属性削减（1 回合，不叠加）。
	if _yinian_god_reduction:
		for enemy in enemy_states:
			if enemy != null and enemy.is_alive():
				enemy.stat_reduction_percent = maxi(enemy.stat_reduction_percent, 20)
				enemy.stat_reduction_turns = maxi(enemy.stat_reduction_turns, 1)
		enemy_states_changed.emit()
	# 九转轮回身：每回合获得 5+递增 点保留护盾。
	if _nine_lives_turns > 0:
		_nine_lives_turns -= 1
		_nine_lives_bonus += 5
		retained_shield += 5 + _nine_lives_bonus
		_log("九转轮回身：获得 %d 点保留防御。" % (5 + _nine_lives_bonus))
	# 断网重连：缓存持续 2 回合。
	if _wy_cache_turns > 0:
		_wy_cache_turns -= 1
		if _wy_cache_turns == 0 and _wy_cache > 0:
			_wy_cache = 0
			_log("缓存到期。")
	# 电子榨菜：回合开始时若仍有护盾，按护盾值 50% 降低污染值。
	if player_status_bag.value_of("dianzizhacai") > 0 and player_shield > 0:
		var relief := floori(float(player_shield) * 0.5)
		if relief > 0:
			pollution = maxi(pollution - relief, 0)
			pollution_changed.emit()
			_log("电子榨菜：护盾 %d，降低污染 %d。" % [player_shield, relief])
	# 朱獳的「自詨」状态只在上一玩家回合结束后保留，回合开始清除。
	for enemy in enemy_states:
		if enemy != null:
			enemy.status_bag.remove("zhuru_huming", 1 << 20)
			enemy.status_bag.remove("zhuru_kongming", 1 << 20)
	var status_changed := false
	# 多阶段 BOSS：上个回合倒地的敌人在此重生，进入下一阶段（九尾狐「九尾与阶段」）。
	if _encounter_active:
		for enemy in enemy_states:
			if enemy.is_downed():
				_revive_next_stage(enemy)
	# 跨回合保留的护盾留下，其余在回合开始清除（决策 #112 的「护盾保留」）
	var kept_shield := mini(retained_shield, player_shield)
	if player_shield != kept_shield:
		player_shield = kept_shield
		status_changed = true
	retained_shield = kept_shield
	if player_status_bag.has("fengrao"):
		var harvest_shield := _gain_player_shield(2 * player_status_bag.value_of("fengrao"))
		_log("丰饶：回合开始获得 %d 点护盾。" % harvest_shield)
		status_changed = true
	if player_damage_reduction_percent > 0:
		if player_damage_reduction_turns > 0:
			player_damage_reduction_turns -= 1
			if player_damage_reduction_turns == 0:
				player_damage_reduction_percent = 0
				status_changed = true
		else:
			player_damage_reduction_percent = 0
			status_changed = true
	if yellow_robe_turns > 0:
		yellow_robe_turns -= 1
		player_status_changed.emit()
	if water_mirror_turns > 0:
		water_mirror_turns -= 1
		player_status_changed.emit()
	damage_dealt_this_round = 0
	if player_attribute_buff_percent > 0:
		if player_attribute_buff_turns > 0:
			player_attribute_buff_turns -= 1
			if player_attribute_buff_turns == 0:
				player_attribute_buff_percent = 0
				status_changed = true
		else:
			player_attribute_buff_percent = 0
			status_changed = true
	if pending_energy > 0:
		energy += pending_energy
		_log("回合开始：炁行丹田获得 %d 点%s，当前 %d 点。" % [
			pending_energy, _energy_name(), energy])
		pending_energy = 0
		status_changed = true
	# 回合开始：能量枯竭重置为角色的出牌数（不可移除，但每回合会恢复）
	cards_played_this_turn = 0
	if _cards_per_turn() > 0 and player_energy_depletion != _cards_per_turn():
		player_energy_depletion = _cards_per_turn()
		status_changed = true
	# 眴目：敌人行动时施加的限制在这个玩家回合生效，保留独立硬上限。
	_player_action_limit_this_turn = 0
	if player_action_limit_pending > 0:
		player_energy_depletion = mini(player_energy_depletion, player_action_limit_pending)
		_player_action_limit_this_turn = player_action_limit_pending
		_log("眴目：本回合最多打出 %d 张牌（能量枯竭 %d）。" % [
			player_action_limit_pending, player_energy_depletion])
		player_action_limit_pending = 0
		status_changed = true
	# 中毒：回合开始受到「层数」点伤害（按污染值结算），然后层数 -1。
	if player_poison > 0:
		var poison_damage := _event_modify_damage(player_poison, PackedStringArray(["poison"]))
		player_poison -= 1
		_apply_pollution_increase(poison_damage)
		pollution_changed.emit()
		player_status_changed.emit()
		_log("中毒：受到 %d 点伤害（污染 %d/%d），中毒剩余 %d 层。" % [
			poison_damage, pollution, pollution_max, player_poison])
		if _check_combat_end():
			return
	# 旱兆：由在场的敌人被动在玩家回合开始时施加（䖺䗤「见则大旱」）。
	if _encounter_active:
		var drought_changed := false
		for enemy in enemy_states:
			if not enemy.is_alive():
				continue
			var drought_gain := enemy.behavior.on_player_turn_start()
			if drought_gain <= 0:
				continue
			player_drought += drought_gain
			drought_changed = true
			_log("%s 使旱兆增加 %d 层（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), drought_gain, player_drought])
		if drought_changed:
			player_status_changed.emit()
	if status_changed:
		player_status_changed.emit()
	if _encounter_active:
		for enemy in enemy_states:
			if enemy.is_alive():
				# 诸怀本体这类敌人被眩晕时保持原意图，游标不推进，眩晕结束后从原进度继续。
				if enemy.behavior.stun_pending and enemy.behavior.hold_intent_when_stunned():
					continue
				enemy.behavior.prepare_enemy_intent(round_number)
				var adjusted_intent := enemy.behavior.adjust_intent(
					enemy.behavior.get_intent(), enemy, enemy_states)
				if adjusted_intent != enemy.behavior.get_intent():
					enemy.behavior.override_intent(adjusted_intent)

					_log("%s 的意图调整为「%s」。" % [
						enemy.behavior.get_display_name(),
						_intent_display_name(enemy, adjusted_intent)])
				_log("%s 的意图：%s。" % [
					enemy.behavior.get_display_name(),
					_intent_display_name(enemy, enemy.behavior.get_intent())])
		enemy_states_changed.emit()
	var is_wangyin := role != null and role.role_id == WANGYIN_ROLE_ID
	if (round_number > 1 or is_wangyin) and role != null and role.energy_per_turn > 0:
		energy += role.energy_per_turn
		if is_wangyin and role.energy_max > 0:
			energy = mini(energy, role.energy_max)
		_log("回合开始：回复 %d 点%s，当前 %d 点。" % [
			role.energy_per_turn, _energy_name(), energy])
	if (round_number > 1 or is_wangyin) and role != null and role.secondary_energy_per_turn > 0:
		secondary_energy += role.secondary_energy_per_turn
		if is_wangyin and role.secondary_energy_max > 0:
			secondary_energy = mini(secondary_energy, role.secondary_energy_max)
		_log("回合开始：回复 %d 点%s，当前 %d 点。" % [
			role.secondary_energy_per_turn, secondary_energy_name(), secondary_energy])
	_refresh_passive_qi_snapshot()
	if _skip_first_player_turn and round_number == 1:
		_skip_first_player_turn = false
		_log("奇遇代价：跳过第一个玩家回合，敌人照常行动。")
		_enter_phase(Phase.ENEMY_TURN_START)
		return
	_enter_phase(Phase.PLAYER_DRAW)


## 意图的显示名（找不到对应动作时退回意图 id）。
func _intent_display_name(enemy: BattleEnemyState, intent_name: String) -> String:
	var action := enemy.definition.action_for(intent_name)
	if action != null and not action.display_name.is_empty():
		return action.display_name
	return intent_name


## 抽牌阶段：**补到手牌数 = 角色的抽牌数**（[`01_core_loop.md`] 已定）。
func _player_draw() -> void:
	var target := role.draw_count if role != null else 0
	var before := piles.hand.size()
	var drawn := piles.draw_up_to(target)
	_log("抽牌阶段：手牌 %d → %d（抽牌数 %d，实际抽到 %d 张）。" % [
		before, piles.hand.size(), target, drawn.size()])
	hand_changed.emit()
	_enter_phase(Phase.PLAYER_PLAY)


## 结算阶段：清除只持续到本阶段的敌人护盾，并结算玩家流血与虚弱时长。
## 朱獳「自詨」：玩家回合结束判定阶段，按本回合是否被恐惧给予对应状态并结算。
func _settle_zhuru_statuses() -> void:
	for enemy in enemy_states:
		if enemy == null or not enemy.is_alive() or enemy.behavior == null:
			continue
		if enemy.behavior.get_enemy_id() != "zhuru":
			continue
		if not enemy.behavior.has_method("self_status_effects"):
			continue
		var effects: Dictionary = enemy.behavior.self_status_effects(player_feared_last_turn)
		var status_id: String = effects.get("status_id", "")
		if status_id == "":
			continue
		var value := int(effects.get("value", 0))
		enemy.status_bag.set_value(status_id, value, 0, STATUS_CATALOG.find(status_id))
		if effects.has("heal"):
			var heal := int(effects["heal"])
			enemy.health = mini(enemy.health + heal, enemy.current_max_health())
			_log("朱獳「自詨·恐鸣」：回复 %d 点生命。" % heal)
		if effects.has("strength"):
			var strength := int(effects["strength"])
			enemy.strength += strength
			_log("朱獳「自詨·呼名」：获得 %d 层力量。" % strength)
		enemy_states_changed.emit()


func _player_resolve() -> void:
	if not _player_resolve_judgement():
		return
	_player_resolve_cleanup()
	_log("结算阶段结束。")
	_enter_phase(Phase.PLAYER_DISCARD)


## 判定阶段：执行所有「回合结束时」的**状态效果**（伤害/治疗/给力量等），不改层数。
## 返回 false 表示战斗已结束、应提前退出。
func _player_resolve_judgement() -> bool:
	if round_number == 1 and _event_first_turn_end_health_loss > 0:
		var event_loss := _event_modify_damage(_event_first_turn_end_health_loss)
		_event_first_turn_end_health_loss = 0
		_apply_pollution_increase(event_loss)
		pollution_changed.emit()
		_log("奇遇代价：首回合结束失去 %d 点生命（污染 %d/%d）。" % [
			event_loss, pollution, pollution_max])
		if _check_combat_end():
			return false
	if player_bleed > 0:
		# 决策 C5：流血属于伤害——先扣护盾，不足的部分才转为污染值。
		var bleed_damage := _event_modify_damage(
			player_bleed * COMBAT_RULES.player_bleed_pollution_per_layer,
			PackedStringArray(["bleed"]))
		var bleed_absorbed := mini(player_shield, bleed_damage)
		player_shield -= bleed_absorbed
		retained_shield = maxi(retained_shield - bleed_absorbed, 0)
		_note_jingshi_damage_blocked(bleed_absorbed)
		if bleed_absorbed > 0:
			player_status_changed.emit()
		var pollution_gain := bleed_damage - bleed_absorbed
		_player_take_damage(pollution_gain, bleed_absorbed)
		pollution_changed.emit()
		_log("玩家流血造成 %d 点伤害，护盾抵消 %d 点（污染 %d/%d）。" % [
			pollution_gain, bleed_absorbed, pollution, pollution_max])
		if _check_combat_end():
			# 即使因此判负，流血仍按「回合结束时」减少 1 层（消除阶段照常执行这一项）。
			player_bleed -= 1
			player_status_changed.emit()
			return false
	# 缠绞：受到「层数」点伤害（按污染值结算），层数不自动减少。
	if player_tangle > 0:
		var tangle_damage := _event_modify_damage(player_tangle, PackedStringArray(["tangle"]))
		_apply_pollution_increase(tangle_damage)
		pollution_changed.emit()
		_log("缠绞：受到 %d 点伤害（污染 %d/%d），缠绞仍有 %d 层。" % [
			tangle_damage, pollution, pollution_max, player_tangle])
		if _check_combat_end():
			return false
	# 灼烧：受到「层数」点伤害（按污染值结算），层数在消除阶段 -1。
	if player_burn > 0:
		var burn_damage := _event_modify_damage(player_burn, PackedStringArray(["fire", "burn"]))
		_apply_pollution_increase(burn_damage)
		pollution_changed.emit()
		_log("灼烧：受到 %d 点伤害（污染 %d/%d）。" % [
			burn_damage, pollution, pollution_max])
		if _check_combat_end():
			player_burn -= 1
			player_status_changed.emit()
			return false
	# 黄泉讼·业债：玩家回合结束，对全体敌人按记录值结算（正常伤害，先扣盾），然后清空并移除。
	if player_status_bag.has("huangquan_debt"):
		var debt_value := player_status_bag.value_of("huangquan_debt")
		player_status_bag.remove("huangquan_debt", 1 << 20)
		if debt_value > 0:
			_huangquan_settling = true
			for index in enemy_states.size():
				if _is_live_enemy(index):
					_damage_enemy(index, debt_value, true)
					_apply_run_burn(index)
			_huangquan_settling = false
			_log("黄泉讼：业债结算 %d 点伤害。" % debt_value)
	# 黄泉讼：回合结束 X=X-1，为 0 时移除。
	if player_status_bag.has("huangquan_suit"):
		var hq_turns := player_status_bag.turns_of("huangquan_suit")
		if hq_turns <= 1:
			player_status_bag.remove("huangquan_suit", 1 << 20)
		else:
			player_status_bag.set_turns("huangquan_suit", hq_turns - 1)
		player_status_changed.emit()
	# 泣血屏障：回合结束对全体造成记录伤害 30%。
	if player_status_bag.has("qixue_barrier"):
		var qixue := player_status_bag.value_of("qixue_barrier")
		player_status_bag.remove("qixue_barrier")
		player_status_changed.emit()
		if qixue > 0:
			_damage_all_enemies(maxi(floori(float(qixue) * 0.3), 1))
			_log("泣血屏障：记录 %d，反伤 %d。" % [qixue, maxi(floori(float(qixue) * 0.3), 1)])
	_tick_thunder_dormancy()
	# 恐惧：记录本回合是否恐惧（供朱獳「自詨」判定）。
	player_feared_last_turn = player_fear
	_settle_zhuru_statuses()
	# 犨「啼声伪弱」：按累计伤害给力量（清零在消除阶段）。
	for enemy in enemy_states:
		if not enemy.is_alive():
			continue
		var turn_end_status := enemy.behavior.player_turn_end_status()
		if turn_end_status == "":
			continue
		var accumulated := enemy.status_bag.value_of(turn_end_status)
		if accumulated > 0:
			var gained := int(accumulated / 10) * 2
			if gained > 0:
				enemy.strength += gained
				_log("%s 的「啼声伪弱」结算：累计 %d 点伤害，获得 %d 层力量。" % [
					enemy.behavior.get_display_name(), accumulated, gained])
	# 「大旱 / 大兵」：回合结束时获得对应层数（下一回合结算伤害）。
	var dahan := player_status_bag.value_of("dahan")
	if dahan > 0:
		_gain_player_burn(dahan)
		_log("大旱：获得 %d 层灼烧（当前 %d 层）。" % [dahan, player_burn])
	var dabing := player_status_bag.value_of("dabing")
	if dabing > 0:
		player_fragile += dabing
		_log("大兵：获得 %d 层脆弱（当前 %d 层）。" % [dabing, player_fragile])
	player_status_changed.emit()
	return true


## 消除阶段：只处理带「回合结束时」钩子的状态的**数值变化**。
func _player_resolve_cleanup() -> void:
	# 网瘾少年：本回合电量在回合结束时清零（下回合开始时再补 20）。
	if role != null and role.role_id == WANGYIN_ROLE_ID and secondary_energy > 0:
		secondary_energy = 0
		player_status_changed.emit()
	if player_bleed > 0:
		player_bleed -= 1
		player_status_changed.emit()
	if player_burn > 0:
		player_burn -= 1
		if player_burn <= 0:
			_player_burn_source_index = -1
		player_status_changed.emit()
	if player_weak_turns > 0:
		player_weak_turns -= 1
		player_status_changed.emit()
	if player_fragile > 0:
		player_fragile -= 1
		player_status_changed.emit()
	if player_temporary_strength > 0:
		player_temporary_strength = 0
		player_status_changed.emit()
	# 电子榨菜：回合结束消失。
	if player_status_bag.value_of("dianzizhacai") > 0:
		player_status_bag.set_value("dianzizhacai", 0, 0, STATUS_CATALOG.find("dianzizhacai"))
		player_status_changed.emit()
	# 「土生金」「金生水」：持有者（玩家）回合结束时各减 1 层（决策 #137）。
	if earth_metal_turns > 0:
		earth_metal_turns -= 1
		player_status_changed.emit()
	if metal_water_turns > 0:
		metal_water_turns -= 1
		player_status_changed.emit()
	# 恐惧随回合结束消失。
	if player_fear:
		player_fear = false
		player_status_changed.emit()
		_log("恐惧随回合结束消失。")
	# 敌人侧：只在本玩家回合内有效的累计值清零。
	for enemy in enemy_states:
		if not enemy.is_alive():
			continue
		var turn_end_status := enemy.behavior.player_turn_end_status()
		if turn_end_status != "":
			enemy.status_bag.set_value(turn_end_status, 0)
		enemy.behavior.on_player_turn_end()

## 弃牌阶段：**手牌为空时直接跳过**；否则停下来等界面选择要丢弃的牌
## （`is_discard_selectable()` 为真，界面调用 `confirm_discard()` 结束本阶段）。
## "可选"意味着不弃牌也是合法选择，所以确认 0 张同样能结束阶段。
func _player_discard() -> void:
	if role != null and role.skip_discard_phase:
		_log("弃牌阶段：%s 跳过弃牌，直接进入敌人回合。" % role.display_name)
		_end_discard_phase()
		return
	if piles.hand.is_empty():
		_log("弃牌阶段：没有手牌，跳过这一阶段。")
		_end_discard_phase()
		return
	_log("弃牌阶段：请选择要丢弃的手牌（可一张都不选）。")


func _enemy_turn_start() -> void:
	_sync_extra_turn_statuses()
	if _skip_enemy_turn_once:
		_skip_enemy_turn_once = false
		_log("跳过敌方回合。")
		_enemy_turn_end()
		return
	if not _encounter_active:
		_log("敌人回合 · 回合开始：没有配置遭遇敌人。")
	else:
		_log("敌人回合 · 回合开始：执行已预告的行动。")
		var thorns_cleared := false
		for enemy in enemy_states:
			if enemy.is_alive() and enemy.thorns > 0:
				_log("%s 的荆棘消退（%d 层）。" % [
					enemy.behavior.get_display_name(), enemy.thorns])
				enemy.thorns = 0
				thorns_cleared = true
		if thorns_cleared:
			enemy_states_changed.emit()
		# 决策 C6：敌方的护盾在**持有者自己的回合开始**清除——
		# 上一回合拿到的护盾到此为止，不依赖它这一回合是否执行行动。
		var shields_cleared := false
		for enemy in enemy_states:
			if enemy.shield <= 0 or enemy.shield_granted_round < 0:
				continue
			if enemy.shield_granted_round >= round_number:
				continue
			_log("%s 的护盾在回合开始时消失（%d 点）。" % [
				enemy.behavior.get_display_name(), enemy.shield])
			enemy.shield = 0
			enemy.shield_expiry = EnemyCombatAction.ShieldExpiry.NONE
			enemy.armor_shield = 0
			shields_cleared = true
		if shields_cleared:
			enemy_states_changed.emit()
		# 生机断绝：每个存活敌人在自己的回合开始、行动前直接失去等同层数的生命。
		for index in enemy_states.size():
			var sever_enemy := enemy_states[index]
			if sever_enemy == null or not sever_enemy.is_alive():
				continue
			var sever_layers := sever_enemy.shengji_jueduan
			if sever_layers <= 0:
				continue
			_log("%s 的「生机断绝」发作，失去 %d 点生命（%d 层）。" % [
				sever_enemy.behavior.get_display_name(),
				mini(sever_enemy.health, sever_layers), sever_layers])
			_damage_enemy_direct(index, sever_layers)
			if phase == Phase.FINISHED:
				return
		for enemy in enemy_states:
			if enemy.is_alive():
				var strength_before := enemy.strength
				enemy.behavior.on_enemy_turn_start(enemy)
				if enemy.strength != strength_before:
					enemy_states_changed.emit()
					_log("%s 获得 %d 层力量（当前 %d 层）。" % [
						enemy.behavior.get_display_name(),
						enemy.strength - strength_before, enemy.strength])
				if enemy.behavior is ZhulongBehavior:
					_apply_zhulong_environment_passive(enemy)
				var bitter_layers := enemy.status_bag.value_of("jiu_shou_kusawa")
				if bitter_layers > 0:
					player_poison += bitter_layers
					player_status_changed.emit()
					_log("%s 使玩家获得 %d 层中毒（当前 %d 层）。" % [
						enemy.behavior.get_display_name(),
						bitter_layers, player_poison])
		# 大旱 / 大兵：鼓、钦䲹死后留下的战场减益，每个敌人回合开始时施加。

		# 蜚：非换场回合，在每个敌人回合开始时施加 1 层当前场地的状态。
		_tick_fei_field()
	_enter_phase(Phase.ENEMY_ACT)


## 烛龙环境被动仅在其存活的敌人回合开始结算一次。
func _apply_zhulong_environment_passive(enemy: BattleEnemyState) -> void:
	if enemy == null or not enemy.is_alive() or not (enemy.behavior is ZhulongBehavior):
		return
	var definition := enemy.definition
	var behavior := enemy.behavior as ZhulongBehavior
	var enemy_changed := false
	match behavior.environment_key():
		"day_summer":
			if definition.day_summer_player_burn > 0:
				_gain_player_burn(definition.day_summer_player_burn, enemy_states.find(enemy))
				_log("昼 + 夏：玩家获得 %d 层灼烧（当前 %d 层）。" % [
					definition.day_summer_player_burn, player_burn])
		"day_winter":
			if definition.day_winter_player_fragile > 0:
				player_fragile += definition.day_winter_player_fragile
				player_status_changed.emit()
				_log("昼 + 冬：玩家获得 %d 层脆弱（当前 %d 层）。" % [
					definition.day_winter_player_fragile, player_fragile])
		"night_summer":
			if definition.night_summer_self_shield > 0:
				var shield_gain := _enemy_shield_after_modifiers(
					enemy, definition.night_summer_self_shield)
				enemy.shield += shield_gain
				enemy.shield_expiry = EnemyCombatAction.ShieldExpiry.NONE
				enemy.shield_granted_round = round_number
				enemy_changed = shield_gain > 0
				_log("夜 + 夏：烛龙获得 %d 点护盾（当前 %d 点）。" % [
					shield_gain, enemy.shield])
		"night_winter":
			if definition.night_winter_self_strength > 0:
				enemy.strength += definition.night_winter_self_strength
				enemy_changed = true
				_log("夜 + 冬：烛龙获得 %d 层力量（当前 %d 层）。" % [
					definition.night_winter_self_strength, enemy.strength])
	if enemy_changed:
		enemy_states_changed.emit()


func _enemy_act() -> void:
	if _encounter_active:
		# 先快照：召唤会在行动过程中往 enemy_states 里追加新敌人，
		# 新召唤物从下一个敌人行动阶段才开始行动。
		var acting_enemies: Array[BattleEnemyState] = []
		acting_enemies.assign(enemy_states)
		for enemy in acting_enemies:
			if not enemy.is_alive():
				continue
			var strength_before := enemy.strength
			var health_before := enemy.health
			enemy.behavior.on_enemy_action_start(enemy, player_feared_last_turn)
			if enemy.strength != strength_before:
				_log("%s 获得 %d 层力量（当前 %d 层）。" % [
					enemy.behavior.get_display_name(), enemy.strength - strength_before,
					enemy.strength])
			if enemy.health != health_before:
				_log("%s 恢复 %d 点生命（%d → %d）。" % [
					enemy.behavior.get_display_name(), enemy.health - health_before,
					health_before, enemy.health])
			var intent := enemy.behavior.get_intent()
			if enemy.behavior.stun_pending:
				enemy.behavior.stun_pending = false
				enemy_states_changed.emit()
				_log("%s 被眩晕，跳过行动。" % enemy.behavior.get_display_name())
				continue
			_log(enemy.behavior.on_enemy_act())
			if intent.is_empty():
				continue
			var action := enemy.definition.action_for(intent)
			if action == null:
				push_error("敌人 %s 的意图 %s 缺少数值配置。" % [
					enemy.definition.enemy_id, intent])
				continue
			if _apply_enemy_action(enemy, action):
				return
	else:
		_log("敌人回合 · 敌人行动：没有配置遭遇敌人。")
	_enter_phase(Phase.ENEMY_TURN_END)


func _enemy_turn_end() -> void:
	# 假嘟：敌人额外行动一次（只触发一次）。
	if _extra_enemy_action_pending:
		_extra_enemy_action_pending = false
		_log("假嘟：敌人额外行动一次。")
		_enter_phase(Phase.ENEMY_ACT)
		return
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if not enemy.is_alive():
			continue
		if enemy.bleed > 0:
			var bleed_damage := _wangyin_dot_damage(
				enemy.bleed * COMBAT_RULES.enemy_bleed_damage_per_layer)
			enemy.bleed -= 1
			_log("%s 流血受到 %d 点伤害，流血剩余 %d 层。" % [
				enemy.behavior.get_display_name(), bleed_damage, enemy.bleed])
			_damage_enemy(index, bleed_damage)
			if phase == Phase.FINISHED:
				return
		if enemy.is_alive() and enemy.burn > 0:
			var burn_damage := _wangyin_dot_damage(
				enemy.burn * COMBAT_RULES.event_burn_damage_per_layer)
			enemy.burn = maxi(enemy.burn - COMBAT_RULES.event_burn_decay_per_turn, 0)
			enemy_states_changed.emit()
			_log("%s 灼烧受到 %d 点伤害，灼烧剩余 %d 层。" % [
				enemy.behavior.get_display_name(), burn_damage, enemy.burn])
			_damage_enemy(index, burn_damage)
			if phase == Phase.FINISHED:
				return
		# 息壤种：附着敌人，每回合结束造成基础 1 点伤害并给施加者 1 层包浆；不依赖灼烧。
		if enemy.is_alive():
			var seed_layers := enemy.status_bag.value_of("xirang")
			if seed_layers > 0:
				var seed_damage := 1 + maxi(_wy_seed_bonus_this_turn, 0)
				_damage_enemy(index, seed_damage)
				_wy_gain_baojang(1)
				_log("息壤种：%s 受到 %d 点伤害，包浆 +1。" % [
					enemy.behavior.get_display_name(), seed_damage])
				if phase == Phase.FINISHED:
					return
		if enemy.xuanyuan > 0:
			enemy.xianji += 5
			enemy.xuanyuan -= 1
			enemy_states_changed.emit()
			_log("%s 的「玄渊」结算：获得 5 层陷寂（当前 %d%%）。" % [
				enemy.behavior.get_display_name(), enemy.xianji])
		if enemy.stat_reduction_turns > 0:
			enemy.stat_reduction_turns -= 1
			if enemy.stat_reduction_turns == 0:
				enemy.stat_reduction_percent = 0
		if enemy.damage_reduction_turns > 0:
			enemy.damage_reduction_turns -= 1
			if enemy.damage_reduction_turns == 0:
				enemy.damage_reduction_percent = 0
		if enemy.shield_reduction_turns > 0:
			enemy.shield_reduction_turns -= 1
			if enemy.shield_reduction_turns == 0:
				enemy.shield_reduction_percent = 0
		if enemy.armor_shield > 0:
			var expired_armor_shield := mini(enemy.shield, enemy.armor_shield)
			enemy.shield -= expired_armor_shield
			enemy.armor_shield = 0
			if expired_armor_shield > 0:
				_log("%s 的覆甲护盾到期，清除 %d 点（剩余 %d）。" % [
					enemy.behavior.get_display_name(), expired_armor_shield, enemy.shield])
		if enemy.armor > 0:
			var armor_shield := _enemy_shield_after_modifiers(enemy, enemy.armor)
			enemy.shield += armor_shield
			enemy.armor_shield = armor_shield
			enemy.armor -= 1
			_log("%s 按覆甲获得 %d 点护盾（覆甲剩余 %d 层）。" % [
				enemy.behavior.get_display_name(), armor_shield, enemy.armor])
		# 无实体（诸怀）：按 states.md 口径，持有者回合结束时 -1 层。
		if enemy.intangible > 0:
			enemy.intangible -= 1
			_log("%s 的「无实体」减少 1 层（剩余 %d 层）。" % [
				enemy.behavior.get_display_name(), enemy.intangible])
		if enemy.is_alive():
			_tick_omen_status(enemy)
			enemy.behavior.on_enemy_turn_end(round_number)
	enemy_states_changed.emit()
	_tick_hidden_dragon_attack()
	_tick_enemy_status_turns()
	_log("敌人回合 · 回合结束。")
	# 尊嘟：本回合结束后获得一个额外回合（不增加轮数）。
	if player_status_bag.value_of("zundu") > 0:
		player_status_bag.set_value("zundu", 0, 0, STATUS_CATALOG.find("zundu"))
		player_status_changed.emit()
		_log("尊嘟：获得一个额外回合。")
		_enter_phase(Phase.PLAYER_TURN_START)
		return
	round_number += 1
	_enter_phase(Phase.PLAYER_TURN_START)


## 按顺序结算一张卡的所有效果。**卡牌效果固定在出牌阶段即时结算**（[`01_core_loop.md`]）。
## 同一张卡上多条效果之间的顺序 = 数组顺序（这是卡牌自身的数据，不是"阶段内多效果"的排序规则）。
##
## **无极的阴阳分路**（决策 #112 / #114）：按这张卡注入的阴 / 阳点数选一路——
## 只注阳走「阳」、只注阴走「阴」、两种都注走「阴阳」（前 1 阴 + 1 阳是门槛），
## 一点没注则按玩家当前的阴阳状态走。`CardEffectDefinition.mode` 不是这一路的效果会被跳过。
## 一键三连：按档位三段伤害；低电先折半再分段，每段最低 1。
func _apply_sanjian(card: CardDefinition) -> void:
	# 三档总伤害走卡牌配置 `role_action_values`（0/20/40 电档）；有养龙虾时锁定 20 电档并免费。
	var tier_values := _card_action_values(card)
	var tier := 1 if player_status_bag.value_of("yanglongxia") > 0 else sanjian_tier(card)
	var total: int = 0
	if not tier_values.is_empty():
		total = tier_values[clampi(tier, 0, tier_values.size() - 1)]
	if _wangyin_low_battery_resolution and total > 0:
		total = maxi(floori(float(total) * 0.5), 1)
	# 三段均分总伤害；余数依次加到前几段，保证三段合计正好等于总伤害。
	var each := total / 3
	var remainder := total % 3
	for i in 3:
		var hit_damage := each + (1 if i < remainder else 0)
		var target := _effect_target_indices()
		if target.is_empty():
			break
		if hit_damage > 0:
			_damage_enemy(target[0], hit_damage, true)
	_log("一键三连：档位 %d，总伤害 %d，每段 %d（余数 %d）。" % [tier, total, each, remainder])


## 每次主动技能开始前重置「单技能」计数。
func _wy_reset_skill_counters() -> void:
	_wy_skill_baojang = 0
	_wy_skill_barrage = 0
	_wy_skill_cache = 0


## 出牌结束后消费「满层待触发」：给主目标 +1 层电子包浆并返还 10 电。
func _wy_consume_pending() -> void:
	if not _wy_baojang_pending:
		return
	_wy_baojang_pending = false
	var targets := _effect_target_indices()
	if targets.is_empty():
		return
	var target := enemy_states[targets[0]]
	if target != null and target.is_alive():
		target.status_bag.set_value("electronic_baojang",
			target.status_bag.value_of("electronic_baojang") + 1, 0,
			STATUS_CATALOG.find("electronic_baojang"))
		energy = mini(energy + 10, role.energy_max if role != null and role.energy_max > 0 else energy + 10)
		_log("电子包浆：主目标 +1 层，返还 10 点电量。")


## 角色专属卡：把 `role_action_values` 读成整数数组（没配时返回空）。
func _card_action_values(card: CardDefinition) -> PackedInt32Array:
	var raw = card.get("role_action_values") if card != null else null
	if raw is PackedInt32Array:
		return raw
	return PackedInt32Array()


## 硬控·相柳缠身：造成伤害并施加「麻痹」。
## `role_action_values` = [伤害, 麻痹层数, 麻痹上限, 持续回合]。
func _apply_xiangliu_bind(card: CardDefinition) -> void:
	var values := _card_action_values(card)
	var damage := values[0] if values.size() > 0 else 0
	var layers := values[1] if values.size() > 1 else 0
	var cap := values[2] if values.size() > 2 else layers
	var turns := values[3] if values.size() > 3 else 1
	for index in _effect_target_indices():
		var enemy := enemy_states[index]
		if enemy == null or not enemy.is_alive():
			continue
		if damage > 0:
			_damage_enemy(index, damage, true)
		if not enemy.is_alive() or layers <= 0:
			continue
		var current := enemy.status_bag.value_of("paralysis")
		var total := mini(current + layers, maxi(cap, layers))
		enemy.status_bag.set_value("paralysis", total, turns,
			STATUS_CATALOG.find("paralysis"))
		_log("相柳缠身：对 %s 施加麻痹（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), total])
	enemy_states_changed.emit()


## 退退退·却邪步：造成伤害 + 降低目标伤害；叠到上限层数时沉默并清零。
## `role_action_values` = [伤害, 伤害降低百分比, 持续回合, 触发层数, 沉默回合]。
func _apply_exorcism_step(card: CardDefinition) -> void:
	var values := _card_action_values(card)
	var damage := values[0] if values.size() > 0 else 0
	var reduction := values[1] if values.size() > 1 else 0
	var turns := values[2] if values.size() > 2 else 1
	var trigger := values[3] if values.size() > 3 else 0
	var silence_turns := values[4] if values.size() > 4 else 1
	for index in _effect_target_indices():
		var enemy := enemy_states[index]
		if enemy == null or not enemy.is_alive():
			continue
		if damage > 0:
			_damage_enemy(index, damage, true)
		if not enemy.is_alive():
			continue
		if reduction > 0:
			enemy.stat_reduction_percent = mini(enemy.stat_reduction_percent + reduction, 100)
			enemy.stat_reduction_turns = maxi(enemy.stat_reduction_turns, turns)
		var layers := int(_qiesha_layers.get(index, 0)) + 1
		_qiesha_layers[index] = layers
		if trigger > 0 and layers >= trigger:
			_qiesha_layers[index] = 0
			enemy.status_bag.set_value("silence", 1, maxi(silence_turns, 1),
				STATUS_CATALOG.find("silence"))
			_log("却邪步：%s 叠满 %d 层，附加沉默 %d 回合。" % [
				enemy.behavior.get_display_name(), trigger, maxi(silence_turns, 1)])
	enemy_states_changed.emit()


## 滤芯回田·包浆归种：降污 12；清空时按溢出提高本回合种子伤害，并每回合最多叠 1 层包浆。
func _apply_lvxin_huitian(_card: CardDefinition) -> void:
	var before := pollution
	_reduce_pollution(12)
	if before <= 0 or pollution > 0:
		_log("滤芯回田：降低污染值 12 点（当前 %d）。" % pollution)
		return
	var overflow := maxi(12 - before, 0)
	var seed_gain := mini(floori(float(overflow) / 3.0), 2)
	_wy_seed_bonus_this_turn = mini(_wy_seed_bonus_this_turn + seed_gain, 2)
	if not _wy_lvxin_baojang_this_turn:
		if _wy_gain_baojang(1) > 0:
			_wy_lvxin_baojang_this_turn = true
	_log("滤芯回田：清空污染，种子本回合伤害 +%d（共 +%d）。" % [
		seed_gain, _wy_seed_bonus_this_turn])


## 缓存清道·断网排污：降污 22；清空时返还 6 电并抽 1，溢出每 5 点再回 1 电（最多 +3、总上限 9）。
func _apply_huancun_qingdao(_card: CardDefinition) -> void:
	var before := pollution
	_reduce_pollution(22)
	if before <= 0 or pollution > 0:
		_log("缓存清道：降低污染值 22 点（当前 %d）。" % pollution)
		return
	var overflow := maxi(22 - before, 0)
	var extra_refund := mini(floori(float(overflow) / 5.0), 3)
	var refund := mini(6 + extra_refund, 9)
	var before_energy := energy
	energy = mini(energy + refund,
		role.energy_max if role != null and role.energy_max > 0 else energy + refund)
	var actually_refunded := energy - before_energy
	piles.draw(1)
	hand_changed.emit()
	_log("缓存清道：清空污染，溢出 %d，返还 %d 电并抽 1 张。" % [
		overflow, actually_refunded])


## 弹幕除污·净屏护体：降污 18；清空时获得 3 护盾，溢出每 5 点获得 1 点弹幕（最多 2、上限 4）。
func _apply_danmu_chuwu(_card: CardDefinition) -> void:
	var before := pollution
	_reduce_pollution(18)
	if before <= 0 or pollution > 0:
		_log("弹幕除污：降低污染值 18 点（当前 %d）。" % pollution)
		return
	_gain_card_shield(3)
	var overflow := maxi(18 - before, 0)
	var barrage_gain := mini(floori(float(overflow) / 5.0), 2)
	if barrage_gain > 0:
		_wy_gain_barrage(barrage_gain)
	_log("弹幕除污：清空污染，获得 3 护盾；溢出 %d，获得 %d 点弹幕。" % [
		overflow, barrage_gain])


## 出牌结算的统一收尾：清结算闸门与临时状态、夹取数值、刷新信号。
## **所有提前返回的分支都必须经过它**，否则界面会停在「正在结算」而无法继续出牌。
func _finish_card_resolution() -> void:
	var resolved_card := _current_cast_card
	_trigger_ten_wings(_current_cast_card)
	_current_cast_card = null
	_wangyin_low_battery_resolution = false
	_is_settling = false
	_settling_started_msec = 0
	_clamp_energy_to_max()
	_sanitize_player_resources()
	if resolved_card != null:
		card_resolved.emit(resolved_card)


## 结算看门狗：结算已持续多少秒（不在结算中为 0）。
func resolution_stuck_seconds() -> float:
	if not _is_settling or _settling_started_msec <= 0:
		return 0.0
	return float(Time.get_ticks_msec() - _settling_started_msec) / 1000.0


## 结算看门狗判定（阈值见 `CombatRules.card_resolution_watchdog_seconds`）。
func resolution_watchdog_expired() -> bool:
	if COMBAT_RULES == null or not _is_settling:
		return false
	var limit := COMBAT_RULES.card_resolution_watchdog_seconds
	if limit <= 0.0:
		return false
	return resolution_stuck_seconds() >= limit


## 强制收尾：结算看门狗触发时由 `InGame` 调用，保证界面能继续操作。
func force_finish_resolution() -> void:
	if not _is_settling:
		return
	push_warning("出牌结算超过 %.1f 秒未完成，已强制收尾。" % resolution_stuck_seconds())
	_finish_card_resolution()
	hand_changed.emit()
	player_status_changed.emit()


## 出牌的统一入口：先消费上一张牌留下的「蓄势」，再结算本牌；本牌新获得的蓄势保留到下一张。
func _apply_effects(card: CardDefinition, injected: int) -> void:
	var carried_charge := maxi(player_status_bag.value_of("xushi"), 0)
	if carried_charge > 0:
		player_status_bag.set_value("xushi", 0, 0, STATUS_CATALOG.find("xushi"))
		_log("蓄势：本张牌的攻击 / 防御获得 +%d。" % carried_charge)
		player_status_changed.emit()
	_card_stored_charge_bonus = carried_charge
	_apply_effects_internal(card, injected)
	_card_stored_charge_bonus = 0


## 当前玩家持有的蓄势层数。
func stored_charge() -> int:
	return maxi(player_status_bag.value_of("xushi"), 0)


func _apply_effects_internal(card: CardDefinition, injected: int) -> void:
	var previous_element := last_card_element
	var cast_mode := _cast_mode_for(card, injected)
	_last_resolved_cast_mode = _mode_name_for(card)
	var mode_injected := _mode_injected(injected, cast_mode)
	var daohua_puti_on := player_status_bag.has("daohua_puti")
	var daohua_yanluo_on := player_status_bag.has("daohua_yanluo")
	_apply_yinyang_wuji(card, cast_mode, mode_injected)
	_wy_reset_skill_counters()
	if String(card.get("role_action_id")) == "chanxin_awaken":
		_yinian_awaken = mini(_yinian_awaken + 3, 100)
		_yinian_apply_stage()
		_log("禅心悟道：获得 3% 觉醒。")
		return
	if String(card.get("role_action_id")) == "chanxin_skip":
		_yinian_awaken = mini(_yinian_awaken + 3, 100)
		_yinian_apply_stage()
		# 进化禅心悟道（道化菩提 / 道化阎罗）打出后「消失」：从弃牌堆搬进消耗牌堆，
		# 本场不再回到抽牌堆 / 弃牌堆（决策 #305）。基础禅心悟道仍正常循环。
		if piles.exhaust_from_discard(card):
			_log("%s 消失，进入消耗牌堆。" % card.display_name)
		_log("禅心悟道：获得 3% 觉醒，跳过本回合。")
		end_turn()
		return
	if String(card.get("role_action_id")) == "sanjian":
		_apply_sanjian(card)
		_wy_consume_pending()
		_apply_daohe_wuxing(previous_element, card)
		_clamp_energy_to_max()
		_cast_bonus_percent = 0
		return
	if String(card.get("role_action_id")) == "wangyin_xiangliu_bind":
		_apply_xiangliu_bind(card)
		_wy_consume_pending()
		_clamp_energy_to_max()
		_cast_bonus_percent = 0
		return
	if String(card.get("role_action_id")) == "wangyin_exorcism_step":
		_apply_exorcism_step(card)
		_wy_consume_pending()
		_clamp_energy_to_max()
		_cast_bonus_percent = 0
		return
	if String(card.get("role_action_id")) == "wangyin_lvxin_huitian":
		_apply_lvxin_huitian(card)
		_wy_consume_pending()
		_apply_daohe_wuxing(previous_element, card)
		_clamp_energy_to_max()
		_cast_bonus_percent = 0
		return
	if String(card.get("role_action_id")) == "wangyin_huancun_qingdao":
		_apply_huancun_qingdao(card)
		_wy_consume_pending()
		_apply_daohe_wuxing(previous_element, card)
		_clamp_energy_to_max()
		_cast_bonus_percent = 0
		return
	if String(card.get("role_action_id")) == "wangyin_danmu_chuwu":
		_apply_danmu_chuwu(card)
		_wy_consume_pending()
		_apply_daohe_wuxing(previous_element, card)
		_clamp_energy_to_max()
		_cast_bonus_percent = 0
		return
	if card.effects.is_empty():
		_log("「%s」没有任何效果（只进弃牌堆）。" % card.display_name)
	else:
		# 巽·申命：这张卡额外打出一次
		var casts := 2 if extra_cast_pending else 1
		var extra_injected := extra_cast_yin_bonus
		if extra_cast_pending:
			extra_cast_pending = false
			extra_cast_yin_bonus = 0
			_log("申命：这张卡额外打出一次。")
		# 三接口：申命状态（APPLY_STATUS "shenming"）也提供一次额外打出，并把注入的阴作为附带
		if shenming_layers > 0:
			casts += 1
			shenming_layers -= 1
			extra_injected += extracted_points_of_kind(0)
			_log("申命：这张卡额外打出一次（剩余 %d 张）。" % shenming_layers)
		for cast_index in casts:
			var cast_injected := mode_injected
			if cast_index > 0 and extra_injected > 0:
				cast_injected += extra_injected
				_log("申命：额外打出时附带 %d 点阴。" % extra_injected)
			for effect in card.effects:
				if effect == null:
					continue
				if effect.mode != CardEffectDefinition.Mode.ANY and effect.mode != cast_mode:
					continue
				_apply_effect(effect, cast_injected)
				if phase == Phase.FINISHED:
					break
			if phase == Phase.FINISHED:
				break
		_apply_clone_copy(card, mode_injected, cast_mode)
	if daohua_puti_on:
		_gain_player_shield(2)
	if daohua_yanluo_on:
		for enemy in enemy_states:
			if enemy != null and enemy.is_alive():
				enemy.burn += 1
		_log("道化阎罗：全体 +1 层灼烧。")
	_wy_consume_pending()
	_apply_daohe_wuxing(previous_element, card)
	_clamp_energy_to_max()
	_cast_bonus_percent = 0
	# 成功打出一张牌：通知每个存活敌人（飞鱼「赤文蓄雷」按张数蓄增伤）。
	for enemy in enemy_states:
		if enemy.is_alive():
			enemy.behavior.on_player_card_played()
			var xulei := enemy.status_bag.value_of("xulei")
			if xulei > 0:
				enemy.temporary_strength += xulei


## 被动「阴阳无极」（决策 #115）：注入的能量与这张卡的八卦属性**相合**时，本张卡效果 +20%；
## **相反**时返还一半注入量到另一种能量。**阴阳同时注入不触发**这两条。
func _apply_yinyang_wuji(card: CardDefinition, cast_mode: CardEffectDefinition.Mode,
		injected: int) -> void:
	_cast_bonus_percent = 0
	if not has_passive_card(PASSIVE_YINYANG_WUJI):
		return
	if card == null or card.polarity == CardDefinition.Polarity.NONE:
		return
	if cast_mode == CardEffectDefinition.Mode.BOTH:
		return
	var card_mode := CardEffectDefinition.Mode.YANG \
		if card.polarity == CardDefinition.Polarity.YANG \
		else CardEffectDefinition.Mode.YIN
	if cast_mode == card_mode:
		_cast_bonus_percent = maxi(COMBAT_RULES.yinyang_match_bonus_percent, 0)
		_log("阴阳无极：能量与「%s」相合，本张卡效果 +%d%%。" % [
			card.display_name, _cast_bonus_percent])
		return
	if cast_mode != CardEffectDefinition.Mode.YANG and cast_mode != CardEffectDefinition.Mode.YIN:
		return
	var refund := floori(
		float(injected) * float(maxi(COMBAT_RULES.yinyang_refund_percent, 0)) / 100.0)
	if refund <= 0:
		return
	if cast_mode == CardEffectDefinition.Mode.YANG:
		energy += refund
		_log("阴阳无极：能量与「%s」相反，返还 %d 点%s。" % [
			card.display_name, refund, _energy_name()])
	else:
		secondary_energy += refund
		_log("阴阳无极：能量与「%s」相反，返还 %d 点%s。" % [
			card.display_name, refund, secondary_energy_name()])
	player_status_changed.emit()


## 被动「道合五行」（决策 #115）：上一张卡的五行**生**当前卡的五行时，按当前卡的五行触发一次效果。
func _apply_daohe_wuxing(previous_element: int, card: CardDefinition) -> void:
	if card == null or card.element == CardDefinition.Element.NONE:
		return
	if has_passive_card(PASSIVE_DAOHE_WUXING) and previous_element != 0 \
			and _element_generates(previous_element, card.element):
		_trigger_five_elements(card.element)
	last_card_element = card.element


## 五行相生：木 → 火 → 土 → 金 → 水 → 木。
func _element_generates(previous_element: int, current_element: int) -> bool:
	match previous_element:
		CardDefinition.Element.WOOD:
			return current_element == CardDefinition.Element.FIRE
		CardDefinition.Element.FIRE:
			return current_element == CardDefinition.Element.EARTH
		CardDefinition.Element.EARTH:
			return current_element == CardDefinition.Element.METAL
		CardDefinition.Element.METAL:
			return current_element == CardDefinition.Element.WATER
		CardDefinition.Element.WATER:
			return current_element == CardDefinition.Element.WOOD
		_:
			return false


## 「道合五行」按**当前卡**的五行给出的那一条效果（数值来自 `combat_rules.tres`）。
func _trigger_five_elements(element: int) -> void:
	match element:
		CardDefinition.Element.WOOD:
			var reduction := maxi(COMBAT_RULES.five_elements_wood_pollution, 0)
			var old_pollution := pollution
			_reduce_pollution(reduction)
			_log("道合五行·生木：降低 %d 点污染（%d → %d）。" % [
				old_pollution - pollution, old_pollution, pollution])
		CardDefinition.Element.FIRE:
			_log("道合五行·生火：对随机敌人造成 %d 点伤害。" % [
				COMBAT_RULES.five_elements_fire_damage])
			_strike_random_enemy(COMBAT_RULES.five_elements_fire_damage, "道合五行")
		CardDefinition.Element.EARTH:
			var shield_gain := _gain_player_shield(COMBAT_RULES.five_elements_earth_shield)
			_log("道合五行·生土：获得 %d 点护盾（当前 %d）。" % [shield_gain, player_shield])
		CardDefinition.Element.METAL:
			earth_metal_turns = maxi(earth_metal_turns,
				maxi(COMBAT_RULES.five_elements_buff_turns, 1))
			player_status_changed.emit()
			_log("道合五行·土生金：获得「土生金」%d 层（造成伤害 +%d%%）。" % [
				earth_metal_turns, COMBAT_RULES.five_elements_metal_bonus_percent])
		CardDefinition.Element.WATER:
			metal_water_turns = maxi(metal_water_turns,
				maxi(COMBAT_RULES.five_elements_buff_turns, 1))
			player_status_changed.emit()
			_log("道合五行·金生水：获得「金生水」%d 层（受到伤害 -%d%%）。" % [
				metal_water_turns, COMBAT_RULES.five_elements_water_reduction_percent])
	enemy_states_changed.emit()


## 这张卡走的是哪一路（见 `_apply_effects`）。
func _cast_mode_for(card: CardDefinition, _injected: int) -> CardEffectDefinition.Mode:
	var yin_points := extracted_points_of_kind(0)
	var yang_points := extracted_points_of_kind(1)
	if yin_points > 0 and yang_points > 0:
		return CardEffectDefinition.Mode.BOTH
	if yin_points > 0:
		return CardEffectDefinition.Mode.YIN
	if yang_points > 0:
		return CardEffectDefinition.Mode.YANG
	if card != null and role != null and role.role_id == "wuji":
		return CardEffectDefinition.Mode.YIN if yin_yang_state == 1 else CardEffectDefinition.Mode.YANG
	return CardEffectDefinition.Mode.ANY


## 这一路用来算「每注入 1 点」的点数：单路用该路的点数，阴阳路用「各减 1 后的额外点数」。
## 当前要打出的形态名："yang" / "yin" / "both" / "default"（给每形态参数用）。
func _mode_name_for(card: CardDefinition) -> String:
	var mode := _cast_mode_for(card, _extracted_points)
	match mode:
		CardEffectDefinition.Mode.YANG:
			return "yang"
		CardEffectDefinition.Mode.YIN:
			return "yin"
		CardEffectDefinition.Mode.BOTH:
			return "both"
		_:
			return "default"


## 角色配了能量上限时把两池夹到上限（超出的直接丢弃，决策 #154）。
func _clamp_energy_to_max() -> void:
	if role == null:
		return
	if role.energy_max > 0 and energy > role.energy_max:
		energy = role.energy_max
	if role.secondary_energy_max > 0 and secondary_energy > role.secondary_energy_max:
		secondary_energy = role.secondary_energy_max


func _mode_injected(injected: int, cast_mode: CardEffectDefinition.Mode) -> int:
	match cast_mode:
		CardEffectDefinition.Mode.YIN:
			return extracted_points_of_kind(0)
		CardEffectDefinition.Mode.YANG:
			return extracted_points_of_kind(1)
		CardEffectDefinition.Mode.BOTH:
			return maxi(extracted_points_of_kind(0) - 1, 0) \
				+ maxi(extracted_points_of_kind(1) - 1, 0)
		_:
			return injected


## 打完这张卡后更新「阴阳」「五行」两个标记（见 [`02_entities.md`]）。
func _apply_card_state_markers(card: CardDefinition) -> void:
	if card == null:
		return
	var yin_points := extracted_points_of_kind(0)
	var yang_points := extracted_points_of_kind(1)
	if yin_points > 0 and yin_points > yang_points:
		yin_yang_state = 1
	elif yang_points > 0 and yang_points > yin_points:
		yin_yang_state = 0
	if card.element != CardDefinition.Element.NONE:
		element_state = card.element


## 风像残影：把这张卡的伤害效果按效能再打一次。
func _apply_clone_copy(card: CardDefinition, mode_injected: int, cast_mode: CardEffectDefinition.Mode) -> void:
	if clone_health <= 0 or clone_efficiency_percent <= 0:
		return
	for effect in card.effects:
		if effect == null or effect.kind != CardEffectDefinition.Kind.DAMAGE:
			continue
		if effect.mode != CardEffectDefinition.Mode.ANY and effect.mode != cast_mode:
			continue
		var copy_damage := floori(float(_effect_value(effect, mode_injected)) \
			* float(clone_efficiency_percent) / 100.0)
		if copy_damage <= 0:
			continue
		_log("风像残影复制「%s」：造成 %d 点伤害。" % [card.display_name, copy_damage])
		if _encounter_active and _is_live_enemy(_active_target_index):
			_damage_enemy(_active_target_index, copy_damage, true)


## 玩家获得假嘟/尊嘟后转换成对应的回合标记。
func _sync_extra_turn_statuses() -> void:
	if player_status_bag.value_of("jiadu") > 0:
		player_status_bag.set_value("jiadu", 0, 0, STATUS_CATALOG.find("jiadu"))
		_extra_enemy_action_pending = true
		_log("假嘟：下一次敌方回合额外行动一次。")



## 伤害数字事件：kind = damage / block / heal。
func _emit_combat_number(kind: String, target: String, index: int, amount: int,
		interval: float = 0.0, lifetime: float = 0.0) -> void:
	if amount <= 0:
		return
	combat_number.emit(kind, target, index, amount, interval, lifetime)


func _apply_effect(effect: CardEffectDefinition, injected: int) -> void:
	_effect_force_all = effect.apply_to_all
	match effect.kind:
		CardEffectDefinition.Kind.DAMAGE:
			var amount := _apply_wangyin_low_battery_damage(_player_damage_after_modifiers(
				_effect_value(effect, injected)))
			amount += maxi(_card_stored_charge_bonus, 0)
			if _encounter_active and not _is_live_enemy(_active_target_index):
				push_error("伤害效果没有有效的敌人目标，效果未能结算。")
				return
			var hits := maxi(
				effect.hit_count + effect.inject_hits_per_point * injected, 1)
			var damage_targets: Array[int] = [_active_target_index]
			if player_status_bag.has("fati_final") and not _effect_force_all:
				damage_targets.clear()
				for index in enemy_states.size():
					if _is_live_enemy(index):
						damage_targets.append(index)
			for _hit in hits:
				last_damage += amount
				total_damage += amount
				if _encounter_active:
					for target_index in damage_targets:
						_damage_enemy(target_index, amount, true, _hit + 1, hits)
						_apply_run_burn(target_index)
					if phase == Phase.FINISHED:
						break
			_last_effect_damage = amount * hits
			if hits > 1:
				_log("每段造成 %d 点伤害，共 %d 段。" % [amount, hits])
			else:
				_log("造成 %d 点伤害。" % amount)
			if not _encounter_active:
				_log("当前战斗未载入遭遇，伤害仅记录。")
		CardEffectDefinition.Kind.APPLY_BLEED:
			if _encounter_active and not _is_live_enemy(_active_target_index):
				push_error("流血效果没有有效的敌人目标，效果未能结算。")
				return
			var bleed := maxi(_effect_value(effect, injected), 0)
			if _encounter_active:
				var enemy := enemy_state(_active_target_index)
				enemy.bleed += bleed
				enemy_states_changed.emit()
			_log("施加 %d 层流血。" % bleed)
		CardEffectDefinition.Kind.DAMAGE_IF_TARGET_NEGATIVE:
			for index in _effect_target_indices():
				var neg_target := enemy_states[index]
				if neg_target == null or not neg_target.is_alive():
					continue
				var has_negative := false
				for entry in neg_target.status_bag.entries:
					if entry.definition != null and entry.value > 0 \
							and _is_negative_status(entry.definition):
						has_negative = true
						break
				var base_dmg := maxi(_effect_value(effect, injected), 0)
				var total_dmg := base_dmg + (maxi(effect.amount2, 0) if has_negative else 0)
				total_dmg += maxi(_card_stored_charge_bonus, 0)
				_damage_enemy(index, total_dmg, true)
				if has_negative:
					_log("目标带负面：额外造成 %d 点伤害。" % maxi(effect.amount2, 0))
		CardEffectDefinition.Kind.GAIN_ENERGY_IF_LOW:
			var low_gain := maxi(_effect_value(effect, injected), 0)
			var high_gain := maxi(effect.amount2, 0)
			var gain := low_gain if energy + secondary_energy < 20 else high_gain
			if gain > 0:
				energy += gain
				_clamp_energy_to_max()
				player_status_changed.emit()
				_log("电量回收：获得 %d 点电量。" % gain)
		CardEffectDefinition.Kind.BUFF_NEXT_EFFECTS:
			_effect_bonus_percent = maxi(_effect_value(effect, injected), 0)
			_log("法相真身：本回合后续卡牌效果 +%d%%。" % _effect_bonus_percent)
		CardEffectDefinition.Kind.XIANSHI_DRAW_CHOOSE:
			if _current_cast_card != null and (
					bool(_current_cast_card.get("choice_play"))
					or bool(_current_cast_card.get("choice_to_hand"))):
				_start_play_choice(_current_cast_card)
				return
			var drawn_cards := piles.draw(2)
			if drawn_cards.size() < 2:
				_log("现世本我：抽牌不足 2 张，按实际数量处理。")
			_xianshi_cards = drawn_cards
			awaiting_xianshi = true
			hand_changed.emit()
			xianshi_choice_required.emit(drawn_cards)
			_log("现世本我：请选择 1 张弃掉。")
		CardEffectDefinition.Kind.RAKSHA_BURN:
			# 「已损失污染值」= 当前已累计的污染值（污染值越接近上限越接近战败）。
			# 不能写成 pollution_max - pollution：那等于当前剩余生命，开局满血反而打出最大伤害。
			var player_lost := maxi(pollution, 0)
			var snapshot: Array[Dictionary] = []
			for enemy in enemy_states:
				if enemy == null or not enemy.is_alive():
					continue
				snapshot.append({
					"enemy": enemy,
					"damage": 20 + player_lost + maxi(enemy.current_max_health() - enemy.health, 0),
					"burn": 5 + int(floor(float(player_lost) / 5.0))
						+ int(floor(float(maxi(enemy.current_max_health() - enemy.health, 0)) / 5.0)),
				})
			for entry in snapshot:
				var target_enemy: BattleEnemyState = entry["enemy"]
				var index := enemy_states.find(target_enemy)
				if index >= 0 and target_enemy.is_alive():
					_damage_enemy_direct(index, int(entry["damage"]))
					target_enemy.burn += int(entry["burn"])
					_log("罗刹焚世炎：%d 伤害 / %d 层灼烧。" % [entry["damage"], entry["burn"]])
		CardEffectDefinition.Kind.NINE_LIVES_DEFENSE:
			_nine_lives_turns = 9
			_nine_lives_bonus = 0
			_log("九转轮回身：9 回合内防御不消失，每回合递增 5 点。")
		CardEffectDefinition.Kind.COIN_STATUS:
			var parts := effect.status_id.split("|")
			var heads := _coin_flip() == 1
			var picked := parts[0] if heads else (parts[1] if parts.size() > 1 else parts[0])
			_apply_generic_status(picked, maxi(_effect_value(effect, injected), 1), 0, 0)
			_log("抛硬币：%s → %s。" % ["正面" if heads else "反面", picked])
		CardEffectDefinition.Kind.COIN_DAMAGE_OR_SHIELD:
			if _coin_flip() == 1:
				for index in _effect_target_indices():
					_damage_enemy(index, maxi(_effect_value(effect, injected), 0)
						+ maxi(_card_stored_charge_bonus, 0), true)
				_log("抛硬币：正面，造成伤害。")
			else:
				_gain_card_shield(maxi(effect.amount2, 0))
				_remove_random_player_negative_statuses(1)
				_log("抛硬币：反面，获得护盾并清除负面。")
		CardEffectDefinition.Kind.DAMAGE_ALL_IF_HP_HIGH:
			var my_health := pollution_max - pollution
			var enemy_total := 0
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy_total += enemy.health
			if my_health > enemy_total:
				piles.draw(1)
				hand_changed.emit()
				_damage_all_enemies(maxi(_effect_value(effect, injected), 0)
					+ maxi(_card_stored_charge_bonus, 0))
				_log("遥遥领先：生命 %d > 敌方总和 %d，抽牌并全体伤害。" % [my_health, enemy_total])
		CardEffectDefinition.Kind.DRAW_CARDS:
			var draw_count := maxi(_effect_value(effect, injected), 0)
			piles.draw(draw_count)
			hand_changed.emit()
			_log("抽 %d 张牌。" % draw_count)
		CardEffectDefinition.Kind.SKIP_ENEMY_TURN:
			_skip_enemy_turn_once = true
			_log("本回合跳过敌方行动。")
		CardEffectDefinition.Kind.CONDITIONAL_DAMAGE:
			for index in _effect_target_indices():
				var target_value := enemy_states[index]
				if target_value == null or not target_value.is_alive():
					continue
				var base: int = maxi(_effect_value(effect, injected), 0)
				var extra: int = maxi(effect.amount2, 0) if target_value.shield > 0 else 0
				_damage_enemy(index, base + extra + maxi(_card_stored_charge_bonus, 0), true)
				if extra > 0:
					target_value.shield = maxi(target_value.shield - maxi(effect.amount3, 0), 0)
					enemy_states_changed.emit()
		CardEffectDefinition.Kind.DAMAGE_BY_STATUS_LAYERS:
			for index in _effect_target_indices():
				var target_status := enemy_states[index]
				if target_status == null or not target_status.is_alive():
					continue
				var layers := target_status.status_bag.value_of(effect.status_id)
				var dmg := maxi(floori(float(layers) * float(effect.amount) / 100.0), 0)
				dmg += maxi(_card_stored_charge_bonus, 0)
				if dmg > 0:
					_damage_enemy(index, dmg, true)
					_last_effect_damage += dmg
		CardEffectDefinition.Kind.MODIFY_CARDS_PER_TURN:
			var extra_cards := maxi(_effect_value(effect, injected), 0)
			if extra_cards > 0:
				# 本回合可出牌数 +N：能量枯竭的层数就是剩余出牌额度，要加上去（现世本我）。
				player_energy_depletion += extra_cards
				player_status_changed.emit()
				_log("本回合可出牌数 +%d。" % extra_cards)
		CardEffectDefinition.Kind.GAIN_ENERGY:
			var gained_energy := maxi(_effect_value(effect, injected), 0)
			match effect.energy_mode:
				CardEffectDefinition.EnergyMode.NORMAL:
					if effect.energy_pool != CardEffectDefinition.EnergyPool.SECONDARY:
						energy += gained_energy
					if effect.energy_pool != CardEffectDefinition.EnergyPool.PRIMARY:
						secondary_energy += gained_energy
				CardEffectDefinition.EnergyMode.TEMPORARY:
					energy += gained_energy
					temporary_energy += gained_energy
				CardEffectDefinition.EnergyMode.NEXT_TURN:
					pending_energy += gained_energy
			player_status_changed.emit()
			_log("获得 %d 点%s（%s）。" % [gained_energy, _energy_name(),
				"下回合" if effect.energy_mode == CardEffectDefinition.EnergyMode.NEXT_TURN
					else ("临时" if effect.energy_mode == CardEffectDefinition.EnergyMode.TEMPORARY
						else "常驻")])
		CardEffectDefinition.Kind.GAIN_TEMPORARY_ENERGY:
			var gained_temporary_energy := maxi(_effect_value(effect, injected), 0)
			energy += gained_temporary_energy
			temporary_energy += gained_temporary_energy
			player_status_changed.emit()
			_log("获得 %d 点临时%s，当前 %d 点。" % [
				gained_temporary_energy, _energy_name(), energy])
		CardEffectDefinition.Kind.GAIN_NEXT_TURN_ENERGY:
			var next_energy := maxi(_effect_value(effect, injected), 0)
			if next_energy <= 0:
				return
			pending_energy += next_energy
			player_status_changed.emit()
			_log("下个玩家回合开始时获得 %d 点%s。" % [
				next_energy, _energy_name()])
		CardEffectDefinition.Kind.REDUCE_POLLUTION:
			var recovered := maxi(_effect_value(effect, injected), 0)
			var old_pollution := pollution
			_reduce_pollution(recovered)
			_log("降低 %d 点污染（%d → %d）。" % [
				old_pollution - pollution, old_pollution, pollution])
		CardEffectDefinition.Kind.REDUCE_POLLUTION_PERCENT_MAX:
			var recovery_percent := maxi(_effect_value(effect, injected), 0)
			var recovery := floori(float(pollution_max) * float(recovery_percent) / 100.0)
			var old_pollution := pollution
			_reduce_pollution(recovery)
			_log("回复最大污染值 %d%%（污染 %d → %d）。" % [
				recovery_percent, old_pollution, pollution])
		CardEffectDefinition.Kind.GAIN_PLAYER_SHIELD:
			var shield_gain := _gain_card_shield(maxi(_effect_value(effect, injected), 0))
			_log("获得 %d 点护盾（当前 %d）。" % [shield_gain, player_shield])
		CardEffectDefinition.Kind.APPLY_DAMAGE_REDUCTION:
			var reduction_gain := maxi(_effect_value(effect, injected), 0)
			player_damage_reduction_percent = mini(player_damage_reduction_percent + reduction_gain, 100)
			player_status_changed.emit()
			_log("伤害减免增加 %d%%（当前 %d%%），持续至下个玩家回合开始。" % [
				reduction_gain, player_damage_reduction_percent])
		CardEffectDefinition.Kind.REMOVE_PLAYER_WEAK:
			var removed_weak := mini(player_weak_turns, maxi(
				_effect_value(effect, injected), 0))
			player_weak_turns -= removed_weak
			player_status_changed.emit()
			_log("移除 %d 回合虚弱。" % removed_weak)
		CardEffectDefinition.Kind.APPLY_PLAYER_ATTRIBUTE_BUFF:
			var buff_gain := maxi(_effect_value(effect, injected), 0)
			player_attribute_buff_percent += buff_gain
			player_status_changed.emit()
			_log("属性增强：伤害与护盾提升 %d%%（当前 %d%%），持续至下个玩家回合开始。" % [
				buff_gain, player_attribute_buff_percent])
		CardEffectDefinition.Kind.REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS:
			var removal_count := maxi(_effect_value(effect, injected), 0)
			var removed_count := _remove_random_player_negative_statuses(removal_count)
			player_status_changed.emit()
			_log("随机移除 %d 层负面状态。" % removed_count)
		# ---- 无极卡牌的效果（决策 #114）----
		CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES:
			var all_damage := _player_damage_after_modifiers(_effect_value(effect, injected)) \
				+ maxi(_card_stored_charge_bonus, 0)
			_damage_all_enemies(all_damage)
			_log("对全体敌人造成 %d 点伤害。" % all_damage)
		CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL:
			var all_percent := maxi(_effect_value(effect, injected), 0)
			_damage_all_enemies_percent(all_percent, maxi(_card_stored_charge_bonus, 0))
			_log("对全体敌人造成各自最大生命值 %d%% 的伤害。" % all_percent)
		CardEffectDefinition.Kind.DAMAGE_DIRECT:
			var direct_damage := maxi(_effect_value(effect, injected), 0) \
				+ maxi(_card_stored_charge_bonus, 0)
			if player_status_bag.has("fati_final") and not _effect_force_all:
				for index in enemy_states.size():
					if _is_live_enemy(index):
						_damage_enemy_direct(index, direct_damage)
			else:
				_damage_enemy_direct(_active_target_index, direct_damage)
			_last_effect_damage = direct_damage
			_log("直接减少目标 %d 点生命值（无视护盾）。" % direct_damage)
		CardEffectDefinition.Kind.GAIN_STRENGTH:
			var strength_gain := maxi(_effect_value(effect, injected), 0)
			player_strength += strength_gain
			player_status_changed.emit()
			_log("获得 %d 点力量（当前 %d）。" % [strength_gain, player_strength])
		CardEffectDefinition.Kind.GAIN_AGILITY:
			var agility_gain := maxi(_effect_value(effect, injected), 0)
			player_agility += agility_gain
			player_status_changed.emit()
			_log("获得 %d 点敏捷（当前 %d）。" % [agility_gain, player_agility])
		CardEffectDefinition.Kind.GAIN_RETAINED_SHIELD:
			var retained_gain := _gain_card_shield(
				maxi(_effect_value(effect, injected), 0), true)
			_log("获得 %d 点护盾（跨回合保留，当前 %d）。" % [retained_gain, player_shield])
		CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_MAX_HEALTH:
			var shield_percent := maxi(_effect_value(effect, injected), 0)
			var percent_shield := floori(float(pollution_max) * float(shield_percent) / 100.0)
			percent_shield += maxi(_card_stored_charge_bonus, 0)
			var shield_total := _gain_card_shield(percent_shield, true)
			_log("获得 %d 点护盾（当前生命上限 %d%%，跨回合保留，当前 %d）。" % [
				shield_total, shield_percent, player_shield])
		CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_CURRENT_HEALTH:
			var current_shield_percent := maxi(_effect_value(effect, injected), 0)
			var current_health := maxi(pollution_max - pollution, 0)
			var current_percent_shield := floori(float(current_health) * float(current_shield_percent) / 100.0)
			current_percent_shield += maxi(_card_stored_charge_bonus, 0)
			var current_shield_total := _gain_card_shield(current_percent_shield, true)
			_log("获得 %d 点护盾（当前生命 %d 的 %d%%，跨回合保留，当前 %d）。" % [
				current_shield_total, current_health, current_shield_percent, player_shield])
		CardEffectDefinition.Kind.HEAL_PERCENT_LOST:
			var lost_health := maxi(pollution, 0)
			var heal_percent := maxi(_effect_value(effect, injected), 0)
			var healed := mini(floori(float(lost_health) * float(heal_percent) / 100.0), lost_health)
			_reduce_pollution(healed)
			_log("回复 %d 点已损失的生命（当前污染 %d/%d）。" % [healed, pollution, pollution_max])
		CardEffectDefinition.Kind.RECORD_STORED_BLOOD:
			_storing_blood = true
			stored_blood = 0
			player_status_changed.emit()
			_log("开始记录存血：本回合损失的生命值会存下来。")
		CardEffectDefinition.Kind.HEAL_STORED_BLOOD:
			var blood_percent := maxi(_effect_value(effect, injected), 0)
			var blood_heal := mini(floori(float(stored_blood) * float(blood_percent) / 100.0), stored_blood)
			_reduce_pollution(blood_heal)
			var cleared_blood := stored_blood
			stored_blood = 0
			_storing_blood = false
			player_status_changed.emit()
			_log("回复 %d 点存血（%d → 0），当前污染 %d/%d。" % [
				blood_heal, cleared_blood, pollution, pollution_max])
		CardEffectDefinition.Kind.APPLY_ENEMY_STAT_REDUCTION:
			_apply_enemy_stat_reduction(maxi(_effect_value(effect, injected), 0),
				maxi(effect.duration_turns, 1),
				maxi(effect.amount2 + effect.inject_bonus2 * injected, 0),
				maxi(effect.inject_bonus2 * _mode_injected(injected, effect.mode), 0))
		CardEffectDefinition.Kind.APPLY_ENEMY_DAMAGE_REDUCTION:
			_apply_enemy_damage_reduction(maxi(_effect_value(effect, injected), 0),
				maxi(effect.duration_turns, 1))
		CardEffectDefinition.Kind.APPLY_ENEMY_SHIELD_REDUCTION:
			_apply_enemy_shield_reduction(maxi(_effect_value(effect, injected), 0),
				maxi(effect.duration_turns, 1))
		CardEffectDefinition.Kind.APPLY_BURN_ALL:
			var burn_amount := maxi(_effect_value(effect, injected), 0)
			for enemy in enemy_states:
				if enemy.is_alive() and burn_amount > 0:
					enemy.burn += burn_amount
			enemy_states_changed.emit()
			_log("对所有敌人施加 %d 层灼烧。" % burn_amount)
		CardEffectDefinition.Kind.DETONATE_BURN:
			var detonate_bonus := maxi(_effect_value(effect, injected), 0)
			if _encounter_active and not _is_live_enemy(_active_target_index):
				push_error("引爆灼烧没有有效的敌人目标，效果未能结算。")
				return
			if _encounter_active:
				var burn_target := enemy_state(_active_target_index)
				var layers := burn_target.burn
				var detonate_damage := layers + layers * detonate_bonus \
					+ maxi(_card_stored_charge_bonus, 0)
				burn_target.burn = 0
				enemy_states_changed.emit()
				_damage_enemy(_active_target_index, detonate_damage)
				_log("引爆 %d 层灼烧，造成 %d 点伤害。" % [layers, detonate_damage])
		CardEffectDefinition.Kind.APPLY_TIMED_DAMAGE_REDUCTION:
			var timed_reduction := maxi(_effect_value(effect, injected), 0)
			player_damage_reduction_percent = mini(
				player_damage_reduction_percent + timed_reduction, 100)
			player_damage_reduction_turns = maxi(
				player_damage_reduction_turns, maxi(effect.duration_turns, 1))
			player_status_changed.emit()
			_log("伤害减免增加 %d%%（当前 %d%%），持续 %d 个玩家回合。" % [
				timed_reduction, player_damage_reduction_percent, effect.duration_turns])
		CardEffectDefinition.Kind.STUN_BY_TIER:
			_stun_by_tier(maxi(_effect_value(effect, injected), 0))
		CardEffectDefinition.Kind.EXTRA_CAST_NEXT:
			extra_cast_pending = true
			extra_cast_yin_bonus = maxi(injected, 0)
			player_status_changed.emit()
			_log("申命：下一张卡额外打出一次，额外那一次附带 %d 点阴。" % extra_cast_yin_bonus)
		CardEffectDefinition.Kind.SUMMON_CLONE:
			var clone_percent := maxi(_effect_value(effect, injected), 0)
			clone_health = maxi(floori(float(pollution_max) * float(clone_percent) / 100.0), 1)
			clone_max_health = clone_health
			clone_efficiency_percent = maxi(effect.amount2 + effect.inject_bonus2 * injected, 0)
			player_status_changed.emit()
			_log("召唤风像残影：生命 %d（最大生命 %d%%），效能 %d%%。" % [
				clone_health, clone_percent, clone_efficiency_percent])
		CardEffectDefinition.Kind.DAMAGE_SELF:
			# 伤害接口的负数形态：正数扣污染、负数回复（决策 #154）
			var signed := _effect_value(effect, injected)
			match effect.damage_source:
				CardEffectDefinition.DamageSource.PERCENT_LOST_HP:
					signed = -floori(float(maxi(pollution, 0)) * float(absi(signed)) / 100.0)
				CardEffectDefinition.DamageSource.PERCENT_STORED_BLOOD:
					signed = -floori(float(stored_blood) * float(absi(signed)) / 100.0)
			var old_pollution := pollution
			if signed > 0:
				_apply_pollution_increase(_event_modify_damage(signed, PackedStringArray(["self"])))
			else:
				pollution = clampi(pollution + signed, 0, pollution_max)
			pollution_changed.emit()
			if pollution < old_pollution:
				_gain_progress(old_pollution - pollution)
			_log("对自己造成 %d 点伤害（污染 %d → %d）。" % [signed, old_pollution, pollution])
			if effect.damage_source == CardEffectDefinition.DamageSource.PERCENT_STORED_BLOOD:
				stored_blood = 0
		CardEffectDefinition.Kind.APPLY_STATUS:
			_apply_generic_status(effect.status_id, _effect_value(effect, injected),
				effect.duration_turns, effect.amount2)
		CardEffectDefinition.Kind.APPLY_ENEMY_STATUS:
			for index in _effect_target_indices():
				var status_target := enemy_states[index]
				if status_target == null or not status_target.is_alive():
					continue
				var layers := maxi(_effect_value(effect, injected), 0)
				if layers <= 0:
					continue
				if effect.status_id == "fanin":
					_add_enemy_fanin(status_target, layers, effect.duration_turns)
				else:
					var status_definition := STATUS_CATALOG.find(effect.status_id)
					status_target.status_bag.set_value(effect.status_id,
						status_target.status_bag.value_of(effect.status_id) + layers,
						effect.duration_turns, status_definition)
				_log("对 %s 施加 %d 层%s。" % [status_target.behavior.get_display_name(),
					layers, _status_label(effect.status_id)])
			enemy_states_changed.emit()
		CardEffectDefinition.Kind.APPLY_STATUS_BY_LAST_DAMAGE:
			var last_layers := maxi(
				floori(float(_last_effect_damage) * float(effect.amount) / 100.0), 1)
			for index in _effect_target_indices():
				var last_target := enemy_states[index]
				if last_target == null or not last_target.is_alive():
					continue
				if effect.status_id == "fanin":
					_add_enemy_fanin(last_target, last_layers, effect.duration_turns)
				else:
					last_target.status_bag.set_value(effect.status_id,
						last_target.status_bag.value_of(effect.status_id) + last_layers,
						effect.duration_turns, STATUS_CATALOG.find(effect.status_id))
			enemy_states_changed.emit()
		CardEffectDefinition.Kind.APPLY_STATUS_BY_TARGET_STATUS:
			for index in _effect_target_indices():
				var source_target := enemy_states[index]
				if source_target == null or not source_target.is_alive():
					continue
				var existing := source_target.status_bag.value_of(effect.status_id)
				var extra := maxi(floori(float(existing) * float(effect.amount) / 100.0), 1)
				if effect.status_id == "fanin":
					_add_enemy_fanin(source_target, extra, effect.duration_turns)
				else:
					source_target.status_bag.set_value(effect.status_id, existing + extra,
						effect.duration_turns, STATUS_CATALOG.find(effect.status_id))
			enemy_states_changed.emit()
		CardEffectDefinition.Kind.APPLY_THUNDER_DORMANCY:
			var thunder := maxi(_effect_value(effect, injected), 0)
			for index in enemy_states.size():
				var target := enemy_states[index]
				if target == null or not target.is_alive():
					continue
				# 已有惊雷启蛰：先按旧百分比结一次，再覆盖成新的（不可叠加）
				if target.thunder_percent > 0:
					_thunder_tick_enemy(index)
				target.thunder_percent = maxi(target.thunder_percent, thunder)
				_thunder_tick_enemy(index)
			thunder_count_turns = maxi(thunder_count_turns, maxi(effect.duration_turns, 1))
			player_status_changed.emit()
			_log("惊雷启蛰：所有敌人获得 %d%% 惊雷启蛰，自身计数 %d 回合。" % [
				thunder, thunder_count_turns])
		CardEffectDefinition.Kind.REMOVE_NEGATIVE_AND_HEAL:
			var negative_layers := maxi(_effect_value(effect, injected), 0)
			var cured := _remove_random_player_negative_statuses(negative_layers)
			var heal_per_layer := 5
			var cured_heal := cured * heal_per_layer
			_reduce_pollution(cured_heal)
			player_status_changed.emit()
			_log("消除 %d 层负面状态，回复 %d 点生命（当前污染 %d/%d）。" % [
				cured, cured_heal, pollution, pollution_max])
		CardEffectDefinition.Kind.STEAL_STAT:
			_steal_stat(maxi(_effect_value(effect, injected), 0))
		CardEffectDefinition.Kind.AMPLIFY_ENEMY_FANIN:
			var min_add := maxi(effect.amount, 0)
			for enemy in enemy_states:
				if enemy == null or not enemy.is_alive():
					continue
				var current_fanin := enemy.status_bag.value_of("fanin")
				var added := maxi(current_fanin, min_add)
				if added <= 0:
					continue
				_add_enemy_fanin(enemy, added, 0)
				_log("%s 的梵音翻倍（至少 +%d，现 %d 层）。" % [
					enemy.behavior.get_display_name(), min_add,
					enemy.status_bag.value_of("fanin")])
			enemy_states_changed.emit()
		CardEffectDefinition.Kind.SWAP_EXTRACTED_ENERGY:
			for index in _extracted_energy_kinds.size():
				_extracted_energy_kinds[index] = 1 - int(_extracted_energy_kinds[index])
			player_status_changed.emit()
			_log("阴阳倒转：已提取的 %d 点能量阴阳互换。" % _extracted_points)
		CardEffectDefinition.Kind.APPLY_ENEMY_STATUS_PERCENT_MAX_HEALTH_ALL:
			var status_percent := maxi(_effect_value(effect, injected), 0)
			if status_percent > 0 and effect.status_id != "":
				for enemy in enemy_states:
					if enemy == null or not enemy.is_alive():
						continue
					var layers := maxi(floori(
						float(enemy.current_max_health()) * float(status_percent) / 100.0), 1)
					var definition := STATUS_CATALOG.find(effect.status_id)
					enemy.status_bag.set_value(effect.status_id,
						enemy.status_bag.value_of(effect.status_id) + layers,
						0, definition)
					_log("对 %s 施加 %d 层%s（最大生命 %d%%）。" % [
						enemy.behavior.get_display_name(), layers,
						_status_label(effect.status_id), status_percent])
				enemy_states_changed.emit()
		CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES_SPLIT_TOTAL:
			var total := maxi(effect.amount, 0)
			if energy + secondary_energy < 20 and effect.amount2 > 0:
				total = maxi(effect.amount2, 0)
			_damage_all_enemies_split_total(total)
			_log("对全体存活敌人均摊 %d 点伤害（总可用电量 %d）。" % [
				total, energy + secondary_energy])
		CardEffectDefinition.Kind.APPLY_ENEMY_STATUS_CAPPED:
			var add_layers := maxi(_effect_value(effect, injected), 0)
			var cap := maxi(effect.amount2, add_layers)
			if add_layers > 0 and effect.status_id != "":
				for index in _effect_target_indices():
					var status_target := enemy_states[index]
					if status_target == null or not status_target.is_alive():
						continue
					var current := status_target.status_bag.value_of(effect.status_id)
					var total_layers := mini(current + add_layers, cap)
					status_target.status_bag.set_value(effect.status_id,
						total_layers, maxi(effect.duration_turns, 0),
						STATUS_CATALOG.find(effect.status_id))
					_log("对 %s 施加%s，当前 %d 层（上限 %d）。" % [
						status_target.behavior.get_display_name(),
						_status_label(effect.status_id), total_layers, cap])
				enemy_states_changed.emit()
		_:
			_log("遇到未知效果种类（%d），已跳过。" % effect.kind)


## 由卡牌效果获得的护盾：蓄势在最终护盾上额外加，不经过属性增幅 / 敏捷等再次放大。
func _gain_card_shield(base: int, retained: bool = false) -> int:
	var gained := _gain_player_shield(base, retained)
	var bonus := maxi(_card_stored_charge_bonus, 0)
	if bonus > 0:
		player_shield += bonus
		if retained:
			retained_shield = mini(retained_shield + bonus, player_shield)
		gained += bonus
		player_status_changed.emit()
	return gained


func _player_damage_after_modifiers(base_damage: int) -> int:
	var damage := base_damage + player_strength + event_strength * COMBAT_RULES.event_strength_damage_per_layer
	if player_weak_turns > 0:
		damage = roundi(damage * COMBAT_RULES.player_damage_multiplier_while_weak)
	if wind_pressure > 0:
		damage = roundi(float(damage)
			* (100.0 - float(_wind_percent(COMBAT_RULES.wind_pressure_attack_penalty_percent))) / 100.0)
	if player_attribute_buff_percent > 0:
		damage = floori(float(damage) \
			* (100.0 + float(player_attribute_buff_percent)) / 100.0)
	var zengshang := player_status_bag.value_of("zengshang")
	if zengshang > 0:
		damage = floori(float(damage) * (100.0 + float(zengshang)) / 100.0)
	damage += passive_damage_bonus()
	if _cast_bonus_percent > 0:
		damage = floori(float(damage) * (100.0 + float(_cast_bonus_percent)) / 100.0)
	if earth_metal_turns > 0:
		damage = floori(float(damage)
			* (100.0 + float(COMBAT_RULES.five_elements_metal_bonus_percent)) / 100.0)
	return damage


## 本场是否装配了指定 id 的被动卡。
func has_passive_card(card_id: String) -> bool:
	return passive_card != null and passive_card.card_id == card_id


## 当前是否带着「断网重连」被动（缓存层数只有它才有意义）。
func has_wangyin_cache_passive() -> bool:
	return has_passive_card("wangyin_passive_duanwang")


## 断网重连：当前缓存层数（0–3）。
func wangyin_cache_layers() -> int:
	return _wy_cache if has_wangyin_cache_passive() else 0


## 断网重连：距离下一层缓存还差多少电（0–24，满 25 换成 1 层）。
func wangyin_cache_progress() -> int:
	if not has_wangyin_cache_passive():
		return 0
	return clampi(_wy_spent_accum, 0, 24)


## 断网重连：每层需要消耗多少电。
func wangyin_cache_step() -> int:
	return 25


## 断网重连：缓存层数上限。
func wangyin_cache_max_layers() -> int:
	return 3


## 被动卡在 HUD 上要显示的**短状态**（层数 / 进度）；没有可显示的数字时返回空串。
## 只做展示，不参与任何结算：数值全部取自本类已有的 getter 与 `COMBAT_RULES`。
## 「电子包浆」「弹幕护体」的层数已经是玩家侧的状态图标，这里不再重复显示。
func passive_state_text() -> String:
	if passive_card == null:
		return ""
	if has_wangyin_cache_passive():
		return "%d/%d" % [wangyin_cache_layers(), wangyin_cache_max_layers()]
	if has_passive_card(PASSIVE_FIVE_CALAMITIES):
		return "%d/%d" % [passive_calamity_progress(),
			maxi(COMBAT_RULES.calamities_qi_per_strike, 1)]
	if has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		return "+%d/-%d" % [passive_damage_bonus(), passive_damage_reduction()]
	return ""


## 被动卡的**完整状态说明**（悬停提示用）；没有额外数值时返回空串。
func passive_detail_text() -> String:
	if passive_card == null:
		return ""
	if has_wangyin_cache_passive():
		return "缓存 %d/%d 层；距离下一层还差 %d 点电（每 %d 点电换 1 层）。" % [
			wangyin_cache_layers(), wangyin_cache_max_layers(),
			maxi(wangyin_cache_step() - wangyin_cache_progress(), 0),
			wangyin_cache_step()]
	if has_passive_card(PASSIVE_FIVE_CALAMITIES):
		var step := maxi(COMBAT_RULES.calamities_qi_per_strike, 1)
		return "已注入 %d/%d 点%s；每攒满 %d 点对随机敌人造成 %d 点伤害。" % [
			passive_calamity_progress(), step, _energy_name(), step,
			COMBAT_RULES.calamities_strike_damage]
	if has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		return "本回合：伤害 +%d、受到的每段伤害 -%d（回合开始时按持有的%s锁定）。" % [
			passive_damage_bonus(), passive_damage_reduction(), _energy_name()]
	return ""


## 「炁体源流」本回合的增伤值（玩家回合开始时按当时的炁算好并锁定）。
func passive_damage_bonus() -> int:
	if not has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		return 0
	return passive_damage_bonus_value


## 「炁体源流」本回合的减伤值（同上，回合内锁定，不随出炁 / 提取变化）。
func passive_damage_reduction() -> int:
	if not has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		return 0
	return passive_damage_reduction_value


## **按当前炁重算并锁定**「炁体源流」本回合的增伤 / 减伤。
## 只在**玩家回合开始、拿到本回合的炁之后**调用一次（见 `_player_turn_start()`）：
## 每持有 `origin_flow_qi_per_damage_bonus` 点炁伤害 +1（可配），
## 每持有 `origin_flow_qi_per_damage_reduction` 点炁受到的每段伤害 -1（可配）。
func _refresh_passive_qi_snapshot() -> void:
	var old_bonus := passive_damage_bonus_value
	var old_reduction := passive_damage_reduction_value
	if has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		var bonus_step := maxi(COMBAT_RULES.origin_flow_qi_per_damage_bonus, 1)
		var reduction_step := maxi(COMBAT_RULES.origin_flow_qi_per_damage_reduction, 1)
		passive_damage_bonus_value = floori(float(energy) / float(bonus_step)) \
			* COMBAT_RULES.origin_flow_damage_bonus_per_step
		passive_damage_reduction_value = floori(float(energy) / float(reduction_step)) \
			* COMBAT_RULES.origin_flow_damage_reduction_per_step
	else:
		passive_damage_bonus_value = 0
		passive_damage_reduction_value = 0
	if old_bonus == passive_damage_bonus_value \
			and old_reduction == passive_damage_reduction_value:
		return
	if has_passive_card(PASSIVE_QI_BODY_ORIGIN_FLOW):
		_log("炁体源流：本回合持有 %d 点%s，伤害 +%d、受伤 -%d。" % [
			energy, _energy_name(), passive_damage_bonus_value,
			passive_damage_reduction_value])
	player_status_changed.emit()


## 「煞炁五劫」的当前进度（0 到阈值-1），界面按层数显示。
func passive_calamity_progress() -> int:
	if not has_passive_card(PASSIVE_FIVE_CALAMITIES):
		return 0
	return passive_qi_progress


## 「煞炁五劫」：每使用满 `calamities_qi_per_strike` 点炁，对随机敌人造成固定伤害。
## 在**卡牌释放时**按实际注入的点数累加（提取了但没打出的炁不算）。
func _spend_qi_for_passive(amount: int) -> void:
	if amount <= 0 or not has_passive_card(PASSIVE_FIVE_CALAMITIES):
		return
	var step := maxi(COMBAT_RULES.calamities_qi_per_strike, 1)
	passive_qi_progress += amount
	while passive_qi_progress >= step:
		passive_qi_progress -= step
		_strike_random_enemy(COMBAT_RULES.calamities_strike_damage)
		if phase == Phase.FINISHED:
			break
	passive_qi_progress = clampi(passive_qi_progress, 0, step - 1)
	player_status_changed.emit()


## 对随机一名存活敌人造成伤害（「煞炁五劫」「道合五行·生火」用）。
func _strike_random_enemy(amount: int, source: String = "煞炁五劫") -> void:
	var alive: Array[int] = []
	for index in enemy_states.size():
		if enemy_states[index].is_alive():
			alive.append(index)
	if alive.is_empty():
		_log("%s：没有可打击的敌人，伤害未结算。" % source)
		return
	var index := alive[randi_range(0, alive.size() - 1)]
	_log("%s：对 %s 造成 %d 点伤害。" % [
		source, enemy_states[index].behavior.get_display_name(), amount])
	total_damage += amount
	_damage_enemy(index, amount)


## 状态正/负类别登记在 HUD 的 CombatIndicatorDefinition，而不是 StatusDefinition 上。
func _is_negative_status(definition: StatusDefinition) -> bool:
	if definition == null:
		return false
	for indicator in IN_GAME_SETTINGS.status_icon_definitions:
		if indicator != null and indicator.indicator_id == definition.icon_id:
			return indicator.category == CombatIndicatorDefinition.Category.NEGATIVE
	return COMBAT_RULES.negative_player_status_ids.has(definition.status_id)


func _remove_random_player_negative_statuses(amount: int) -> int:
	var removed_count := 0
	for _layer in maxi(amount, 0):
		var candidates: Array[String] = []
		for status_id in COMBAT_RULES.negative_player_status_ids:
			if _player_negative_status_count(status_id) > 0:
				candidates.append(status_id)
		if candidates.is_empty():
			break
		var selected_id := candidates[randi_range(0, candidates.size() - 1)]
		player_status_bag.remove(selected_id, 1)
		removed_count += 1
	return removed_count


func _player_negative_status_count(status_id: String) -> int:
	return player_status_bag.value_of(status_id)


## 玩家受到伤害时的统一钩子：黄裳转存血、水镜反伤。
## **进度不在这里加**（伤害路径已经统一结算过，重复加会把进度算两遍）。
func _player_take_damage(amount: int, shield_lost: int = 0, source_enemy: int = -1) -> int:
	if amount <= 0 and shield_lost <= 0:
		return 0
	var remaining := maxi(amount, 0)
	if shield_lost > 0:
		_emit_combat_number("block", "player", 0, shield_lost)
	if remaining > 0:
		_emit_combat_number("damage", "player", 0, remaining)
	# 泣血屏障：记录本回合受到的总伤害（含护盾吸收）。
	if player_status_bag.has("qixue_barrier"):
		var recorded := player_status_bag.value_of("qixue_barrier")
		player_status_bag.set_value("qixue_barrier", recorded + amount,
			player_status_bag.turns_of("qixue_barrier"), STATUS_CATALOG.find("qixue_barrier"))
	# 道化菩提：受到敌人攻击时给攻击者 1 层梵音。
	if source_enemy >= 0 and player_status_bag.has("daohua_puti"):
		var foe := enemy_state(source_enemy)
		if foe != null and foe.is_alive():
			_add_enemy_fanin(foe, 1, 0)
	# 断网重连：每层缓存减少 1 点受到的伤害。
	if _wy_cache > 0 and role != null and role.role_id == WANGYIN_ROLE_ID:
		var reduced := mini(_wy_cache, remaining)
		remaining -= reduced
		if reduced > 0:
			_log("缓存：减免 %d 点伤害（剩余 %d 层）。" % [reduced, _wy_cache])
	# 首次致命伤害：清空缓存、保留 1 点生命、清除自身负面（每场一次）。
	if role != null and role.role_id == WANGYIN_ROLE_ID and not _wy_reconnect_used \
			and pollution + remaining >= pollution_max:
		_wy_reconnect_used = true
		_wy_cache = 0
		_wy_cache_turns = 0
		pollution = maxi(pollution_max - 1, 0)
		for entry in player_status_bag.entries.duplicate():
			if _is_negative_status(entry.definition):
				player_status_bag.set_value(entry.definition.status_id, 0, 0, entry.definition)
		pollution_changed.emit()
		player_status_changed.emit()
		_log("断网重连：保留 1 点生命，清除负面（本场一次）。")
		return 0
	# 水镜（states.md）：损失护盾时，对伤害来源造成等量伤害。
	if water_mirror_turns > 0 and shield_lost > 0:
		var target := _random_alive_enemy_index()
		if target >= 0:
			_damage_enemy(target, shield_lost, true)
			_log("水镜：损失 %d 点护盾，对敌人反击 %d 点。" % [shield_lost, shield_lost])
	# 黄裳：记录本回合受到的污染值为存血（伤害照常扣污染）。
	if yellow_robe_turns > 0:
		stored_blood += remaining
		_log("黄裳：记录 %d 点污染为存血（存血 %d）。" % [remaining, stored_blood])
	var lost := _apply_pollution_increase(remaining)
	if _yinian_route_id() == "demon":
		_yinian_add(lost)
	elif _yinian_route_id() == "god":
		_yinian_add(shield_lost)
	pollution_changed.emit()
	return lost


## 把奇遇配置的「下一场战斗状态」一次性装入玩家状态栏。
func _apply_event_starting_statuses(option: EventOptionDefinition) -> void:
	if option == null:
		return
	for status_id in option.next_battle_statuses:
		var amount := maxi(int(option.next_battle_statuses[status_id]), 0)
		if amount <= 0:
			continue
		var definition := STATUS_CATALOG.find(str(status_id))
		if definition == null:
			push_error("奇遇配置了未知状态：%s" % status_id)
			continue
		player_status_bag.add(definition, amount)
		_log("奇遇：获得 %d 层%s。" % [amount, definition.display_name])
	player_status_changed.emit()


## 开战直接生命损失；只有明确配置时才至少保留 1 点生命。
func _apply_event_start_health_loss(option: EventOptionDefinition) -> void:
	if option == null or option.next_battle_start_health_loss <= 0:
		return
	var amount := option.next_battle_start_health_loss
	if option.next_battle_start_health_loss_keep_one:
		amount = mini(amount, maxi(pollution_max - pollution - 1, 0))
	amount = _event_modify_damage(amount, PackedStringArray())
	_apply_pollution_increase(amount)
	_log("奇遇代价：开战失去 %d 点生命（污染 %d/%d）。" % [
		amount, pollution, pollution_max])
	_check_combat_end()


## 奇遇减伤 / 反火的统一入口，在护盾与实际增污之前调用。
func _event_modify_damage(amount: int, tags: PackedStringArray = PackedStringArray(),
		source_enemy: int = -1, is_attack: bool = false) -> int:
	var remaining := maxi(amount, 0)
	if remaining <= 0:
		return 0
	var is_fire := tags.has("fire") or tags.has("burn")
	var is_mind := tags.has("mind") or tags.has("dream")
	if is_fire and player_status_bag.has("yilin_fanhuo"):
		var reflect_layers := maxi(player_status_bag.value_of("yilin_fanhuo"), 1)
		player_status_bag.remove("yilin_fanhuo", 1)
		var actual_source := source_enemy if source_enemy >= 0 else _player_burn_source_index
		var source := enemy_state(actual_source)
		if source != null and source.is_alive():
			source.burn += 3 * reflect_layers
			enemy_states_changed.emit()
			_log("翼鳞反火：免疫 %d 点火焰伤害，对来源施加 %d 层灼烧。" % [
				remaining, 3 * reflect_layers])
		else:
			_log("翼鳞反火：免疫 %d 点火焰伤害；来源已不存在，不反施灼烧。" % remaining)
		player_status_changed.emit()
		return 0
	if is_attack and player_status_bag.has("yuxiong"):
		var guard := mini(remaining, 3 * player_status_bag.value_of("yuxiong"))
		remaining -= guard
		player_status_bag.remove("yuxiong", 1 << 20)
		_log("御凶：首次受击减少 %d 点伤害。" % guard)
	if player_status_bag.has("baoshi"):
		var fed_guard := mini(remaining, 2 * player_status_bag.value_of("baoshi"))
		remaining -= fed_guard
		player_status_bag.remove("baoshi", 1 << 20)
		_log("饱食：首次受伤减少 %d 点伤害。" % fed_guard)
	if is_mind and player_status_bag.has("dimeng"):
		var dream_guard := mini(remaining, 2 * player_status_bag.value_of("dimeng"))
		remaining -= dream_guard
		_log("抵梦：减少 %d 点梦境/精神伤害。" % dream_guard)
	if is_fire and player_status_bag.has("yuhuo"):
		var fire_guard := mini(remaining, player_status_bag.value_of("yuhuo"))
		remaining -= fire_guard
		_log("御火：减少 %d 点火焰/灼烧伤害。" % fire_guard)
	player_status_changed.emit()
	return maxi(remaining, 0)


## 所有战斗内实际增污的统一入口：清瘅只拦截真正会发生的增加。
func _apply_pollution_increase(amount: int) -> int:
	var requested := maxi(amount, 0)
	if requested <= 0:
		return 0
	if player_status_bag.has("qingdan"):
		player_status_bag.remove("qingdan", 1)
		player_status_changed.emit()
		_log("清瘅：取消本次 %d 点污染增加。" % requested)
		return 0
	var before := pollution
	pollution = clampi(pollution + requested, 0, pollution_max)
	return pollution - before


## 记录灼烧来源，供翼鳞反火追溯；来源消失时不会随机转嫁。
func _gain_player_burn(amount: int, source_enemy: int = -1) -> void:
	if amount <= 0:
		return
	player_burn += amount
	if source_enemy >= 0:
		_player_burn_source_index = source_enemy
	player_status_changed.emit()


func _consume_bumi(reason: String) -> bool:
	if not player_status_bag.has("bumi"):
		return false
	player_status_bag.remove("bumi", 1)
	player_status_changed.emit()
	_log("不眯：免疫一次%s。" % reason)
	return true


## 第三张攻击牌完整结算后触发；每回合最多一次。
func _trigger_ten_wings(card: CardDefinition) -> void:
	if _shiyi_triggered_this_turn or cards_played_this_turn != 3 \
			or not _card_can_damage(card) or not player_status_bag.has("shiyi_huifeng"):
		return
	var target := _random_alive_enemy_index()
	if target < 0:
		return
	_shiyi_triggered_this_turn = true
	var damage := 2 * player_status_bag.value_of("shiyi_huifeng")
	_log("十翼回风：第三张攻击牌触发，造成 %d 点直接伤害。" % damage)
	_damage_enemy_direct(target, damage)


func _random_alive_enemy_index() -> int:
	var alive: Array[int] = []
	for index in enemy_states.size():
		if enemy_states[index] != null and enemy_states[index].is_alive():
			alive.append(index)
	if alive.is_empty():
		return -1
	return alive[randi() % alive.size()]


func _apply_enemy_action(enemy: BattleEnemyState, action: EnemyCombatAction) -> bool:
	if action.skip_action:
		_log("%s 本回合被眩晕，跳过行动。" % enemy.behavior.get_display_name())
		return false
	if player_labor < action.required_labor:
		_log("%s 劳役不足，取消「%s」。" % [
			enemy.behavior.get_display_name(), action.intent_name])
		enemy.behavior.on_enemy_action_cancelled(action.intent_name)
		return false

	var damage_per_hit := _enemy_damage_after_modifiers(action, enemy)
	if damage_per_hit > 0 and passive_damage_reduction() > 0:
		_log("炁体源流：每段伤害减免 %d 点（本段 %d 点）。" % [
			passive_damage_reduction(), damage_per_hit])
	var caused_pollution := false
	var hit_total := maxi(action.hit_count + enemy.behavior.hit_count_bonus(
		action.intent_name, enemy), 1)
	for _hit in hit_total:
		var hit_damage := damage_per_hit
		if _hit == 0 and action.intent_type == EnemyCombatAction.IntentType.ATTACK \
				and _event_enemy_first_attack_bonus > 0:
			hit_damage += _event_enemy_first_attack_bonus
			_log("奇遇代价：敌人首次攻击第一段增加 %d 点伤害。" % _event_enemy_first_attack_bonus)
			_event_enemy_first_attack_bonus = 0
		hit_damage = _event_modify_damage(hit_damage, action.damage_tags,
			enemy_states.find(enemy), action.intent_type == EnemyCombatAction.IntentType.ATTACK)
		if hit_damage > 0 and clone_health > 0:
			var clone_absorb := mini(clone_health, hit_damage)
			clone_health -= clone_absorb
			hit_damage -= clone_absorb
			# 残影的吸收量延续到后续段，但奇遇减伤不会在基础值上重复叠加。
			damage_per_hit = maxi(damage_per_hit - clone_absorb, 0)
			player_status_changed.emit()
			_log("风像残影替玩家承受 %d 点伤害（残影剩余 %d）。" % [
				clone_absorb, clone_health])
		if hit_damage > 0:
			var absorbed := mini(player_shield, hit_damage)
			player_shield -= absorbed
			retained_shield = maxi(retained_shield - absorbed, 0)
			_note_jingshi_damage_blocked(absorbed)
			var pollution_damage := hit_damage - absorbed
			if absorbed > 0:
				player_status_changed.emit()
			var pollution_after_hit := pollution + pollution_damage
			var actual_pollution_damage := pollution_damage
			if event_pollution_protection_value > 0 \
					and pollution_damage > 0 and pollution_after_hit >= pollution_max:
				pollution = event_pollution_protection_value
				event_pollution_protection_value = 0
				_log("白首夺髓护佑生效，污染值改为 %d 并消耗护佑。" % pollution)
			else:
				actual_pollution_damage = _player_take_damage(
					pollution_damage, absorbed, enemy_states.find(enemy))
			caused_pollution = caused_pollution or actual_pollution_damage > 0
			pollution_changed.emit()
			_log("%s 对玩家造成 %d 点伤害，护盾抵消 %d 点（污染 %d/%d）。" % [
				enemy.behavior.get_display_name(), actual_pollution_damage, absorbed,
				pollution, pollution_max])
			# 进度按**实际掉血**算：护盾 / 残影吸收与清瘅取消的部分不算。
			_gain_progress(actual_pollution_damage)
			if _storing_blood and actual_pollution_damage > 0:
				stored_blood += actual_pollution_damage
			if actual_pollution_damage > 0:
				_notify_player_damaged(actual_pollution_damage)
			player_hit_visual.emit(enemy_states.find(enemy), hit_damage, absorbed,
				actual_pollution_damage, _hit + 1, hit_total)
			if _check_combat_end():
				return true
		if event_thorns > 0 and action.intent_type == EnemyCombatAction.IntentType.ATTACK \
				and enemy.is_alive():
			var thorns_damage := event_thorns * COMBAT_RULES.event_thorns_damage_per_layer
			_damage_enemy_direct(enemy_states.find(enemy), thorns_damage)
			if phase == Phase.FINISHED:
				return true
			if not enemy.is_alive():
				return false
		if _check_combat_end():
			return true

	if action.clear_labor_after_attack:
		player_labor = 0
		player_status_changed.emit()
	if action.player_bleed_gain > 0 and (
			not action.player_bleed_requires_pollution or caused_pollution):
		_gain_player_bleed(action.player_bleed_gain)
	if action.self_bleed_reduction > 0:
		var removed_enemy_bleed := mini(enemy.bleed, action.self_bleed_reduction)
		enemy.bleed -= removed_enemy_bleed
		if removed_enemy_bleed > 0:
			enemy_states_changed.emit()
			_log("%s 清除自身 %d 层流血。" % [
				enemy.behavior.get_display_name(), removed_enemy_bleed])
	if action.armor_cost > 0 and enemy.armor > 0:
		var spent_armor := mini(enemy.armor, action.armor_cost)
		enemy.armor -= spent_armor
		_log("%s 消耗 %d 层覆甲（剩余 %d 层）。" % [
			enemy.behavior.get_display_name(), spent_armor, enemy.armor])
	if action.armor_gain > 0:
		enemy.armor += action.armor_gain
		_log("%s 恢复 %d 层覆甲（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.armor_gain, enemy.armor])
	if action.wind_pressure_to >= 0:
		_set_wind_pressure(action.wind_pressure_to)
	if action.self_strength_gain > 0:
		enemy.strength += action.self_strength_gain
		_log("%s 获得 %d 层力量（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.self_strength_gain, enemy.strength])
	if action.self_morale_gain > 0:
		enemy.morale += action.self_morale_gain
		enemy_states_changed.emit()
		_log("%s 获得 %d 层斗志（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.self_morale_gain, enemy.morale])
	if action.shield_gain > 0:
		var shield_gain := _enemy_shield_after_modifiers(enemy, action.shield_gain)
		enemy.shield += shield_gain
		enemy.shield_expiry = action.shield_expiry
		# 决策 C6：记录获得护盾的回合，到期改由持有者自己的回合开始判定。
		enemy.shield_granted_round = round_number
		_log("%s 获得 %d 点护盾。" % [
			enemy.behavior.get_display_name(), shield_gain])
	if action.labor_gain > 0:
		_gain_labor(action.labor_gain)
	if action.weak_turns > 0:
		player_weak_turns = maxi(player_weak_turns, action.weak_turns)
		player_status_changed.emit()
		_log("玩家获得 %d 回合虚弱。" % action.weak_turns)
	if action.player_action_limit > 0:
		player_action_limit_pending = maxi(player_action_limit_pending, action.player_action_limit)
		player_status_changed.emit()
		_log("玩家被施加眴目：下回合能量枯竭变为 %d。" % action.player_action_limit)
	if action.player_poison_gain > 0:
		player_poison += action.player_poison_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层中毒（当前 %d 层）。" % [
			action.player_poison_gain, player_poison])
	if action.player_tangle_gain > 0:
		player_tangle += action.player_tangle_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层缠绞（当前 %d 层）。" % [
			action.player_tangle_gain, player_tangle])
	if action.player_drought_gain > 0:
		player_drought += action.player_drought_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层旱兆（当前 %d 层）。" % [
			action.player_drought_gain, player_drought])
	if action.player_fragile_gain > 0:
		player_fragile += action.player_fragile_gain
		player_status_changed.emit()
		_log("玩家被施加 %d 层脆弱（当前 %d 层）。" % [
			action.player_fragile_gain, player_fragile])
	if action.player_burn_gain > 0:
		_gain_player_burn(action.player_burn_gain, enemy_states.find(enemy))
		_log("玩家被施加 %d 层灼烧（当前 %d 层）。" % [
			action.player_burn_gain, player_burn])
	if action.field_shift:
		_shift_fei_field()
	if action.self_agility_gain > 0:
		enemy.agility = mini(enemy.agility + action.self_agility_gain, 6)
		enemy_states_changed.emit()
		_log("%s 获得 %d 层敏捷（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.self_agility_gain, enemy.agility])
	if action.ally_agility_gain > 0:
		for ally in enemy_states:
			if ally == enemy or not ally.is_alive():
				continue
			ally.agility = mini(ally.agility + action.ally_agility_gain, 6)
			_log("%s 使 %s 获得 %d 层敏捷（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), ally.behavior.get_display_name(),
				action.ally_agility_gain, ally.agility])
		enemy_states_changed.emit()
	if action.ally_strength_gain > 0:
		for ally in enemy_states:
			if ally == enemy or not ally.is_alive():
				continue
			ally.strength += action.ally_strength_gain
			_log("%s 使 %s 获得 %d 层力量（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), ally.behavior.get_display_name(),
				action.ally_strength_gain, ally.strength])
		enemy_states_changed.emit()
	if action.player_fear:
		if _consume_bumi("恐惧"):
			_log("不眯：本次恐惧未生效，攻击伤害仍正常结算。")
		else:
			player_fear = true
			player_status_changed.emit()
			_log("玩家陷入恐惧：本回合无法打出造成伤害的牌。")
	if action.clear_self_negative and enemy.is_alive():
		_clear_one_enemy_negative(enemy)
	if action.self_thorns > 0 and enemy.is_alive():
		enemy.thorns += action.self_thorns
		_log("%s 获得 %d 层荆棘（当前 %d 层）。" % [
			enemy.behavior.get_display_name(), action.self_thorns, enemy.thorns])
	if action.self_heal > 0:
		var old_health := enemy.health
		enemy.health = mini(enemy.current_max_health(), enemy.health + action.self_heal)
		if enemy.health != old_health:
			_log("%s 恢复 %d 点生命（%d → %d）。" % [
				enemy.behavior.get_display_name(), enemy.health - old_health,
				old_health, enemy.health])
			enemy_states_changed.emit()
	if action.heal_per_player_bleed > 0:
		var healed := player_bleed * action.heal_per_player_bleed
		var old_health := enemy.health
		enemy.health = mini(enemy.current_max_health(), enemy.health + healed)
		_log("%s 按玩家当前 %d 层流血恢复 %d 点生命（%d → %d）。" % [
			enemy.behavior.get_display_name(), player_bleed,
			enemy.health - old_health, old_health, enemy.health])
	if action.clear_player_bleed and player_bleed > 0:
		var cleared_bleed := player_bleed
		player_bleed = 0
		player_status_changed.emit()
		_log("%s 清空玩家 %d 层流血。" % [
			enemy.behavior.get_display_name(), cleared_bleed])
	if not action.summon_enemy_id.is_empty():
		summon_enemy(action.summon_enemy_id, action.summon_limit,
			enemy_states.find(enemy))
	# 本次行动结算完毕：清理只在本回合内有效的增伤（飞鱼「赤文蓄雷」）。
	if enemy.is_alive():
		enemy.behavior.on_enemy_action_resolved()
		var resets := enemy.behavior.resets_status_after_action()
		for status_id in resets:
			enemy.status_bag.set_value(status_id, int(resets[status_id]), 0,
				STATUS_CATALOG.find(status_id))
		if enemy.status_bag.value_of("xulei") > 0:
			enemy.temporary_strength = 0
	enemy_states_changed.emit()
	return _check_combat_end()


func _gain_player_bleed(amount: int) -> void:
	if amount <= 0:
		return
	player_bleed += amount
	player_status_changed.emit()
	_log("玩家获得 %d 层流血（当前 %d）。" % [amount, player_bleed])
	for enemy in enemy_states:
		if not enemy.is_alive():
			continue
		for action in enemy.definition.actions:
			if action == null or action.required_player_bleed <= 0 \
					or player_bleed < action.required_player_bleed:
				continue
			if not enemy.behavior.queue_conditional_intent(action.intent_name):
				continue
			enemy_states_changed.emit()
			_log("%s 的流血达到 %d 层，锁定下次行动为「%s」。" % [
				enemy.behavior.get_display_name(), action.required_player_bleed,
				action.display_name if not action.display_name.is_empty() else action.intent_name])
			break


func _enemy_damage_per_hit(action: EnemyCombatAction, enemy: BattleEnemyState = null) -> int:
	var damage_per_hit := action.damage_per_hit
	if damage_per_hit > 0 and enemy != null:
		# 「力量」与飞鱼「赤文蓄雷」：只加在**攻击意图**的基础伤害上。
		damage_per_hit += enemy.strength + enemy.temporary_strength \
			+ enemy.behavior.attack_bonus() \
			+ enemy.behavior.damage_bonus(action.intent_name, enemy)
	if action.bonus_damage_per_labor > 0:
		damage_per_hit += player_labor * action.bonus_damage_per_labor
	if player_damage_reduction_percent > 0:
		damage_per_hit = floori(
			damage_per_hit * (100.0 - clampi(player_damage_reduction_percent, 0, 100)) / 100.0)
	if metal_water_turns > 0:
		damage_per_hit = floori(damage_per_hit
			* (100.0 - float(COMBAT_RULES.five_elements_water_reduction_percent)) / 100.0)
	return damage_per_hit


func _enemy_damage_after_modifiers(action: EnemyCombatAction,
		enemy: BattleEnemyState = null) -> int:
	var damage_per_hit := _enemy_damage_per_hit(action, enemy)
	# 难度：先乘敌人伤害倍率，再结算玩家 / 奇遇 / 减伤等修正。
	# 意图预览与实际结算共用本函数。
	if damage_per_hit > 0 and _difficulty_damage_multiplier != 1.0:
		damage_per_hit = maxi(roundi(float(damage_per_hit)
			* _difficulty_damage_multiplier), 1)
	if damage_per_hit > 0:
		damage_per_hit = maxi(damage_per_hit - passive_damage_reduction(), 0)
		if event_double_opening_attacks and round_number == 1 \
				and action.intent_type == EnemyCombatAction.IntentType.ATTACK:
			damage_per_hit = roundi(
				damage_per_hit * COMBAT_RULES.event_opening_attack_damage_multiplier)
	# 敌人的属性降低 / 减伤也要反映到伤害预览与意图数字里（与实际结算共用同一段计算）。
	if enemy != null and damage_per_hit > 0:
		var effective_reduction := clampi(enemy.stat_reduction_percent + enemy.xianji, 0, 100)
		if effective_reduction > 0:
			damage_per_hit = floori(damage_per_hit * (100.0 - effective_reduction) / 100.0)
		if enemy.damage_reduction_percent > 0:
			damage_per_hit = floori(damage_per_hit
				* (100.0 - clampi(enemy.damage_reduction_percent, 0, 100)) / 100.0)
	return damage_per_hit


func _enemy_shield_after_modifiers(enemy: BattleEnemyState, base: int) -> int:
	# 敏捷：每层护盾 +2，优先于百分比增减（鼓 / 钦䲹「兵戈号令」）。
	var shield_gain := base + enemy.agility * 2
	var total_reduction := clampi(enemy.stat_reduction_percent + enemy.xianji, 0, 100)
	if total_reduction > 0:
		shield_gain = floori(shield_gain \
			* (100.0 - total_reduction) / 100.0)
	if enemy.shield_reduction_percent > 0:
		shield_gain = floori(shield_gain \
			* (100.0 - clampi(enemy.shield_reduction_percent, 0, 100)) / 100.0)
	return maxi(shield_gain, 0)


func _apply_run_burn(enemy_index: int) -> void:
	var enemy := enemy_state(enemy_index)
	if run_burn_per_hit <= 0 or enemy == null or not enemy.is_alive():
		return
	enemy.burn += run_burn_per_hit
	enemy_states_changed.emit()
	_log("%s 获得 %d 层灼烧（当前 %d）。" % [
		enemy.behavior.get_display_name(), run_burn_per_hit, enemy.burn])


## 准心旁要逐条显示的效果文案（决策 #151）：按**实际结算效果**生成，
## 每条行为一行、顺序与结算顺序一致；只算不结算。
func aimed_effect_lines() -> Array[String]:
	var lines: Array[String] = []
	if _aimed_card == null:
		return lines
	var cast_mode := _cast_mode_for(_aimed_card, _extracted_points)
	var mode_injected := _mode_injected(_extracted_points, cast_mode)
	for effect in _aimed_card.effects:
		if effect == null:
			continue
		if effect.mode != CardEffectDefinition.Mode.ANY and effect.mode != cast_mode:
			continue
		lines.append(_effect_preview_line(effect, mode_injected))
	return lines


## 单条效果的预览文案：数值取**实际值**（含注入、力量 / 属性增幅等修正）。
## 状态 id → 中文名（准心文案用）。
func _status_label(status_id: String) -> String:
	if STATUS_CATALOG != null:
		var definition := STATUS_CATALOG.find(status_id)
		if definition != null and not definition.display_name.is_empty():
			return definition.display_name
	return status_id


func _effect_preview_line(effect: CardEffectDefinition, injected: int) -> String:
	var value := _effect_value(effect, injected)
	var turns := effect.duration_turns
	match effect.kind:
		CardEffectDefinition.Kind.DAMAGE:
			var per_hit := _player_damage_after_modifiers(value)
			var hits := maxi(effect.hit_count + effect.inject_hits_per_point * injected, 1)
			if hits > 1:
				return "造成 %d 点伤害 ×%d 段" % [per_hit, hits]
			return "造成 %d 点伤害" % per_hit
		CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES:
			return "对所有敌人造成 %d 点伤害" % _player_damage_after_modifiers(value)
		CardEffectDefinition.Kind.DAMAGE_PERCENT_MAX_HEALTH_ALL:
			return "对所有敌人造成 %d%% 最大生命值伤害" % value
		CardEffectDefinition.Kind.DAMAGE_DIRECT:
			return "直接造成 %d 点生命损失" % value
		CardEffectDefinition.Kind.APPLY_BLEED:
			return "施加 %d 层流血" % value
		CardEffectDefinition.Kind.APPLY_BURN_ALL:
			return "施加 %d 层灼烧" % value
		CardEffectDefinition.Kind.DETONATE_BURN:
			return "引爆灼烧，每层额外造成 %d 点伤害" % value
		CardEffectDefinition.Kind.GAIN_PLAYER_SHIELD:
			return "获得 %d 点护盾" % value
		CardEffectDefinition.Kind.GAIN_RETAINED_SHIELD:
			return "获得 %d 点护盾（可跨回合）" % value
		CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_MAX_HEALTH:
			return "获得 %d%% 最大生命值护盾" % value
		CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_CURRENT_HEALTH:
			return "获得 %d%% 当前生命值护盾" % value
		CardEffectDefinition.Kind.GAIN_ENERGY:
			return "获得 %d 点能量" % value
		CardEffectDefinition.Kind.GAIN_TEMPORARY_ENERGY:
			return "获得 %d 点临时能量" % value
		CardEffectDefinition.Kind.GAIN_NEXT_TURN_ENERGY:
			return "下回合获得 %d 点能量" % value
		CardEffectDefinition.Kind.REDUCE_POLLUTION:
			return "降低 %d 点污染值" % value
		CardEffectDefinition.Kind.APPLY_DAMAGE_REDUCTION:
			return "获得 %d%% 伤害减免" % value
		CardEffectDefinition.Kind.APPLY_TIMED_DAMAGE_REDUCTION:
			return "获得 %d%% 伤害减免（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.APPLY_PLAYER_ATTRIBUTE_BUFF:
			return "获得 %d%% 属性增幅（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.REMOVE_PLAYER_WEAK:
			return "移除 %d 层虚弱" % value
		CardEffectDefinition.Kind.REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS:
			return "随机移除 %d 层负面状态" % value
		CardEffectDefinition.Kind.GAIN_STRENGTH:
			return "获得 %d 层力量" % value
		CardEffectDefinition.Kind.GAIN_AGILITY:
			return "获得 %d 层敏捷" % value
		CardEffectDefinition.Kind.APPLY_ENEMY_STAT_REDUCTION:
			return "给予 %d%% 属性降低（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.APPLY_ENEMY_DAMAGE_REDUCTION:
			return "给予 %d%% 伤害降低（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.APPLY_ENEMY_SHIELD_REDUCTION:
			return "给予 %d%% 护盾生成降低（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.DAMAGE_SELF:
			if value >= 0:
				return "对自己造成 %d 点伤害" % value
			return "回复 %d 点生命" % absi(value)
		CardEffectDefinition.Kind.APPLY_ENEMY_STATUS:
			var enemy_label: String = _status_label(effect.status_id)
			return "对目标施加 %d 层%s" % [maxi(value, 0), enemy_label]
		CardEffectDefinition.Kind.BUFF_NEXT_EFFECTS:
			return "本回合后续卡牌效果 +%d%%" % maxi(value, 0)
		CardEffectDefinition.Kind.XIANSHI_DRAW_CHOOSE:
			return "三选一：选择 1 张%s" % ("打出" if effect.inject_bonus == 0 else "处理")
		CardEffectDefinition.Kind.DAMAGE_BY_STATUS_LAYERS:
			return "造成目标「%s」层数 %d%% 的伤害" % [_status_label(effect.status_id), maxi(value, 0)]
		CardEffectDefinition.Kind.APPLY_STATUS_BY_LAST_DAMAGE:
			return "按本次伤害 %d%% 施加%s（至少 1 层）" % [maxi(value, 0), _status_label(effect.status_id)]
		CardEffectDefinition.Kind.APPLY_STATUS_BY_TARGET_STATUS:
			return "按目标已有%s的 %d%% 追加层数（至少 1 层）" % [_status_label(effect.status_id), maxi(value, 0)]
		CardEffectDefinition.Kind.APPLY_STATUS:
			if effect.status_id == "negative_random":
				return "随机移除 %d 层负面状态" % maxi(value, 0)
			if effect.status_id == "steal_strength":
				return "夺取目标 %d%% 属性（转为力量）" % maxi(value, 0)
			if effect.status_id == "cleanse_and_heal":
				return "移除 %d 层负面并回复生命" % maxi(value, 0)
			if effect.status_id == "burn_detonate":
				return "引爆目标灼烧"
			var label: String = _status_label(effect.status_id)
			if value >= 0:
				return "给予 %d 层%s" % [value, label]
			return "移除 %d 层%s" % [absi(value), label]
		CardEffectDefinition.Kind.STUN_BY_TIER:
			return "眩晕目标"
		CardEffectDefinition.Kind.EXTRA_CAST_NEXT:
			return "下一张卡额外打出一次"
		CardEffectDefinition.Kind.SUMMON_CLONE:
			return "召唤残影（%d%% 生命，%d%% 效能）" % [value, effect.amount2]
		CardEffectDefinition.Kind.ECHO_DAMAGE_AT_ROUND_END:
			return "回合结束时造成 %d%% 伤害（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.TRIGGER_ON_ENEMY_CHANGE:
			return "敌人状态变化时造成 %d%% 伤害（%d 回合）" % [value, turns]
		CardEffectDefinition.Kind.REMOVE_NEGATIVE_AND_HEAL:
			return "移除 %d 层负面状态，每层回复 %d 点生命" % [value, effect.amount2]
		CardEffectDefinition.Kind.STEAL_STAT:
			return "夺取 %d%% 攻击转为力量" % value
		CardEffectDefinition.Kind.ENABLE_REFLECT:
			return "获得反弹（%d 回合）" % turns
		CardEffectDefinition.Kind.RECORD_STORED_BLOOD:
			return "记录本回合损失的生命"
		CardEffectDefinition.Kind.HEAL_STORED_BLOOD:
			return "回复 %d%% 存血" % value
		CardEffectDefinition.Kind.HEAL_PERCENT_LOST:
			return "回复 %d%% 已损失生命" % value
		CardEffectDefinition.Kind.AMPLIFY_ENEMY_FANIN:
			return "所有敌人梵音层数翻倍（至少 +%d）" % maxi(effect.amount, 0)
		CardEffectDefinition.Kind.SWAP_EXTRACTED_ENERGY:
			return "反转已提取能量的阴阳属性"
		CardEffectDefinition.Kind.APPLY_ENEMY_STATUS_PERCENT_MAX_HEALTH_ALL:
			return "按最大生命值 %d%% 施加%s" % [
				maxi(effect.amount, 0), _status_label(effect.status_id)]
		CardEffectDefinition.Kind.DAMAGE_ALL_ENEMIES_SPLIT_TOTAL:
			return "对全体存活敌人均摊 %d 点伤害" % maxi(effect.amount, 0)
		CardEffectDefinition.Kind.APPLY_ENEMY_STATUS_CAPPED:
			return "全体施加%s（上限 %d 层）" % [
				_status_label(effect.status_id), maxi(effect.amount2, 0)]
		_:
			return "特殊效果"


func _effect_value(effect: CardEffectDefinition, injected: int) -> int:
	var value := effect.amount
	if effect.inject_threshold > 0:
		value += floori(float(injected) / effect.inject_threshold) * effect.inject_bonus
	else:
		value += effect.inject_bonus * injected
	# 法相真身 / 佛陀 / 罗刹真身：本回合后续卡牌效果 +X%。
	if _effect_bonus_percent > 0 \
			and effect.kind != CardEffectDefinition.Kind.BUFF_NEXT_EFFECTS:
		value = floori(float(value) * (100.0 + float(_effect_bonus_percent)) / 100.0)
	return value


func _clear_extracted_energy() -> void:
	_extracted_points = 0
	_extracted_temporary_points = 0
	_extracted_energy_temporary_flags.clear()
	_extracted_energy_kinds.clear()


## 造成 / 受到伤害后累积进度，并立即结算「攒够阈值换能量」（见 [`03_rules.md`]）。
## 只认**实际伤害**：护盾 / 残影吸收掉的部分调用方已经扣掉，不要重复传入。
## 一次伤害可能跨过多个阈值，所以用 `while` 逐次扣；余数留到下一场伤害继续攒。
## 无极这类有第二种能量的角色：兑换一次**阴 / 阳各 +1**；其余角色只加主能量。
func _gain_progress(actual_damage: int) -> void:
	if actual_damage <= 0 or role == null:
		return
	var per_damage := role.progress_per_damage
	var threshold := progress_threshold()
	if per_damage <= 0 or threshold <= 0:
		return
	progress += actual_damage * per_damage
	var exchanges := 0
	while progress >= threshold:
		progress -= threshold
		exchanges += 1
	if exchanges > 0:
		energy += exchanges
		var gained_text := "%d 点%s" % [exchanges, _energy_name()]
		if has_secondary_energy():
			secondary_energy += exchanges
			gained_text += "、%d 点%s" % [exchanges, secondary_energy_name()]
		# 两池都由各自的 energy_max / secondary_energy_max 夹取；超出部分直接丢弃。
		_clamp_energy_to_max()
		_log("%s攒够 %d 点，换成 %s（余 %d）。" % [
			progress_name(), threshold, gained_text, progress])
	progress_changed.emit()


func _gain_labor(amount: int) -> void:
	var old_labor := player_labor
	player_labor += amount
	_log("玩家获得 %d 层劳役（当前 %d）。" % [amount, player_labor])
	var threshold := COMBAT_RULES.player_labor_weakness_threshold
	if old_labor < threshold and player_labor >= threshold:
		player_weak_turns = maxi(player_weak_turns, COMBAT_RULES.labor_weakness_duration)
		_log("劳役达到 %d 层，玩家获得 %d 回合虚弱。" % [
			threshold, COMBAT_RULES.labor_weakness_duration])
	player_status_changed.emit()


## 惊雷启蛰的一次结算：按该敌人最大生命值的百分比掉血（无视护盾走生命值）。
func _thunder_tick_enemy(index: int) -> void:
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive() or enemy.thunder_percent <= 0:
		return
	var damage := maxi(ceili(float(enemy.current_max_health()) * float(enemy.thunder_percent) / 100.0), 1)
	_damage_enemy(index, damage, true)


## 回合结束：所有带惊雷启蛰的敌人各结一次；计数减 1，归零时移除并再结一次。
func _tick_thunder_dormancy() -> void:
	if thunder_count_turns <= 0:
		return
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if enemy == null or not enemy.is_alive() or enemy.thunder_percent <= 0:
			continue
		_thunder_tick_enemy(index)
	thunder_count_turns -= 1
	if thunder_count_turns > 0:
		return
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if enemy == null or enemy.thunder_percent <= 0:
			continue
		_thunder_tick_enemy(index)
		enemy.thunder_percent = 0
	_log("惊雷启蛰·计数归零：移除所有敌人身上的惊雷启蛰。")
	enemy_states_changed.emit()


## 通用状态接口：按 id 加 / 减层（负数为移除），层数夹在 0 以上（决策 #154）。
## 旧字段别名写入：按词条 id 设值（<=0 即移除）。
func _set_player_status(status_id: String, value: int) -> void:
	player_status_bag.set_value(status_id, value, 0, STATUS_CATALOG.find(status_id))


## 包浆层数的唯一写入入口：同步内部计数与玩家状态图标，满 5 层触发下一次强化。
func _wy_gain_baojang(layers: int) -> int:
	if layers <= 0:
		return 0
	var added := mini(layers, maxi(5 - _wy_baojang, 0))
	if added <= 0:
		return 0
	_wy_baojang += added
	_wy_sync_baojang_status()
	if _wy_baojang >= 5:
		_wy_baojang = 0
		_wy_baojang_pending = true
		_wy_sync_baojang_status()
		_log("电子包浆满 5 层：下一次主动技能附加包浆并返还 10 电。")
	player_status_changed.emit()
	return added


func _wy_sync_baojang_status() -> void:
	var definition := STATUS_CATALOG.find("baojang")
	if definition != null:
		player_status_bag.set_value("baojang", _wy_baojang, 0, definition)


## 网瘾：成功给敌人施加负面 → 包浆 +1（每技能最多 2 层，上限 5）。
func _wy_on_negative_applied() -> void:
	if role == null or role.role_id != WANGYIN_ROLE_ID:
		return
	if passive_card == null or String(passive_card.get("role_action_id")) != "wangyin_passive_baojang":
		return
	if _wy_skill_baojang >= 2:
		return
	if _wy_gain_baojang(1) > 0:
		_wy_skill_baojang += 1


func _apply_generic_status(status_id: String, layers: int, turns: int, heal_per_layer: int = 0) -> void:
	if layers == 0:
		return
	# 黄泉讼：首次添加，重复施加则延长。
	if status_id == "huangquan_suit":
		if player_status_bag.has("huangquan_suit"):
			player_status_bag.set_turns("huangquan_suit",
				player_status_bag.turns_of("huangquan_suit") + maxi(turns, 1))
		else:
			player_status_bag.add(STATUS_CATALOG.find("huangquan_suit"),
				maxi(layers, 1), maxi(turns, 1))
		player_status_changed.emit()
		return
	match status_id:
		"bleed":
			player_bleed = maxi(player_bleed + layers, 0)
		"burn":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.burn = maxi(enemy.burn + layers, 0)
		"damage_reduction":
			player_damage_reduction_percent = maxi(player_damage_reduction_percent + layers, 0)
			player_damage_reduction_turns = maxi(player_damage_reduction_turns, turns)
		"attribute_buff":
			player_attribute_buff_percent = maxi(player_attribute_buff_percent + layers, 0)
			player_attribute_buff_turns = maxi(player_attribute_buff_turns, turns)
		"strength":
			player_strength = maxi(player_strength + layers, 0)
		"agility":
			player_agility = maxi(player_agility + layers, 0)
		"stat_reduction":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.stat_reduction_percent = maxi(enemy.stat_reduction_percent + layers, 0)
					enemy.stat_reduction_turns = maxi(enemy.stat_reduction_turns, turns)
		"enemy_damage_reduction":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.damage_reduction_percent = maxi(enemy.damage_reduction_percent + layers, 0)
					enemy.damage_reduction_turns = maxi(enemy.damage_reduction_turns, turns)
		"enemy_shield_reduction":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.shield_reduction_percent = maxi(enemy.shield_reduction_percent + layers, 0)
					enemy.shield_reduction_turns = maxi(enemy.shield_reduction_turns, turns)
		"stun":
			for enemy in enemy_states:
				if enemy != null and enemy.is_alive():
					enemy.behavior.apply_stun_intent()
		"yellow_robe":
			yellow_robe_turns = maxi(yellow_robe_turns, maxi(turns, 1))
		"water_mirror":
			water_mirror_turns = maxi(water_mirror_turns, maxi(turns, 1))
		"shenming":
			shenming_layers = maxi(shenming_layers + maxi(layers, 0), 0)
		"xushi":
			var xushi_definition := STATUS_CATALOG.find("xushi")
			if xushi_definition != null:
				player_status_bag.set_value("xushi",
					player_status_bag.value_of("xushi") + maxi(layers, 0), 0, xushi_definition)
		"hidden_dragon_guard":
			hidden_dragon_guard_percent = maxi(layers, 0)
		# 兑·阳：按「百分比 × 目标当前意图基础伤害」夺取力量（层数 = 百分比）
		"steal_strength":
			var target_index := _active_target_index
			var intent_damage := 0
			if target_index >= 0 and target_index < enemy_states.size():
				var steal_enemy := enemy_states[target_index]
				var steal_action := steal_enemy.definition.action_for(
					steal_enemy.behavior.get_intent())
				if steal_action != null:
					intent_damage = maxi(steal_action.damage_per_hit, 0)
			var stolen := int(floor(float(layers) * float(intent_damage) / 100.0))
			player_temporary_strength += maxi(stolen, 0)
			# 夺取同时给目标等量的「数值降低」（描述里的 20%+10%/点）
			if target_index >= 0 and target_index < enemy_states.size():
				var steal_target := enemy_states[target_index]
				steal_target.stat_reduction_percent += maxi(layers, 0)
				steal_target.stat_reduction_turns = maxi(steal_target.stat_reduction_turns, 3)
			_log("夺取：按 %d%% × %d 点意图伤害获得 %d 层力量。" % [layers, intent_damage, stolen])
		# 兑·阴阳：随机移除 N 层负面，每层回复 M 点生命
		"cleanse_and_heal":
			var removed_cleanse := _remove_random_player_negative_statuses(maxi(layers, 0))
			var heal := maxi(removed_cleanse, 0) * maxi(heal_per_layer, 0)
			if heal > 0:
				pollution = clampi(pollution - heal, 0, pollution_max)
				pollution_changed.emit()
			_log("净化：移除 %d 层负面，回复 %d 点生命。" % [removed_cleanse, heal])
		# 离·阴：引爆目标灼烧（每层 amount 点），然后清空灼烧
		"burn_detonate":
			var target_i := _active_target_index
			if target_i >= 0 and target_i < enemy_states.size():
				var enemy := enemy_states[target_i]
				if enemy != null and enemy.is_alive() and enemy.burn > 0:
					var burn_damage := enemy.burn * maxi(layers, 0)
					enemy.burn = 0
					_damage_enemy(target_i, burn_damage, true)
					_log("引爆灼烧：造成 %d 点伤害并清空灼烧。" % burn_damage)
		"negative_random":
			_remove_random_player_negative_statuses(maxi(layers, 0))
		_:
			push_error("未知状态 id：%s" % status_id)
	player_status_changed.emit()
	enemy_states_changed.emit()
	_log("状态 %s %+d 层（%d 回合）。" % [status_id, layers, turns])


## 敌方回合结束：乾·阴「潜龙」——本回合玩家造成的实际掉血总额 X% 直接打全体。
## 累计在 `_damage_enemy` / `_damage_enemy_direct` 统一完成（不再用受伤转潜龙·攻的旧路径）。
func _tick_hidden_dragon_attack() -> void:
	if hidden_dragon_guard_percent <= 0:
		return
	var echo := floori(float(damage_dealt_this_round) * float(hidden_dragon_guard_percent) / 100.0)
	hidden_dragon_guard_percent = 0
	if echo <= 0:
		return
	_log("潜龙：本轮造成 %d 点伤害，回响 %d 点打全体。" % [damage_dealt_this_round, echo])
	_damage_all_enemies(echo)
	enemy_states_changed.emit()


## 战斗开始时把敌人行为脚本自带的状态写进状态栏。
func _apply_starting_statuses(state: BattleEnemyState) -> void:
	if state == null or state.behavior == null:
		return
	var start := state.behavior.starting_statuses()
	for status_id in start:
		var value := int(start[status_id])
		if value > 0:
			state.status_bag.set_value(status_id, value, 0, STATUS_CATALOG.find(status_id))


## 「征兆类」状态在敌人回合结束时递减；归零时触发行为回调并重置为初始值。
func _tick_omen_status(enemy: BattleEnemyState) -> void:
	if enemy == null or enemy.behavior == null:
		return
	if enemy.behavior.blocks_status_tick():
		return
	var markers := {"mafu_omen": 2, "winter_hide": 2}
	for status_id in markers:
		var value := enemy.status_bag.value_of(status_id)
		if value <= 0:
			continue
		var next_value := value - 1
		enemy.status_bag.set_value(status_id, next_value, 0, STATUS_CATALOG.find(status_id))
		if next_value > 0:
			continue
		enemy.behavior.on_status_reached_zero(status_id)
		if status_id != "winter_hide":
			# 冬见夏蛰在蛰伏期间保持 0（简介切换），由蛰伏行动结束后重置
			enemy.status_bag.set_value(status_id, int(markers[status_id]), 0,
				STATUS_CATALOG.find(status_id))
		_log("%s 的「%s」归零，触发状态回调。" % [
			enemy.behavior.get_display_name(),
			STATUS_CATALOG.find(status_id).display_name if STATUS_CATALOG.find(status_id) else status_id])


## 弹幕点数的唯一写入入口；满 4 点清空并触发 20 电 + 5 护盾。
func _wy_gain_barrage(layers: int) -> int:
	if layers <= 0:
		return 0
	var added := mini(layers, maxi(4 - _wy_barrage, 0))
	if added <= 0:
		return 0
	_wy_barrage += added
	if _wy_barrage >= 4:
		_wy_barrage = 0
		energy = mini(energy + 20, role.energy_max if role != null and role.energy_max > 0 else energy + 20)
		_gain_player_shield(5)
		_log("弹幕护体满 4 点：获得 20 电与 5 护盾。")
	player_status_changed.emit()
	return added


## 网瘾：命中带任意负面的目标 → 弹幕 +1（每技能≤2，满 4 清空并回 20 电 + 4 护盾）。
func _wy_on_hit_negative(enemy: BattleEnemyState) -> void:
	if role == null or role.role_id != WANGYIN_ROLE_ID or enemy == null:
		return
	if passive_card == null or String(passive_card.get("role_action_id")) != "wangyin_passive_danmu":
		return
	if _wy_skill_barrage >= 2 or _wy_barrage >= 4:
		return
	var has_negative := false
	for entry in enemy.status_bag.entries:
		if entry.definition != null and entry.value > 0 \
				and _is_negative_status(entry.definition):
			has_negative = true
			break
	if not has_negative:
		return
	if _wy_gain_barrage(1) > 0:
		_wy_skill_barrage += 1


## 一念路线：由被动卡决定（伏魔罗刹=魔，法天象地=神）。
## 对外只读：一念当前路线（god / demon / 空）。
func yinian_route() -> String:
	return _yinian_route_id()


func _yinian_route_id() -> String:
	if _yinian_route.is_empty() and passive_card != null:
		_yinian_route = passive_card.route_id
	return _yinian_route


## 累积符合条件的伤害：每 10 点 +3% 觉醒，余数保留。
## 一念觉醒值（0-100），供 HUD 显示。
func awaken_percent() -> int:
	return _yinian_awaken


## 当前局内形态：没有路线或未达到角色的 `form_awakening_percent` 时为 `default`，
## 达到后为 `god` / `demon`。只读，供立绘、能量图标与神魔标签共用。
func current_form_id() -> String:
	if role == null:
		return "default"
	var route := _yinian_route_id()
	if route.is_empty():
		return "default"
	if role.form_awakening_percent > 0 \
			and _yinian_awaken < role.form_awakening_percent:
		return "default"
	return route


## 现世本我：玩家选定弃掉第 discard_index 张，其余保留在手牌。
## 三选一：从指定牌堆取至该卡效果 amount 张，等待玩家选择后直接打出。
func _start_play_choice(card: CardDefinition) -> void:
	_play_choice_source = String(card.get("choice_pile"))
	_play_choice_to_hand = bool(card.get("choice_to_hand"))
	var choice_count := 1
	for effect in card.effects:
		if effect != null and effect.kind == CardEffectDefinition.Kind.XIANSHI_DRAW_CHOOSE:
			choice_count = maxi(effect.amount, 1)
			break
	var pile := _choice_source_pile(card)
	_play_choice_cards.clear()
	while _play_choice_cards.size() < choice_count and not pile.is_empty():
		var picked := pile.take_at(0)
		if picked != null:
			_play_choice_cards.append(picked)
	if _play_choice_cards.is_empty():
		_log("三选一：牌堆为空，无法选择。")
		return
	awaiting_play_choice = true
	play_choice_required.emit(_play_choice_cards.duplicate())


## 三选一的来源牌堆：`choice_pile` 为 `discard` 时取弃牌堆，否则取抽牌堆。
func _choice_source_pile(card: CardDefinition = null) -> CardPile:
	var source := _play_choice_source
	if card != null:
		source = String(card.get("choice_pile"))
	return piles.discard_pile if source == "discard" else piles.draw_pile


## 把**没被选中**的牌按原顺序放回来源牌堆（选中的那张由调用方处理）。
## 不这么做的话，三选一每用一次就会让卡组少两张（决策 #257）。
func _return_unchosen_choice_cards(chosen: CardDefinition) -> void:
	var pile := _choice_source_pile()
	for card in _play_choice_cards:
		if card != null and card != chosen:
			pile.add_card(card)
	_play_choice_cards.clear()


func has_choice_aim() -> bool:
	return _play_choice_chosen != null


## 玩家选择第 index 张。
## `choice_to_hand` 的卡：选中的**加入手牌**、其余回来源牌堆，直接结束选择；
## 其余（`choice_play`）：进入瞄准 / 打出流程。
func resolve_play_choice(index: int) -> bool:
	if not awaiting_play_choice or index < 0 or index >= _play_choice_cards.size():
		return false
	awaiting_play_choice = false
	var chosen := _play_choice_cards[index]
	if _play_choice_to_hand:
		_return_unchosen_choice_cards(chosen)
		piles.hand.add_card(chosen)
		_play_choice_chosen = null
		hand_changed.emit()
		player_status_changed.emit()
		_log("三选一：「%s」加入手牌。" % chosen.display_name)
		return true
	_play_choice_chosen = chosen
	_aimed_card = _play_choice_chosen
	return true


## 取消瞄准：回到三选一画面。
func cancel_choice_aim() -> void:
	if _play_choice_chosen == null:
		return
	_play_choice_chosen = null
	_aimed_card = null
	awaiting_play_choice = true
	play_choice_required.emit(_play_choice_cards.duplicate())


func resolve_xianshi(discard_index: int) -> void:
	if not awaiting_xianshi or discard_index < 0 or discard_index >= _xianshi_cards.size():
		return
	var discard_target := _xianshi_cards[discard_index]
	awaiting_xianshi = false
	_xianshi_cards.clear()
	piles.discard_card(discard_target)
	hand_changed.emit()
	player_status_changed.emit()
	_log("现世本我：弃掉「%s」。" % discard_target.display_name)


func _reset_jingshi_progress() -> void:
	_jingshi_damage_dealt = 0
	_jingshi_damage_blocked = 0
	_jingshi_fanin = 0


func _note_jingshi_damage_dealt(amount: int) -> void:
	if amount <= 0:
		return
	_jingshi_damage_dealt += amount
	ultimate_progress_changed.emit()


func _note_jingshi_damage_blocked(amount: int) -> void:
	if amount <= 0:
		return
	_jingshi_damage_blocked += amount
	ultimate_progress_changed.emit()


## 所有对敌人施加梵音的入口：加层、并只在觉醒达到 50% 后计入净世进度。
func _add_enemy_fanin(enemy: BattleEnemyState, layers: int, turns: int = 0) -> void:
	if enemy == null or not enemy.is_alive() or layers <= 0:
		return
	enemy.status_bag.set_value("fanin", enemy.status_bag.value_of("fanin") + layers,
		turns, STATUS_CATALOG.find("fanin"))
	if _yinian_awaken >= 50:
		_jingshi_fanin += layers
		ultimate_progress_changed.emit()


func _yinian_add(amount: int) -> void:
	if role == null or role.role_id != "yinian" or amount <= 0:
		return
	if _yinian_route_id().is_empty():
		return
	_yinian_accum += amount
	while _yinian_accum >= 10:
		_yinian_accum -= 10
		_yinian_awaken = mini(_yinian_awaken + 3, 100)
		_yinian_apply_stage()
	ultimate_progress_changed.emit()
	player_status_changed.emit()


## 阶段奖励：25 / 50 / 75 / 100。
func _yinian_apply_stage() -> void:
	# 觉醒每次 +3%，阶段仍按 25/50/75/100 四个阈值发放：
	for next_stage in [25, 50, 75, 100]:
		if next_stage <= _yinian_stage_given or next_stage > _yinian_awaken:
			continue
		_yinian_stage_given = next_stage
		var demon := _yinian_route_id() == "demon"
		match next_stage:
			25:
				_apply_generic_status("attribute_buff", 25 if demon else 20, 0, 0)
				_log("觉醒 25%%：获得 %d%% 属性增幅。" % (25 if demon else 20))
			50:
				_yinian_evolve()
				_log("觉醒 50%%：全卡组进化，解锁奥义。")
			75:
				_apply_generic_status("attribute_buff", 25 if demon else 20, 0, 0)
				if not demon:
					_yinian_god_reduction = true
				_log("觉醒 75%%：额外属性增幅%s。" % ("；每回合削减敌人 20% 属性" if not demon else ""))
			100:
				_yinian_final_form = true
				_yinian_final_god = not demon
				player_status_bag.set_value("fati_final", 1, 0, STATUS_CATALOG.find("fati_final"))
				_log("觉醒 100%%：终极形态生效（%s）。" % ("神：全体攻击、单体+50%" if not demon else "魔：无视护盾、25% 吸血"))


## 50% 觉醒：把四个牌堆中的卡替换成神/魔进化版本。
func _yinian_evolve() -> void:
	var key := "divine_evolution" if _yinian_route_id() == "god" else "demon_evolution"
	piles.evolve_all(func(card: CardDefinition) -> CardDefinition:
		var evolved = card.get(key)
		return evolved as CardDefinition if evolved is CardDefinition else card)
	hand_changed.emit()
	player_status_changed.emit()
	yinian_evolved.emit()
	_log('神魔进化：全卡组已更新。')


func _damage_enemy(index: int, amount: int, from_player_attack: bool = false,
		hit_index: int = 1, hit_total: int = 1, card_hit: bool = false) -> void:
	if from_player_attack and _yinian_final_form:
		if not _yinian_final_god:
			# 魔 100%：无视护盾，25% 吸血。
			_damage_enemy_direct(index, amount, hit_index, hit_total)
			_reduce_pollution(maxi(floori(float(amount) * 0.25), 0))
			return
		var alive_count := 0
		for enemy in enemy_states:
			if enemy != null and enemy.is_alive():
				alive_count += 1
		if alive_count <= 1:
			amount = floori(float(amount) * 1.5)
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive():
		return
	# 无实体（诸怀「三障护体」）：受到的任何伤害每段都变为 1 点。
	if enemy.intangible > 0 and amount > 0:
		amount = 1
	var had_shield := enemy.shield > 0
	var absorbed := mini(enemy.shield, amount)
	enemy.shield -= absorbed
	var health_loss := mini(enemy.health, amount - absorbed)
	if absorbed > 0:
		_emit_combat_number("block", "enemy", index, absorbed)
	if health_loss > 0:
		_emit_combat_number("damage", "enemy", index, health_loss)
	enemy.health -= health_loss
	if health_loss > 0:
		# 乾·阴「潜龙」按本回合对敌人造成的实际掉血累计（护盾吸收不计）。
		damage_dealt_this_round += health_loss
		_note_jingshi_damage_dealt(health_loss)
	# 视觉层信号：每次结算只发一次（护盾与掉血合并），持续伤害不发。
	if from_player_attack or card_hit:
		if absorbed > 0 or health_loss > 0:
			enemy_hit_visual.emit(index, amount, absorbed, health_loss, hit_index, hit_total)
	_accumulate_enemy_heads(enemy, health_loss)
	# 一念觉醒：玩家卡牌直接造成的实际生命损失；网瘾：命中带负面目标叠弹幕。
	if from_player_attack and health_loss > 0:
		_yinian_add(health_loss)
		_wy_on_hit_negative(enemy)
		# 黄泉讼：记录自身造成伤害的 20% 为业债（结算伤害不再记录）。
		if not _huangquan_settling and player_status_bag.has("huangquan_suit"):
			var debt_gain := floori(float(health_loss) * 0.12)
			if debt_gain > 0:
				var debt_now := player_status_bag.value_of("huangquan_debt")
				player_status_bag.set_value("huangquan_debt", debt_now + debt_gain, 0,
					STATUS_CATALOG.find("huangquan_debt"))
		# 罗刹真身：本回合后续伤害附加 20% 灼烧。
		if player_status_bag.has("luocha_true"):
			enemy.burn += maxi(floori(float(health_loss) * 0.2), 1)
		# 吸血：按实际伤害回复污染值。
		var xixue := player_status_bag.value_of("xixue")
		if xixue > 0 and health_loss > 0:
			_reduce_pollution(maxi(floori(float(health_loss) * float(xixue) / 100.0), 1))
	var accumulate_id := enemy.behavior.damage_accumulates_status()
	if accumulate_id != "" and health_loss > 0:
		var current := enemy.status_bag.value_of(accumulate_id)
		enemy.status_bag.set_value(accumulate_id, current + health_loss, 0,
			STATUS_CATALOG.find(accumulate_id))
	if had_shield and enemy.shield == 0:
		enemy.behavior.on_enemy_shield_broken()
	enemy_states_changed.emit()
	_log("%s 受到 %d 点伤害（生命 %d/%d，护盾 %d）。" % [
		enemy.behavior.get_display_name(), amount, enemy.health,
		enemy.current_max_health(), enemy.shield])
	# 进度按**实际掉血**算：护盾吸收的部分已经扣掉（health_loss）。
	_gain_progress(health_loss)
	# 多阶段 BOSS：本阶段归零但还有下一阶段 → 倒地，不算击败。
	if enemy.health <= 0 and enemy.stage < enemy.stage_count() - 1:
		_knock_down_enemy(enemy)
		return
	# 帝乃戮之：每次伤害结算后立即判定（含持续伤害与反伤）。
	if _check_digu_victory():
		return
	_check_combat_end()
	if not enemy.is_alive():
		_clear_wind_pressure_if_no_source()
		_clear_drought_if_no_source()
		_clear_fei_field_if_no_source()
		_on_enemy_defeated(enemy)
	if enemy.is_alive():
		_note_enemy_changed(index)
		var strength_gain := enemy.behavior.on_enemy_damaged(health_loss)
		if strength_gain > 0:
			enemy.strength += strength_gain
			enemy_states_changed.emit()
			_log("%s 因受到实际伤害获得 %d 层力量（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), strength_gain, enemy.strength])
		if from_player_attack and enemy.thorns > 0:
			_apply_enemy_thorns(enemy)


## 多阶段 BOSS 被击倒：当前阶段血量归零但还有下一阶段。
## 倒地期间不行动、不可被选为目标、也不能被施加任何状态；玩家只能进行非攻击行动。
func _knock_down_enemy(enemy: BattleEnemyState) -> void:
	enemy.health = 0
	enemy.stage_down = true
	enemy.bleed = 0
	enemy.burn = 0
	enemy.thorns = 0
	enemy_states_changed.emit()
	_log("%s 倒地（第 %d 阶段结束），本回合不行动，下回合重生。" % [
		enemy.behavior.get_display_name(), enemy.stage + 1])


## 重生进入下一阶段：满血、清空护盾 / 力量 / 负面影响与玩家挂在它身上的持续伤害。
func _revive_next_stage(enemy: BattleEnemyState) -> void:
	enemy.stage += 1
	enemy.stage_down = false
	enemy.health = enemy.current_max_health()
	enemy.shield = 0
	enemy.shield_expiry = EnemyCombatAction.ShieldExpiry.NONE
	enemy.armor_shield = 0
	enemy.bleed = 0
	enemy.burn = 0
	enemy.strength = 0
	enemy.thorns = 0
	enemy.armor = 0
	enemy.morale = 0
	enemy.heads = 0
	enemy.head_damage = 0
	enemy.stat_reduction_percent = 0
	enemy.stat_reduction_turns = 0
	enemy.damage_reduction_percent = 0
	enemy.damage_reduction_turns = 0
	enemy.shield_reduction_percent = 0
	enemy.shield_reduction_turns = 0
	enemy.behavior.stun_pending = false
	enemy.xuanyuan = 0
	enemy.behavior.on_stage_changed(enemy.stage)
	enemy_states_changed.emit()
	_log("%s 重生，进入第 %d 阶段（生命 %d）。" % [
		enemy.behavior.get_display_name(), enemy.stage + 1, enemy.health])


## 场上是否有倒地的多阶段 BOSS（此时玩家只能进行非攻击行动）。
func _has_downed_enemy() -> bool:
	for enemy in enemy_states:
		if enemy.is_downed():
			return true
	return false


func _downed_enemy_name() -> String:
	for enemy in enemy_states:
		if enemy.is_downed():
			return enemy.behavior.get_display_name()
	return "敌人"


## 敌人「荆棘」反伤：玩家攻击该敌人时，按层数对玩家造成伤害（先扣护盾）。
func _apply_enemy_thorns(enemy: BattleEnemyState) -> void:
	if enemy == null or not enemy.is_alive() or enemy.thorns <= 0:
		return
	var thorns_damage := _event_modify_damage(
		enemy.thorns * COMBAT_RULES.enemy_thorns_damage_per_layer,
		PackedStringArray(["thorns"]), enemy_states.find(enemy))
	if thorns_damage <= 0:
		return
	var absorbed := mini(player_shield, thorns_damage)
	player_shield -= absorbed
	retained_shield = maxi(retained_shield - absorbed, 0)
	_note_jingshi_damage_blocked(absorbed)
	var pollution_damage := thorns_damage - absorbed
	pollution_damage = _apply_pollution_increase(pollution_damage)
	_log("%s 的荆棘反伤 %d 点（护盾抵消 %d，污染 %d/%d）。" % [
		enemy.behavior.get_display_name(), pollution_damage, absorbed,
		pollution, pollution_max])
	# 荆棘也是「玩家受到伤害」，按实际掉血累积进度。
	_gain_progress(pollution_damage)
	pollution_changed.emit()
	player_status_changed.emit()
	if pollution_damage > 0:
		_notify_player_damaged(pollution_damage)
	_check_combat_end()


## 召唤一只同类敌人（耳鼠「尾召同类」）。新召唤物从**下一个敌人行动阶段**才开始行动：
## 敌人行动阶段已按快照遍历，追加进来的敌人本阶段不会被结算。
func summon_enemy(enemy_id: String, limit: int = 4, owner_index: int = -1) -> bool:
	if enemy_id.is_empty():
		return false
	var alive_same := 0
	for state in enemy_states:
		if state.is_alive() and state.definition.enemy_id == enemy_id:
			alive_same += 1
	if limit > 0 and alive_same >= limit:
		_log("召唤失败：场上 %s 已达 %d 只上限。" % [enemy_id, limit])
		return false
	var behavior := EnemyBehavior.load_enemy(enemy_id)
	if behavior == null:
		push_error("召唤了不存在的敌人：%s" % enemy_id)
		return false
	var definition := behavior.get_combat_definition()
	if definition == null:
		return false
	behavior.on_combat_start(definition)
	var summoned_state := BattleEnemyState.new(behavior, definition,
		_difficulty_health_multiplier)
	summoned_state.summon_owner = owner_index
	_apply_starting_statuses(summoned_state)
	enemy_states.append(summoned_state)
	enemy_states_changed.emit()
	_log("%s 召唤了 1 只同类（场上 %d 只）。" % [
		behavior.get_display_name(), alive_same + 1])
	return true


## 玩家获得护盾：**先加敏捷**，再乘百分比增减（决策 #112 的「敏捷」口径）。
## `retained` 为真时这部分护盾跨回合保留。
func _gain_player_shield(base: int, retained: bool = false) -> int:
	var amount := maxi(base + player_agility, 0)
	amount = floori(float(amount) * (100.0 + float(player_attribute_buff_percent)) / 100.0)
	if _cast_bonus_percent > 0:
		amount = floori(float(amount) * (100.0 + float(_cast_bonus_percent)) / 100.0)
	if wind_pressure > 0:
		amount = roundi(float(amount)
			* (100.0 + float(_wind_percent(COMBAT_RULES.wind_pressure_shield_bonus_percent))) / 100.0)
	# 脆弱：玩家获得的护盾量 -50%（蜚「死草之域」、钦䲹死后的「大兵」）。
	if player_fragile > 0:
		amount = floori(float(amount) * 0.5)
	player_shield += amount
	if retained:
		retained_shield = mini(retained_shield + amount, player_shield)
	player_status_changed.emit()
	if amount > 0:
		player_shield_gained.emit(amount)
	return amount


## 风压档位对应的百分比（数值在 `CombatRules`；下标越界时取最后一档）。
func _wind_percent(values: PackedInt32Array) -> int:
	if values.is_empty():
		return 0
	return values[clampi(wind_pressure, 0, values.size() - 1)]


## 切换风压档位（0 微风 / 1 劲风 / 2 狂风），档位不变时不记日志。
func _set_wind_pressure(value: int) -> void:
	value = clampi(value, 0, 2)
	if value == wind_pressure:
		return
	wind_pressure = value
	_sync_wind_status(value)
	_log("风压切换为「%s」。" % WIND_PRESSURE_NAMES[wind_pressure])
	player_status_changed.emit()
	enemy_states_changed.emit()


## 山挥死亡后，若场上已无山挥则风压消散。
func _clear_wind_pressure_if_no_source() -> void:
	for other in enemy_states:
		if other.is_alive() and other.behavior.get_enemy_id() == SHANHUI_ENEMY_ID:
			return
	if wind_pressure != 0:
		wind_pressure = 0
		_sync_wind_status(0)
		_log("山挥倒下，风压消散。")
		player_status_changed.emit()
		enemy_states_changed.emit()


## 降低污染值：先用「旱兆」层数抵消（䖺䗤「见则大旱」），剩余部分才真正降污染。
## 返回实际降低的污染点数（旱兆抵消掉的部分不算）。
func _reduce_pollution(amount: int) -> int:
	if amount <= 0:
		return 0
	var offset := 0
	if player_drought > 0:
		offset = mini(player_drought, amount)
		player_drought -= offset
		_log("旱兆抵消了 %d 点降污（剩余 %d 层）。" % [offset, player_drought])
		player_status_changed.emit()
	var remaining := amount - offset
	if remaining <= 0:
		return 0
	var before := pollution
	pollution = maxi(pollution - remaining, 0)
	var healed := before - pollution
	if healed > 0:
		_emit_combat_number("heal", "player", 0, healed)
	pollution_changed.emit()
	return before - pollution


## 玩家受到**实际**生命损失时通知敌人（猲狙「嗜血追腥」）。
## 中毒、缠绞这类按污染值结算的持续伤害**不**走这里。
func _notify_player_damaged(amount: int) -> void:
	if amount <= 0:
		return
	for enemy in enemy_states:
		if not enemy.is_alive():
			continue
		var strength_gain := enemy.behavior.on_player_damaged(amount)
		if strength_gain > 0:
			enemy.strength += strength_gain
			enemy_states_changed.emit()
			_log("%s 因玩家受到实际伤害获得 %d 层力量（当前 %d 层）。" % [
				enemy.behavior.get_display_name(), strength_gain, enemy.strength])


## 清除敌人身上的一种负面状态（朱獳「自詨呼名」）。
func _clear_one_enemy_negative(enemy: BattleEnemyState) -> void:
	if enemy.bleed > 0:
		var cleared := enemy.bleed
		enemy.bleed = 0
		_log("%s 清除了自身的 %d 层流血。" % [
			enemy.behavior.get_display_name(), cleared])
	elif enemy.burn > 0:
		var cleared_burn := enemy.burn
		enemy.burn = 0
		_log("%s 清除了自身的 %d 层灼烧。" % [
			enemy.behavior.get_display_name(), cleared_burn])
	elif enemy.stat_reduction_percent > 0:
		enemy.stat_reduction_percent = 0
		enemy.stat_reduction_turns = 0
		_log("%s 清除了自身的攻防削弱。" % enemy.behavior.get_display_name())
	elif enemy.damage_reduction_percent > 0:
		enemy.damage_reduction_percent = 0
		enemy.damage_reduction_turns = 0
		_log("%s 清除了自身的伤害减免削弱。" % enemy.behavior.get_display_name())
	else:
		_log("%s 身上没有可清除的负面状态。" % enemy.behavior.get_display_name())
	enemy_states_changed.emit()


## 相繇「九首」：累计对当前头造成的实际伤害，达到阈值就砍下一头（段数与伤害随之下降）。
## 把风压档位同步成山挥状态栏里的三个状态之一（0 = 清除）。
func _sync_wind_status(value: int) -> void:
	var wind_ids := ["wind_breeze", "wind_strong", "wind_gale"]
	for enemy in enemy_states:
		if enemy == null or enemy.behavior == null:
			continue
		if enemy.behavior.get_enemy_id() != "shanhui":
			continue
		for wind_id in wind_ids:
			enemy.status_bag.remove(wind_id, 1 << 20)
		if value > 0:
			var index := clampi(value - 1, 0, wind_ids.size() - 1)
			enemy.status_bag.add(STATUS_CATALOG.find(wind_ids[index]), 1)
		break


func _accumulate_enemy_heads(enemy: BattleEnemyState, health_loss: int) -> void:
	if enemy.heads <= 0 or health_loss <= 0:
		return
	var thresholds := enemy.definition.passive_thresholds
	if thresholds.is_empty():
		return
	enemy.head_damage += health_loss
	while enemy.heads > 0:
		var index := clampi(thresholds.size() - enemy.heads, 0, thresholds.size() - 1)
		var threshold := maxi(thresholds[index], 1)
		if enemy.head_damage < threshold:
			break
		enemy.head_damage = 0
		enemy.heads -= 1
		_log("%s 被砍下一头（剩余 %d 头）。" % [
			enemy.behavior.get_display_name(), enemy.heads])
		enemy_states_changed.emit()


## 䖺䗤死亡后，若场上已无䖺䗤则旱兆消散。
func _clear_drought_if_no_source() -> void:
	for other in enemy_states:
		if other.is_alive() and other.behavior.get_enemy_id() == TIAORONG_ENEMY_ID:
			return
	if player_drought != 0:
		player_drought = 0
		_log("䖺䗤倒下，旱兆消散。")
		player_status_changed.emit()


## 蜚的「独眼换域」：按 竭水 → 死草 → 大疫 循环，离开旧场地时清旱兆与脆弱（中毒保留），
## 再施加新场地的切换层数（竭水 3 / 死草 2 / 大疫 3）。换场回合不再叠加每回合的 1 层。
## 蜚的场地状态：把旧场地状态移除、写入新场地状态（供 HUD 显示与后续结算）。
func _sync_fei_field_status() -> void:
	var field_ids := ["fei_field_drought", "fei_field_deadgrass", "fei_field_plague"]
	for enemy in enemy_states:
		if enemy == null or enemy.behavior == null:
			continue
		if enemy.behavior.get_enemy_id() != "fei":
			continue
		for field_id in field_ids:
			enemy.status_bag.remove(field_id, 1 << 20)
		if fei_field > 0:
			enemy.status_bag.add(STATUS_CATALOG.find(field_ids[clampi(fei_field - 1, 0, 2)]), 1)
		break


func _shift_fei_field() -> void:
	var previous := fei_field
	fei_field = fei_field % 3 + 1
	fei_just_shifted = true
	_sync_fei_visual_field()
	_sync_fei_field_status()
	if previous == 1:
		player_drought = 0
	elif previous == 2:
		player_fragile = 0
	var switch_layers := _fei_switch_layers(fei_field)
	_log("蜚的独眼切换绝境：%s（施加 %d 层）。" % [
		FEI_FIELD_NAMES[fei_field], switch_layers])
	_apply_fei_field_layers(fei_field, switch_layers)
	player_status_changed.emit()
	enemy_states_changed.emit()


## 把蜚的绝境场地编号同步给行为对象，供美术取「场地一 / 二 / 三」的立绘与场景。
## 只影响取图，不动 `fei_field` 的数值结算。
func _sync_fei_visual_field() -> void:
	for enemy in enemy_states:
		if enemy.behavior.get_enemy_id() == FEI_ENEMY_ID \
				and enemy.behavior.has_method("set_visual_field"):
			enemy.behavior.set_visual_field(fei_field)
			return


## 蜚的绝境场地每个敌人回合开始时施加 1 层（换场当回合跳过）。
func _tick_fei_field() -> void:
	if fei_field <= 0:
		return
	if fei_just_shifted:
		fei_just_shifted = false
		return
	_apply_fei_field_layers(fei_field, 1)
	_log("%s 使玩家获得 1 层%s（当前 %d 层）。" % [
		FEI_FIELD_NAMES[fei_field], _fei_field_status_name(fei_field),
		_fei_field_status_layers(fei_field)])


## 蜚倒下后：场地与场地状态一并清除。
func _clear_fei_field_if_no_source() -> void:
	for other in enemy_states:
		if other.is_alive() and other.behavior.get_enemy_id() == FEI_ENEMY_ID:
			return
	if fei_field <= 0:
		return
	fei_field = 0
	fei_just_shifted = false
	_sync_fei_visual_field()
	_sync_fei_field_status()
	player_drought = 0
	player_fragile = 0
	_log("蜚倒下，绝境场地消散。")
	player_status_changed.emit()
	enemy_states_changed.emit()


func _fei_switch_layers(field: int) -> int:
	match field:
		1:
			return 3
		2:
			return 2
		3:
			return 3
	return 0


func _fei_field_status_name(field: int) -> String:
	match field:
		1:
			return "旱兆"
		2:
			return "脆弱"
		3:
			return "中毒"
	return ""


func _fei_field_status_layers(field: int) -> int:
	match field:
		1:
			return player_drought
		2:
			return player_fragile
		3:
			return player_poison
	return 0


func _apply_fei_field_layers(field: int, layers: int) -> void:
	if layers <= 0:
		return
	match field:
		1:
			player_drought += layers
		2:
			player_fragile += layers
		3:
			player_poison += layers


## 敌人在场上的状态查询（按敌人 id 找第一个，找不到返回 null）。
func find_enemy_state(enemy_id: String) -> BattleEnemyState:
	for enemy in enemy_states:
		if enemy.behavior.get_enemy_id() == enemy_id:
			return enemy
	return null


## 鼓 / 钦䲹「帝乃戮之」：两者都存活且各自低于自身生命上限的 30%（鼓 < 33、钦䲹 < 27）
## 时，每次伤害结算后立即判定，满足条件当场战斗胜利。
func _check_digu_victory() -> bool:
	if not _encounter_active or _combat_result != CombatResult.NONE:
		return false
	var gu := find_enemy_state(GU_ENEMY_ID)
	var qinpei := find_enemy_state(QINPEI_ENEMY_ID)
	if gu == null or qinpei == null:
		return false
	if not (gu.is_alive() and qinpei.is_alive()):
		return false
	if gu.health * 100 >= gu.current_max_health() * 30:
		return false
	if qinpei.health * 100 >= qinpei.current_max_health() * 30:
		return false
	_log("帝乃戮之：鼓与钦䲹皆已衰弱，战斗胜利。")
	_finish_combat(CombatResult.VICTORY)
	return true


## 敌人倒下后的结算：鼓 / 钦䲹 留下战场减益，诸怀的器官清空后解除本体「无实体」。
func _on_enemy_defeated(enemy: BattleEnemyState) -> void:
	var enemy_id := enemy.behavior.get_enemy_id()
	if enemy_id == GU_ENEMY_ID:
		_set_player_status("dahan", 3)
		_log("鼓倒下，战场陷入「大旱」：回合结束给玩家 3 层灼烧。")
	elif enemy_id == QINPEI_ENEMY_ID:
		_set_player_status("dabing", 1)
		_log("钦䲹倒下，战场陷入「大兵」：回合结束给玩家 1 层脆弱。")
	elif ZHUHUAI_ORGAN_IDS.has(enemy_id):
		_check_zhuhuai_organs_cleared()


## 诸怀的三个器官全部归零：本体移除「无实体」，眩晕一回合（该回合不行动、意图游标不推进）。
func _check_zhuhuai_organs_cleared() -> void:
	for organ_id in ZHUHUAI_ORGAN_IDS:
		var organ := find_enemy_state(organ_id)
		if organ != null and organ.is_alive():
			return
	var body := find_enemy_state(ZHUHUAI_ENEMY_ID)
	if body == null or not body.is_alive() or body.intangible <= 0:
		return
	body.intangible = 0
	body.behavior.apply_stun_intent()
	enemy_states_changed.emit()
	_log("诸怀的三个器官全部清空，「无实体」解除，本回合眩晕。")


## 对全体存活敌人造成固定伤害。
func _damage_all_enemies(amount: int) -> void:
	for index in enemy_states.size():
		if enemy_states[index].is_alive():
			_damage_enemy(index, amount, false, 1, 1, true)
			if phase == Phase.FINISHED:
				return


## 对全体存活敌人造成「各自最大生命值 X%」的伤害；可额外附带等量固定增伤（蓄势）。
func _damage_all_enemies_percent(percent: int, flat_bonus: int = 0) -> void:
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if not enemy.is_alive():
			continue
		var amount := floori(float(enemy.current_max_health()) * float(percent) / 100.0)
		amount += maxi(flat_bonus, 0)
		if amount <= 0:
			continue
		_damage_enemy(index, amount, false, 1, 1, true)
		if phase == Phase.FINISHED:
			return


## 对全体存活敌人均摊一个总伤害；余数依次给靠前的存活敌人，保证总和准确。
func _damage_all_enemies_split_total(total: int) -> void:
	if total <= 0:
		return
	var alive: Array[int] = []
	for index in enemy_states.size():
		if enemy_states[index] != null and enemy_states[index].is_alive():
			alive.append(index)
	if alive.is_empty():
		return
	var base := total / alive.size()
	var remainder := total % alive.size()
	for order in alive.size():
		var amount := base + (1 if order < remainder else 0)
		if amount <= 0:
			continue
		var index := alive[order]
		_damage_enemy(index, amount, false, 1, 1, true)
		if phase == Phase.FINISHED:
			return


## 直接扣生命，**无视护盾**（巽·罡风）。
func _damage_enemy_direct(index: int, amount: int, hit_index: int = 1,
		hit_total: int = 1) -> void:
	var direct_target := enemy_state(index)
	var direct_before := direct_target.health if direct_target != null else 0
	var enemy := enemy_state(index)
	if enemy == null or not enemy.is_alive() or amount <= 0:
		return
	var before_health := enemy.health
	enemy.health = maxi(enemy.health - amount, 0)
	var lost := before_health - enemy.health
	if lost > 0:
		# 直伤（无视护盾）同样计入本回合实际掉血，供乾·阴「潜龙」回响。
		damage_dealt_this_round += lost
		_note_jingshi_damage_dealt(lost)
		enemy_hit_visual.emit(index, amount, 0, lost, hit_index, hit_total)
	enemy_states_changed.emit()
	_log("%s 直接失去 %d 点生命（生命 %d/%d）。" % [
		enemy.behavior.get_display_name(), amount, enemy.health,
		enemy.current_max_health()])
	# 进度按实际损失的生命算（生命不够扣时 amount 会大于真实损失）。
	_gain_progress(before_health - enemy.health)
	_check_combat_end()
	if enemy.is_alive():
		_note_enemy_changed(index)


## 「数值降低」要落在谁身上：有指定目标就只给它，没有（无目标卡）就给全体存活敌人。
func _effect_target_indices() -> Array[int]:
	var targets: Array[int] = []
	if not _effect_force_all and _is_live_enemy(_active_target_index):
		targets.append(_active_target_index)
		return targets
	for index in enemy_states.size():
		if enemy_states[index].is_alive():
			targets.append(index)
	return targets


## 给敌人施加「数值降低」：它造成的伤害与获得的护盾各 -X%。
func _apply_enemy_stat_reduction(percent: int, turns: int, decay_percent: int = 0,
		extra_rounds: int = 0) -> void:
	if percent <= 0:
		return
	for index in _effect_target_indices():
		var enemy := enemy_states[index]
		enemy.stat_reduction_percent = mini(enemy.stat_reduction_percent + percent, 100)
		enemy.stat_reduction_turns = maxi(enemy.stat_reduction_turns, turns)
		if decay_percent > 0:
			# 玄渊：回合结束时获得 5 层陷寂，X=turns+额外回合
			enemy.xuanyuan = maxi(enemy.xuanyuan, maxi(turns, 1) + extra_rounds)
		_log("%s 数值降低 %d%%（当前 %d%%），持续 %d 回合。" % [
			enemy.behavior.get_display_name(), percent,
			enemy.stat_reduction_percent, enemy.stat_reduction_turns])
	enemy_states_changed.emit()


## 闭阙：该敌人造成的伤害 -X%。
func _apply_enemy_damage_reduction(percent: int, turns: int) -> void:
	if percent <= 0:
		return
	for index in _effect_target_indices():
		var enemy := enemy_states[index]
		enemy.damage_reduction_percent = mini(enemy.damage_reduction_percent + percent, 100)
		enemy.damage_reduction_turns = maxi(enemy.damage_reduction_turns, turns)
		_log("%s 造成的伤害 -%d%%（当前 -%d%%），持续 %d 回合。" % [
			enemy.behavior.get_display_name(), percent,
			enemy.damage_reduction_percent, enemy.damage_reduction_turns])
	enemy_states_changed.emit()


## 雷鸣：该敌人接下来获得的护盾 -X%。
func _apply_enemy_shield_reduction(percent: int, turns: int) -> void:
	if percent <= 0:
		return
	for index in _effect_target_indices():
		var enemy := enemy_states[index]
		enemy.shield_reduction_percent = mini(enemy.shield_reduction_percent + percent, 100)
		enemy.shield_reduction_turns = maxi(enemy.shield_reduction_turns, turns)
		_log("%s 获得的护盾 -%d%%，持续 %d 回合。" % [
			enemy.behavior.get_display_name(), percent, enemy.shield_reduction_turns])
	enemy_states_changed.emit()


## 艮·闭阙：按注入的阴点数眩晕目标，阈值按敌人分级（小怪 1 / 精英 3 / BOSS 4）。
func _stun_by_tier(points: int) -> void:
	var targets := _effect_target_indices()
	if targets.is_empty():
		return
	var index := targets[0]
	var enemy := enemy_states[index]
	var required := match_enemy_tier_threshold(enemy.definition.tier)
	if points < required:
		_log("闭阙：%d 点不足以眩晕 %s（需要 %d 点）。" % [
			points, enemy.behavior.get_display_name(), required])
		return
	enemy.behavior.apply_stun_intent()
	enemy_states_changed.emit()
	_log("闭阙：%s 被眩晕 1 回合。" % enemy.behavior.get_display_name())


## 不同分级需要的眩晕点数：小怪 1、精英 3、BOSS 4。
func match_enemy_tier_threshold(tier: EnemyCombatDefinition.Tier) -> int:
	match tier:
		EnemyCombatDefinition.Tier.ELITE:
			return 3
		EnemyCombatDefinition.Tier.BOSS:
			return 4
		_:
			return 1


## 兑·幻泽「夺取」：**减少的百分比 × 敌人的基础伤害 = 夺取到的力量（向下取整）**（决策 #119）。
## 敌人的基础伤害取它**当前意图那招**的 `damage_per_hit`；同时给目标挂上同数值的「数值降低」。
func _steal_stat(percent: int) -> void:
	var targets := _effect_target_indices()
	if targets.is_empty():
		_log("夺取属性：没有可夺取的目标。")
		return
	var index := targets[0]
	var enemy := enemy_states[index]
	var action := enemy.definition.action_for(enemy.behavior.get_intent())
	var base_damage := action.damage_per_hit if action != null else 0
	var stolen := floori(float(percent) * float(base_damage) / 100.0)
	player_temporary_strength += stolen
	enemy.stat_reduction_percent = mini(enemy.stat_reduction_percent + percent, 100)
	enemy.stat_reduction_turns = maxi(enemy.stat_reduction_turns, 1)
	_log("夺取 %s 的 %d%%：基础伤害 %d → 获得 %d 点力量（当前 %d）。" % [
		enemy.behavior.get_display_name(), percent, base_damage, stolen, player_strength])
	player_status_changed.emit()
	enemy_states_changed.emit()


## 惊雷启蛰：敌人状态 / 生命变化时，对它造成其最大生命值 X% 的伤害。
func _note_enemy_changed(_index: int) -> void:
	pass


## 决策 C6 之后，敌方护盾的到期改在 `_enemy_turn_start()`（持有者自己的回合边界）处理，
## 这里不再保留按行动配置（`ShieldExpiry`）到期的入口。


func _is_live_enemy(index: int) -> bool:
	var enemy := enemy_state(index)
	return enemy != null and enemy.is_alive()


func _check_combat_end() -> bool:
	if not _encounter_active or _combat_result != CombatResult.NONE:
		return _combat_result != CombatResult.NONE
	if pollution_max > 0 and pollution >= pollution_max:
		# 教程关：先给拦截器一次机会（复活），它说「救回来了」就不结束战斗。
		if _try_intercept_defeat():
			return false
		_finish_combat(CombatResult.DEFEAT)
		return true
	for enemy in enemy_states:
		if enemy.is_in_combat():
			return false
	_finish_combat(CombatResult.VICTORY)
	return true


## 教程复活：把玩家从「污染满」状态拉回来——**敌人血量与状态一律不动**。
## 清空污染（`pollution_after` 可留一点）、清掉全部玩家负面状态、重置本回合的出牌计数，
## 让玩家能立刻接着打。由 `InGame` 在拦截器里调用（见 `defeat_interceptor`）。
func revive_player(pollution_after: int = 0) -> void:
	if _combat_result != CombatResult.NONE:
		return
	pollution = clampi(pollution_after, 0, maxi(pollution_max - 1, 0))
	for status_id in COMBAT_RULES.negative_player_status_ids:
		player_status_bag.set_value(status_id, 0)
	player_bleed = 0
	player_weak_turns = 0
	player_labor = 0
	player_poison = 0
	player_tangle = 0
	player_drought = 0
	player_fragile = 0
	player_burn = 0
	player_fear = false
	player_feared_last_turn = false
	cards_played_this_turn = 0
	player_energy_depletion = _cards_per_turn()
	_log("教程复活：污染清零（%d/%d），异常状态已解除，战斗继续。" % [pollution, pollution_max])
	pollution_changed.emit()
	player_status_changed.emit()
	hand_changed.emit()


## 有死亡拦截器时调用它；返回 ``true`` = 玩家已被复活、别结束战斗。
func _try_intercept_defeat() -> bool:
	if not defeat_interceptor.is_valid():
		return false
	return bool(defeat_interceptor.call())


func _finish_combat(result: CombatResult) -> void:
	if _combat_result != CombatResult.NONE:
		return
	_combat_result = result
	_aimed_card = null
	_extracted_points = 0
	_extracted_temporary_points = 0
	_extracted_energy_temporary_flags.clear()
	_extracted_energy_kinds.clear()
	energy = maxi(energy - temporary_energy, 0)
	temporary_energy = 0
	player_shield = 0
	player_damage_reduction_percent = 0
	player_attribute_buff_percent = 0
	player_strength = 0
	player_agility = 0
	earth_metal_turns = 0
	metal_water_turns = 0
	retained_shield = 0
	clone_health = 0
	clone_max_health = 0
	clone_efficiency_percent = 0
	thunder_count_turns = 0
	yellow_robe_turns = 0
	water_mirror_turns = 0
	shenming_layers = 0
	hidden_dragon_guard_percent = 0
	pending_energy = 0
	# 进度每场战斗从 0 开始，不跨战斗保留。
	progress = 0
	piles.end_battle()
	phase = Phase.FINISHED
	phase_changed.emit(phase)
	hand_changed.emit()
	enemy_states_changed.emit()
	player_status_changed.emit()
	var victory := result == CombatResult.VICTORY
	_log("战斗结束：%s。" % ("胜利" if victory else "失败"))
	combat_ended.emit(victory)


## 释放目标的名字（战斗日志）。
func _target_label(target: Node) -> String:
	if target == null:
		return "目标"
	return "「%s」" % target.name


## 能量的叫法随角色（云岚 = 「炁」，见 [`14_roles.md`]）；没配时用中性说法。
func _energy_name() -> String:
	if role != null and not role.energy_name.is_empty():
		return role.energy_name
	return "能量"


func _expire_temporary_energy() -> void:
	if temporary_energy <= 0:
		return
	var expired_energy := temporary_energy
	energy = maxi(energy - expired_energy, 0)
	temporary_energy = 0
	_log("玩家回合结束：%d 点临时%s消失。" % [expired_energy, _energy_name()])


func _log(message: String) -> void:
	print("[战斗] " + message)
	logged.emit(message)
