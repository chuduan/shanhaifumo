# 分支决策日志

**给分支用的决策日志。** 在分支上做的改动，决策记录写在这里；合并回 `main` 时由 main 分支的操作者把它并进 [`99_decisions.md`](99_decisions.md)。

## 规则

### 1. 分工（两条）

1. **在分支上操作的，只改本文件**——不要动 [`99_decisions.md`](99_decisions.md)，否则合并时两边的决策日志会互相覆盖。
2. **`main` 分支的操作者负责把本文件的内容合并进 [`99_decisions.md`](99_decisions.md)**：合并后在 `99_decisions.md` 里保留完整记录，并把本文件已合并的条目清空（只留标题、本节的规则、以及下方的「合并记录」）。

### 2. 编号

- **清空之后从 `#1` 重新开始**；**没清空就接着当前最新编号往后排**（例如本文件里已有 `#1`–`#3`，再写就是 `#4`）。
- 分支编号**与 99 无关**，不要去看 99 的最大号——否则每个分支都要先算一遍，而且算出来的号必然和别的分支撞。
- **合并时由 main 操作者改成 99 的下一个连续编号**，并把「分支原编号」记进下方的「合并记录」表，便于追溯。

### 3. main 分支操作者的标识

- 标识是仓库根的 **`.main_operator`** 文件（**不上传**，已在 `.gitignore` 里）。**它的存在就代表当前工作区属于 main 分支操作者**，不需要每次再问。
- **有该文件** → 决策写 `99_decisions.md`；本文件有未合并条目时，先按规则 4 询问。
- **没有该文件** → 决策写本文件，**不动 99**。
- 换人 / 换机器 / 不再是 main 操作者时，**删掉那个文件**即可，下次会重新询问；不要把判断结果写进任何上传的文件。

### 4. 清空时机

- 本文件**有未合并条目**时，main 操作者**在开始操作前询问"是否现在清空（= 合并进 99）"**，不要自己清、也不要默默忽略。
- **不在分支上清空**：分支只负责往里写，清空属于合并动作，只有 main 操作者做。

## 记录格式

与 [`99_decisions.md`](99_decisions.md) **完全一致**，否则合并时对不上：

```markdown
## 决策 #N — YYYY-MM-DD

- **决策内容：**一句话说清做了什么。
- **理由：**为什么需要做这个决定（引用需求原文时照抄，不要转述）。
- **影响：**改了哪些文件 / 模块；文档改了哪几节；怎么验证的。
```

- **尚未决定的事项**不要写成决策，放在对应模块的「待定 / 待确认」小节，或本文件下方的「待确认」。

## 决策 #1 — 2026-11-10

- **决策内容：**耳鼠（`ershu`）与孟槐（`menghuai`）的栖地由风岩石林更正为泑泽水渊（山经关卡 3，北山经）；`docs/setting/enemies.md` 与 `docs/bible/10_enemy.md` 的小节标题改为「泑泽水渊·小怪」，数值与行为不变。
- **理由：**用户指出这两只小怪属于泑泽水渊，不是风岩石林。此前决策 #133、#134（已并入 99）按风岩石林记录，属栖地标注错误；本次只修正文档口径，不回改已合并的历史条目。
- **影响：**改 `docs/setting/enemies.md` 两处小节标题、`docs/bible/10_enemy.md` 两处小节标题；`03_rules.md` 的数值行不含栖地，无需改动。`docs/setting/levels.md` 的关卡阵容仍按用户当前编辑保留，待确认后再调。

## 决策 #2 — 2026-11-10

