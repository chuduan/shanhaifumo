extends Resource
class_name CardDefinition

## 一张卡牌的静态定义与出牌效果。
##
## 卡牌资源放 `data/cards/<card_id>.tres`；牌堆只管理卡牌所在牌堆，
## 效果数据由 `CardEffectDefinition` 提供并在 `Battle` 出牌阶段结算。

## 卡牌标识，同时用作引用键与资源文件名；蛇形小写（见 08_naming.md）。
@export var card_id: String = ""

## 归属角色标识，用于编辑卡组时筛选角色卡池。
@export var role_id: String = ""

## 卡面显示名。
@export var display_name: String = ""

## 卡面文字（效果说明）。**无极的卡用它作为「阴阳同时注入」或未标注时的默认描述**；
## 云岚的卡只有这一条。
@export var description: String = ""

## **简化描述**：卡组编辑里卡面只显示这一条（决策 #138），鼠标悬停时右侧弹出特殊名词介绍框。
## 留空时回落到 `description`。
## 三选一：从哪个牌堆取牌（draw / discard）。
@export var choice_pile: String = "draw"
## 三选一：选中的牌直接打出（true）还是丢弃（false）。
@export var choice_play: bool = false
## 三选一：选中的牌**加入手牌**（true，与 `choice_play` 互斥；用于「抽 3 选 1 入手」）。
## 未选中的牌一律放回原牌堆，不再凭空消失（决策 #257）。
@export var choice_to_hand: bool = false
@export var description_short: String = ""

## 无极的卡：**只注入阳**时的卡面描述（决策 #137）。
@export var description_yang: String = ""

## 无极的卡：**只注入阴**时的卡面描述（决策 #137）。
@export var description_yin: String = ""

## 无极的卡：**阴、阳同时注入**时的卡面描述（决策 #137）。
@export var description_both: String = ""

## **效果列表**（见 [`CardEffectDefinition`]）。按数组顺序结算，固定在出牌阶段即时生效。
##
## 效果是**数据**，所以加一张新卡通常只需要配一条 `.tres`，不用写脚本。
## 费用体系尚未实现，所以这里没有 cost 字段。
@export var effects: Array[CardEffectDefinition]


## 这张卡**要不要选目标**（决定出牌后是否进入瞄准）。
##
## 有目标的卡打出后变成准星跟随鼠标，要吸附到合法目标上才能真正释放
## （见 [`05_ui_hud.md`](05_ui_hud.md) 的「手牌与瞄准」）。没有目标的卡点一下就直接结算。
enum Target {
	## 不需要目标：点了就结算。
	NONE,
	## 目标是**敌人**（右侧敌群里的任意一个）。
	ENEMY,
}

## 需要选什么目标。默认不需要。
@export var target: Target = Target.NONE

## **阴阳标记**（**无极专属**，决策 #112）：决定这张卡用哪张卡面。
##
## 它不是全局的「属性系统」——只有无极的卡会用；云岚的卡与无极的被动牌都是 `NONE`。
## 卡面状态名见 `frame_state()`。
enum Polarity {
	## 没有阴阳标记：用 `neutral` 卡面（云岚没有这个状态，会回落到 `default`）。
	NONE,
	## 阴：用 `yin` 卡面。
	YIN,
	## 阳：用 `yang` 卡面。
	YANG,
}

## **五行标记**（**无极专属**，决策 #112）：卡面上那枚透明大字用。
## **不写进 `description`**，也不参与任何数值结算（相生判定见「道合五行」）。
enum Element {
	NONE,
	METAL,
	WOOD,
	WATER,
	FIRE,
	EARTH,
}

## 这张卡的阴阳标记。默认没有。
@export var polarity: Polarity = Polarity.NONE

## 这张卡的五行标记。默认没有。
@export var element: Element = Element.NONE

## 被动卡在卡组中单独保存，不进入战斗牌堆。
@export var is_passive: bool = false

## 路线标识（一念的 `god` / `demon`）；普通卡留空。路线被动卡用它和秘技的 `route_id` 匹配。
@export var route_id: String = ""

