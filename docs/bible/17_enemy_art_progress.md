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
| 彘耳 | `zhuhuai_ear` | 器官 | P0 | P2 |
| 人目 | `zhuhuai_eye` | 器官 | P0 | P2 |
| 四角 | `zhuhuai_horn` | 器官 | P0 | P2 |
| 朱獳 | `zhuru` | 精英 | P0 | P2 |
| 蜚 | `fei` | 领主 | P0 | P3 |
| 鼓 | `gu` | 领主 | P0 | P3 |
| 九尾狐 | `jiuweihu` | 领主 | P0 | P3 |
| 马腹 | `mafu` | 领主 | P0 | P3 |
| 钦䲹 | `qinpei` | 领主 | P0 | P3 |
| 诸怀 | `zhuhuai` | 领主 | P0 | P3 |
| 烛龙 | `zhulong` | 领主 | P0 | P3 |

## 领主立绘的命名（P0 静态单帧）

七位领主的静态立绘已接入，放在各自目录下，按 `EnemyBehavior.art_variant_key()` 解析：

- 单形态（蜚 / 鼓 / 钦䲹 / 诸怀 / 烛龙）：`<enemy_id>/texture.png`；
- 多阶段 / 多形态（九尾狐 `three_tail` / `six_tail` / `nine_tail`，马腹 `human` / `tiger`）：`<enemy_id>/<变体键>.png`；
- 蜚的三个绝境场地只换**场景图**（见 `11_assets.md` 的 `levels/`），立绘共用 `texture.png`。

立绘统一为 512 长边的 RGBA 透明图，由 1536×1536 不透明美术抠背景后缩得；诸怀的三个器官也按同一口径接入了 P0 静态图：`zhuhuai_ear/texture.png`、`zhuhuai_eye/texture.png`、`zhuhuai_horn/texture.png`。当前为 P0，目标 P2 未达成。

2026-12-26 烛龙领主立绘换为全龙修爪终稿（S1 Pro 去白边版）：`zhulong/texture.png` 为 420×512 RGBA 透明 PNG，由 1216×1536 白底底稿经 Qwen-Image 图生图修爪、边界去白边及预乘 alpha 缩放得到，仍为 P0、目标 P3 未达成；审阅存档见 `docs/art_review/zhulong_redraw/`。

### 倒地立绘（多阶段 Boss）

阶段血量归零、进入「倒地 → 重生」时，改用同一目录下的 `<变体键>_fallen.png`（512×512 RGBA 透明 PNG，四角必须透明）：

- 目前只接了九尾狐的两张：`jiuweihu/three_tail_fallen.png`（三尾）、`jiuweihu/six_tail_fallen.png`（六尾）；
- 九尾是最终阶段，死亡后直接隐藏消失，**没有** `nine_tail_fallen.png`；
- 文件不存在时 `EnemyBehavior.get_downed_texture()` 自动回退到该阶段的站立图，所以单形态敌人与未画倒地图的 Boss 不需要任何配置；
- 换图不改 `data/enemies/*.tres`，显示尺寸仍按站立图的 `max_size` 规则等比缩放，脚底线与横向中心不动。
