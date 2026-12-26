extends Resource
class_name CardEffectDefinition

## 卡牌的一条**效果**（`CardDefinition.effects` 数组的一项）。
##
## 效果是**数据**，不是脚本：一张卡可以挂多条，按数组顺序结算。
## **效果只能在某个回合阶段生效**（见 [`01_core_loop.md`]「效果挂点原则」）——
## 卡牌效果固定在**出牌阶段**即时结算（[`01_core_loop.md`] 的「出牌即时生效」）。
##
## 新增效果种类时：先确认它挂在哪个阶段，再往 `Kind` **末尾追加**成员，并在
## `Battle._apply_effect()` 里实现。**枚举值以整数存进 `.tres`，插在中间会静默改坏已有卡牌。**

enum Kind {
	## 对目标造成伤害。`amount` = 基础伤害。
	DAMAGE,
	APPLY_BLEED,
	GAIN_ENERGY,
	GAIN_NEXT_TURN_ENERGY,
	REDUCE_POLLUTION,
	GAIN_PLAYER_SHIELD,
	APPLY_DAMAGE_REDUCTION,
	## 已废弃（决策 #154）：保留数值占位避免整表重编号，不再实现、不再使用。
	REMOVE_PLAYER_WEAK,
	GAIN_TEMPORARY_ENERGY,
	APPLY_PLAYER_ATTRIBUTE_BUFF,
	REMOVE_RANDOM_PLAYER_NEGATIVE_STATUS,
	# ---- 以下为无极卡牌（决策 #114）新增的效果种类，只能追加在末尾 ----
	DAMAGE_ALL_ENEMIES,
	DAMAGE_PERCENT_MAX_HEALTH_ALL,
	DAMAGE_DIRECT,
	GAIN_STRENGTH,
	GAIN_AGILITY,
	GAIN_RETAINED_SHIELD,
	GAIN_SHIELD_PERCENT_MAX_HEALTH,
	HEAL_PERCENT_LOST,
	RECORD_STORED_BLOOD,
	HEAL_STORED_BLOOD,
	APPLY_ENEMY_STAT_REDUCTION,
	APPLY_ENEMY_DAMAGE_REDUCTION,
	APPLY_ENEMY_SHIELD_REDUCTION,
	APPLY_BURN_ALL,
	DETONATE_BURN,
	APPLY_TIMED_DAMAGE_REDUCTION,
	STUN_BY_TIER,
	EXTRA_CAST_NEXT,
	SUMMON_CLONE,
	ECHO_DAMAGE_AT_ROUND_END,
	TRIGGER_ON_ENEMY_CHANGE,
	REMOVE_NEGATIVE_AND_HEAL,
	STEAL_STAT,
	ENABLE_REFLECT,
	## 震·阴阳：给所有敌人挂「惊雷启蛰」X%（不可叠加），并给自己 2 层计数。
	APPLY_THUNDER_DORMANCY,
	## 对**自己**造成伤害：正数扣污染、负数回复（夹在 0..上限）。
	DAMAGE_SELF,
	## 通用状态接口：按 `status_id` 加 / 减层。
	APPLY_STATUS,
	## 对**目标敌人**施加状态（`status_id`，层数/回合走 amount/duration_turns）。
	APPLY_ENEMY_STATUS,
	## 按最大污染值百分比回复。
	REDUCE_POLLUTION_PERCENT_MAX,
	## 现世本我：抽 2 后由玩家选择弃 1 张。
	XIANSHI_DRAW_CHOOSE,
	## 法相真身：本回合后续卡牌效果 +amount%。
	BUFF_NEXT_EFFECTS,
	DRAW_CARDS,
	SKIP_ENEMY_TURN,
	CONDITIONAL_DAMAGE,
	DAMAGE_BY_STATUS_LAYERS,
	MODIFY_CARDS_PER_TURN,
	DAMAGE_ALL_IF_HP_HIGH,
	## 抛硬币：正面给 status_id 的第一个状态，反面给第二个（用 | 分隔）。
	COIN_STATUS,
	## 抛硬币：正面伤害 amount，反面获得护盾 amount2 并清除 1 个负面。
	COIN_DAMAGE_OR_SHIELD,
	## 目标带任意负面时额外伤害（amount 基础 + amount2 额外）。
	DAMAGE_IF_TARGET_NEGATIVE,
	## 总电量低于 20 时获得 amount，否则 amount2。
	GAIN_ENERGY_IF_LOW,
	## 罗刹焚世炎：按释放瞬间生命快照逐敌计算伤害与灼烧。
	RAKSHA_BURN,
	## 九转轮回身：9 回合防御累积。
	NINE_LIVES_DEFENSE,
	## 按本张牌上一次实际伤害的百分比叠状态（最低 1 层）。
	APPLY_STATUS_BY_LAST_DAMAGE,
	## 按目标已有状态层数的百分比叠状态（最低 1 层）。
	APPLY_STATUS_BY_TARGET_STATUS,
	## 按当前生命值百分比获得跨回合保留护盾。
	GAIN_SHIELD_PERCENT_CURRENT_HEALTH,
	## 回复最大污染值百分比对应的污染值。
	## 净世无量劫：对全体存活敌人追加 `max(当前梵音层数, amount)` 层梵音。
	AMPLIFY_ENEMY_FANIN,
	## 阴阳倒转：反转所有已提取能量的阴 / 阳类型，不消耗提取点。
	SWAP_EXTRACTED_ENERGY,
	## 云流绝炁：按各存活敌人的最大生命值百分比施加状态，层数向下取整且至少 1。
	APPLY_ENEMY_STATUS_PERCENT_MAX_HEALTH_ALL,
	## 断网重连·全服掉线：把 `amount`（低电时 `amount2`）总伤害均摊给全体存活敌人。
	DAMAGE_ALL_ENEMIES_SPLIT_TOTAL,
	## 给目标追加状态层数，总值封顶在 `amount2`；回合数走 `duration_turns`。
	APPLY_ENEMY_STATUS_CAPPED,
}


