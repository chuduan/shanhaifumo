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

- **决策内容：**把山挥（`shanhui`）接入运行时，并配置泑泽水渊（山经关卡 3）阶段 3「山挥」的精英遭遇。为此补一块通用引擎能力：战场「风压」——`Battle.wind_pressure`（0 微风 / 1 劲风 / 2 狂风），劲风使玩家攻击伤害 -20%、获得护盾 +20%，狂风使玩家攻击伤害 -35%、获得护盾 +35%（`CombatRules.wind_pressure_attack_penalty_percent` / `wind_pressure_shield_bonus_percent`，修正四舍五入）；档位只由山挥的意图切换（行动字段 `EnemyCombatAction.wind_pressure_to`），玩家无法通过伤害降档；山挥全部死亡后清除。另补 `EnemyCombatAction.self_strength_gain`（扬风蓄势 +2 层力量）。风压作为敌方专属特殊状态显示在山挥头像旁（图标 `StateIcon_wind_pressure`，1/2/3 对应三档）。
- **理由：**用户 m02113 给出山挥设计并说明「被动：见则天下大风，以风压改变战场规则」；m02122 明确「风压应该是敌方的专属机制，是一种特殊状态有图标和悬浮说明」「风压的状态应该只跟怪物的意图有关」（据此删去最初设想的「玩家造成伤害降档」机制）；m02126「可以，添加之后直接接入对局level3-3: 山挥;」。
- **影响：**新增 `enemies/shanhui.gd`、`data/enemies/shanhui.tres`；改 `scripts/battle.gd`（`wind_pressure`、伤害/护盾修正、档位切换、山挥死亡清除）、`scripts/combat_rules.gd`（两个风压百分比数组）、`scripts/enemy_combat_action.gd`（`wind_pressure_to` / `self_strength_gain`）、`scripts/in_game.gd`（山挥状态栏显示风压）、`data/in_game_settings.tres`（`StateIcon_wind_pressure`，状态图标 33 个）、`data/map_settings.tres`（关卡 3 阶段 3）、`tests/enemy_combat_smoke.gd`、`tests/combat_indicators_smoke.gd`；`docs/setting/enemies.md` 与 `docs/setting/states.md` 追加山挥与风压条目；`03_rules.md`（山挥 6 行 + 风压通用规则）、`10_enemy.md`、`02_entities.md`、`12_levels.md` 同步。19 项冒烟测试全过。未提交、未推送。

## 决策 #2 — 2026-11-10

