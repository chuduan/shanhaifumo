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
## 芭比Q·祝融焚（babi_q）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：对全体敌人造成伤害，5 | amount=5
- `wangyinshaonian·通用`：对敌人施加状态，`red_heat` × 1 | amount=1
- `wangyinshaonian·通用`：对自己造成伤害，1 点（负数为回复） | amount=1

## 班味·浊气缠身（ban_wei）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：对全体敌人造成伤害，1 | amount=1
- `wangyinshaonian·通用`：对敌人施加状态，`banwei` × 1 | amount=1

## 抱元守御（baoyuan）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：获得跨回合保留护盾，10 | amount=10

## 背手负鼠·窗边硬撑（bei_shou）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：施加状态，`hold` × 1 | amount=1
- `wangyinshaonian·通用`：抽牌后选择弃牌，1 | amount=1

## 崩山拳（bengshan）

- 归属角色：`yinian`；目标：`敌人`；被动：否

- `yinian·通用`：造成伤害，10 点 | amount=10
- `yinian·通用`：降低敌人属性，20，持续 2 回合 | amount=20 duration_turns=2

## 显眼包·毕方引火（bi_fang）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：获得护盾，3 | amount=3
- `wangyinshaonian·通用`：对敌人施加状态，`taunt` × 1 | amount=1
- `wangyinshaonian·通用`：施加状态，`counter` × 1 | amount=1

## 显眼包·毕方引火（bifang_fire）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 吐纳术（breathing_technique）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得能量，1 点（常驻 / 主池） | amount=1
- `yunlan·通用`：对自己造成伤害，-3 点（负数为回复） | amount=-3 inject_bonus=-3

## 不烧心·规矩立住（bu_shao_xin）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：抽牌，2，第二数值 1 | amount=2 amount2=1

## 弹幕护体（bullet_barrage_passive）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：是

- （无效果）

## 静炁凝神（calming_qi_focusing_spirit）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：施加状态，`negative_random` × 1 | amount=1 inject_bonus=1

## 电子榨菜·餐餐宴（cancan_yan）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 禅经（chanjing）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：降低敌人属性，20，持续 1 回合，作用于全体 | amount=20 duration_turns=1

## 禅心悟道（chanxin）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 偷感很重·魑魅潜行（chi_mei）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：施加状态，`dodge` × 1 | amount=1
- `wangyinshaonian·通用`：抽牌后选择弃牌，1 | amount=1

## 偷感很重·魑魅潜行（chimei_stealth）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 充电宝·墨鸢回巢（chong_dian）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：获得能量，20 点（常驻 / 主池） | amount=20
- `wangyinshaonian·通用`：抽牌后选择弃牌，1 | amount=1

## 慈悲渡（cibei）

- 归属角色：`yinian`；目标：`敌人`；被动：否

- `yinian·通用`：造成伤害，10 点 | amount=10
- `yinian·通用`：对敌人施加状态，`fanin` × 3 | amount=3

## 云露凝炁（cloud_dew_condense_qi）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得能量，2 点（临时 / 主池） | amount=2 inject_bonus=2

## 我的刀盾·空耳防御（dao_dun）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：施加状态，`blade_shield` × 1 | amount=1

## 道合五行（daohewuxing）

- 归属角色：`wuji`；目标：`无`；被动：是

- （无效果）

## 道化菩提（daohua_puti）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：施加状态，`daohua_puti` × 1 | amount=1

## 道化阎罗（daohua_yanluo）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：施加状态，`daohua_yanluo` × 1 | amount=1

## 活人感·去模板化（de_template）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 法相真身（dharma_true_body）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 电量回收·包浆回充（dianliang_huishou）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：抛硬币伤害或护盾，20，第二数值 10 | amount=20 amount2=10

## 电子榨菜·餐餐宴（dianzizhacai）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：施加状态，`dianzizhacai` × 1 | amount=1

## 断网重连（disconnect_reconnect_passive）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：是

- （无效果）

## 渡厄掌（duezhang）

- 归属角色：`yinian`；目标：`敌人`；被动：否

- `yinian·通用`：造成伤害，10 点 | amount=10
- `yinian·通用`：按上张牌伤害叠状态，10 | amount=10

## 兑（dui）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：施加状态，`steal_strength` × 20 | amount=20 inject_bonus=10
- `阴`：降低敌人属性，10，持续 3 回合 | amount=10 inject_bonus=5 duration_turns=3
- `阴阳`：施加状态，`cleanse_and_heal` × 2 | amount=2 inject_bonus=1

