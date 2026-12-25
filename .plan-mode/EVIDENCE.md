# EVIDENCE — 接入四张新角色卡面（一念三态 + 云岚）

## FACT

| 编号 | 事实 | 证据 | 标记 |
|---|---|---|---|
| F1 | 2026-12-25 17:05 新增四张源图：`一念卡面.png`（1280×1920）、`一念神化卡面.png`（1280×1920）、`一念魔化卡面.png`（1280×1920）、`云岚卡面.png`（1024×1536）。均为不透明 RGB PNG（alpha 255），无透明背景。 | 待加入目录时间戳/文件名；Pillow 读取格式、尺寸、alpha；`Get-ChildItem` | ✅可命令 |
| F2 | 现有 `yinian_cardframe_default.png` 与 `yunlan_cardframe_default.png` 是同一张 242×372 空白宣纸占位框（sha256 相同）；无极三张卡框是正式美术。 | 读取现有贴图、`read_image` 与 SHA-256 | ✅可命令 / 👁只能看图 |
| F3 | `CardSettings.card_size = Vector2(242, 372)`；标题字号 24、描述字号 17；当前 `role_title_rects` / `role_description_rects` 只有 `wangyinshaonian` 与 `wuji`，一念与云岚无专属安全区。 | `data/card_settings.tres`、`scripts/card_settings.gd` | ✅可命令 |
| F4 | 卡框查询为 `RoleDefinition.card_frame_texture_for(state)`（无该状态回落 `default`）；局内统一经 `InGame._frame_state_for_definition()` / `_frame_for_definition()`；卡组编辑、山海录、牌堆查看弹层也复用各自的状态/角色查询。 | `scripts/role_definition.gd`、`scripts/in_game.gd`、`scripts/deck_editor.gd`、`scripts/shanhai_lu.gd`、`scripts/card_collection_viewer.gd` | ✅可命令 |
| F5 | 一念已有三态规则（决策 #286）：`form_awakening_percent = 50`；`Battle.current_form_id()` 在 49% 及以下返回 `default`，50% 起按路线返回 `god` / `demon`；现有卡框逻辑尚未接入该形态判定。 | `data/roles/yinian.tres`、`scripts/battle.gd`、`docs/bible/14_roles.md`、`docs/bible/99_decisions.md` 的 #286 | ✅可命令 |
| F6 | 真实 `CardView` 排版测试扫描到一念 **44** 张、云岚 **13** 张卡牌；`description_short` 最长 106 字，战斗内神/魔单路文案最长 48 字。描述宽 176px 及以下时一念最大内容高度 262px，宽 180px 时 **242px**（250px 框足够）；云岚宽 194px 时最大 **90px**。 | 临时 Godot 诊断脚本与新增布局测试输出；卡牌 .tres 文案统计 | ✅可命令 |
| F7 | 当前分支 `main`，仓库根存在 `.main_operator`；`99_decisions.md` 最新为 #290；测试由 `tools/run_smoke_tests.ps1` 自动扫描，任务开始时共 49 项。 | `git branch --show-current`、`Test-Path .main_operator`、决策记录、测试目录/脚本 | ✅可命令 |
| F8 | 素材归档约定：需要裁切/处理的素材归档原件并写规格报告；现有 `已加入/角色三态/` 存放一念三态与无极卡面共 8 张；`待加入/` 还有其它未处理文件。 | `docs/bible/11_assets.md` 第 221 行；素材目录清单；`tools/process_role_form_assets.py` | ✅可命令 |
| F9 | 待加入中的四张图目视是角色卡框：一念三张为空白卡框（顶部中央分别是“禅/佛/魔”徽记），云岚为带人物插画与金色边饰的完整卡面；画面没有明显水印。 | `read_image` 查看四张源图 | 👁只能看图 |
| F10 | 候选安全区叠加预览：一念标题框 `(44,32,154,34)` 与描述框 `(36,68,170,250)` 落在四张卡框的装饰内侧（实际最终描述宽度将在 180px 验证）；云岚可使用 194×266 的安全区。 | `.plan-mode/cardframe_safearea_preview.png`；四张源图目视 | 👁只能看图 |
| F11 | 当前只有 Windows PowerShell 5.1 可用（`pwsh` 不在 PATH）；含中文的验收脚本必须保存为 UTF-8 with BOM，否则解析失败。 | `Get-Command pwsh` 无结果；先前验收经验 | ✅可命令 |
| F12 | `readme.md` 当前未被本次任务修改；项目约定只在推送时改为推送时刻。用户本次没有要求提交或推送。 | `readme.md` 读取；AGENTS.md | ✅可命令 |
| F13 | 真实卡面渲染显示魔化卡框的深紫火焰会压到描述下半部分；加 3px 浅色细描边（与无极同机制）后，242×372 真实尺寸下文字可读，未缩小字号、未加阅读底。 | `.plan-mode/screenshots/visual_role_cardframes.png`、`inspect_role_cardframe_demon_1x_zoom.png`；`data/card_settings.tres` 的 `role_text_outline_sizes["yinian"] = 3` | 👁只能看图 / ✅可命令 |

