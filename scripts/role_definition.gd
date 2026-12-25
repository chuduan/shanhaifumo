extends Resource
class_name RoleDefinition

## 一名玩家可玩角色的定义。
##
## **角色专属内容全部留空**：海报、剪影、秘技图案与三段文案都还没有制作，
## 这里只定义字段，等角色做好后往 data/role_select_settings.tres 里填即可，不需要改脚本。


## 角色标识，同时用作节点名与后续配置的引用键。用蛇形小写（见 08_naming.md）。
@export var role_id: String = ""

## 角色名（模板描述面板里的「名字」）。
@export var display_name: String = ""

## 污染值**上限**的显示文案（描述面板顶部一行里的数字）。
## 用字符串是为了允许留空；口径见 03_rules.md——污染值满即失败，所以这个数字就是上限。
@export var pollution_max_text: String = ""

## 污染值上限，用于战斗失败判定；占位角色为 0。
@export var pollution_max: int = 0

## **抽牌数**：抽牌阶段会一直抽牌，直到手牌数量等于这个数（见 01_core_loop.md）。
## 这是**角色属性**，不是全局值；0 表示尚未设置（占位角色都是 0）。
@export var draw_count: int = 0

## **能量的叫法**（云岚 = 「炁」）。留空表示该角色的能量还没有定（见 14_roles.md、03_rules.md）。
@export var energy_name: String = ""

## 该角色是否使用能量。false = 无能量池（一念以觉醒值表现）：不能提取、开局不给能量，
## HUD 的能量圆钮只作觉醒与形态显示。
@export var uses_energy: bool = true

## 能量**进度**的叫法（云岚 = 「进度」）。留空表示还没有定。
@export var progress_name: String = ""

## **开局能量点数**：战斗开始时拥有几点（云岚 = 3）。0 表示尚未设置。
@export var starting_energy: int = 0
## 常规能量上限；0 = 不限制（超出丢弃，决策 #154）。
@export var energy_max: int = 0

## **每回合回复的能量**：每个玩家回合的**回合开始阶段**回复几点（云岚 = 1；
## 挂点见 01_core_loop.md）。0 表示尚未设置。
@export var energy_per_turn: int = 0

## **每 1 点伤害获得的进度**：造成伤害或受到伤害都算（云岚 = 1）。0 表示尚未设置。
@export var progress_per_damage: int = 0

## **多少点进度换 1 点能量**（云岚 = 10）。0 表示尚未设置。
## 角色同时有两种能量时，每攒够一次同样给**两种各 1 点**（决策 #103）。
@export var progress_per_energy: int = 0

## **第二种能量**的叫法（无极 = 「阳」）。留空表示该角色**只有一种能量**（云岚 = 只有炁）。
## 两种能量**分开计数**：各自开局给各自的点数、各自每回合回复，提取时也只动自己那一池，
## 注入卡牌时按提取的来源分别记账（见 [`04_combat.md`]）。
@export var secondary_energy_name: String = ""
## 第二种能量的**开局点数**。
@export var secondary_starting_energy: int = 0
## 第二种能量上限；0 = 不限制。
@export var secondary_energy_max: int = 0
## 第二种能量**每回合回复**的点数。
@export var secondary_energy_per_turn: int = 0
## 第二种能量的图标（战斗场景第二个能量圆圈里显示它）；留空时回落配置里的占位圆圈。
@export var secondary_energy_texture: Texture2D

## **卡组里必须携带的非被动卡种数**；0 表示沿用 `DeckEditorSettings.target_active_card_count`
## （全局默认 10）。被动卡张数仍是全局的 `required_passive_count`（1 张）。
@export var required_active_card_count: int = 0

## **出牌数**：每个玩家回合最多打出的非被动卡张数；0 表示不限制（不会获得「能量枯竭」状态）。
## 它同时是「能量枯竭」状态每回合开始时恢复到的层数（见 [`02_entities.md`] 的状态约定），
## 打满之后手牌变灰不可出，但「回合结束」仍然可以点。
@export var max_cards_per_turn: int = 0

