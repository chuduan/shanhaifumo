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

## 决策 #1 — 2026-12-25

- **决策内容：**为全部 32 个敌人接入待机动态：在共享战斗单位 shader 的顶点阶段实现呼吸 / 漂浮 / 轻微摆动，按 6 个档位（humanoid / float / serpent / heavy / bird / beast）配置并给每个敌人显式指定档位；待机与受击闪白共用材质，互不覆盖。
- **理由：**用户要求“帮我给所有怪物都做一个动态吧”，并强调“只做A，先随便做几个看看效果，ui不动”；现有敌人只是静态立绘，且受击闪白会替换材质，若不共用材质会冲掉待机参数。
- **影响：**修改 `assets/shaders/enemy_hit_flash.gdshader`、`scripts/standing_sprite.gd`、`scripts/enemy_behavior.gd`、`scripts/enemy_hit_feedback.gd`、`scripts/in_game.gd`、`enemies/*.gd`；新增 `data/idle_motion_settings.tres`、`scripts/idle_motion_profile.gd`、`scripts/idle_motion_settings.gd`、`tests/idle_motion_smoke.gd`、`tests/all_enemies_idle_smoke.gd` 及 `tools/idle_motion_preview.gd`、`tools/idle_motion_movie.gd`、`tools/all_enemies_idle_preview.gd`。仅视觉，不改战斗数值与 UI 节点；循环 4.8 秒、首尾帧一致。验证：`--import` 后运行全量冒烟测试 52/52 PASS。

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
| 2026-12-13 | `feature/enemy-hit-fx` | 决策 #1–#3（小怪受击程序化表现、小怪/精英按关卡阶段判定、灵炁命中特效第一阶段） | #1 → #260、#2 → #261、#3 → #262 |
| 2026-12-15 | `feature/jiuweihu-fallen-art` | 决策 #1（九尾狐三尾/六尾倒地立绘与受击表现复位） | #1 → #271 |

## 决策 #1 — 2026-12-25

- **决策内容：**按 `无极bug.txt` 修复局内 7 条问题：(1) 敌人意图 `Value` 按文本最小尺寸自动量宽、保持右下对齐，多段伤害数字不再被附加意图图标遮住；(2) 伤害数字改为亮金 `#FFD966`，格挡数字按 `combat_number_block_vertical_offset`（-42px）与伤害数字错开；(3) `thunder_dormancy`（惊雷启蛰）绑定 `status_shock_fx.gd` 的感电循环特效；(4) 流血特效把血珠 / 高光 / 血池半径提为导出参数并调小、`min_scale` 0.5 → 0.3；(5) 敌人属性降低 / 减伤纳入 `_enemy_damage_after_modifiers()`，意图预览与实际结算共用同一段计算；(6) 在 `play_card` / `release_aim` 结算后调用 `_apply_card_state_markers(card)`，让阴阳状态按本次注入更新并延续到下一次改变；(7) 秘技 tooltip 用 `_wrap_ultimate_tooltip()` 按 28 字折行（优先标点），解封条件不再被屏幕裁掉。
- **理由：**用户提交 `无极bug.txt`：「1 怪物多种意图且攻击为多段伤害时，其他状态给攻击数值遮住了。2 怪物攻击时格挡和造成的伤害重叠了，造成的伤害字体颜色应改为黄色。3 震的惊雷启蛰应该给怪物上个感电特效。4 流血特效的血珠太大了，部分怪物模型太小。5 怪物属性降低后伤害数值没有动态变化。6 每次打完牌后状态就默认回到阳了，应该是延续上一次出牌的状态，直到改变。7 秘技无法查看解封条件，不知道还缺什么没完成。」
- **影响：**`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`scripts/battle.gd`、`scripts/status_bleed_fx.gd`、`data/in_game_settings.tres`、`data/status_fx_settings.tres`；回归断言补进 `tests/combat_indicators_smoke.gd`、`tests/in_game_smoke.gd`、`tests/status_fx_smoke.gd`、`tests/wuji_cards_smoke.gd`。文档同步 `03_rules.md`、`09_cards.md`、`11_assets.md`、`05_ui_hud/index.md`、`05_ui_hud/battle.md`、`_index.md`。
- **验证：**全量 `tools/run_smoke_tests.ps1` **49 项 `test passed`**（PASS 49 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0）；`git diff --check` 通过。

## 待确认

- 暂无。（原「编号撞车」与「清空时机」两个问题已由 2026-10-20 的规则确定，见上方规则 2 与规则 4。）
