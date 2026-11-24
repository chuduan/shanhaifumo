# 17 敌人美术资源进度表

> 每个敌人一个资源目录：`assets/textures/enemies/<enemy_id>/`。
> 进度口径见 [`11_assets.md`](11_assets.md) 与《怪物美术设计与动画资源制作规范》P0–P3。

## 口径（重要）

- **P0 是下限，不是完成**：只放 1 张静态贴图 = 当前进度 P0；
- **「目标」**按定位：普通 P1、精英 P2、器官 P2、领主 P3；
- **达到目标等级后才写「已完成」**（不写 P3 作为完成标记）；
- 没有贴图的敌人当前记为「无贴图」，目标不变。

## 占位规则

- `assets/textures/enemies/enemy_placeholder.png` 是**通用占位**，不放进任何敌人目录；
- 敌人 `texture_path` 为空或资源不存在时，局内自动使用占位图。

## 进度

| 敌人 | enemy_id | 定位 | 当前 | 目标 |
|---|---|---|---|---|
| 兵犬 | `bingquan` | 普通 | P0 | P1 |
| 长右 | `changyou` | 普通 | P0 | P1 |
| 犨 | `chou` | 普通 | 无贴图 | P1 |
| 当扈 | `danghu` | 普通 | P0 | P1 |
| 耳鼠 | `ershu` | 普通 | P0 | P1 |
| 飞鱼 | `feiyu` | 普通 | P0 | P1 |
| 凫徯 | `fuxi` | 普通 | P0 | P1 |
| 猾褢 | `huaihuai` | 普通 | P0 | P1 |
| 孟槐 | `menghuai` | 普通 | P0 | P1 |
| 三足鳖 | `sanzubie` | 普通 | P0 | P1 |
| 天犬 | `tianquan` | 普通 | P0 | P1 |
| 䖺䗤 | `tiaorong` | 普通 | P0 | P1 |
| 橐蜚 | `tuofei` | 普通 | 无贴图 | P1 |
| 猲狙 | `xieju` | 普通 | P0 | P1 |
| 犀渠 | `xiqu` | 普通 | P0 | P1 |
| 玄蛇 | `xuanshe` | 普通 | P0 | P1 |
| 蛊雕 | `gudiao` | 精英 | P0 | P2 |
| 山挥 | `shanhui` | 精英 | P0 | P2 |
| 相繇 | `xiangyao` | 精英 | P0 | P2 |
| 狰 | `zheng` | 精英 | P0 | P2 |
| 彘耳 | `zhuhuai_ear` | 器官 | 无贴图 | P2 |
| 人目 | `zhuhuai_eye` | 器官 | 无贴图 | P2 |
| 四角 | `zhuhuai_horn` | 器官 | 无贴图 | P2 |
| 朱獳 | `zhuru` | 精英 | P0 | P2 |
| 蜚 | `fei` | 领主 | 无贴图 | P3 |
| 鼓 | `gu` | 领主 | 无贴图 | P3 |
| 九尾狐 | `jiuweihu` | 领主 | 无贴图 | P3 |
| 马腹 | `mafu` | 领主 | 无贴图 | P3 |
| 钦䲹 | `qinpei` | 领主 | 无贴图 | P3 |
| 诸怀 | `zhuhuai` | 领主 | 无贴图 | P3 |
| 烛龙 | `zhulong` | 领主 | 无贴图 | P3 |
