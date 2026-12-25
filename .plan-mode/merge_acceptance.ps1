$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Test-Ancestor {
    param([string]$Ancestor, [string]$Descendant)
    & git merge-base --is-ancestor $Ancestor $Descendant 2>$null
    return ($LASTEXITCODE -eq 0)
}

function Get-Text {
    param([string]$Path)
    return [System.IO.File]::ReadAllText((Join-Path $root $Path), [System.Text.Encoding]::UTF8)
}

$idleMerged = Test-Ancestor 'origin/feature/enemy-idle-motion' 'HEAD'
$fixMerged = Test-Ancestor 'origin/fix/wuji-bug-list-20261225' 'HEAD'
$pollutionMerged = Test-Ancestor 'origin/feature/pollution-orb' 'HEAD'

$d99 = Get-Text 'docs/bible/99_decisions.md'
$d98 = Get-Text 'docs/bible/98_branch_decisions.md'

$h292 = '## 决策 #292 — 2026-12-25'
$h293 = '## 决策 #293 — 2026-12-25'
$decision292 = $d99.Contains($h292) -and $d99.Contains('按 `无极bug.txt` 修复局内 7 条问题')
$decision293 = $d99.Contains($h293) -and $d99.Contains('为全部 32 个敌人接入待机动态')
$branchLogCleared = (-not $d98.Contains('## 决策 #1 — 2026-12-25')) -and (-not $d98.Contains('为全部 32 个敌人接入待机动态')) -and (-not $d98.Contains('按 `无极bug.txt` 修复局内 7 条问题'))
$recordFix = '| 2026-12-25 | `fix/wuji-bug-list-20261225` | 决策 #1（无极 bug 单 7 条修复） | #1 → #292 |'
$recordIdle = '| 2026-12-25 | `feature/enemy-idle-motion` | 决策 #1（全部敌人接入待机动态） | #1 → #293 |'
$mergeRecordsOk = $d98.Contains($recordFix) -and $d98.Contains($recordIdle)

$readme = (Get-Text 'readme.md').Trim()
$readmeOk = $readme -eq '版本：2026年12月25日 17:34'

$unmerged = @(& git ls-files -u).Count
$conflictLines = @(& git grep -n -E '^<<<<<<< |^>>>>>>> ' -- . 2>$null)
$conflictMarkers = $conflictLines.Count
$statusLines = @(& git status --porcelain)
$worktreeClean = $statusLines.Count -eq 0

"IDLE_MERGED=$idleMerged"
"FIX_MERGED=$fixMerged"
"POLLUTION_MERGED=$pollutionMerged"
"DECISION_292=$decision292"
"DECISION_293=$decision293"
"BRANCH_LOG_CLEARED=$branchLogCleared"
"MERGE_RECORDS_OK=$mergeRecordsOk"
"README_OK=$readmeOk"
"UNMERGED_INDEX=$unmerged"
"CONFLICT_MARKERS=$conflictMarkers"
"WORKTREE_CLEAN=$worktreeClean"

$failed = @()
if (-not $idleMerged) { $failed += 'IDLE_MERGED' }
if (-not $fixMerged) { $failed += 'FIX_MERGED' }
if ($pollutionMerged) { $failed += 'POLLUTION_MERGED' }
if (-not $decision292) { $failed += 'DECISION_292' }
if (-not $decision293) { $failed += 'DECISION_293' }
if (-not $branchLogCleared) { $failed += 'BRANCH_LOG_CLEARED' }
if (-not $mergeRecordsOk) { $failed += 'MERGE_RECORDS_OK' }
if (-not $readmeOk) { $failed += 'README_OK' }
if ($unmerged -ne 0) { $failed += 'UNMERGED_INDEX' }
if ($conflictMarkers -ne 0) { $failed += 'CONFLICT_MARKERS' }
if (-not $worktreeClean) { $failed += 'WORKTREE_CLEAN' }

if ($failed.Count -gt 0) {
    "FAILED=" + ($failed -join ',')
    exit 1
}
