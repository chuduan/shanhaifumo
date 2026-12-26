# 烛龙 · 全龙立绘重绘（审阅存档）

**状态：已接入游戏。** 2026-12-26 终稿 **S1 Pro 去白边版**替换 `assets/textures/enemies/zhulong/texture.png`；仍由 `EnemyBehavior.art_texture_candidates()` 的 `<enemy_id>/texture.png` 自动读取，`data/enemies/zhulong.tres`、脚本与配置均不改。本目录保留同一份终稿与审阅板。

| 项目 | 内容 |
|---|---|
| 上一版（已被替换） | c9：420×512 RGBA，人面蛇身稿（1328×1328 源图缩放） |
| 终稿 | 全龙修爪 S1 Pro 去白边版：420×512 RGBA 透明 PNG（1216×1536 白底底稿修爪后缩得） |
| 终稿文件 | `zhulong.png`（与 `assets/textures/enemies/zhulong/texture.png` 字节一致） |
| 审阅板 | `preview_zhulong_redraw.jpg`，1600×900：宣纸底终稿 / 深墨底终稿 / 尾鬃边缘处理前后放大 |

## 重绘方向

- 按用户确认的修改方向，这一稿是**全龙、不要人脸**；保留《山海经》烛龙「赤色千里、其视也明」的题眼，朱砂、墨黑、旧金、骨白配色，工笔重彩结合写意泼墨。
- 以用户认可的 E 底稿为准，**只修四肢**：前爪回到颈后胸肩，后爪按髋、膝、小腿、爪掌理清；恰好两条前腿、两条后腿，不挡脸、不悬空、不与尾毛或云气粘连。构图、龙头、鹿角、长须、红鳞、旧金腹甲、盘身走势与云气保持 E 原样。
- 这版不再使用上一版 c9 的人面、钟山孤峰、日轮残月与口边寒息炎息构图。

## 生成与处理

- 底稿 E 为 1216×1536 白底图（上一轮保留的候选）。以 E 加两张爪部参考裁切，用 qwen-image-3.0 图生图做 r1 / r2 / r3 三套修爪提示：只调整四爪位置、肩髋连接与爪趾，保留姿态、头身、配色、云气和白底。两路视觉审稿均推荐 r1。
- 以 r1 加同一组爪部参考，用 qwen-image-3.0 出 S1、用 qwen-image-3.0-pro 出 S1 Pro，提示只要求抹平右肩球状隆起、理清与尾毛粘连的后爪并理顺另一只后爪。审稿后推荐细节更自然的 S1 Pro；用户确认后采用。
- 去白边（`process/zhulong_redraw_v2/clean_edge_v3.py`）：从白底原尺寸稿重做——边界连通的近白纸底（min ≥ 235、max−min ≤ 20）转为透明；去掉小于 16px 的碎点；用最近的内侧实体色替换 2px 边缘带的浅白底色；alpha 内缩 1px 并 0.8px 羽化，再预乘 alpha、LANCZOS 缩到 420×512，最后清掉 alpha < 2/255 的像素。修完后再做一次深墨底放大核对。
- 审阅板右侧为尾鬃外缘同一处、深墨底放大 2 倍：处理前是旧抠图 `s1_pro_420.png`，处理后是终稿 `s1_pro_clean.png`。处理前可见浅白边，处理后消失。

## 全过程稿归档

- 2026-12-26 的两轮烛龙重绘原图、提示词、生成/处理/审阅脚本和审阅输出保存在 `process/zhulong_redraw/`（初稿 c0–c10）与 `process/zhulong_redraw_v2/`（E → r1/r2/r3 → S1/S1 Pro → 去白边修爪稿）；`.dsh-vision-router` 产生的 10 个审阅图像 artifact 位于 `process/dsh_vision_router/`，共 214 个文件、约 76.2 MB。仅省略 Python `__pycache__/*.pyc` 缓存；源脚本里的本机绝对路径保持原样，过程目录是存档而非运行入口。

## 验证

- `--import` 成功重新导入 `texture.png`（`.import` UID 仍为 `uid://dc1yuoryjc10k`）。
- `enemy_art`、`zhulong` 两项冒烟 `test passed`（PASS 2 / NOT_RUN 56）；其余未运行。
- 视觉复核：处理前/后同一外缘对照，处理后浅白边更少且无新白边；审阅板文字与两个放大裁切无重叠、无溢出。
- Bible 同步：`17_enemy_art_progress.md` 更新为全龙修爪终稿；`98_branch_decisions.md` 追加决策 #6。进度仍为 P0，目标 P3 未达成（仍只有静态单帧，不含动画层级）。
