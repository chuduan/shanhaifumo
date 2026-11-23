# 17 敌人美术资源进度表

> 每个敌人一个资源目录：`assets/textures/enemies/<enemy_id>/`。
> 进度口径见 [`11_assets.md`](11_assets.md) 的「敌人美术资源」小节（P0–P3）；
> **没有贴图的敌人目标为 P0；完成后的状态写「已完成」，不写 P3**。

## 口径

- **P0**：只有 1 张静态贴图，受击/攻击用左右平移代替；
- **P1**：有独立待机、受击动画；
- **P2**：有独立技能动画（1 套共用）；
- **P3**：每个技能都有独立动画；
- **已完成**：该敌人的目标等级已达成，不再标 P 级。

## 占位规则

- `assets/textures/enemies/enemy_placeholder.png` 是**通用占位**，不放进任何敌人数目录；
- 敌人 `texture_path` 为空或资源不存在时，局内自动使用该占位图（`in_game.gd` 的回落逻辑）。

## 进度

| 敌人 | enemy_id | 进度目标 |
|---|---|---|
| 䖺䗤 | `tiaorong` | P0 |
| 三足鳖 | `sanzubie` | P0 |
| 九尾狐 | `jiuweihu` | P0 |
| 人目 | `zhuhuai_eye` | P0 |
| 兵犬 | `bingquan` | P0 |
| 凫徯 | `fuxi` | P0 |
| 四角 | `zhuhuai_horn` | P0 |
| 天犬 | `tianquan` | P0 |
| 孟槐 | `menghuai` | P0 |
| 山挥 | `shanhui` | P0 |
| 当扈 | `danghu` | P0 |
| 彘耳 | `zhuhuai_ear` | P0 |
| 朱獳 | `zhuru` | P0 |
| 橐蜚 | `tuofei` | P0 |
| 烛龙 | `zhulong` | P0 |
| 犀渠 | `xiqu` | P0 |
| 犨 | `chou` | P0 |
| 狰 | `zheng` | P0 |
| 猲狙 | `xieju` | P0 |
| 猾褢 | `huaihuai` | P0 |
| 玄蛇 | `xuanshe` | P0 |
| 相繇 | `xiangyao` | P0 |
| 耳鼠 | `ershu` | P0 |
| 蛊雕 | `gudiao` | P0 |
| 蜚 | `fei` | P0 |
| 诸怀 | `zhuhuai` | P0 |
| 钦䲹 | `qinpei` | P0 |
| 长右 | `changyou` | P0 |
| 飞鱼 | `feiyu` | P0 |
| 马腹 | `mafu` | P0 |
| 鼓 | `gu` | P0 |