## 简介（模板描述面板里的「简介」）。
@export var intro_text: String = ""
## 角色诗句（选人界面一行）。
@export var tagline_text: String = ""
## 角色简介段落（选人界面多行）。
@export var description_text: String = ""

## 能力（模板描述面板里的「能力:」）。
@export var ability_text: String = ""

## 角色海报，选中该角色时作为整屏背景。留空时用 RoleSelectSettings.poster_fallback_texture 兜底。
@export var poster_texture: Texture2D

## 角色剪影，显示在下方三个方框里。留空时方框内为空。
@export var silhouette_texture: Texture2D

## 该角色可选择的秘技列表。
@export var ultimates: Array[UltimateDefinition] = []

## 能量的图标（战斗场景手牌区左下角那个圆圈里显示它，见 [`05_ui_hud.md`] 的「战斗场景约定」）。
## 留空时按钮回落到配置里的占位圆圈。
@export var energy_texture: Texture2D

## 角色在**局内界面**的形象（屏幕左侧那一个，见 05_ui_hud.md）。
## 留空时局内角色区域为空；局内目前仍先用配置里的暂定贴图（见 InGameSettings.character_texture）。
@export var ingame_texture: Texture2D

## 觉醒值达到多少才进入路线形态（`god` / `demon`）；0 = 不按觉醒门控。
## 只影响局内立绘、能量图标与神魔标签，不改变觉醒数值或路线规则。
@export var form_awakening_percent: int = 0
## 形态 id → **局内立绘**；缺省回落到 `ingame_texture`。
## 键使用 `default` / `god` / `demon`（当前只有一念配置了非 default 形态）。
@export var ingame_form_textures: Dictionary[String, Texture2D] = {}
## 形态 id → **能量主图标**；缺省回落到 `energy_texture`。
@export var energy_form_textures: Dictionary[String, Texture2D] = {}
## 形态 id → **环绕能量主图标的卫星图标**；只有非 default 形态才需要。
@export var energy_orbit_form_textures: Dictionary[String, Texture2D] = {}
## 每帧围绕能量主图标均匀排布的卫星图标数量；0 = 不显示轨道。
@export var energy_orbit_count: int = 0

## 角色的**卡面**（见 05_ui_hud.md 的「卡面约定」）：**卡面状态 → 贴图**。
##
## 固有状态由卡的 `CardDefinition.frame_state()` 给出（`yin` / `yang` / `neutral`）；
## 战斗内当前路另由 `InGame` 用 `frame_state_for_mode()` 映射后再查表（决策 #287）；
## 角色形态（如一念觉醒 50% 后的 `god` / `demon`）也作为状态键，由 `InGame` 在战斗内
## 优先按当前形态取框（决策 #291），局外仍用 `default`；`default` 是这个角色所有卡都能回落的那一套。贴图放
## `assets/textures/cards/<role_id>_cardframe_<状态>.png`，尺寸必须等于 `CardSettings.card_size`。
## 空字典时由卡面回落到兜底卡面 `CardSettings.default_frame_texture`。
@export var card_frame_textures: Dictionary[String, Texture2D] = {}

## **跳过弃牌阶段**（决策 #116）：为真时点「回合结束」直接进入敌人回合，
## 不停在弃牌选择界面（无极用；云岚为假，保留不变量 1 的回合末弃牌）。
@export var skip_discard_phase: bool = false

## 这个角色的**卡组**（战斗开始时全部进抽牌堆，见 [`09_cards.md`] 规则 2）。
## 放 `data/decks/<role_id>.tres`（[`DeckDefinition`]）。留空 = 这个角色还没有卡组。
@export var deck: DeckDefinition


