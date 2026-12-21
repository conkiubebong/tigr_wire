# Runs tests/test_tls.tg as two processes (coordinator server, worker client) on loopback.
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_tls.ps1 [-Daomai PATH] [-Native]
# Needs the tigr_tls checkout and its installed test dependencies (tigr_tls\work\env\modules,
# created by tigr_tls's own tests\deps.ps1) plus the tigr_x509, tigr_rsa and tigr_p384 checkouts.
param(
    [string]$Daomai = $(if ($env:DAOMAI) { $env:DAOMAI } else { 'daomai' }),
    [string]$TlsRoot = 'E:\github\tigr_tls',
    [switch]$Native
)
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path $root 'work\tls-run'
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
New-Item -ItemType Directory -Force $work | Out-Null
$paths = @('--path', $root, '--path', (Join-Path $root 'tests'), '--path', $TlsRoot)
foreach ($s in 'tigr_x509', 'tigr_rsa', 'tigr_p384') { $paths += @('--path', (Join-Path (Split-Path $TlsRoot -Parent) $s)) }
foreach ($d in Get-ChildItem (Join-Path $TlsRoot 'work\env\modules') -Directory) { $paths += @('--path', $d.FullName) }
$test = Join-Path $root 'tests\test_tls.tg'
if ($Native) {
    $exe = Join-Path $work 'test_tls.exe'
    & $Daomai build @paths $test -o $exe
    if ($LASTEXITCODE -ne 0) { Write-Host 'build failed'; exit 1 }
    $srvArgs = @('server', $work); $cliArgs = @('client', $work); $prog = $exe
} else {
    $prog = $Daomai
    $srvArgs = @('run') + $paths + @($test, 'server', $work)
    $cliArgs = @('run') + $paths + @($test, 'client', $work)
}
$srv = Start-Process -FilePath $prog -ArgumentList $srvArgs -NoNewWindow -PassThru -RedirectStandardOutput (Join-Path $work 'server.out') -RedirectStandardError (Join-Path $work 'server.err')
$null = $srv.Handle   # keeps ExitCode readable after the process ends (PowerShell 5.1)
& $prog @cliArgs
$cli = $LASTEXITCODE
$null = $srv.WaitForExit(180000)
if (-not $srv.HasExited) { $srv.Kill(); Write-Host 'server timed out' }
Write-Host '--- server output'
Get-Content (Join-Path $work 'server.out')
Get-Content (Join-Path $work 'server.err') -ErrorAction SilentlyContinue
$srvCode = $srv.ExitCode
Write-Host "client exit $cli, server exit $srvCode"
if ($cli -ne 0 -or $srvCode -ne 0) { exit 1 }
Write-Host 'TLS PASSED'