## CONVENTION

- 贴图、`.tres` 改动后必须运行 Godot `--import`；贴图尺寸必须等于显示尺寸（卡面 242×372）。
- 卡框命名：`assets/textures/cards/<role_id>_cardframe_<状态>.png`；状态键在 `RoleDefinition.card_frame_textures`；没有子目录。
- 测试只认输出中的 `test passed`；统一使用 `tools/run_smoke_tests.ps1`，不运行的测试记“未运行”。
- 新测试文件自动被扫描，当前 49 项，新增 1 项后全量应为 50 项。
- 决策写 `docs/bible/99_decisions.md`（`main` + `.main_operator`），只追加、不改历史；本次追加 #291。
- 素材处理脚本要归档原件并生成报告；无法去底/不能去掉浅色内部时保持不透明，不引用去白底流程。
- 本次给一念加 3px 浅色描边（`role_text_outline_sizes["yinian"] = 3`），不缩小字号、不叠阅读底；这是视觉验收发现魔化框对比度不足后的处理。
- 不改 `docs/setting/` 中的人写文字；不修改 `readme.md`；不提交、不推送（本次未获要求）。

## AMBIGUITY（按现有规则消解）

| 编号 | 歧义 | 采用方案 |
|---|---|---|
| A1 | 一念神化卡框、魔化卡框是“按路线常显”还是“仅局内 50% 觉醒后切换”？ | 采用现有三态规则：只有局内觉醒达到 50% 后才切 `god` / `demon`；局外与未达到 50% 使用 `default`。这与决策 #286 的立绘 / 能量 / 神魔标签口径一致。 |
| A2 | 新源图归档到哪个目录？ | 新建 `山海伏魔录_素材原件/已加入/角色卡面/`，避免与“角色三态”（立绘/能量）混放；四张同组归档。 |

## EDGE

- 50% 边界：49% 必须仍是 `default`；50% 神路线 `god`、魔路线 `demon`；100% 保持。
- 形态过滤必须带 `card_frame_textures.has(form_id)`，未来角色没有形态卡框时回落到原有卡牌状态，不能报错或变空白。
- 没有战斗 / 局外没有形态时不得误用 `god` / `demon`；卡组编辑、山海录继续用 `default`。
- 新卡框是不透明图，不能套用现有“去外侧白底”的处理；否则会破坏内部浅色画面。
- 目标 242×372 与源图 2:3 的比例差：中心裁切左右每边约 1%，不拉伸；四角不要求透明。
- 一念与云岚的新文字安全区均需通过真实 `CardView` 排版验证；若文案仍溢出，只能调整安全区，不缩小 24 / 17 字号。
- 魔化卡框的深紫火焰与描述边缘重叠时，采用 3px 浅色细描边保证可读；不改用更窄描述框（会压迫行距）或缩小字号。
- 增删测试后，全量测试数必须与报告一致（50 项）；不能把未运行项写作通过。

## P1 VISUAL

- **V1**：四张新卡面的真实渲染——卡框无裁切、标题避开顶部徽记；魔化框深紫火焰上的文字以 3px 浅色描边保持可读（对应 F9 / F10 / F13）。
- **V2**：真实对局中一念 50% 前为普通框，达到 50% 后整套切到神化/魔化框（对应 F5 / F9）。