## 用于调试与测试的说明文字：当前还没有角色内容，所以允许全空。
func is_placeholder() -> bool:
	return display_name.is_empty() and pollution_max_text.is_empty() \
		and pollution_max == 0 \
		and draw_count == 0 \
		and energy_name.is_empty() and progress_name.is_empty() \
		and starting_energy == 0 and energy_per_turn == 0 \
		and progress_per_damage == 0 and progress_per_energy == 0 \
		and secondary_energy_name.is_empty() and secondary_starting_energy == 0 \
		and secondary_energy_per_turn == 0 and secondary_energy_texture == null \
		and required_active_card_count == 0 and max_cards_per_turn == 0 \
		and intro_text.is_empty() and ability_text.is_empty() \
		and poster_texture == null and silhouette_texture == null \
		and ultimates.is_empty() \
		and energy_texture == null \
		and deck == null \
		and ingame_texture == null and card_frame_textures.is_empty() \
		and form_awakening_percent == 0 and ingame_form_textures.is_empty() \
		and energy_form_textures.is_empty() and energy_orbit_form_textures.is_empty() \
		and energy_orbit_count == 0 \
		and not skip_discard_phase


## 取某个**卡面状态**用的贴图：没有该状态就回落 `default`，再没有就返回 null
## （由 `CardView` 回落到兜底卡面 `CardSettings.default_frame_texture`）。
func card_frame_texture_for(state: String) -> Texture2D:
	if card_frame_textures.has(state):
		return card_frame_textures[state]
	if card_frame_textures.has("default"):
		return card_frame_textures["default"]
	return null


## 是否有任何三态外观配置；InGame 用它避免让其它角色走形态分支。
func has_form_visuals() -> bool:
	return not ingame_form_textures.is_empty() or not energy_form_textures.is_empty() \
		or not energy_orbit_form_textures.is_empty() or energy_orbit_count > 0


## 某个形态的局内立绘；没有该形态时回落到普通 `ingame_texture`。
func ingame_texture_for_form(form_id: String) -> Texture2D:
	if ingame_form_textures.has(form_id):
		return ingame_form_textures[form_id]
	return ingame_texture


## 某个形态的能量主图标；没有该形态时回落到普通 `energy_texture`。
func energy_texture_for_form(form_id: String) -> Texture2D:
	if energy_form_textures.has(form_id):
		return energy_form_textures[form_id]
	return energy_texture


## 某个形态的能量2（轨道卫星图）；没有就返回 null，不回落到普通能量图标。
func energy_orbit_texture_for_form(form_id: String) -> Texture2D:
	if energy_orbit_form_textures.has(form_id):
		return energy_orbit_form_textures[form_id]
	return null


## 按稳定 ID 查找角色拥有的秘技。
func ultimate_for(ultimate_id: String) -> UltimateDefinition:
	for ultimate in ultimates:
		if ultimate != null and ultimate.ultimate_id == ultimate_id:
			return ultimate
	return null

## 这个角色的**非被动卡固定**为卡池里的全部非被动卡（决策 #140）：
## 卡组编辑里它们默认选中、不可取消，玩家只能选被动卡。无极 = true。
@export var fixed_active_cards: bool = false

## 两种能量的**分色贴图**：[0] = 第一种（阴），[1] = 第二种（阳）。
## 设了它以后，已提取的能量图标会分别用对应的那条鱼（决策 #140）。
@export var energy_kind_textures: Array[Texture2D] = []

## 拼成**一条完整阴阳鱼的两半**：[0] = 阴（原图右半）、[1] = 阳（原图左半）。
## 只用于把两个能量按钮并排拼回整鱼（`in_game` 的阴 / 阳按钮布局）；
## 空数组表示这个角色不做拼图，已提取图标仍走 `energy_kind_textures`。
@export var energy_pair_halves: Array[Texture2D] = []

## 角色专属卡池；留空时由 `DeckEditorSettings.cards` 按 role_id 筛选。
@export var card_pool: Array[CardDefinition] = []

## 战前固定卡组方案；网瘾少年从中选择一套，其他角色留空。
@export var deck_options: Array[DeckDefinition] = []

