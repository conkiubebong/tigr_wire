# Runs every tigr_wire check on a Windows x64 host.
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_tests.ps1 [-Daomai PATH] [-Fixtures DIR] [-NoTls] [-NoArm]
# 1. daomai run: test_json, test_frames, test_fixtures (contract fixtures), test_tcp (loopback)
# 2. windows-x64 native builds of the same, run, plus the leak gates (live must not grow with N)
# 3. ARM build gate (build only, nothing runs: no device): the pure core for android-arm64/armv7
# 4. tests\run_tls.ps1 -Native (mutual TLS, two processes)
param(
    [string]$Daomai = $(if ($env:DAOMAI) { $env:DAOMAI } else { 'daomai' }),
    [string]$Fixtures = 'E:/github/TigrAI/contracts/v1/fixtures',
    [string]$NetRoot = 'E:\github\tigr_net',
    [string]$ShaRoot = 'E:\github\tigr_sha256',
    [switch]$NoTls,
    [switch]$NoArm
)
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$bin = Join-Path $root 'work\bin'
New-Item -ItemType Directory -Force $bin | Out-Null
$canon = Join-Path $root 'work\canon'
New-Item -ItemType Directory -Force $canon | Out-Null
$fail = 0
$core = @('--path', $root, '--path', (Join-Path $root 'tests'))
$tests = [ordered]@{
    'test_json'     = $core
    'test_frames'   = $core
    'test_fixtures' = $core + @('--path', $ShaRoot)
    'test_tcp'      = $core + @('--path', $NetRoot)
}
$targs = @{ 'test_frames' = @($Fixtures); 'test_fixtures' = @($Fixtures, ($canon -replace '\\', '/')) }
foreach ($t in $tests.Keys) {
    Write-Host "== $t (daomai run)"
    $p = $tests[$t]; $a = @(); if ($targs.ContainsKey($t)) { $a = $targs[$t] }
    & $Daomai run @p "tests/$t.tg" @a | Select-String -Pattern 'passed|FAIL'
    if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $t (run)"; $fail++ }
}
foreach ($t in $tests.Keys) {
    Write-Host "== $t (windows-x64 native)"
    $p = $tests[$t]; $a = @(); if ($targs.ContainsKey($t)) { $a = $targs[$t] }
    & $Daomai build @p "tests/$t.tg" -o "$bin\$t.exe" --target windows-x64
    if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $t (build)"; $fail++; continue }
    & "$bin\$t.exe" @a | Select-String -Pattern 'passed|FAIL'
    if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $t (native)"; $fail++ }
}
foreach ($g in @(@('leak_check', $core), @('leak_tcp', ($core + @('--path', $NetRoot))))) {
    $name = $g[0]; $p = $g[1]
    Write-Host "== $name (live blocks must not grow with N)"
    & $Daomai build @p "tests/$name.tg" -o "$bin\$name.exe" --target windows-x64 --mem-stats
    if ($LASTEXITCODE -ne 0) { $fail++; continue }
    $small = (& "$bin\$name.exe" 10 2>&1 | Out-String); $big = (& "$bin\$name.exe" 1000 2>&1 | Out-String)
    $l1 = [int][regex]::Match($small, 'live=(\d+)').Groups[1].Value; $l2 = [int][regex]::Match($big, 'live=(\d+)').Groups[1].Value
    Write-Host "live N=10: $l1, N=1000: $l2"
    if ($l2 -ne $l1) { Write-Host "FAILED ${name}: live grows"; $fail++ }
}
if (-not $NoArm) {
    foreach ($target in 'android-arm64', 'android-armv7') {
        foreach ($t in 'test_json', 'test_frames', 'leak_check') {
            Write-Host "== $t ($target, build only)"
            & $Daomai build @core "tests/$t.tg" -o "$bin\$t-$target" --target $target
            if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $t ($target build)"; $fail++ }
        }
    }
}
if (-not $NoTls) {
    Write-Host '== test_tls (windows-x64 native, two processes)'
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'run_tls.ps1') -Daomai $Daomai -Native
    if ($LASTEXITCODE -ne 0) { $fail++ }
}
if ($fail -gt 0) { Write-Host "FAILED: $fail"; exit 1 }
Write-Host 'ALL PASSED'
