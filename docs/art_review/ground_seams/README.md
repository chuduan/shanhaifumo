# 战斗前景接缝对照图（供美术重画）

由 `tools/bake_ground_seam_preview.py` 生成：把 `assets/textures/levels/level*_background.png`
按 1920×1080 铺满，再把对应的 `assets/textures/battle/battle_ground_*.png` 按
`InGameSettings.ground_rect`（0,560,1920,520）缩放贴上去。

每组两张（1600×900）：

- `<地面名>_before.jpg` —— **现状**：地面顶边不透明，第 560 行出现一刀切的横向白带。
- `<地面名>_after.jpg` —— **程序羽化后**：与 `assets/shaders/ground_feather.gdshader` 相同的
  顶部羽化（默认 90px、线性、最顶边全透，参数在 `InGameSettings`）。

## 需要美术做什么

羽化只解决「硬边」，解决不了**两张图各自成画**的问题：前景的溪流、草丛与背景的溪流、
树根在透视和走向上对不上（看 `battle_ground_0_before.jpg` 最明显——上下两条河各流各的）。
请按 `_after.jpg` 的构图重画地面带，让接缝在羽化后也看不出断层：

1. 地面顶边的**色调 / 雾感**向对应背景的远端过渡（现在靠羽化透出背景，重画后可以不依赖它）。
2. 前景溪流的走向与背景溪流在接缝处**接得上**（或让前景在接缝处不出现水）。
3. 站立线（世界坐标 y=770）位置不能动——所有阶段的地面都必须把它画在同一纵向位置，
   否则人物会「飘」。
4. 贴图画布仍是 **1920×520**，直接覆盖同名 PNG 即可，代码与配置都不用改。

## 现有配对（16 组）

`battle_ground_0`、`battle_ground_0_5_three_tail`、`battle_ground_0_5_six_tail`、
`battle_ground_0_5_nine_tail`、`battle_ground_1`、`battle_ground_1_5_field1/2/3`、
`battle_ground_2`、`battle_ground_2_5_human`、`battle_ground_2_5_tiger`、
`battle_ground_3`、`battle_ground_4`、`battle_ground_4_5`、`battle_ground_5`、`battle_ground_6`。

（回归项：`BATTLE-11`，见 [`../../Priority_Backlog.md`](../../Priority_Backlog.md)。）