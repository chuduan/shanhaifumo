# EVIDENCE — 拉取并合并两个新远程分支到本地 main

## FACT

| 编号 | 事实 | 证据 | 标记 |
|---|---|---|---|
| F1 | 当前分支 `main`；仓库根存在 `.main_operator`；本地 `main` 与 `origin/main` 同为 `2018f35`；工作区干净。 | `git status -sb`、`git rev-list --left-right --count main...origin/main`、`Test-Path .main_operator` | ✅可命令 |
| F2 | 远程新增两条分支：`feature/enemy-idle-motion`（`f4220d4`，1 个提交，54 文件 +733/-16）与 `fix/wuji-bug-list-20261225`（`556a43a`，2 个提交，19 文件 +172/-31）。 | `git fetch --all --prune` 输出、`git log`、`git diff --shortstat` | ✅可命令 |
| F3 | 两条新分支都未合入 `origin/main`；idle 的基点为当前 `main` `2018f35`，fix 的基点为 `6ec7d1c`。 | `git branch -r --no-merged origin/main`、`git merge-base` | ✅可命令 |
| F4 | 合并预检：idle 相对当前 `main` 无冲突；fix 只在 `readme.md` 冲突；旧的 `feature/pollution-orb` 还冲突 `docs/bible/05_ui_hud/battle.md`、`docs/bible/07_file_layout.md`、`docs/bible/11_assets.md`、`readme.md`。 | `git merge-tree --write-tree --name-only` | ✅可命令 |
| F5 | 两份分支决策都位于 `98` 的 `#1`：idle 为 2026-12-25 的待机动态，fix 为 2026-12-25 的无极 bug 单 7 条；当前 `98` 没有实际决策条目；当前 `99` 最大编号为 `#291`。 | 分支 `98` diff；`Select-String '^## 决策'`；`99_decisions.md` 末尾 | ✅可命令 |
| F6 | 当前 `main` 的 `readme.md` 为 `版本：2026年12月25日 17:34`；fix 分支将其改为 `19:15`，idle 改为 `20:45`；项目约定 `readme.md` 只在实际推送时修改。 | `readme.md`、分支 diff、`AGENTS.md` | ✅可命令 |
| F7 | 当前 `tests` 目录有 50 个 `*_smoke.gd`；idle 分支新增 `all_enemies_idle_smoke.gd`、`idle_motion_smoke.gd` 两个测试。 | `Get-ChildItem tests -Filter '*_smoke.gd'`；`git diff --name-only --diff-filter=A` | ✅可命令 |
| F8 | 既有分支合并使用 `--no-ff` 显式 merge commit，并在 `98` 记录编号映射、清空分支条目（如 `feature/jiuweihu-fallen-art`）。 | 既有 merge commit、`99` / `98` 内容 | ✅可命令 |
| F9 | `.plan-mode` 下的文件已纳入版本控制（87 个）。 | `git ls-files '.plan-mode'` | ✅可命令 |

## CONVENTION

| 编号 | 约定 | 证据 | 标记 |
|---|---|---|---|
| K1 | 本次只合并用户选择的两个新分支；不合并 `feature/pollution-orb`。 | 用户在询问中的选择 | ✅可命令 |
| K2 | 合并顺序：先 fix 后 idle；两条决策按此顺序编号为 `#292`、`#293`。 | 本计划约定；上一批合并按分支时间顺序 | ✅可命令 |
| K3 | 本环境使用 Windows PowerShell 5.1，含中文的验收脚本必须保存为 UTF-8 BOM；Godot 可执行文件为 `D:\rj\godot\Godot_v4.7.2-stable_win64_console.exe`。 | 既有验收脚本与命令 | ✅可命令 |
| K4 | 合并涉及资源、脚本与 3 个以上模块，按项目规则运行 `--import` 与全量冒烟测试；只认输出中的 `test passed`。 | `AGENTS.md`、`docs/handoff.md` 测试映射 | ✅可命令 |

## AMBIGUITY

- 已解决：是否合并旧的 `feature/pollution-orb` —— 用户选择只合并本次两个新分支。
- 无其他未决问题。

## EDGE

| 编号 | 边界情况 | 处理依据 | 标记 |
|---|---|---|---|
| E1 | 合并 fix 时 `readme.md` 会冲突，合并 idle 后 `readme.md` 会被自动改成 `20:45`；两次合并后都必须恢复为 `17:34`。 | F6、`AGENTS.md` | ✅可命令 |
| E2 | `merge-tree` 只验证相对于当前 `main` 的单次合并；先合 fix 后再合 idle 可能出现新的文本冲突，需要按功能保留双方改动。 | F4 | ✅可命令 |
| E3 | 两条分支的 `98` 决策都叫 `#1`，合并时要改为 `#292` / `#293`，并在 `98` 的合并记录保留原编号。 | F5、F8 | ✅可命令 |
| E4 | 测试总数预期从 50 增至 52；若数量不足或出现失败，先检查分支是否完整合入。 | F7 | ✅可命令 |
