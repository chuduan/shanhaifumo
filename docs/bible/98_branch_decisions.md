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

## 决策 #1 — 2026-11-03

- **决策内容：**完成蛊雕战斗数值与行动设计，并将流血规则扩展为可作用于玩家与敌人。
- **理由：**明确蛊雕全部技能、流血触发与结算时点、血食条件行动及玩家流血规则，消除现有设计中的待定项和状态适用对象冲突。
- **影响：**更新 `docs/bible/01_core_loop.md`、`02_entities.md`、`03_rules.md`、`04_combat.md`、`10_enemy.md`、`_index.md`，以及 `docs/setting/enemies.md`、`states.md` 和 `docs/Priority_Backlog.md`；确认蛊雕生命值 50、泣音 16 点并条件施加 2 层流血、雕袭 3 段每段 8 点并固定施加 2 层流血、血食阈值 3/伤害 24/每层回复 4 点且最多恢复至 50、盘旋不攻击并清除 1 层负面状态。玩家流血在玩家回合结算阶段按当前层数 × 2 增加污染并减少 1 层；静炁凝神设计上可清除玩家流血。仅更新文档，运行时数值资源与配置未改；`git diff --check` 通过。

## 决策 #2 — 2026-11-03

- **决策内容：**将蛊雕完整战斗机制、玩家流血状态与山经关卡号 `1` 阶段 `3` 接入运行时。
- **理由：**按已确认的蛊雕设计实现全部战斗数据与状态结算，并使已更新的 `level1-3: 蛊雕` 可从关卡流程实际进入。
- **影响：**更新 `scripts/battle.gd`、`scripts/enemy_behavior.gd`、`scripts/enemy_combat_action.gd`、`scripts/in_game.gd`、`enemies/gudiao.gd`、相关 `data/` 资源与战斗 / UI / 遭遇测试；同步 `01_core_loop.md`、`02_entities.md`、`03_rules.md`、`04_combat.md`、`08_naming.md`、`10_enemy.md`、`12_levels.md`、`13_outer_flow.md`、`_index.md`、`docs/Priority_Backlog.md` 与 `docs/handoff.md`。玩家与敌人流血倍率由 `CombatRules` 配置。验证：`enemy_combat_smoke.gd`、`combat_indicators_smoke.gd`、`battle_smoke.gd`、`encounter_integration_smoke.gd`、`enemy_library_smoke.gd`、`enemy_health_bar_smoke.gd`、`in_game_smoke.gd` 通过；`git diff --check` 通过。

## 决策 #3 — 2026-11-03

- **决策内容：**已配置的下一战在当前战斗胜利后自动启动；蛊雕仍是山经关卡号 `1` 阶段 `3`，其胜利后阶段 `4` 未配置时留在局内提示。
- **理由：**用户确认阶段 `2` 胜利后应自动进入阶段 `3` 的蛊雕；同时保留五阶段关卡约定，不把未配置的阶段推定为完成。
- **影响：**更新 `scripts/in_game.gd` 与 `tests/encounter_integration_smoke.gd`，并同步 `04_combat.md`、`13_outer_flow.md`。验证：`encounter_integration_smoke.gd` 与 `enemy_combat_smoke.gd` 通过。

## 决策 #4 — 2026-11-03

- **决策内容：**确定山经关卡号 `1` 阶段 `4` 的鹿蜀奇遇流程、两条选择分支及全部效果数值。
- **理由：**用户审查并通过鹿蜀事件设计；阶段 `4` 是固定五阶段关卡中的非战斗奇遇，需明确选择、状态结算与进入阶段 `5` 的流程。
- **影响：**新增 `docs/setting/events/lushu.md`，更新 `docs/setting/levels.md`、`docs/setting/states.md`、`docs/bible/02_entities.md`、`03_rules.md`、`07_file_layout.md`、`12_levels.md`、`13_outer_flow.md`、`_index.md` 与 `docs/Priority_Backlog.md`。仅同步设计文档，运行时实现及 `data/` 配置尚未修改；后续奇遇文档统一放在 `docs/setting/events/`。

## 决策 #5 — 2026-11-03

- **决策内容：**为非战斗奇遇建立可复用的分支、效果、结果三步弹窗，并将鹿蜀阶段 `4` 的界面流程接入关卡推进。
- **理由：**用户确认奇遇应在局内弹出分支选择、效果选择与结果告知界面，每个步骤都保留独立插画资源位；本次只实现 UI，不将效果误报为已生效。
- **影响：**新增 `docs/bible/15_event_ui.md`、奇遇资源定义与弹窗场景；更新关卡配置、局内阶段推进、鹿蜀设定状态、`07_file_layout.md`、`08_naming.md`、`11_assets.md`、`12_levels.md`、`13_outer_flow.md`、`_index.md`、`05_ui_hud.md`、`05_ui_hud/index.md`、`docs/Priority_Backlog.md` 与 `docs/handoff.md`。鹿蜀阶段 `4` 弹窗已接入，效果未接入战斗；阶段 `5` 未配置时提示缺失并停留。`event_popup_smoke.gd` 与 `encounter_integration_smoke.gd` 通过。

## 合并记录

每次把本文件并进 `99_decisions.md` 之后，在下面追加一行，便于追溯哪批条目是从哪个分支来的。

| 日期 | 分支 | 合并了哪些条目 | 分支原编号 → 合并后编号 |
|---|---|---|---|
| 2026-10-20 | `enemy-design-v1` | 决策 #1–#3（猾褢 / 长右 / 蛊雕） | #1 → #56、#2 → #57、#3 → #58 |
| 2026-10-21 | `docs/enemy-combat-designs` | 决策 #1–#2（猾褢 / 长右战斗设计） | #1 → #68、#2 → #69 |

## 待确认

- 暂无。（原「编号撞车」与「清空时机」两个问题已由 2026-10-20 的规则确定，见上方规则 2 与规则 4。）