Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root
$ultimates = @(
    @{ File = 'data/ultimates/yinian_luocha.tres'; Id = 'yinian_luocha' },
    @{ File = 'data/ultimates/yinian_jiushi.tres'; Id = 'yinian_jiushi' },
    @{ File = 'data/ultimates/yinian_jingshi_wuliangjie.tres'; Id = 'yinian_jingshi_wuliangjie' },
    @{ File = 'data/ultimates/yinyang_daozhuan.tres'; Id = 'yinyang_daozhuan' }
)
foreach ($u in $ultimates) {
    $text = Get-Content (Join-Path $root $u.File) -Raw -Encoding UTF8
    $name = [regex]::Match($text, 'ultimate_name = "([^"]+)"').Groups[1].Value
    $route = [regex]::Match($text, '(?m)^route_id = "([^"]*)"').Groups[1].Value
    $energy = [regex]::Match($text, '(?m)^requires_energy = (\w+)').Groups[1].Value
    $art = $text.Contains('ultimate_art = ExtResource')
    Write-Output ("ULTIMATE[$($u.Id)] name=$name art=$art route=$route requires_energy=$energy")
}
foreach ($card in 'yinian_passive_luocha', 'yinian_passive_fati') {
    $text = Get-Content (Join-Path $root "data/cards/$card.tres") -Raw -Encoding UTF8
    $route = [regex]::Match($text, '(?m)^route_id = "([^"]+)"').Groups[1].Value
    Write-Output ("PASSIVE[$card] route=$route")
}
$yinian = Get-Content (Join-Path $root 'data/roles/yinian.tres') -Raw -Encoding UTF8
Write-Output ("YINIAN uses_energy=" + [regex]::Match($yinian, '(?m)^uses_energy = (\w+)').Groups[1].Value)
foreach ($art_name in 'yinian_luocha', 'yinian_jiushi', 'yinian_jingshi_wuliangjie', 'yinyang_daozhuan') {
    $path = Join-Path $root "assets/textures/effects/ultimate/$art_name.png"
    $img = [System.Drawing.Image]::FromFile($path)
    Write-Output ("ART[$art_name] $($img.Width)x$($img.Height)")
    $img.Dispose()
}
$docs = @(
    @('docs/bible/99_decisions.md', '## 决策 #290'),
    @('docs/bible/03_rules.md', '路线秘技选择（决策 #290）'),
    @('docs/bible/05_ui_hud/role_select.md', 'can_select_ultimate'),
    @('docs/bible/11_assets.md', 'yinyang_daozhuan.png'),
    @('docs/handoff.md', '无能量角色')
)
foreach ($d in $docs) {
    $ok = (Get-Content (Join-Path $root $d[0]) -Raw -Encoding UTF8).Contains($d[1])
    Write-Output ("DOC[$($d[0])] key=$($d[1]) present=$ok")
}
$old = Select-String -Path 'scripts/*.gd', 'data/**/*.tres', 'data/*.tres', 'tests/*.gd', `
    'docs/setting/*.md', 'docs/bible/*.md', 'docs/bible/05_ui_hud/*.md', 'docs/handoff.md' `
    -Pattern '九世轮回身|罗刹焚世劫' -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -notmatch '99_decisions.md' }
Write-Output ("OLD_NAME_HITS=" + @($old).Count)
$diff = git diff --check 2>&1
Write-Output ("DIFF_CHECK_EXIT=" + $LASTEXITCODE)
if (git status --short -- readme.md) {
    Write-Output 'README_DIRTY'
} else {
    Write-Output 'README_UNCHANGED'
}