## 电子包浆（electronic_glaze_passive）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：是

- （无效果）

## 法天象地（fatianxiangdi_passive）

- 归属角色：`yinian`；目标：`无`；被动：是

- （无效果）

## 法相真身（faxiang）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：本回合后续效果增强，50 | amount=50

## 焚心（fenxin）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：施加状态，`zengshang` × 30 | amount=30
- `yinian·通用`：施加状态，`fenxin` × 1 | amount=1

## 煞炁五劫（five_calamities_of_malignant_qi）

- 归属角色：`yunlan`；目标：`无`；被动：是

- （无效果）

## 佛莲净世（folian）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：按状态层数造成伤害，50 | amount=50
- `yinian·通用`：按目标状态叠状态，10 | amount=10

## 佛陀真身（fotu）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：本回合后续效果增强，100 | amount=100

## 伏魔罗刹（fumo_luosha_passive）

- 归属角色：`yinian`；目标：`无`；被动：是

- （无效果）

## 聚炁蓄势（gather_qi_charge）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：施加状态，`xushi` × 2 | amount=2 inject_bonus=2

## 艮（gen）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：获得伤害减免，30 | amount=30 inject_bonus=5
- `阳`：获得护盾，5 | amount=5 inject_bonus=1
- `阴`：降低敌人伤害，30，持续 1 回合 | amount=30 inject_bonus=5 duration_turns=1
- `阴`：按阶级眩晕 | amount=0 inject_bonus=1
- `阴阳`：获得伤害减免，20 | amount=20 inject_bonus=5
- `阴阳`：按最大生命百分比获得护盾，20% | amount=20 inject_bonus=5

## 电量回收·包浆回充（glaze_recharge）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 金钟罩（golden_bell）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 电子木鱼·功德+1（gong_de）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：施加状态，`merit` × 1 | amount=1

## 电子木鱼·功德+1（gongde_woodfish）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 守心（guard_mind）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 掌心雷（hand_thunder）

- 归属角色：`yunlan`；目标：`敌人`；被动：否

- `yunlan·通用`：造成伤害，4 点 | amount=4 inject_bonus=3

## 养龙虾·手搓一切（handcraft_all）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 黄泉讼（huangquan）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：对敌人施加状态，`huangquan_suit` × 1，持续 2 回合，作用于全体 | amount=1 duration_turns=2

## 搞抽象·混沌开天（hun_dun）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：对全体敌人造成伤害，3 | amount=3
- `wangyinshaonian·通用`：对敌人施加状态，`confusion` × 1 | amount=1

## 搞抽象·混沌开天（hundun_open_sky）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 活人感·去模板化（huo_ren）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：随机清除自身负面状态，1 | amount=1
- `wangyinshaonian·通用`：获得护盾，1 | amount=1

## 金刚身（jingangshen）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：获得护盾，15 | amount=15
- `yinian·通用`：获得伤害减免，20，持续 2 回合 | amount=20 duration_turns=2

## 金钟罩（jinzhongzhao）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：获得护盾，10 | amount=10
- `yinian·通用`：获得伤害减免，20，持续 1 回合 | amount=20 duration_turns=1

## 九霄圣经（jiuxiao）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：降低敌人属性，20，持续 1 回合，作用于全体 | amount=20 duration_turns=1
- `yinian·通用`：对敌人施加状态，`fanin` × 3，作用于全体 | amount=3

## 坎（kan）

- 归属角色：`wuji`；目标：`无`；被动：否

- `阳`：获得护盾，6 | amount=6 inject_bonus=3
- `阴`：获得护盾，4 | amount=4 inject_bonus=2
- `阴`：施加状态，`water_mirror` × 1，持续 1 回合 | amount=1 duration_turns=1
- `阴阳`：降低敌人属性，30，持续 2 回合，第二数值 5 | amount=30 inject_bonus=5 duration_turns=2 amount2=5 inject_bonus2=1

## 破大防·栲机咆哮（kaoji_roar）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 限时快充·烛龙短接（kuai_chong）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：获得临时能量，30 点（常驻 / 主池） | amount=30

## 坤（kun）

- 归属角色：`wuji`；目标：`无`；被动：否

