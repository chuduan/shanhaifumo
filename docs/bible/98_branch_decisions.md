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

## 决策 #2 — 2026-12-25

- **决策内容：**把用户新提供的 `蠪蚳-1.png`、`鵸鵌-1.png` 接到 `assets/textures/events/longchi/background.png`、`assets/textures/events/qitu/background.png`，并在 `data/events/longchi.tres`、`data/events/qitu.tres` 里用 `background_texture = ExtResource("4_background")` 引用。鸣蛇不接入（当前没有对应奇遇）。
- **理由：**用户指出「现在有些里面有些奇遇的图片没有接进入，现在有图片了」，随后确认范围：「「鸣蛇」不用管，蠪蚳和鵸鵌这两个底片接进去就行」。此前 6 个奇遇中只有 4 个有底图，`longchi`（第 2 关）与 `qitu`（第 3 关）走宣纸兜底（决策 #254）。
- **影响：**新增 `assets/textures/events/{longchi,qitu}/background.png`（及 `.import`）；修改 `data/events/{longchi,qitu}.tres`、`tests/event_popup_all_smoke.gd`（断言六关都有底图，并用去掉底图的副本继续验证宣纸兜底）；同步 `11_assets.md`、`12_levels.md`、`15_event_ui.md`、`05_ui_hud/shanhai_lu.md`。
- **验证：**`--import` 成功导入 2 张底图；`event_popup_all`、`event_popup`、`event_effects` 三项冒烟通过（`event_popup_all` 的六关底图断言与宣纸兜底检查均通过）。用户说明接入图片不需要冒烟测试，其余不跑。

## 决策 #3 — 2026-12-25

- **决策内容：**接入诸怀三个器官的用户确认终稿：`assets/textures/enemies/zhuhuai_horn/texture.png`（512×512 RGBA）、`assets/textures/enemies/zhuhuai_eye/texture.png`（390×512 RGBA）、`assets/textures/enemies/zhuhuai_ear/texture.png`（428×512 RGBA），由 `EnemyBehavior.art_texture_candidates()` 的 `<enemy_id>/texture.png` 自动候选读取，不改 `data/enemies/*.tres`。
- **理由：**用户要求补齐「boss 从属的器官」缺失图片；三张图生成并经审阅后，用户确认「可以，那现在接入游戏吧」。
- **影响：**新增三个器官贴图（及 `.import`），无脚本 / `.tres` / 配置改动；`docs/art_review/zhuhuai_organs/` 保留审阅图并把 README 改为已接入存档；`docs/bible/17_enemy_art_progress.md` 中三器官当前进度从「无贴图」改为 P0（目标仍 P2 未达成），更新「仍无贴图」的描述。
- **验证：**`--import` 成功导入 3 张贴图；临时 Godot 自检确认三张图按候选路径加载、尺寸为 512 长边、透明底，自检脚本已删除。另跑了 `enemy_art`、`enemy_combat`、`in_game` 三项冒烟，均 `test passed`；`shanhai_lu` 因前序「奇遇底图」提交后的旧占位断言失败（`event:longchi` 已不再走占位，与本次器官贴图无关）。按用户「不用冒烟测试」的要求，不再继续跑测试，其余未运行。

## 决策 #4 — 2026-12-26

- **决策内容：**用 Qwen-Image-3.0 重绘终章领主烛龙的 P0 静态立绘并替换 `assets/textures/enemies/zhulong/texture.png`：终稿 c9 为 420×512 RGBA 透明 PNG，保留人面蛇身、通体朱砂赤色、钟山、日轮残月、寒息炎息，双眼睁开、无角无爪；接入沿用既有的 `<enemy_id>/texture.png` 路径，不改脚本、`.tres` 与配置。
- **理由：**用户要求重绘终章 Boss 烛龙静态立绘，依据原文与设定、不参考现有静态图；c7 文生图后仍有一侧眼被炎息遮住，图生图精修 c9 露出双眼，贴合「其视乃明」。
- **影响：**仅替换 `assets/textures/enemies/zhulong/texture.png`（420×512，覆盖旧 512×488，`.import` UID 不变）；新增 `docs/art_review/zhulong_redraw/` 审阅存档（README、终稿副本、新旧对照图）；`docs/bible/17_enemy_art_progress.md` 补烛龙新稿说明（当前仍 P0，目标 P3）。无新变量、节点或信号。
- **验证：**`--import` 成功；`enemy_art`、`zhulong` 两项冒烟 `test passed`（PASS 2 / NOT_RUN 47）。其后用户说明生成图片也不要进行冒烟测试，故不再跑其余测试。目视与视觉审稿记录见 `docs/art_review/zhulong_redraw/README.md`。

## 决策 #5 — 2026-12-26

