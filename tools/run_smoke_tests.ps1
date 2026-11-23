#Requires -Version 5.1
<#
.SYNOPSIS
统一冒烟测试入口：自动扫描 tests/*_smoke.gd，逐个在独立进程里跑，按输出判定。

.DESCRIPTION
判定口径（与 docs/handoff.md 第 5 节一致）：
- PASS    —— 输出里出现 `test passed`
- FAIL    —— 进程正常结束但没有 `test passed`
- TIMEOUT —— 超过 -TimeoutSeconds 仍未结束，已强制结束进程
- NOT_RUN —— 被 -Only 排除，或进程无法启动（如 Godot 路径不存在）

测试清单**自动扫描**，不写死数量；新增测试文件后无需改本脚本。

.EXAMPLE
pwsh -File tools/run_smoke_tests.ps1 -List

.EXAMPLE
pwsh -File tools/run_smoke_tests.ps1 -Only enemy_combat,in_game -TimeoutSeconds 240
#>
[CmdletBinding()]
param(
    [string[]]$Only,
    [int]$TimeoutSeconds = 180,
    [string]$GodotPath = $env:GODOT_PATH,
    [switch]$List,
    [switch]$KeepLogs
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$testsDir = Join-Path $repoRoot 'tests'

if (-not (Test-Path $testsDir)) {
    throw "找不到测试目录：$testsDir"
}

$testFiles = Get-ChildItem -Path $testsDir -Filter '*_smoke.gd' -File | Sort-Object Name
if ($testFiles.Count -eq 0) {
    throw "在 $testsDir 没有找到任何 *_smoke.gd"
}

$names = $testFiles | ForEach-Object { $_.BaseName -replace '_smoke$', '' }

if ($List) {
    "可用冒烟测试（共 $($names.Count) 项，自动扫描）："
    $names | ForEach-Object { "  - $_" }
    exit 0
}

if ([string]::IsNullOrWhiteSpace($GodotPath)) {
    $candidates = @(
        'D:\Godot\Godot_v4.7.2-stable_win64_console.exe',
        'D:\Godot\Godot_v4.7.2-stable_win64.exe'
    )
    $GodotPath = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
}

$selected = if ($Only) {
    # 兼容两种写法：`-Only a,b`（-File 传进来是一整串）与 `-Only a -Only b`。
    $wanted = $Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }
    $unknown = $wanted | Where-Object { $names -notcontains $_ }
    if ($unknown) { throw "未知的测试名：$($unknown -join ', ')。用 -List 查看可用项。" }
    $wanted
} else {
    $names
}

if (Test-Path $GodotPath) {
    $godotReady = $true
} else {
    $godotReady = $false
    Write-Warning "找不到 Godot 可执行文件（$GodotPath）。所有测试将记为 NOT_RUN；可用 -GodotPath 指定。"
}

$logDir = Join-Path ([System.IO.Path]::GetTempPath()) ("shanhai_smoke_" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

$results = [System.Collections.Generic.List[object]]::new()

foreach ($name in $names) {
    if ($selected -notcontains $name) {
        $results.Add([pscustomobject]@{ Name = $name; Result = 'NOT_RUN'; Seconds = 0; Detail = '未选中' })
        continue
    }

    if (-not $godotReady) {
        $results.Add([pscustomobject]@{ Name = $name; Result = 'NOT_RUN'; Seconds = 0; Detail = 'Godot 未找到' })
        continue
    }

    $scriptPath = "res://tests/$($name)_smoke.gd"
    $outFile = Join-Path $logDir "$name.out.txt"
    $errFile = Join-Path $logDir "$name.err.txt"
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

    # 输出直接落文件，避免管道阻塞；进程独立，互不影响。
    # Start-Process joins array values with spaces; quote project paths so workspaces
    # such as `Program Files` are passed to Godot as one argument.
    $process = Start-Process -FilePath $GodotPath `
        -ArgumentList @('--headless', '--path', ('"' + $repoRoot + '"'), '--script', $scriptPath) `
        -WorkingDirectory $repoRoot `
        -RedirectStandardOutput $outFile `
        -RedirectStandardError $errFile `
        -NoNewWindow -PassThru

    $timedOut = $false
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
        $timedOut = $true
        try { $process.Kill() } catch { }
        $process.WaitForExit(10000) | Out-Null
    }
    $stopwatch.Stop()
    $seconds = [math]::Round($stopwatch.Elapsed.TotalSeconds, 1)

    $output = ''
    foreach ($file in @($outFile, $errFile)) {
        if (Test-Path $file) { $output += (Get-Content -Path $file -Raw -ErrorAction SilentlyContinue) }
    }

    if ($timedOut) {
        $result = 'TIMEOUT'
        $detail = "超过 $TimeoutSeconds 秒，已结束进程"
    } elseif ($output -match 'test passed') {
        $result = 'PASS'
        $detail = ''
    } else {
        $result = 'FAIL'
        $errorLine = ($output -split "`r?`n" | Where-Object { $_ -match 'SCRIPT ERROR|Parse Error|assert|Assertion|ERROR:' } | Select-Object -First 1)
        $detail = if ($errorLine) { $errorLine.Trim() } else { "无 'test passed' 输出" }
    }

    $results.Add([pscustomobject]@{ Name = $name; Result = $result; Seconds = $seconds; Detail = $detail })
    "{0,-8} {1,-22} {2,6}s  {3}" -f $result, $name, $seconds, $detail
}

$pass = @($results | Where-Object Result -eq 'PASS').Count
$fail = @($results | Where-Object Result -eq 'FAIL').Count
$timeout = @($results | Where-Object Result -eq 'TIMEOUT').Count
$notRun = @($results | Where-Object Result -eq 'NOT_RUN').Count
$ran = @($results | Where-Object { $_.Result -ne 'NOT_RUN' }).Count

""
"合计 {0} 项：PASS {1} / FAIL {2} / TIMEOUT {3} / NOT_RUN {4}" -f $results.Count, $pass, $fail, $timeout, $notRun
if ($ran -gt 0) {
    "运行了 $ran 项（`-Only` 之外的项不参与判定）。"
}

if ($KeepLogs -or ($fail + $timeout) -gt 0) {
    "日志目录：$logDir"
} else {
    Remove-Item -Path $logDir -Recurse -Force -ErrorAction SilentlyContinue
}

if (($fail + $timeout) -gt 0) { exit 1 }
exit 0