- `阳`：获得限时伤害减免，10，持续 3 回合 | amount=10 inject_bonus=5 duration_turns=3
- `阳`：施加状态，`yellow_robe` × 1，持续 3 回合 | amount=1 duration_turns=3
- `阴`：对自己造成伤害，30 点（负数为回复） | amount=30 inject_bonus=10 damage_source=存血百分比
- `阴阳`：获得限时伤害减免，10，持续 3 回合 | amount=10 inject_bonus=5 duration_turns=3
- `阴阳`：对自己造成伤害，10 点（负数为回复） | amount=10 inject_bonus=5 damage_source=已损生命百分比
- `阴阳`：按当前生命百分比获得护盾，10 | amount=10 inject_bonus=5

## 来生预取（laisheng）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：抽牌后选择弃牌，3 | amount=3

## 你个老六·穷奇偷袭（lao_liu）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：抛硬币施加状态，2，第二数值 3 | amount=2 amount2=3

## 离（li）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：对全体敌人造成伤害，3，作用于全体 | amount=3 inject_bonus=1
- `阳`：对全体敌人施加灼烧，1，作用于全体 | amount=1 inject_bonus=1
- `阴`：造成伤害，4 点 | amount=4 inject_bonus=1
- `阴`：施加状态，`burn_detonate` × 1 | amount=1 inject_bonus=1
- `阴阳`：对全体敌人造成伤害，4，作用于全体 | amount=4 inject_bonus=1
- `阴阳`：对全体敌人施加灼烧，3，作用于全体 | amount=3 inject_bonus=1

## 心莲净世（lotus_cleanse）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 罗刹身（luochashen）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：获得属性增益，20，持续 2 回合 | amount=20 duration_turns=2
- `yinian·通用`：施加状态，`zengshang` × 20，持续 2 回合 | amount=20 duration_turns=2
- `yinian·通用`：施加状态，`xixue` × 10，持续 2 回合 | amount=10 duration_turns=2

## 罗刹真身（luochazhenshen）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：本回合后续效果增强，20 | amount=20
- `yinian·通用`：施加状态，`luocha_true` × 1，持续 1 回合 | amount=1 duration_turns=1

## 明心（mingxin）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：随机清除自身负面状态，2 | amount=2
- `yinian·通用`：获得护盾，10 | amount=10

## 充电宝·墨鸢回巢（mo_yuan_return）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 魔莲净世（molian）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：按状态层数造成伤害，50 | amount=50
- `yinian·通用`：按目标状态叠状态，10 | amount=10

## 崩山拳（mountain_break_fist）

- 归属角色：`yinian`；目标：`敌人`；被动：否

- （无效果）

## 劈山掌（mountain_split_palm）

- 归属角色：`yinian`；目标：`敌人`；被动：否

- （无效果）

## 万炁归元（myriad_qi_return_to_origin）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得属性增益，20 | amount=20 inject_bonus=30

## 化劲·卸力（neutralizing_force_unloading_power）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得伤害减免，20 | amount=20 inject_bonus=5

## 源流护体（origin_flow_protection）

- 归属角色：`yunlan`；目标：`无`；被动：否

- `yunlan·通用`：获得护盾，2 | amount=2 inject_bonus=4

## 抱元守御（origin_guard）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 劈山掌（pishan）

- 归属角色：`yinian`；目标：`敌人`；被动：否

- `yinian·通用`：造成伤害，15 点 | amount=15

## 破大防·栲机咆哮（po_da_fang）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：直接造成伤害，3 | amount=3
- `wangyinshaonian·通用`：对自己造成伤害，1 点（负数为回复） | amount=1
- `wangyinshaonian·通用`：对敌人施加状态，`break_defense` × 1 | amount=1

## 省电模式·断舍离（power_saving）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 现世本我（present_self）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 菩提固御（puti）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：施加状态，`puti_guard` × 2 | amount=2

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

## 退退退·却邪步（qiesha_step）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 你个老六·穷奇偷袭（qiongqi_ambush）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 已老实·求放过（qiu_fang）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：随机清除自身负面状态，1 | amount=1
- `wangyinshaonian·通用`：获得伤害减免，10，持续 2 回合 | amount=10 duration_turns=2

## 已老实·求放过（qiu_fang）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 泣血屏障（qixue）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：施加状态，`qixue_barrier` × 1，持续 1 回合 | amount=1 duration_turns=1

## 不烧心·规矩立住（rules_stand）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 赛博上香·烛龙引路（sai_bo）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：生命高于敌方时全体伤害，4，第二数值 2 | amount=4 amount2=2

