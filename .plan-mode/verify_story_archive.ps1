$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$materials = Split-Path -Parent $repo
$pendingRoot = Join-Path $materials '山海伏魔录_素材原件\待加入'
$joinedRoot = Join-Path $materials '山海伏魔录_素材原件\已加入'
$name = '开篇背景故事.txt'
$expected = '48849F848ECBD9C9B7BA073E977605FCFC3225FA42E2B0D2A841B1729C3DB956'
$joined = Join-Path $joinedRoot $name
$joinedExists = Test-Path -LiteralPath $joined
$actual = if ($joinedExists) { (Get-FileHash -LiteralPath $joined -Algorithm SHA256).Hash } else { '' }
$pendingCount = @(Get-ChildItem -LiteralPath $pendingRoot -Recurse -Filter $name -File -ErrorAction SilentlyContinue).Count
"HASH_OK $($actual -eq $expected)"
"JOINED_STORY $joinedExists"
"PENDING_STORY $pendingCount"