- **决策内容：**将四张已审阅确认的 1920×1080 选角底片接入角色选择界面：`assets/textures/roles/yunlan_poster.png`、`yinian_poster.png`、`wangyin_poster.png` 覆盖原占位海报，新增 `wuji_poster.png` 并在 `data/roles/wuji.tres` 的 `poster_texture` 挂上（`load_steps` 24 → 25）；其余配置与场景不改。
- **理由：**用户看过四张底片后明确「接入选角色的界面」；四名角色的选角界面背景此前仍是纯色占位（无极彻底为空、回落兜底）。
- **影响：**四张海报贴图及 `wuji_poster.png.import`；`data/roles/wuji.tres`；`tests/role_select_smoke.gd` 的无极海报断言（`null` → 非空）及注释；`docs/art_review/role_plates/README.md` 改为已接入；同步 `docs/bible/11_assets.md`、`14_roles.md`、`05_ui_hud/role_select.md`、`05_ui_hud/status.md`。无新变量、节点或信号。
- **验证：**`--import` 成功重新导入四张海报（Godot 4.7.2 headless）；图片哈希与审阅稿一致。按用户「不需要进行冒烟测试」，未运行冒烟测试。

## 决策 #6 — 2026-12-26

- **决策内容：**将终章领主烛龙的 P0 静态立绘换为全龙修爪终稿 S1 Pro 去白边版：`assets/textures/enemies/zhulong/texture.png` 为 420×512 RGBA 透明 PNG。沿用 `EnemyBehavior.art_texture_candidates()` 的 `<enemy_id>/texture.png` 自动读取，不改 `data/enemies/zhulong.tres`、脚本、配置或 `.import` UID。
- **理由：**用户确定全龙、不要人脸的修爪方向并选中候选 E 的返修稿；认可推荐 S1 Pro 后要求「把图片里面的白边去掉就可以接入了」。S1 Pro 修正前爪到颈后胸肩、理顺后爪关节与趾，保留 E 的盘身、龙头、红鳞、腹甲与云气；重做抠图后去掉边缘浅白污染。
- **影响：**仅替换 `assets/textures/enemies/zhulong/texture.png` 与同字节的 `docs/art_review/zhulong_redraw/zhulong.png`；更新该目录的 `README.md`、`preview_zhulong_redraw.jpg`；同步 `docs/bible/17_enemy_art_progress.md` 与 `10_enemy.md` 的当前立绘/视觉描述。无新变量、节点或信号。
- **验证：**`--import` 成功重新导入 `texture.png`（UID 不变）；`enemy_art`、`zhulong` 两项冒烟 `test passed`（PASS 2 / NOT_RUN 56），其余未运行。深墨底边外缘的 2× 前后对照经两路视觉复核，处理后浅白边更少且无新白边。审阅板文字、两个放大裁切无重叠或溢出。

## 决策 #7 — 2026-12-26

- **决策内容：**把 2026-12-26 当日全部美术改动与过程稿归档到新分支 `feature/daily-art-2026-12-26`：烛龙终章立绘先后经历 c9 重绘（决策 #4）与全龙修爪去白边终稿（决策 #6），四张选角底片接入角色选择（决策 #5）；新增 `docs/art_review/zhulong_redraw/process/` 保存两轮烛龙重绘的过程稿——`zhulong_redraw/`（c0–c10 候选原图、提示词、生成/抠图/审稿脚本及审阅输出）、`zhulong_redraw_v2/`（E 底稿、r1–r3、S1/S1 Pro 原图与 420 缩放、去白边脚本、审阅板）和 `.dsh-vision-router` 的 10 个审阅图像 artifact（`dsh_vision_router/`），共 214 个文件、约 76.2 MB，仅排除 `__pycache__/*.pyc` 缓存；两次推送也把 `readme.md` 版本时间更新至当时时刻。`docs/art_review/zhulong_redraw/README.md` 同步把 `clean_edge_v3.py` 改为指向随仓库归档的路径并说明过程稿目录。
- **理由：**用户要求「重新新建一个分支然后上传上去，今天修改的要做98.brach里面写出来，写了之后直接上传把今天的全部都上传」；此前 `feature/zhulong-redraw` 与 `feature/role-plates` 两次推送只上传了终稿和最终审阅板，候选稿、提示词、过程脚本及 `.dsh-vision-router` 仍留在本地。
- **影响：**仅新增过程归档与文档（`docs/art_review/zhulong_redraw/process/` 214 个文件，含图片、提示词和脚本），更新 `docs/art_review/zhulong_redraw/README.md` 与本文件今日汇总；不改运行时代码、数据或最终贴图。源脚本里的本机绝对路径保持原样，过程目录是存档而非运行入口。今日的 #4、#5、#6 与本条一并位于 `feature/daily-art-2026-12-26` 分支。
- **验证：**归档前核对 `.dsh-vision-router` 与归档副本的文件名及 SHA-256 为 10/10 一致后才移除本地副本；过程目录 214 个文件约 76.2 MB；归档评审日志原样保留既有的行尾空格与 CRLF，`git diff --cached --check` 会对这些历史文本报 trailing whitespace（未改写原文），非代码/资源问题。无运行时代码或资源变化，未运行冒烟测试。烛龙沿用决策 #4 的 PASS 2 / NOT_RUN 47 与决策 #6 的 PASS 2 / NOT_RUN 56 冒烟结果；角色底片按决策 #5 未运行冒烟。

## 待确认

- 暂无。（原「编号撞车」与「清空时机」两个问题已由 2026-10-20 的规则确定，见上方规则 2 与规则 4。）