## 角色专属结算入口；留空的普通卡仍只执行 `effects`。
@export var role_action_id: String = ""
@export var role_action_values: PackedInt32Array = PackedInt32Array()

## 一念基础卡的神魔进化数据；其他角色留空。
@export var divine_evolution: Resource
@export var demon_evolution: Resource
## 多形态卡按结算形态选取的卡牌特效名；留空时回落到 display_name。
@export var fx_name_yang: String = ""
@export var fx_name_yin: String = ""
@export var fx_name_both: String = ""


func fx_name_for_mode(mode: String) -> String:
	match mode:
		"yang":
			if not fx_name_yang.is_empty():
				return fx_name_yang
		"yin":
			if not fx_name_yin.is_empty():
				return fx_name_yin
		"both":
			if not fx_name_both.is_empty():
				return fx_name_both
	return display_name


## 用于调试与测试的说明文字：字段还没填全时算占位卡。
func is_placeholder() -> bool:
	return card_id.is_empty() and role_id.is_empty() and display_name.is_empty() \
		and description.is_empty() \
		and effects.is_empty() and not is_passive


## **多形态卡**的每形态准心（决策 #154）：只有该形态需要指定敌人时才显示准心。
## 云岚等单形态卡不填这三项，仍看 `target`。
@export var target_yang: Target = Target.NONE
@export var target_yin: Target = Target.NONE
@export var target_both: Target = Target.NONE

## 这张卡是否需要玩家选一个目标。
func needs_target() -> bool:
	return target != Target.NONE


## 按**当前形态**判断是否需要目标：多形态卡看 per-mode 字段，单形态卡回落到 `target`。
func needs_target_for_mode(mode: String) -> bool:
	match mode:
		"yang":
			if target_yang != Target.NONE:
				return true
			return target_yang == Target.NONE and target_yin == Target.NONE \
				and target_both == Target.NONE and needs_target()
		"yin":
			if target_yin != Target.NONE:
				return true
			return target_yin == Target.NONE and target_yang == Target.NONE \
				and target_both == Target.NONE and needs_target()
		"both":
			if target_both != Target.NONE:
				return true
			return target_both == Target.NONE and target_yang == Target.NONE \
				and target_yin == Target.NONE and needs_target()
		_:
			return needs_target()


## 按**当前显示的那一路**取卡面描述（决策 #137）：`"yang"` / `"yin"` / `"both"` / `"default"`。
## 缺哪一路就回落到 `description`。
func description_for_mode(mode: String) -> String:
	match mode:
		"yang":
			return description_yang if not description_yang.is_empty() else description
		"yin":
			return description_yin if not description_yin.is_empty() else description
		"both":
			return description_both if not description_both.is_empty() else description
		_:
			return description


## 这张卡的**卡面状态**：对应 `assets/textures/cards/<role_id>_cardframe_<状态>.png`。
## 云岚与无极的被动牌没有阴阳标记，都返回 `neutral`（云岚只有 `default`，由角色查表时回落）。
## 这是卡牌的**固有阴阳**，用于没有战斗当前状态时的静态卡面（卡组编辑 / 山海录）。
func frame_state() -> String:
	match polarity:
		Polarity.YIN:
			return "yin"
		Polarity.YANG:
			return "yang"
		_:
			return "neutral"


## 按战斗里**当前显示的那一路**取卡框状态（决策 #287）：阴 / 阳 / 同时注入阴阳分别对应
## 阴 / 阳 / 太极（`neutral`）卡框；没有当前路（`default`、云岚或被动牌）时回落卡牌固有阴阳。
## 它只做显示映射，不改 `polarity`、注入结果或战斗状态。
func frame_state_for_mode(mode: String) -> String:
	match mode:
		"yin":
			return "yin"
		"yang":
			return "yang"
		"both":
			return "neutral"
		_:
			return frame_state()


## 卡面上那枚五行大字的文字；没有五行标记时返回空串（不画）。
func element_label() -> String:
	match element:
		Element.METAL:
			return "金"
		Element.WOOD:
			return "木"
		Element.WATER:
			return "水"
		Element.FIRE:
			return "火"
		Element.EARTH:
			return "土"
		_:
			return ""
