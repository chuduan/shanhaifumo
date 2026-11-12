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

## 决策 #1 — 2026-11-11

- **决策内容：**新增「无实体」状态（写入 [`../setting/states.md`](../setting/states.md) 末尾）：层数即**持续回合数**，持有者**回合结束时**减 1 层；处于无实体期间，**受到伤害的每一段都按 `1` 点结算**，多段攻击逐段变 `1`，仍走「先扣护盾」通道。同时把草稿里缺失的「中毒」条目补进 `states.md`（中毒的规则与运行时已由决策 #153 落地，草稿漏记，不是新规则）。
- **理由：**用户原文「处于无实体状态时，受到的任何伤害都变为 1 点（无论攻击多高、多少段，每段伤害都变为 1）」，并补充「无实体也有层数，层数只是持续多少回合，一回合结束层数减一」；中毒条目按用户给出的效果与简介补录，不改动其它已有条目。
- **影响：**[`../setting/states.md`](../setting/states.md)（追加「中毒」「无实体」两条）；[`02_entities.md`](02_entities.md)（「逐状态约定」新增无实体行、层数计量补「中毒 / 缠绞 / 无实体」、实现现状新增「无实体：未实现」、待定新增覆盖范围问题）。**未改代码与 `data/`**；无实体尚无图标、施加来源与运行时结算。验证：纯文档改动，按 [`../handoff.md`](../handoff.md) §5 不跑冒烟测试。

## 决策 #2 — 2026-11-12

- **决策内容：**接入青丘密林（关卡 `1`）阶段 `5` 的领主**九尾狐**，并为此在引擎里补三块通用能力：(1) **多阶段血条**——`EnemyCombatDefinition.stage_healths` 给每阶段独立生命上限，`BattleEnemyState.stage` / `current_max_health()` / `stage_count()` 按当前阶段取值；(2) **倒地与重生**——当前阶段血量归零走 `Battle._knock_down_enemy()`（本回合不行动、不可被选为目标、不可被施加任何状态、玩家只能进行非攻击行动），下个玩家回合开始由 `_revive_next_stage()` 满血进入下一阶段并清空护盾、力量与全部负面；胜利判定改用 `is_in_combat()`，倒地不算击败；(3) **阶段推进按阶段号而非 +1**——`_on_combat_ended()` 与 `finish_battle()` 从「下一阶段 = 当前 + 1」改为「下一个已配置遭遇的阶段号 > 当前阶段」，这样阶段 `3` 胜利 → 阶段 `4` 奇遇 → 阶段 `5` 领主能接上。
- **理由：**用户原话（m04374）「接入level1-5的九尾狐对局」；九尾狐设计（[`../setting/enemies.md`](../setting/enemies.md)）要求「三个阶段独立血条 `60` / `80` / `100`、阶段归零倒地一回合、下回合满血重生、切换时清空护盾与全部状态」。阶段号跳号推进是关卡表决定的：关卡 `1` 的遭遇是阶段 `1` / `2` / `3` / `5`，阶段 `4` 是鹿蜀奇遇，`+1` 的旧写法会在奇遇后判定「阶段 5 未配置」。
- **影响：**[`04_combat.md`](04_combat.md) 无改动；代码 [`../../scripts/battle.gd`](../../scripts/battle.gd)（`_knock_down_enemy()` / `_revive_next_stage()` / `_has_downed_enemy()` / `_downed_enemy_name()` / `_check_combat_end()` / `_damage_enemy()` / `_damage_all_enemies_percent()` / `_damage_enemy_direct()` / `_player_turn_start()` / `play_card()` + `begin_aim()` 的倒地拦截 / 阶段推进判定）、[`../../scripts/battle_enemy_state.gd`](../../scripts/battle_enemy_state.gd)（`stage` / `stage_healths` / `stage_down` / `is_in_combat()`）、[`../../scripts/enemy_combat_definition.gd`](../../scripts/enemy_combat_definition.gd)（`stage_healths`）、[`../../scripts/enemy_behavior.gd`](../../scripts/enemy_behavior.gd)（`on_stage_changed(stage)`）、[`../../scripts/in_game.gd`](../../scripts/in_game.gd)（倒地保留头像与血条、不可交互、状态栏显示「倒地」）；资源新增 `enemies/jiuweihu.gd`、`data/enemies/jiuweihu.tres`、`data/in_game_settings.tres` 的 `StateIcon_downed`（状态图标 47 → 48）；[`../../data/map_settings.tres`](../../data/map_settings.tres) 新增 `Encounter_mountain_1_stage_5`；测试 `tests/enemy_combat_smoke.gd`（九尾狐三阶段流程）、`tests/combat_indicators_smoke.gd`（48）、`tests/encounter_integration_smoke.gd`（奇遇后直接进阶段 5 领主）。**19 项冒烟测试全部 `test passed`**。

## 决策 #3 — 2026-11-12

