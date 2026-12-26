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
| 2026-12-25 | `fix/wuji-bug-list-20261225` | 决策 #1（无极 bug 单 7 条修复） | #1 → #292 |
| 2026-12-25 | `feature/enemy-idle-motion` | 决策 #1（全部敌人接入待机动态） | #1 → #293 |
| 2026-12-26 | `feature/pollution-orb` | 决策 #1（污染值灵核：程序化两仪灵珠） | #1 → #307 |
| 2026-12-26 | 多分支（奇遇底图 / 诸怀器官 / 烛龙立绘 / 角色底片 / 日常美术归档） | 决策 #2–#7 | #2 → #309、#3 → #310、#4 → #311、#5 → #312、#6 → #313、#7 → #314 |

## 决策 #1 — 2026-12-26

- **决策内容：**应玩家要求提供并落盘“无极数值削减版”：8 张主动卡（乾/坤/巽/震/坎/离/艮/兑）的基础伤害、护盾、减伤、控制/召唤与额外注入成长整体下调；2 张被动卡「阴阳无极」「道合五行」同步下调（相合 25%→15%，相反返还 50%→25%；道合五行木 3→2、火 5→3、土 5→3、金/水 5%→3%、持续 2→1 回合）。不改动无极的卡牌机制与卡池数量。
- **理由：**玩家消息 m11002：“给我一版无极各卡牌数值削减后的版本”。此前平衡评估显示无极 5+5 形态下乾阴阳可到 40% 最大生命并全额返还进度、满额艮/坎/坤减伤叠到 50%~60%，与其他角色差距明显；本版先把单卡数值与被动收益整体降档，作为可回退的版本。
- **影响：**`data/cards/{qian,kun,xun,zhen,kan,li,gen,dui,yinyangwuji,daohewuxing}.tres`（effects 与五种描述）、`data/combat_rules.tres`（阴阳相合/返还与五行数值）、`docs/bible/03_rules.md`（无极八卦表、两张被动）、`docs/bible/09_cards.md`（被动说明）、`tests/wuji_cards_smoke.gd`、`tests/deck_editor_smoke.gd`；`docs/bible/16_cards_implementation.md` 已用 `tools/generate_card_implementation.gd` 重新生成。未修改 `docs/setting/cards.md`（设定草稿仍为旧数值，待人工确认后再同步）。验证：`tools/run_smoke_tests.ps1 -Only wuji_cards,deck_editor,wuji_card_state,ultimate,card_play_fx,battle,card_effects,in_game`，8 项受影响冒烟全部通过。

## 决策 #2 — 2026-12-26

- **决策内容：**按玩家反馈把无极削减版数值回拉为“中间版”：防御/属性降低/护盾与伤害均上调，但仍低于最初版本。乾：属性增幅 25%+14%/点、回响 22%+8%/点、最大生命伤害 6%+2%/点、减属性 8%+3%/点；坤：阳/阴阳减伤 8%+3%/点、养息 22%+8%/点、厚土回血 8%+3%/点、护盾 8%+3%/点；巽：罡风 3+2/点、残影 9%+2%/点生命与 16%+4%/点效能；震：雷罚 7+3/点、雷鸣减伤 8%+3%/点与护盾削减 32%+7%/点、惊雷 3%+1%/点（1 回合）；坎：壁海 5+3/点、水镜 4+2/点、玄渊 22%+4%/点与每回合 4%+1%/点；离恢复原版伤害数值；艮：五岳/闭阙 26%+4%/点、护盾 5+1/点、艮岳 16%+4%/点；兑：夺取 16%+7%/点、泽困 8%+3%/点；被动：阴阳无极相合 20%、相反返还 35%，道合五行木 3、火 4、土 4、金/水 4% 持续 2 回合。
- **理由：**玩家消息 m11384：“属性削太多了，有点防不住，伤害也差一些”。上一版（决策 #1）对坎/艮/坤护盾与减伤削得过重，离与兑等输出牌也偏弱，需要在不恢复原超模配方的条件下补回防御与伤害手感。
- **影响：**`data/cards/{qian,kun,xun,zhen,kan,li,gen,dui,yinyangwuji,daohewuxing}.tres`、`data/combat_rules.tres`、`docs/bible/03_rules.md`、`docs/bible/09_cards.md`、`tests/wuji_cards_smoke.gd`、`tests/deck_editor_smoke.gd`，以及重新生成的 `docs/bible/16_cards_implementation.md`。未改 `docs/setting/cards.md`。验证：同一组 8 项受影响冒烟测试全部 PASS。

