# EVIDENCE — 一念路线秘技门控、补齐特写与无能量修复

## FACT

| 编号 | 事实 | 证据 | 标记 |
|---|---|---|---|
| F1 | 修复前，`RoleSelect._rebuild_ultimate_choices()` 遍历 `role.ultimates` 全部项；`GameSession.select_ultimate()` 只校验 ID 是否存在，没有「先确认被动卡」或路线校验。 | 修复前只读检查 `scripts/role_select.gd`、`scripts/game_session.gd`；`git show HEAD:...` 可复核基线 | ✅可命令 |
| F2 | 四张新图原稿位于 `..\山海伏魔录_素材原件\待加入\`：净世无量劫.png（2048×1152）、阴阳倒转.png（2848×1600）、九转轮回身.png（2848×1600）、罗刹焚世炎.png（2048×1152）；图上标题使用「九转轮回身」「罗刹焚世炎」。 | 素材目录检查；System.Drawing 尺寸检查；图片目视 | ✅可命令 / 👁只能看图 |
| F3 | 修复前，一念三秘技与「阴阳倒转」的资源没有 `ultimate_art`；其余四个秘技已有。 | 修复前 `data/ultimates/*.tres` 检查；修复后 `ultimate_art = ExtResource` 全为 True | ✅可命令 |
| F4 | 修复前，一念以觉醒值表现但没有无能量标记；`GameSession.starting_energy_for_current_encounter()` 对后续战斗给所有角色 `carried_energy + energy_per_encounter`；`Battle.extract_point()` 只拦截网瘾少年。 | 修复前 `scripts/game_session.gd` / `scripts/battle.gd`；本次 diff | ✅可命令 |
| F5 | 一念教程使用固定教程卡组（伏魔罗刹）；教程关禁用卡组编辑，走 `TutorialSettings.deck_for_role()`。 | `data/tutorial_settings.tres`、`data/decks/tutorial/yinian.tres`、`scripts/role_select.gd`、`scripts/game_session.gd::deck_for_role` | ✅可命令 |
| F6 | 当前分支 `main`，仓库根存在 `.main_operator`；`docs/bible/98_branch_decisions.md` 无未合并条目；`99_decisions.md` 原最新为 #289。 | `git rev-parse --abbrev-ref HEAD`、`Test-Path .main_operator`、`98_branch_decisions.md` 检查 | ✅可命令 |
| F7 | 修复后静态核验：罗刹焚世炎=`demon`、九转轮回身=`god`、净世无量劫=`god`，三者 `requires_energy = false` 且都有 `ultimate_art`；伏魔罗刹/法天象地被动卡分别是 `demon`/`god`；一念 `uses_energy = false`；四张新图为 1920×1080。 | `.plan-mode/acceptance_check.ps1` 输出（见下） | ✅可命令 |
| F8 | 最终验证：全量 49 项 49 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN（日志 `1ae96183`）；受影响 7 项定向全 PASS（日志 `f1ed2a42`）；`--import` 退出 0、错误行 0；`git diff --check` 退出 0；`readme.md` 未改；历史决策外旧名 0 命中。 | `tools/run_smoke_tests.ps1`、Godot `--import`、git 检查 | ✅可命令 |
| F9 | Bible 已同步：`99_decisions.md` 追加 #290；`03_rules.md`、`05_ui_hud/{role_select,deck_editor,battle}.md`、`07_file_layout.md`、`08_naming.md`、`09_cards.md`、`11_assets.md`、`14_roles.md`、`_index.md`、`handoff.md` 关键条目检查均为 True。 | `.plan-mode/acceptance_check.ps1` 输出；上述文件 | ✅可命令 |

## CONVENTION

- 测试判定只认输出中的 `test passed`；统一使用 `tools/run_smoke_tests.ps1`，逐个进程独立超时。
- 贴图 / `.tres` 改动后先执行 `--import`；本次已执行。
- 决策只追加到当前分支对应日志；`main` + `.main_operator` 写 `docs/bible/99_decisions.md`，不改历史条目。
- 不修改不变量；不修改可调数值；`readme.md` 只在推送时改，本次不改；未提交、未推送。
- 新字段 / 方法沿用 snake_case：`route_id`、`uses_energy`、`matches_route`、`can_select_ultimate`、`ultimate_choices_for`；不新增节点 / 信号。

## AMBIGUITY（已由所有者确认）

| 编号 | 歧义 | 所有者确认 |
|---|---|---|
| A1 | 「净世无量劫」属于哪条路线？ | 仅**神路线**。 |
| A2 | 「在卡组选择完被动卡后」以什么时刻为准？ | 卡组编辑里选定被动卡并点「确定」后；取消不算。 |
| A3 | 一念能量要修到什么程度？ | 按无能量彻底处理：不能提取、跨战斗不补发/不继承、提示只显示觉醒。 |
| A4 | 新图标题「九转轮回身 / 罗刹焚世炎」与现用「九世轮回身 / 罗刹焚世劫」不一致怎么办？ | 按图上文字**改名**，同步数据、教程、文档与测试。 |

## EDGE

| 编号 | 边界 / 风险 | 应对 |
|---|---|---|
| E1 | 教程模式没有卡组编辑入口；教程固定卡组有被动卡。 | `can_select_ultimate()` 将教程固定卡组的被动卡视为已确认；教程里仍只能选当前路线项。 |
| E2 | 一念不编辑卡组直接开打时的秘技选择。 | 保留直接开打：未确认被动卡时仍按默认魔路线与默认秘技开战，但角色选择页按钮禁用、不能手动选择。 |
| E3 | 改路线后旧选择跨路线生效。 | `select_passive_card()` 清除不兼容项；`selected_ultimate_for()` 回退到当前路线首项；`Battle._selected_ultimate()` 再用本场卡组路线校验。 |
| E4 | 改名破坏内部引用。 | 只改 `ultimate_name` 展示名；`yinian_jiushi` / `yinian_luocha` 等内部 ID、资源文件名、效果枚举不变。 |
| E5 | 历史决策中的旧名称被改写。 | 历史条目不动；新决策 #290 记录改名。旧名称在历史决策外的引用为 0。 |

## 静态验收输出（`.plan-mode/acceptance_check.ps1`）

```
ULTIMATE[yinian_luocha] name=罗刹焚世炎 art=True route=demon requires_energy=false
ULTIMATE[yinian_jiushi] name=九转轮回身 art=True route=god requires_energy=false
ULTIMATE[yinian_jingshi_wuliangjie] name=净世无量劫 art=True route=god requires_energy=false
ULTIMATE[yinyang_daozhuan] name=阴阳倒转 art=True route= requires_energy=
PASSIVE[yinian_passive_luocha] route=demon
PASSIVE[yinian_passive_fati] route=god
YINIAN uses_energy=false
ART[yinian_luocha] 1920x1080
ART[yinian_jiushi] 1920x1080
ART[yinian_jingshi_wuliangjie] 1920x1080
ART[yinyang_daozhuan] 1920x1080
OLD_NAME_HITS=0
DIFF_CHECK_EXIT=0
README_UNCHANGED
```