- **决策内容：**把当扈（`danghu`）与橐蜚（`tuofei`）接入运行时，并配置风岩石林（山经关卡 2）阶段 1「当扈 + 当扈」、阶段 2「当扈 + 橐蜚」的遭遇。眴目（当扈「振髯眩目」）按用户要求改为**能量枯竭口径**：施加后玩家下回合的 `player_energy_depletion` 变为 1（只能打出 1 张牌），不再使用独立的 `player_action_limit` 字段；状态语义（下回合最多 1 次行动、不可叠加或延长、受影响回合结束时移除）不变。橐蜚「冬见夏蛰」在行为脚本里推进见 / 蛰周期，蛰伏作为独立意图 `dormancy`（不推进意图循环）。
- **理由：**用户 m00982「现在实现当扈和橐蜚的对局接入，好了给我审核一下」；随后 m01298「改成能量枯竭口径」。
- **影响：**新增 `enemies/{danghu,tuofei}.gd`、`data/enemies/{danghu,tuofei}.tres`；改 `scripts/battle.gd`（`player_action_limit_pending`、回合开始折算能量枯竭）、`scripts/enemy_combat_action.gd`（`self_heal`、`player_action_limit`）、`data/map_settings.tres`（关卡 2 两条遭遇）、`tests/enemy_combat_smoke.gd`；`03_rules.md`、`10_enemy.md`、`02_entities.md`、`12_levels.md` 同步为「已实现」与本关阵容。19 项冒烟测试全过。提交 `82791fd`。

## 决策 #3 — 2026-11-10

- **决策内容：**把耳鼠（`ershu`）与孟槐（`menghuai`）接入运行时，并配置泑泽水渊（山经关卡 3）阶段 1「耳鼠 + 耳鼠」、阶段 2「耳鼠 + 孟槐」的遭遇。为此补两块通用引擎能力：① 敌人召唤 `Battle.summon_enemy(enemy_id, limit)`——同名存活数达上限（耳鼠为 4，含本体）时失败并跳过，召唤物当回合不行动、从下一个敌人行动阶段开始行动，并从自己的「尾飞掠」重新开始循环；② 敌人荆棘 `BattleEnemyState.thorns` + `EnemyCombatAction.self_thorns`——只在玩家主动攻击命中时反伤，按 `CombatRules.enemy_thorns_damage_per_layer` 结算、先扣玩家护盾，于敌人回合开始时统一清除。
- **理由：**用户 m01418「先配置泑泽水渊 level3-1: 耳鼠+耳鼠; level3-2: 耳鼠+孟槐;把这两个怪接入对局」。
- **影响：**新增 `enemies/{ershu,menghuai}.gd`、`data/enemies/{ershu,menghuai}.tres`；改 `scripts/battle.gd`（召唤、荆棘反伤、`_enemy_act()` 先快照行动列表）、`scripts/battle_enemy_state.gd`（`thorns`）、`scripts/enemy_combat_action.gd`（`self_thorns` / `summon_enemy_id` / `summon_limit`）、`scripts/combat_rules.gd`（`enemy_thorns_damage_per_layer`）、`scripts/in_game.gd`（召唤后重建敌人节点、敌人荆棘图标）、`data/map_settings.tres`（关卡 3 两条遭遇）、`tests/enemy_combat_smoke.gd`；`03_rules.md`、`10_enemy.md`、`02_entities.md`、`12_levels.md` 同步。19 项冒烟测试全过。

## 决策 #4 — 2026-11-10

- **决策内容：**把犀渠（`xiqu`）接入运行时，并配置枯山荒谷（山经关卡 4）阶段 3「犀渠」的精英遭遇。为此补一块通用引擎能力：敌人「覆甲」——`BattleEnemyState.armor`（层数）与 `armor_shield`（上次覆甲给出、到期要清的护盾量），`EnemyCombatAction.armor_gain` / `armor_cost`，`EnemyBehavior.starting_armor()` / `adjust_intent()` / `override_intent()` 钩子；每个敌人回合结束时先清到期护盾，若覆甲大于 0 则按层数获得护盾后减 1 层；`犀甲崩` 消耗 1 层，`覆甲重整` 恢复 1 层；覆甲为 0 时在玩家回合开始把 `armor_break` 替换为 `armor_regroup`。护盾统一走 `_enemy_shield_after_modifiers()`（数值降低、护盾降低修正）。
- **理由：**用户 m01869「实现level4-3: 犀渠;接入」，并按 `docs/setting/levels.md` 的关卡 4 阵容落地。
- **影响：**新增 `enemies/xiqu.gd`、`data/enemies/xiqu.tres`；改 `scripts/battle.gd`（覆甲结算、意图替换、护盾修正助手）、`scripts/battle_enemy_state.gd`（`armor` / `armor_shield`）、`scripts/enemy_combat_action.gd`（`armor_gain` / `armor_cost`）、`scripts/enemy_behavior.gd`（三个钩子）、`scripts/in_game.gd`（覆甲图标）、`data/in_game_settings.tres`（`StateIcon_armor`，状态图标 32 个）、`data/map_settings.tres`（关卡 4 阶段 3）、`tests/enemy_combat_smoke.gd`、`tests/combat_indicators_smoke.gd`；`03_rules.md`（犀渠 6 行 + 覆甲通用规则）、`10_enemy.md`、`12_levels.md` 同步为「已实现」。19 项冒烟测试全过。