## 这条效果施加到**谁**身上：`false` = 只给这张卡瞄准的敌人（无目标卡则给全体），
## `true` = 无条件给全体存活敌人（例如「削减所有敌人」）。
@export var apply_to_all: bool = false

## 能量接口的**发放类型**（决策 #154）：常驻 / 临时 / 下回合。
enum EnergyMode { NORMAL, TEMPORARY, NEXT_TURN }
## 能量接口的**目标池**：主能量 / 第二种能量 / 两者。
enum EnergyPool { PRIMARY, SECONDARY, BOTH }
## 伤害接口的**取值来源**（决策 #154）：固定值 / 按已损生命% / 按存血%。
enum DamageSource { FLAT, PERCENT_LOST_HP, PERCENT_STORED_BLOOD }
@export var damage_source: DamageSource = DamageSource.FLAT
@export var energy_mode: EnergyMode = EnergyMode.NORMAL
@export var energy_pool: EnergyPool = EnergyPool.PRIMARY

## 通用**状态接口**的状态 id（`APPLY_STATUS` 用），层数走 `amount`（负数 = 移除）。
@export var status_id: String = ""


## 这条效果在**哪一路注入**下才结算（决策 #112 / #114）。
##
## 阴阳卡一张牌有三套效果：只注入阳走「阳」、只注入阴走「阴」、两种都注入走「阴阳」。
## 一点能量都没注入时，按玩家当前的阴阳状态走「阳」或「阴」。
enum Mode {
	## 任何情况都结算（云岚的卡、以及不区分阴阳的效果都用它）。
	ANY,
	## 只在「阳」这一路结算。
	YANG,
	## 只在「阴」这一路结算。
	YIN,
	## 只在「阴、阳都注入」时结算（门槛见 `docs/setting/cards.md` 的通用约定）。
	BOTH,
}


## 效果种类。
@export var kind: Kind = Kind.DAMAGE

## 这条效果所属的**阴阳路**（见 `Mode`）。默认 `ANY`，云岚的卡不用改。
@export var mode: Mode = Mode.ANY

## 效果的主要数值。
@export var amount: int = 0

## 每注入 1 点能量的线性加成，或配合 `inject_threshold` 表示每达到一个注入门槛增加的数量。
@export var inject_bonus: int = 0

## 分段加成的注入门槛；0 表示不使用分段计算。
@export var inject_threshold: int = 0

## `DAMAGE` 的基础命中次数。
@export var hit_count: int = 1

## `DAMAGE` 每注入 1 点能量额外增加的命中次数。
@export var inject_hits_per_point: int = 0

## 这条效果施加的**持续回合数**；0 表示沿用该状态的默认到期点。
## 目前用于敌人的「数值降低」、敌人的减伤，以及玩家的「伤害减免」。
@export var duration_turns: int = 0

## **第二条数值**：给需要两个参数的效果用（残影的复制效能、玄渊陷寂的每回合流失）。
## 不用的效果留 0。
@export var amount2: int = 0

## `amount2` 每注入 1 点能量的线性加成。
@export var inject_bonus2: int = 0

## **第三条数值**：给需要三个参数的效果用（目前是 `CONDITIONAL_DAMAGE` 的破盾量）。
## 不用的效果留 0。
@export var amount3: int = 0
