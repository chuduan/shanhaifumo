# 16 卡牌实现方式（自动生成 + 人工补充）

> **自动区**由 `tools/generate_card_implementation.gd` 读取 `data/cards/*.tres` 生成，
> 重生成命令（仓库根目录）：
>
> ```
> godot --headless --path . --script res://tools/generate_card_implementation.gd
> ```
>
> **每次改卡后重新生成并给项目所有者过目**，用于核对「卡面描述 vs 实际实现」。
> 人工补充写在 `MANUAL` 区，重生成**不会覆盖**；Bug 修复记录写 [`../bug解决.md`](../bug解决.md)，不写进本文件。

<!-- AUTO-GENERATED:BEGIN -->
## 吐纳术（breathing_technique）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得能量，1 点（常驻 / 主池） | amount=1
- `yunlan·通用`：对自己造成伤害，-3 点（负数为回复） | amount=-3 inject_bonus=-3

## 静炁凝神（calming_qi_focusing_spirit）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：施加状态，`negative_random` × 1 | amount=1 inject_bonus=1

## 云露凝炁（cloud_dew_condense_qi）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得能量，2 点（临时 / 主池） | amount=2 inject_bonus=2

## 道合五行（daohewuxing）

- 归属角色：`wuji`；目标：`无`；被动：是

- （无效果）

## 兑（dui）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：施加状态，`steal_strength` × 20 | amount=20 inject_bonus=10
- `阴`：降低敌人属性，10，持续 3 回合 | amount=10 inject_bonus=5 duration_turns=3
- `阴阳`：施加状态，`cleanse_and_heal` × 2 | amount=2 inject_bonus=1

## 煞炁五劫（five_calamities_of_malignant_qi）

- 归属角色：`yunlan`；目标：`无`；被动：是

- （无效果）

## 艮（gen）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：获得伤害减免，30 | amount=30 inject_bonus=5
- `阳`：获得护盾，5 | amount=5 inject_bonus=1
- `阴`：降低敌人伤害，30，持续 1 回合 | amount=30 inject_bonus=5 duration_turns=1
- `阴`：按阶级眩晕 | amount=0 inject_bonus=1
- `阴阳`：获得伤害减免，20 | amount=20 inject_bonus=5
- `阴阳`：按最大生命百分比获得护盾，20% | amount=20 inject_bonus=5

## 掌心雷（hand_thunder）

- 归属角色：`yunlan`；目标：`敌人`；被动：否

- `yunlan·通用`：造成伤害，4 点 | amount=4 inject_bonus=3

## 坎（kan）

- 归属角色：`wuji`；目标：`无`；被动：否

- `阳`：获得护盾，6 | amount=6 inject_bonus=3
- `阴`：获得护盾，4 | amount=4 inject_bonus=2
- `阴`：施加状态，`water_mirror` × 1，持续 1 回合 | amount=1 duration_turns=1
- `阴阳`：降低敌人属性，30，持续 2 回合，第二数值 5 | amount=30 inject_bonus=5 duration_turns=2 amount2=5 inject_bonus2=1

## 坤（kun）

- 归属角色：`wuji`；目标：`无`；被动：否

- `阳`：获得限时伤害减免，10，持续 3 回合 | amount=10 inject_bonus=5 duration_turns=3
- `阳`：施加状态，`yellow_robe` × 1，持续 3 回合 | amount=1 duration_turns=3
- `阴`：对自己造成伤害，30 点（负数为回复） | amount=30 inject_bonus=10 damage_source=存血百分比
- `阴阳`：获得限时伤害减免，10，持续 3 回合 | amount=10 inject_bonus=5 duration_turns=3
- `阴阳`：对自己造成伤害，10 点（负数为回复） | amount=10 inject_bonus=5 damage_source=已损生命百分比
- `阴阳`：按最大生命百分比获得护盾，20% | amount=20 inject_bonus=5

## 离（li）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：对全体敌人造成伤害，3，作用于全体 | amount=3 inject_bonus=1
- `阳`：对全体敌人施加灼烧，1，作用于全体 | amount=1 inject_bonus=1
- `阴`：造成伤害，4 点 | amount=4 inject_bonus=1
- `阴`：施加状态，`burn_detonate` × 1 | amount=1 inject_bonus=1
- `阴阳`：对全体敌人造成伤害，4，作用于全体 | amount=4 inject_bonus=1
- `阴阳`：对全体敌人施加灼烧，3，作用于全体 | amount=3 inject_bonus=1