- **决策内容：**接入关卡 `2`–`5` 阶段 `5` 的四组领主——龙隐竹林**蜚**、枯山荒谷**马腹**、风岩石林**鼓 + 钦䲹**、泑泽水渊**诸怀**（本体 + 四角 / 人目 / 彘耳三器官），并为此补六块通用能力：(1) **绝境场地**——`Battle.fei_field` 与 `_shift_fei_field()` / `_tick_fei_field()` / `_clear_fei_field_if_no_source()`，换场只施加切换层数、非换场回合补 1 层、蜚倒下清场；(2) **玩家灼烧与脆弱**——`player_burn` / `player_fragile`，灼烧在回合结束按污染值结算后 -1 层，脆弱让获得护盾减半并在回合结束 -1；(3) **敏捷**——`BattleEnemyState.agility`，每层使该敌人获得护盾 +2（先于百分比），上限 6，`_enemy_shield_after_modifiers()` 统一结算；(4) **战场减益与「帝乃戮之」**——鼓倒下施加「大旱」（每敌人回合开始 +3 灼烧）、钦䲹倒下施加「大兵」（+1 脆弱），两者都低于自身 30% 生命时每次伤害结算后立即胜利；(5) **无实体**——`BattleEnemyState.intangible`，`_damage_enemy()` 把每段伤害压到 1 点、敌人回合结束 -1 层；诸怀三器官清空后由 `_check_zhuhuai_organs_cleared()` 清零并眩晕本体一回合；(6) **意图钩子与器官节奏**——`starting_intangible()`、`hold_intent_when_stunned()`（眩晕时意图游标不推进）、`intent_suffix()`、`status_marks()` 的「化身预告」图标，以及人目 / 彘耳按回合交替行动的 `prepare_enemy_intent()` 覆写。
- **理由：**用户原话（m04751）「现在接入后面已经填上level5阶段的boss，接入对局」，并在确认范围时选择「四只全接（2-5 蜚 / 3-5 马腹 / 4-5 鼓+钦䲹 / 5-5 诸怀）」。四只领主的设计（[`../setting/enemies.md`](../setting/enemies.md) 的 305–363 行）需要的能力在现有引擎里都没有，只能按设计逐条补成通用能力，避免在敌人脚本里各写一套。
- **影响：**[`../../scripts/battle.gd`](../../scripts/battle.gd)（场地、灼烧 / 脆弱、敏捷、无实体、战场减益、帝乃戮之、器官判定）、[`../../scripts/battle_enemy_state.gd`](../../scripts/battle_enemy_state.gd)（`agility` / `intangible`）、[`../../scripts/enemy_combat_action.gd`](../../scripts/enemy_combat_action.gd)（`player_fragile_gain` / `player_burn_gain` / `self_agility_gain` / `ally_agility_gain` / `ally_strength_gain` / `field_shift`）、[`../../scripts/enemy_behavior.gd`](../../scripts/enemy_behavior.gd)（`starting_intangible()` / `intent_suffix()` / `hold_intent_when_stunned()`）、[`../../scripts/in_game.gd`](../../scripts/in_game.gd)（玩家脆弱与灼烧图标）；资源新增 `enemies/{fei,mafu,gu,qinpei,zhuhuai,zhuhuai_horn,zhuhuai_eye,zhuhuai_ear}.gd` 与对应 `data/enemies/*.tres`、`data/in_game_settings.tres` 的 `StateIcon_mafu_omen`（状态图标 48 → 49）；[`../../data/map_settings.tres`](../../data/map_settings.tres) 新增 `Encounter_mountain_2_stage_5` / `3_stage_5` / `4_stage_5` / `5_stage_5`；测试 `tests/enemy_combat_smoke.gd`（四组领主流程与四关遭遇数）、`tests/combat_indicators_smoke.gd`（49）。**19 项冒烟测试全部 `test passed`**。

## 合并记录

每次把本文件并进 `99_decisions.md` 之后，在下面追加一行，便于追溯哪批条目是从哪个分支来的。

| 日期 | 分支 | 合并了哪些条目 | 分支原编号 → 合并后编号 |
|---|---|---|---|
| 2026-10-20 | `enemy-design-v1` | 决策 #1–#3（猾褢 / 长右 / 蛊雕） | #1 → #56、#2 → #57、#3 → #58 |
| 2026-10-21 | `docs/enemy-combat-designs` | 决策 #1–#2（猾褢 / 长右战斗设计） | #1 → #68、#2 → #69 |
| 2026-11-03 | `feature/gudiao-combat-progression` | 决策 #1–#3（蛊雕设计、蛊雕接入运行时、胜利后自动启动下一战） | #1 → #87、#2 → #88、#3 → #89 |
| 2026-11-03 | `feature/lushu-event-popup` | 决策 #4–#5（鹿蜀奇遇设计与弹窗流程；#1–#3 是已合并的蛊雕条目，跳过） | #4 → #98、#5 → #99 |
| 2026-11-10 | `feature/levels-2-6` | 决策 #1–#2（山经 6 关重排、关卡 2–6 阶段 1–3 接入） | #1 → #152、#2 → #153 |
| 2026-11-10 | `feature/kushan-enemies` | 决策 #1–#5（当扈/橐蜚、耳鼠/孟槐、犨/飞鱼/犀渠 的接入与被动实现） | #1 → #143、#2 → #144、#3 → #145、#4 → #146、#5 → #147 |
| 2026-11-09 | `feature/fengyan-enemies` | 决策 #1–#4（当扈/橐蜚、耳鼠、孟槐、风岩石林小怪相关规则） | #1 → #131、#2 → #132、#3 → #133、#4 → #134 |
| 2026-11-08 | `feature/2026-11-08-updates` | 决策 #1–#5（鹿蜀力量持续、朱獳与恐惧、犨、飞鱼、犀渠） | #1 → #124、#2 → #125、#3 → #126、#4 → #127、#5 → #128 |

## 待确认

- 暂无。（原「编号撞车」与「清空时机」两个问题已由 2026-10-20 的规则确定，见上方规则 2 与规则 4。）