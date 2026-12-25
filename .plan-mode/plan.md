# 拉取并合并两个新远程分支到本地 main

## 目标

- 将 `origin/fix/wuji-bug-list-20261225` 与 `origin/feature/enemy-idle-motion` 用显式合并提交并入本地 `main`。
- 旧的 `origin/feature/pollution-orb` 不合入（已确认只合并本次两个新分支）。
- 两条分支决策 `#1` 按合并顺序并入 `99_decisions.md`：fix → `#292`，idle → `#293`；清空 `98_branch_decisions.md` 的对应条目并追加合并记录。
- 本次不推送。`readme.md` 保持 `main` 当前版本时间 `2026年12月25日 17:34`；按项目约定只在实际推送时修改。

## 实施步骤

1. **合并 fix 分支**  
   - 当前 `main` 处于 `2018f35` 且工作区干净。  
   - 执行 `git merge --no-ff --no-commit origin/fix/wuji-bug-list-20261225`。  
   - `readme.md` 冲突时保留 `main` 版本；提交合并提交，标题沿用现有风格：`merge: 合并 fix/wuji-bug-list-20261225（无极 bug 单 7 条）`。
2. **合并 idle 分支**  
   - 执行 `git merge --no-ff --no-commit origin/feature/enemy-idle-motion`。  
   - 该分支会无冲突地把 `readme.md` 改成 `20:45`，合并后恢复为 `main` 的 `17:34`；提交合并提交：`merge: 合并 feature/enemy-idle-motion（全部敌人待机动态）`。
3. **决策收口**  
   - 将 fix 的分支决策原样移入 `99` 作为 `#292`，idle 的作为 `#293`（只改编号，不改原决策内容）。  
   - 在 `98` 删除两条分支决策，并在合并记录追加两行（分别 `#1 → #292` / `#1 → #293`）。  
   - 单独提交文档改动。
4. **验证**  
   - 创建 `.plan-mode/merge_acceptance.ps1`（PowerShell 5.1、UTF-8 BOM）并执行静态检查：两分支已合入、pollution 未合入、决策与合并记录存在、`98` 已清空、`readme` 保持 `17:34`、无未解决冲突、工作区干净。  
   - 运行 Godot `--import`，确认退出码 0、无 `ERROR:` 行。  
   - 运行全量 `tools/run_smoke_tests.ps1`，预期 **52 项全部 PASS**（现有 50 + idle 新增 2）。  
   - 若合并顺序产生额外冲突或测试失败，先修复并重跑，不跳过失败项。
5. **收尾**  
   - 将本次 `.plan-mode` 计划、证据、P0/P1 和验收结果更新为实测值并提交。  
   - 确认本地 `main` 未推送（`origin/main` 仍为 `2018f35`），保留远程未合并的 `feature/pollution-orb`。

## 验收检查

- **C1 合并范围**：脚本输出 `IDLE_MERGED=True; FIX_MERGED=True; POLLUTION_MERGED=False`。
- **C2 决策收口**：`DECISION_292=True; DECISION_293=True; BRANCH_LOG_CLEARED=True; MERGE_RECORDS_OK=True`。
- **C3 状态完整性**：`README_OK=True; UNMERGED_INDEX=0; CONFLICT_MARKERS=0; WORKTREE_CLEAN=True`。
- **C4 导入**：`IMPORT_EXIT=0; ERROR_LINES=0`。
- **C5 全量测试**：`52 项：PASS 52 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0`。

## 风险与处理

- **顺序合并可能新增冲突**：合并前预检显示 fix 只有 `readme` 冲突、idle 相对当前 `main` 无冲突；若先合 fix 后再合 idle 出现额外冲突，按功能保留双方改动；无法判断时暂停询问。
- **readme 被分支版本覆盖**：每次合并后都显式恢复 `main` 的 `17:34`，最后用脚本校验；不因合并而更新版本时间。
- **决策编号撞号**：两条分支都写 `#1`；按既定合并顺序改为 `#292`、`#293`，并在 `98` 合并记录保留原编号。
- **测试数量变化**：当前 50 项，idle 分支新增 2 项，最终应为 52 项；如果数量不符，先查 merge 是否完整。