## 一键三连·三山印（sanjian）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 你过来呀·山鬼嘟（shangui_tu）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 省电模式·断舍离（shengdian）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：获得能量，10 点（常驻 / 主池） | amount=10
- `wangyinshaonian·通用`：施加状态，`shengdian` × 1 | amount=1

## 邪修·捷径反噬（shortcut_recoil）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 守心（shouxin）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：随机清除自身负面状态，1 | amount=1
- `yinian·通用`：获得护盾，5 | amount=5

## 我的刀盾·空耳防御（sword_shield）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 一键三连·三山印（three_mountain_seal）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 退退退·却邪步（tui_tui_tui）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 挖呀挖·息壤种（wa_ya_wa）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：造成伤害，2 点 | amount=2
- `wangyinshaonian·通用`：对敌人施加状态，`electronic_baojang` × 1 | amount=1

## 往生溯回（wangsheng）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：抽牌后选择弃牌，3 | amount=3

## 弹幕除污·净屏护体（wangyin_danmu_chuwu）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 缓存清道·断网排污（wangyin_huancun_qingdao）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 滤芯回田·包浆归种（wangyin_lvxin_huitian）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 电子包浆（wangyin_passive_baojang）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：是

- （无效果）

## 弹幕护体（wangyin_passive_danmu）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：是

- （无效果）

## 断网重连（wangyin_passive_duanwang）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：是

- （无效果）

## 背手负鼠·窗边硬撑（window_hold）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 尊嘟假嘟·屋楼感（wulou_sense）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 硬控·相柳缠身（xiang_liu）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 硬控·相柳缠身（xiangliu_bind）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 现世本我（xianshi）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：抽牌后选择弃牌，2 | amount=2
- `yinian·通用`：改变本回合出牌数，1 | amount=1

## 邪修·捷径反噬（xie_xiu）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：造成伤害，5 点 | amount=5
- `wangyinshaonian·通用`：施加状态，`backlash` × 1 | amount=1

## 我真的会谢·谢泽咒（xie_ze）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：对自己造成伤害，1 点（负数为回复） | amount=1
- `wangyinshaonian·通用`：随机清除自身负面状态，1 | amount=1

## 我真的会谢·谢泽咒（xieze_curse）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 那咋了·刑天问天（xing_tian_wen）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：造成伤害，2 点 | amount=2
- `wangyinshaonian·通用`：施加状态，`counter` × 1 | amount=1

## 你已急哭·刑天舞（xing_tian_wu）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：直接造成伤害，4 | amount=4
- `wangyinshaonian·通用`：对敌人施加状态，`break_defense` × 1 | amount=1

## 那咋了·刑天问天（xingtian_ask）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 你已急哭·刑天舞（xingtian_dance）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 心莲净世（xinlian）

- 归属角色：`yinian`；目标：`无`；被动：否

- `yinian·通用`：对全体敌人造成伤害，5 | amount=5
- `yinian·通用`：获得护盾，5 | amount=5

## 挖呀挖·息壤种（xirang_seed）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- （无效果）

## 挖呀挖·息壤种（xirang_zhong）

- 归属角色：`wangyinshaonian`；目标：`敌人`；被动：否

- `wangyinshaonian·通用`：造成伤害，2 点 | amount=2
- `wangyinshaonian·通用`：对敌人施加状态，`electronic_baojang` × 1 | amount=1
- `wangyinshaonian·通用`：对敌人施加状态，`xirang` × 1 | amount=1

## 巽（xun）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：直接造成伤害，3 | amount=3 inject_bonus=3
- `阴`：施加状态，`shenming` × 1 | amount=1
- `阴阳`：召唤残影，10，第二数值 20 | amount=10 inject_bonus=3 amount2=20 inject_bonus2=5

## 养龙虾·手搓一切（yanglongxia）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：施加状态，`yanglongxia` × 1 | amount=1

## 业火拳（yehuoquan）

- 归属角色：`yinian`；目标：`敌人`；被动：否

- `yinian·通用`：造成伤害，10 点 | amount=10
- `yinian·通用`：按上张牌伤害叠状态，20 | amount=20

## 遥遥领先·应龙御风（ying_long）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：按状态层数造成伤害，1 | amount=1
- `wangyinshaonian·通用`：造成伤害，0 点 | amount=0

## 遥遥领先·应龙御风（yinglong_wind）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 法天象地（yinian_passive_fati）

