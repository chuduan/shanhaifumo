Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root
$failures = @()

$frameFiles = @(
    'yinian_cardframe_default.png',
    'yinian_cardframe_god.png',
    'yinian_cardframe_demon.png',
    'yunlan_cardframe_default.png'
)
$framesOk = $true
foreach ($name in $frameFiles) {
    $path = Join-Path $root "assets/textures/cards/$name"
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Output "FRAME[$name] MISSING"
        $framesOk = $false
        continue
    }
    $img = [System.Drawing.Image]::FromFile($path)
    Write-Output ("FRAME[$name] {0}x{1}" -f $img.Width, $img.Height)
    if ($img.Width -ne 242 -or $img.Height -ne 372) {
        $framesOk = $false
    }
    $img.Dispose()
}
Write-Output ("FRAMES_OK=" + $framesOk)
if (-not $framesOk) { $failures += 'frames' }

$yinian = Get-Content -LiteralPath 'data/roles/yinian.tres' -Raw -Encoding UTF8
$yinianOk = $yinian.Contains('yinian_cardframe_god.png') `
    -and $yinian.Contains('yinian_cardframe_demon.png') `
    -and $yinian.Contains('"god": ExtResource("card_frame_god")') `
    -and $yinian.Contains('"demon": ExtResource("card_frame_demon")')
Write-Output ("YINIAN_STATES=" + $(if ($yinianOk) { 'default,god,demon' } else { 'MISSING' }))
if (-not $yinianOk) { $failures += 'yinian_states' }

$yunlan = Get-Content -LiteralPath 'data/roles/yunlan.tres' -Raw -Encoding UTF8
$yunlanOk = $yunlan.Contains('yunlan_cardframe_default.png') `
    -and $yunlan.Contains('"default": ExtResource("7_card_frame")')
Write-Output ("YUNLAN_STATES=" + $(if ($yunlanOk) { 'default' } else { 'MISSING' }))
if (-not $yunlanOk) { $failures += 'yunlan_states' }

$cardSettings = Get-Content -LiteralPath 'data/card_settings.tres' -Raw -Encoding UTF8
$textRectsOk = $cardSettings.Contains('"yinian": Rect2(44, 32, 154, 34)') `
    -and $cardSettings.Contains('"yinian": Rect2(31, 68, 180, 250)') `
    -and $cardSettings.Contains('"yunlan": Rect2(44, 20, 154, 34)') `
    -and $cardSettings.Contains('"yunlan": Rect2(24, 54, 194, 266)')
Write-Output ("TEXT_RECTS_OK=" + $textRectsOk)
if (-not $textRectsOk) { $failures += 'text_rects' }

$outlineColors = [regex]::Match($cardSettings, '(?s)role_text_outline_colors = \{(.*?)\}').Groups[1].Value
$outlineSizes = [regex]::Match($cardSettings, '(?s)role_text_outline_sizes = \{(.*?)\}').Groups[1].Value
$outlineOk = $outlineColors.Contains('"yinian": Color(') `
    -and $outlineSizes.Contains('"yinian": 3')
Write-Output ("OUTLINE_OK=" + $outlineOk)
if (-not $outlineOk) { $failures += 'outline' }

$sourceRoot = Join-Path (Split-Path -Parent $root) '山海伏魔录_素材原件'
$sourceNames = @('一念卡面.png', '一念神化卡面.png', '一念魔化卡面.png', '云岚卡面.png')
$archiveDir = Join-Path $sourceRoot '已加入\角色卡面'
$pendingDir = Join-Path $sourceRoot '待加入'
$archiveOk = $true
$pendingCount = 0
foreach ($name in $sourceNames) {
    if (-not (Test-Path -LiteralPath (Join-Path $archiveDir $name))) {
        $archiveOk = $false
    }
    if (Test-Path -LiteralPath (Join-Path $pendingDir $name)) {
        $pendingCount += 1
    }
}
$reportOk = Test-Path -LiteralPath '.plan-mode/role_card_frames_report.json'
Write-Output ("ARCHIVE_OK=" + $archiveOk)
Write-Output ("PENDING_FRAMES=" + $pendingCount)
Write-Output ("REPORT_OK=" + $reportOk)
if (-not $archiveOk) { $failures += 'archive' }
if ($pendingCount -ne 0) { $failures += 'pending' }
if (-not $reportOk) { $failures += 'report' }

$docs = @(
    @('docs/bible/05_ui_hud/card.md', '一念三态卡框'),
    @('docs/bible/05_ui_hud/card.md', '3px 浅色细描边'),
    @('docs/bible/05_ui_hud/card.md', '一念 `(44, 32) 154×34`'),
    @('docs/bible/11_assets.md', 'yinian_cardframe_god.png'),
    @('docs/bible/11_assets.md', '角色卡面'),
    @('docs/bible/11_assets.md', 'process_role_card_frames.py'),
    @('docs/bible/14_roles.md', '共 9 张 PNG'),
    @('docs/bible/14_roles.md', '三张正式卡框'),
    @('docs/bible/07_file_layout.md', 'yinian_cardframe_god.png'),
    @('docs/bible/07_file_layout.md', 'process_role_card_frames.py')
)
$docsOk = $true
foreach ($d in $docs) {
    $ok = (Get-Content -LiteralPath $d[0] -Raw -Encoding UTF8).Contains($d[1])
    Write-Output ("DOC[{0}] key={1} present={2}" -f $d[0], $d[1], $ok)
    if (-not $ok) { $docsOk = $false }
}
Write-Output ("DOCS_OK=" + $docsOk)
if (-not $docsOk) { $failures += 'docs' }

$decisionOk = (Get-Content -LiteralPath 'docs/bible/99_decisions.md' -Raw -Encoding UTF8).Contains('## 决策 #291')
Write-Output ("DECISION_291=" + $decisionOk)
if (-not $decisionOk) { $failures += 'decision_291' }

$diffOutput = & git diff --check 2>&1
$diffExit = $LASTEXITCODE
Write-Output ("DIFF_CHECK_EXIT=" + $diffExit)
if ($diffExit -ne 0) { $failures += 'diff_check' }
if ($diffOutput) {
    $diffOutput | Select-Object -First 5 | ForEach-Object { Write-Output ("DIFF_NOTE " + $_) }
}

& git diff --quiet -- readme.md
if ($LASTEXITCODE -eq 0) {
    Write-Output 'README_UNCHANGED'
} else {
    Write-Output 'README_DIRTY'
    $failures += 'readme'
}

Write-Output ("FAILURES=" + $failures.Count)
if ($failures.Count -gt 0) { exit 1 }