- **决策内容：**按 `docs/setting/levels.md` 重排山经关卡并把阶段 1–3 全部接入战斗。关卡改为 **6 关、编号 1–6**（青丘密林 / 龙隐竹林 / 枯山荒谷 / 风岩石林 / 泑泽水渊 / 钟山极境），删除旧的关卡 0「龙隐竹林」占位按钮，按钮 id 统一为 `Level{1..6}Button`、`level_number` 与编号一致。阵容：2-1 猲狙×2 / 2-2 猲狙+䖺䗤 / 2-3 朱獳；3-1 三足鳖×2 / 3-2 三足鳖+飞鱼 / 3-3 犀渠；4-1 当扈×2 / 4-2 当扈+凫徯 / 4-3 狰；5-1 耳鼠×2 / 5-2 耳鼠+孟槐 / 5-3 山挥；6-1 天犬×2 / 6-2 天犬+玄蛇 / 6-3 相繇。为支撑这些敌人，补通用引擎能力：**中毒**（玩家回合开始按污染值扣血、层数 -1）、**缠绞**（玩家回合结算按污染值扣血、不衰减）、**旱兆**（降污统一走 `Battle._reduce_pollution()`，旱兆先抵消）、**恐惧**（伤害牌被拦下，回合结束消失）、**斗志**（敌人回合开始转力量）、**九首**（不承担生命、按阈值扣头、决定「九首齐出」段数与「九首暴怒」伤害）、召唤者 `summon_owner`、意图改写 `adjust_intent(intent, state, allies)` / `override_intent()`、敌人被动钩子（`on_player_turn_start` / `on_player_damaged` / `on_enemy_turn_start` / `on_enemy_action_start` / `damage_bonus` / `hit_count_bonus` / `starting_*` / `status_marks`）。中毒与缠绞都按污染值结算且**不触发**「玩家实际受伤」类被动；玩家对敌人施加中毒/缠绞的一侧暂不实现。
- **理由：**用户 m03567 原话「按照levels.md文档开始接入，从level2龙隐竹林开始到level6的钟山极境，level1的青丘密林已经好了不需要接入，每个level只接入阶段1-3」；m03902 与 m03984 分别要求接入龙隐竹林三怪与关卡 3–6 的阶段 1–3；中毒/缠绞按污染值结算是用户 m03311、m03374 拍板（「以后涉及玩家掉血的都按污染值算」），并要求**不写进 Bible 的全局口径**、每次遇到先询问；m04008「可以，继续补齐98决策和Bible 各表」。
- **影响：**新增 `enemies/{xieju,tiaorong,zhuru,sanzubie,fuxi,zheng,tianquan,bingquan,xuanshe,xiangyao}.gd` 与 `data/enemies/{...}.tres`；改 `scripts/battle.gd`（新状态字段与结算、恐惧拦截、`_reduce_pollution()`、`_notify_player_damaged()`、`_accumulate_enemy_heads()`、召唤 owner）、`scripts/enemy_behavior.gd`（新钩子与 `adjust_intent` 第三参数）、`scripts/battle_enemy_state.gd`（`morale` / `heads` / `head_damage` / `summon_owner`）、`scripts/enemy_combat_definition.gd`（`passive_thresholds` / `passive_player_poison`）、`scripts/enemy_combat_action.gd`（中毒/缠绞/旱兆/恐惧/清负面/斗志字段）、`scripts/in_game.gd`（敌人与玩家状态图标）、`data/in_game_settings.tres`（状态图标 33→39）、`data/map_settings.tres`（整份重写，`load_steps=47`）、`tests/enemy_combat_smoke.gd`（九只新怪的战斗流程断言）、`tests/map_screen_smoke.gd`、`tests/encounter_integration_smoke.gd`、`tests/combat_indicators_smoke.gd`（图标数 39）；`03_rules.md`（十只怪的数值行 + 中毒/缠绞/恐惧/斗志/九首/旱兆通用行）、`10_enemy.md`（九只怪的敌人小节 + 钩子表 + 上场范围）、`02_entities.md`（状态表与实现现状）、`12_levels.md`（六关新表与编号）、`_index.md` 同步。19 项冒烟测试全过。钟山极境的分卷（暂填中山经）与坐标（暂放 `(1560,700)`）仍待用户确认。

## 合并记录

每次把本文件并进 `99_decisions.md` 之后，在下面追加一行，便于追溯哪批条目是从哪个分支来的。

| 日期 | 分支 | 合并了哪些条目 | 分支原编号 → 合并后编号 |
|---|---|---|---|
| 2026-10-20 | `enemy-design-v1` | 决策 #1–#3（猾褢 / 长右 / 蛊雕） | #1 → #56、#2 → #57、#3 → #58 |
| 2026-10-21 | `docs/enemy-combat-designs` | 决策 #1–#2（猾褢 / 长右战斗设计） | #1 → #68、#2 → #69 |
| 2026-11-03 | `feature/gudiao-combat-progression` | 决策 #1–#3（蛊雕设计、蛊雕接入运行时、胜利后自动启动下一战） | #1 → #87、#2 → #88、#3 → #89 |
| 2026-11-03 | `feature/lushu-event-popup` | 决策 #4–#5（鹿蜀奇遇设计与弹窗流程；#1–#3 是已合并的蛊雕条目，跳过） | #4 → #98、#5 → #99 |
| 2026-11-10 | `feature/kushan-enemies` | 决策 #1–#5（当扈/橐蜚、耳鼠/孟槐、犨/飞鱼/犀渠 的接入与被动实现） | #1 → #143、#2 → #144、#3 → #145、#4 → #146、#5 → #147 |
| 2026-11-09 | `feature/fengyan-enemies` | 决策 #1–#4（当扈/橐蜚、耳鼠、孟槐、风岩石林小怪相关规则） | #1 → #131、#2 → #132、#3 → #133、#4 → #134 |
| 2026-11-08 | `feature/2026-11-08-updates` | 决策 #1–#5（鹿蜀力量持续、朱獳与恐惧、犨、飞鱼、犀渠） | #1 → #124、#2 → #125、#3 → #126、#4 → #127、#5 → #128 |

## 待确认

- 暂无。（原「编号撞车」与「清空时机」两个问题已由 2026-10-20 的规则确定，见上方规则 2 与规则 4。）