# 诸怀 · 三器官立绘（审阅存档）

**状态：已接入游戏。** 用户审阅确认后，三张终稿已按现有规则复制到 `assets/textures/enemies/<敌人 id>/texture.png`；`data/`、脚本和配置无需改动。本目录保留同一份终稿与对照图作审阅存档。

| 器官 | 敌人 id | 终稿文件 | 尺寸 / 格式 | 画面 |
|---|---|---|---|---|
| 四角 | `zhuhuai_horn` | `zhuhuai_horn.png` | 512×512 RGBA | 两支 S 形大弯角 + 两支短直前额小角，角根带一小块额骨与头皮甲片 |
| 人目 | `zhuhuai_eye` | `zhuhuai_eye.png` | 390×512 RGBA | 单只巨眼，赤金虹膜、深色瞳孔，眼睑与眼眶残片包裹 |
| 彘耳 | `zhuhuai_ear` | `zhuhuai_ear.png` | 428×512 RGBA | 单只宽大猪耳，外侧皮革与几何纹饰、内侧耳廓与耳根残片 |

- `preview_zhuhuai_organs.jpg`：1600×900 审阅对照图，含已有的诸怀本体立绘用于风格对照。
- 三张终稿均为 **512px 长边、RGBA 透明底 PNG**，纯白背景已抠除；alpha 只有单个连通主体，无散落杂点。
- 生成方式：Qwen-Image-3.0 图生图，以已有的诸怀本体贴图 `assets/textures/enemies/zhuhuai/texture.png` 作风格参考；出图后统一去白底、裁边、缩到 512px 长边。
- 已接入：`assets/textures/enemies/zhuhuai_horn/texture.png`、`assets/textures/enemies/zhuhuai_eye/texture.png`、`assets/textures/enemies/zhuhuai_ear/texture.png`，不需要改 `data/enemies/*.tres`。

审阅确认：造型符合「四角 / 人目 / 彘耳」设定，画风与诸怀本体一致。