- 归属角色：`yinian`；目标：`无`；被动：是

- （无效果）

## 伏魔罗刹（yinian_passive_luocha）

- 归属角色：`yinian`；目标：`无`；被动：是

- （无效果）

## 阴阳无极（yinyangwuji）

- 归属角色：`wuji`；目标：`无`；被动：是

- （无效果）

## 幽冥火（youming）

- 归属角色：`yinian`；目标：`敌人`；被动：否

- `yinian·通用`：造成伤害，10 点 | amount=10
- `yinian·通用`：对敌人施加状态，`burn` × 5 | amount=5

## 禅心悟道（zen_heart）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 禅经（zen_sutra）

- 归属角色：`yinian`；目标：`无`；被动：否

- （无效果）

## 震（zhen）

- 归属角色：`wuji`；目标：`敌人`；被动：否

- `阳`：造成伤害，8 点 | amount=8 inject_bonus=4
- `阴`：降低敌人伤害，10，持续 1 回合，作用于全体 | amount=10 inject_bonus=5 duration_turns=1
- `阴`：降低敌人护盾，40，持续 1 回合，作用于全体 | amount=40 inject_bonus=10 duration_turns=1
- `阴阳`：施加惊雷启蛰，3，持续 2 回合，作用于全体 | amount=3 inject_bonus=1 duration_turns=2

## 赛博上香·烛龙引路（zhulong_guide）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 限时快充·烛龙短接（zhulong_short）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 班味·浊气缠身（zhuoqi_tangle）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 芭比Q·祝融焚（zhurong_burn）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- （无效果）

## 尊嘟假嘟·屋楼感（zundu_jiadu）

- 归属角色：`wangyinshaonian`；目标：`无`；被动：否

- `wangyinshaonian·通用`：改变本回合出牌数，1 | amount=1
<!-- AUTO-GENERATED:END -->

## 人工补充

<!-- MANUAL:BEGIN -->
> 本区**人工维护**，重生成脚本不会覆盖。只写自动区表达不了的判断与例外。

### 编码口径（读自动区前先看）

- **被动卡在自动区显示「（无效果）」**：道合五行、煞炁五劫、炁体源流、阴阳无极这四张的效果写在脚本里，不落 `CardEffectDefinition`；这是既有设计（白名单，见 [`09_cards.md`](09_cards.md) 的三接口一节），不是缺数据。
- **`role_action_id` 卡在自动区显示「（无效果）」也是正常的**：效果写在 `Battle._apply_effects()` 的分支里，数值在 `.tres` 的 `role_action_values`。当前有这些：`sanjian`（一键三连）、`wangyin_xiangliu_bind`（相柳缠身）、`wangyin_exorcism_step`（却邪步）、`chanxin_*`（一念禅心）、`wangyin_lvxin_huitian`（滤芯回田）、`wangyin_huancun_qingdao`（缓存清道）、`wangyin_danmu_chuwu`（弹幕除污）。**相柳缠身 / 却邪步**的数值口径见 [`03_rules.md`](03_rules.md) 的「网瘾少年：两张硬控卡与断网重连」（决策 #257）；三张降污卡的数值口径见同文件「网瘾少年：三张降污卡」（决策 #280）。
- **`DAMAGE_SELF` 的正负**：正数扣污染、负数回复；`damage_source` 为「存血百分比」时**符号被强制为回复**，并在结算后**清空存血**（坤·阴「养息」就是这么实现的，自动区里显示成「对自己造成伤害」不要按字面理解）。
- **`amount` 是「1 点能量也没注入」时的基础值**，`inject_bonus` 是每点额外注入的线性加成；`inject_threshold` 非 0 时按门槛分段加成。
- **`STUN_BY_TIER`（艮·阴）的 `amount=0`** 是正常的：眩晕回合数按 `inject_bonus` 与目标阶级查表，不读 `amount`。

### 已登记的不一致（已解决）

| 卡·形态 | 卡面描述 | 当前实现 | 备注 |
|---|---|---|---|
| 坤·阴阳（厚土承元） | 获得 **10% 当前生命值**的护盾 | `GAIN_SHIELD_PERCENT_CURRENT_HEALTH`，`amount=10`、每额外注入 +5%，按 `pollution_max - pollution` 计算 | 决策 #276 已统一完整/简短卡面、03_rules 与实现；同时修正“已损失生命”回复基数反用（BUG-23）。 |
<!-- MANUAL:END -->