## 决策 #5 — 2026-11-10

- **决策内容：**（补记；实现时间早于决策 #4，编号按补记顺序排在后面）把犨（`chou`）与飞鱼（`feiyu`）接入运行时，并配置枯山荒谷（山经关卡 4）阶段 1「犨 + 犨」、阶段 2「犨 + 飞鱼」的遭遇。为此补两块通用引擎能力：① 敌人常驻力量——`BattleEnemyState.strength` 计入 `_enemy_damage_per_hit()`（仅对 `damage_per_hit > 0` 的意图生效），配合 `EnemyBehavior.on_enemy_damaged(health_loss)` 在敌人实际掉血时返回力量层数；② 敌人被动钩子——`EnemyCombatDefinition.passive_value` / `passive_threshold` 两个数值字段，以及 `on_player_card_played()`、`attack_bonus()`、`on_player_turn_end()`、`on_enemy_action_resolved()` 四个行为钩子，犨（累计 10 点伤害换 2 层力量）与飞鱼（每打出一张主动卡 +3 攻击）各自在脚本里解释这两个数值。
- **理由：**用户 m01658「现在来实现枯山荒谷 level4-1: 犨+犨; level4-2: 犨+飞鱼;实现这两个怪的接入对局」。
- **影响：**新增 `enemies/{chou,feiyu}.gd`、`data/enemies/{chou,feiyu}.tres`；改 `scripts/battle.gd`（力量计入攻击、受伤/出牌/回合结束/行动结算四处钩子调用、`on_combat_start(definition)` 传参）、`scripts/battle_enemy_state.gd`（`strength`）、`scripts/enemy_behavior.gd`（`combat_definition` 与五个钩子）、`scripts/enemy_combat_definition.gd`（`passive_value` / `passive_threshold`）、`scripts/in_game.gd`（敌人力量图标）、`data/map_settings.tres`（关卡 4 阶段 1–2）、`tests/enemy_combat_smoke.gd`；`03_rules.md`、`10_enemy.md`、`12_levels.md` 同步为「已实现」。19 项冒烟测试全过。

## 合并记录

每次把本文件并进 `99_decisions.md` 之后，在下面追加一行，便于追溯哪批条目是从哪个分支来的。

| 日期 | 分支 | 合并了哪些条目 | 分支原编号 → 合并后编号 |
|---|---|---|---|
| 2026-10-20 | `enemy-design-v1` | 决策 #1–#3（猾褢 / 长右 / 蛊雕） | #1 → #56、#2 → #57、#3 → #58 |
| 2026-10-21 | `docs/enemy-combat-designs` | 决策 #1–#2（猾褢 / 长右战斗设计） | #1 → #68、#2 → #69 |
| 2026-11-03 | `feature/gudiao-combat-progression` | 决策 #1–#3（蛊雕设计、蛊雕接入运行时、胜利后自动启动下一战） | #1 → #87、#2 → #88、#3 → #89 |
| 2026-11-03 | `feature/lushu-event-popup` | 决策 #4–#5（鹿蜀奇遇设计与弹窗流程；#1–#3 是已合并的蛊雕条目，跳过） | #4 → #98、#5 → #99 |
| 2026-11-09 | `feature/fengyan-enemies` | 决策 #1–#4（当扈/橐蜚、耳鼠、孟槐、风岩石林小怪相关规则） | #1 → #131、#2 → #132、#3 → #133、#4 → #134 |
| 2026-11-08 | `feature/2026-11-08-updates` | 决策 #1–#5（鹿蜀力量持续、朱獳与恐惧、犨、飞鱼、犀渠） | #1 → #124、#2 → #125、#3 → #126、#4 → #127、#5 → #128 |

## 待确认

- 暂无。（原「编号撞车」与「清空时机」两个问题已由 2026-10-20 的规则确定，见上方规则 2 与规则 4。）