## 万炁归元（myriad_qi_return_to_origin）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得属性增益，20 | amount=20 inject_bonus=30

## 化劲·卸力（neutralizing_force_unloading_power）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得伤害减免，20 | amount=20 inject_bonus=5

## 源流护体（origin_flow_protection）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得护盾，2 | amount=2 inject_bonus=4

## 炁刃·无形（qi_blade_formless）

- 归属角色：`yunlan`；目标：`敌人`；被动：否

- `yunlan·通用`：造成伤害，3 点 | amount=3 inject_hits_per_point=1

## 炁体源流（qi_body_origin_flow）

- 归属角色：`yunlan`；目标：`无`；被动：是

- （无效果）

## 炁行丹田（qi_circulating_through_dantian）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得能量，0 点（下回合 / 主池） | amount=0 inject_bonus=4 inject_threshold=3

## 炁灵风刃（qi_spirit_wind_blade）

- 归属角色：`yunlan`；目标：`敌人`；被动：否

- `yunlan·通用`：造成伤害，5 点 | amount=5 inject_bonus=2
- `yunlan·通用`：施加流血，1 | amount=1 inject_bonus=1 inject_threshold=3

## 乾（qian）

- 归属角色：`wuji`；目标：`无`；被动：否

- `阳`：获得属性增益，30 | amount=30 inject_bonus=20
- `阴`：施加状态，`hidden_dragon_guard` × 30，持续 1 回合 | amount=30 inject_bonus=10 duration_turns=1
- `阴阳`：对全体敌人按最大生命百分比造成伤害，8% | amount=8 inject_bonus=4
- `阴阳`：降低敌人属性，10，持续 3 回合 | amount=10 inject_bonus=5 duration_turns=3

## 巽（xun）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：直接造成伤害，3 | amount=3 inject_bonus=3
- `阴`：施加状态，`shenming` × 1 | amount=1
- `阴阳`：召唤残影，10，第二数值 20 | amount=10 inject_bonus=3 amount2=20 inject_bonus2=5

## 阴阳无极（yinyangwuji）

- 归属角色：`wuji`；目标：`无`；被动：是

- （无效果）

## 震（zhen）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：造成伤害，8 点 | amount=8 inject_bonus=4
- `阴`：降低敌人伤害，10，持续 1 回合，作用于全体 | amount=10 inject_bonus=5 duration_turns=1
- `阴`：降低敌人护盾，40，持续 1 回合，作用于全体 | amount=40 inject_bonus=10 duration_turns=1
- `阴阳`：施加惊雷启蛰，3，持续 2 回合，作用于全体 | amount=3 inject_bonus=1 duration_turns=2
<!-- AUTO-GENERATED:END -->

## 人工补充

<!-- MANUAL:BEGIN -->
> 本区**人工维护**，重生成脚本不会覆盖。只写自动区表达不了的判断与例外。

### 编码口径（读自动区前先看）

- **被动卡在自动区显示「（无效果）」**：道合五行、煞炁五劫、炁体源流、阴阳无极这四张的效果写在脚本里，不落 `CardEffectDefinition`；这是既有设计（白名单，见 [`09_cards.md`](09_cards.md) 的三接口一节），不是缺数据。
- **`DAMAGE_SELF` 的正负**：正数扣污染、负数回复；`damage_source` 为「存血百分比」时**符号被强制为回复**，并在结算后**清空存血**（坤·阴「养息」就是这么实现的，自动区里显示成「对自己造成伤害」不要按字面理解）。
- **`amount` 是「1 点能量也没注入」时的基础值**，`inject_bonus` 是每点额外注入的线性加成；`inject_threshold` 非 0 时按门槛分段加成。
- **`STUN_BY_TIER`（艮·阴）的 `amount=0`** 是正常的：眩晕回合数按 `inject_bonus` 与目标阶级查表，不读 `amount`。

### 已登记的不一致（待项目所有者拍板，未擅自改数值）

| 卡·形态 | 卡面描述 | 实际实现 | 备注 |
|---|---|---|---|
| 坤·阴阳（厚土承元） | 获得 **10% 当前生命值**的护盾 | `GAIN_SHIELD_PERCENT_MAX_HEALTH`，`amount=20` → **20% 最大生命值** | 数值（20 vs 10）与基数（最大生命 vs 当前生命）两处都不一致，见 [`../审查整改记录.md`](../审查整改记录.md) 的 A12。 |
<!-- MANUAL:END -->
