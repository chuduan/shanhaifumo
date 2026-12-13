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

## 决策 #1 — 2026-12-08

- **决策内容：** 小怪受击表现全部程序化实现（闪白 + 水平震动 + 后仰 + 压缩），只对小怪生效；受击停顿用「闪白峰值停留 40ms」的视觉停顿，**不改 `Engine.time_scale`**、不延迟伤害数字。
- **理由：** 需求原文要求「不新增美术资源、不改战斗逻辑、保持性能」；小怪数量多，程序化表现替代逐帧动画最省资源。时间缩放会牵连计时器、动画与输入，风险大于收益。
- **影响：** 新增 `scripts/enemy_hit_feedback.gd`、`assets/shaders/enemy_hit_flash.gdshader`、`tests/enemy_hit_feedback_smoke.gd`；`scripts/in_game.gd` 在 `_create_enemy_nodes()` 挂组件、`_spawn_combat_number()` 触发；参数进 `InGameSettings` 与 `data/in_game_settings.tres` 的「敌人受击表现」组；`EnemyBehavior` 新增三个可选覆盖字段（默认 `-1`）。文档改 `05_ui_hud/battle.md`、`11_assets.md`、`07_file_layout.md`。验证：`--import` 通过；`enemy_hit_feedback_smoke`、`in_game_smoke`、`enemy_health_bar_smoke`、`combat_indicators_smoke`、`enemy_art_smoke`、`enemy_combat_smoke`、`tutorial_flow_smoke`、`tutorial_smoke`、`encounter_integration_smoke`、`battle_smoke` 均输出 `test passed`。

## 决策 #2 — 2026-12-08

- **决策内容：** 「小怪 / 精英」用关卡阶段判定（`RunSession.current_stage_number() <= 2`），不在敌人资源上加标记。
- **理由：** 同一只怪可能出现在小怪位也可能出现在精英位，阵营属于关卡配置（`LevelEncounterDefinition`）而不是敌人本体；给敌人加字段会让同一份 `.tres` 在不同关卡里语义不一致。
- **影响：** 门控集中在 `InGame._hit_feedback_enabled()`；以后精英要开表现只改这一处判断，无需改任何敌人数据。

## 决策 #3 — 2026-12-13

- **决策内容：** 小怪受击新增「灵炁命中特效」第一阶段：统一的 `Battle.enemy_hit_visual` 信号 + 四档表现（普通 / 重击 / 连击 / 护盾吸收）+ `EffectsBack` / `EffectsFront` 两层特效节点 + 一敌一个 `EnemyHitFx` 控制器（最多同时 2 组）；正式素材已入库，后续只做替换不做管线重写。
- **理由：** 需求原文（《小怪受击特效实施决策确认》2026-12-13）要求「先修复统一命中信号与重复触发问题，再搭建粒子系统」「一次 `_damage_enemy()` 只触发一次视觉信号，不允许 block 和 damage 各触发一次」「不使用 60–80ms 时间去重窗口」。旧的数字队列触发方式（决策 #1）会让闪白/震动跟伤害数字的 0.12s 错峰走，多段攻击与护盾吸收会重复触发或延迟，因此把触发源上移到伤害结算本身；`hit_index` / `hit_total` 从多段循环里直接传，不靠计时猜连击。
- **影响：** `scripts/battle.gd`（新信号、`_damage_enemy` 增加 `hit_index` / `hit_total` / `card_hit` 参数、`_damage_enemy_direct` 与 `_damage_all_enemies*` 同步）；新增 `scripts/enemy_hit_fx.gd`、`enemy_hit_fx_settings.gd`、`enemy_hit_fx_tier.gd`、`enemy_hit_fx_preview.gd`、`scenes/EnemyHitFxPreview.tscn`、`assets/shaders/hit_ribbon_flow.gdshader`、`assets/textures/effects/hit/*`、`data/enemy_hit_fx_settings.tres`、`tests/enemy_hit_visual_smoke.gd`；`scripts/enemy_hit_feedback.gd` 的 `play_hit()` 改为接收档位（`normal` / `heavy` / `combo` / `block`）；`InGameSettings` 增加 `enemy_hit_heavy_damage_threshold`（12）与重击 / 连击倍率；`scripts/in_game.gd` 增加特效层、命中点换算、四档判定与死亡 / 重建 / 退出清理，并删除 `_spawn_combat_number()` 里的旧触发。文档改 `05_ui_hud/battle.md`（触发源改为信号、新增「灵炁命中特效」一节）、`11_assets.md`（`effects/hit/` 与 `hit_ribbon_flow.gdshader`）、`07_file_layout.md`。验证：`--import` 通过；`tools/run_smoke_tests.ps1` **29 项全部 PASS**（含新增 `enemy_hit_visual`）；离屏截图人工核对（重击档已从「遮住主体 + 中心过曝」调到「轮廓可辨、无死白」）。

## 合并记录

每次把本文件并进 `99_decisions.md` 之后，在下面追加一行，便于追溯哪批条目是从哪个分支来的。

| 日期 | 分支 | 合并了哪些条目 | 分支原编号 → 合并后编号 |
|---|---|---|---|
| 2026-10-20 | `enemy-design-v1` | 决策 #1–#3（猾褢 / 长右 / 蛊雕） | #1 → #56、#2 → #57、#3 → #58 |
| 2026-10-21 | `docs/enemy-combat-designs` | 决策 #1–#2（猾褢 / 长右战斗设计） | #1 → #68、#2 → #69 |
| 2026-11-03 | `feature/gudiao-combat-progression` | 决策 #1–#3（蛊雕设计、蛊雕接入运行时、胜利后自动启动下一战） | #1 → #87、#2 → #88、#3 → #89 |
| 2026-11-03 | `feature/lushu-event-popup` | 决策 #4–#5（鹿蜀奇遇设计与弹窗流程；#1–#3 是已合并的蛊雕条目，跳过） | #4 → #98、#5 → #99 |
| 2026-11-12 | `feature/lord-battles` | 决策 #1–#3（五场领主战、多阶段/场地/敏捷/无实体能力） | #1 → #158、#2 → #159、#3 → #160 |
| 2026-11-10 | `feature/levels-2-6` | 决策 #1–#2（山经 6 关重排、关卡 2–6 阶段 1–3 接入） | #1 → #152、#2 → #153 |
| 2026-11-10 | `feature/kushan-enemies` | 决策 #1–#5（当扈/橐蜚、耳鼠/孟槐、犨/飞鱼/犀渠 的接入与被动实现） | #1 → #143、#2 → #144、#3 → #145、#4 → #146、#5 → #147 |
| 2026-11-09 | `feature/fengyan-enemies` | 决策 #1–#4（当扈/橐蜚、耳鼠、孟槐、风岩石林小怪相关规则） | #1 → #131、#2 → #132、#3 → #133、#4 → #134 |
| 2026-11-08 | `feature/2026-11-08-updates` | 决策 #1–#5（鹿蜀力量持续、朱獳与恐惧、犨、飞鱼、犀渠） | #1 → #124、#2 → #125、#3 → #126、#4 → #127、#5 → #128 |
| 2026-11-24 | `feature/event-ui-overlay` | 决策 #1（奇遇全屏底图 + 底部悬浮叠层） | #1 → #219 |

## 待确认

- 暂无。（原「编号撞车」与「清空时机」两个问题已由 2026-10-20 的规则确定，见上方规则 2 与规则 4。）