## 决策 #3 — 2026-12-26

- **决策内容：**按玩家反馈把「阴阳无极」的相反返还从 `35%` 调回 `50%`（与原始设定一致），相合增幅仍保持 `20%`。同步更新卡牌描述、`data/combat_rules.tres` 的 `yinyang_refund_percent`、规则/卡牌文档与测试断言。
- **理由：**玩家消息 m11417：“阴阳无极的返还就别削了吧，50%就行，不然感觉很难返还”。削减版把返还降到 35% 后，低注入量时向下取整损失过大，反过来削弱了卡牌本身的循环手感。
- **影响：**`data/cards/yinyangwuji.tres`、`data/combat_rules.tres`、`docs/bible/03_rules.md`、`docs/bible/09_cards.md`、`tests/wuji_cards_smoke.gd`、`tests/deck_editor_smoke.gd`、重新生成的 `docs/bible/16_cards_implementation.md`。验证：8 项受影响冒烟测试全部 PASS。

## 决策 #4 — 2026-12-26

- **决策内容：**接入护盾存在时的视觉特效：新增 `ShieldFxSettings` / `ShieldFxController` 与 `data/shield_fx_settings.tres`，按角色 / 形态 / 单位类型选择护盾样式——怪物与武僧普通形态使用白色 `jinguang_white`，武僧魔形态使用紫色 `jinguang_purple`，武僧神形态使用金色 `jinguang`；云岚使用气流屏障 `qi_barrier`，无极使用八卦 `bagua_shield`，网瘾少年使用立方体 `cube_shield`。护盾值 > 0 时显示，归零时淡出释放；受击时同步播放对应模块的 `hit()` 反馈；6 套素材已复制到 `res://shields/` 并把内部资源路径改为新目录。
- **理由：**玩家消息 m11752：“帮我把护盾特效做进去，每当角色或怪物存在护盾时就加入护盾特效……”；让护盾状态在战场上有辨识度，同时按角色/形态区分视觉风格。
- **影响：**新增 `scripts/shield_fx_settings.gd`、`scripts/shield_fx_controller.gd`、`data/shield_fx_settings.tres`、`shields/{jinguang,jinguang_white,jinguang_purple,qi_barrier,bagua_shield,cube_shield}/`、`tests/shield_fx_smoke.gd`；改 `scripts/in_game.gd`（`Battlefield/ShieldEffects` 层、控制器接线与受击/换形态同步）。验证：`shield_fx`、`status_fx`、`battle`、`enemy_hit_feedback`、`enemy_hit_visual`、`yinian_form_visual` 冒烟通过；`in_game` 冒烟因两处既有测试问题超时（`20%：` 未转义、以及测试按 `definition.max_health=25` 断言而实际难度倍率 1.25 显示 31/31），与本改动无关。

## 决策 #5 — 2026-12-26

- **决策内容：**云岚气流屏障改用亮色白气贴图：为 `qi_barrier` 新增亮色素材 `shields/qi_barrier/art/qi_barrier_bright.png`（由 `qi_barrier_light.png` 的透明度 ×1.8 生成，均值 alpha 85→146），`QiBarrier` 的 `_tex_light` 改用该贴图；`ShieldFxSettings` 新增 `qi_barrier_use_light = true`，控制器在 `qi_barrier` 样式上使用它，其他护盾仍走全局 `use_light`。同步更新 `data/shield_fx_settings.tres`、`shield_fx_smoke` 断言、`05_ui_hud/battle.md`、`08_naming.md`、`qi_barrier/README.md`。
- **理由：**玩家消息 m12187：“云岚角色的盾有点太暗了，太淡了，其他都还好”。原墨色贴图在浅色战斗底上对比不足，改亮色并提高不透明度，其他角色样式不动。
- **影响：**`shields/qi_barrier/qi_barrier.gd`、`shields/qi_barrier/art/qi_barrier_bright.png`、`scripts/shield_fx_settings.gd`、`scripts/shield_fx_controller.gd`、`data/shield_fx_settings.tres`、`tests/shield_fx_smoke.gd` 与上述文档。验证：`--import` 后 `shield_fx_smoke` 通过；临时预览截图 `shield_shots/yunlan_bright.png` 人工核对，白色气盘比原墨色盘明显更亮、更实。

## 待确认

- 暂无。（原「编号撞车」与「清空时机」两个问题已由 2026-10-20 的规则确定，见上方规则 2 与规则 4。）
