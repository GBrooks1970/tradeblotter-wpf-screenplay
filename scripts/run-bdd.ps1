[CmdletBinding(PositionalBinding = $false)]
param(
    [ValidateSet('flaui', 'wincore')][string] $Driver = 'flaui',
    [switch] $Benchmark,
    [Parameter(Position = 0, ValueFromRemainingArguments)][string[]] $Options = @()
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
foreach ($option in $Options) {
    if ($option -notmatch '^--driver=(flaui|wincore)$') { throw "Unknown option: $option" }
    $Driver = $Matches[1]
}
if (-not $IsWindows) { throw 'Windows is required.' }
$repo = Split-Path $PSScriptRoot -Parent
Import-Module (Join-Path $PSScriptRoot 'TrxEvidence.psm1') -Force
$run = Join-Path $repo "TestResults/$Driver/$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Path $run -Force | Out-Null
$oldDriver = $env:TRADEBLOTTER_DRIVER
$oldHome = $env:APPIUM_HOME
$oldDiagnostics = $env:TRADEBLOTTER_DIAGNOSTICS_DIRECTORY
$owned = [System.Collections.Generic.List[System.Diagnostics.Process]]::new()
function Start-Owned([string] $File, [string[]] $Arguments, [string] $Name) {
    $process = Start-Process -FilePath $File -ArgumentList $Arguments -PassThru -WindowStyle Hidden -WorkingDirectory $repo -RedirectStandardOutput "$run/$Name.stdout.log" -RedirectStandardError "$run/$Name.stderr.log"
    $owned.Add($process)
    return $process
}
function Wait-Server([System.Diagnostics.Process] $Process, [string] $Url) {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    while ($timer.Elapsed.TotalSeconds -lt 45) {
        if ($Process.HasExited) { throw "Server PID $($Process.Id) exited. See $run." }
        try {
            Invoke-RestMethod -Uri $Url -TimeoutSec 2 | Out-Null
            return
        } catch { Start-Sleep -Milliseconds 250 }
    }
    throw "Server readiness timed out: $Url. See $run."
}
Push-Location $repo
try {
    $env:TRADEBLOTTER_DRIVER = $Driver
    $env:TRADEBLOTTER_DIAGNOSTICS_DIRECTORY = Join-Path $run 'desktop'
    if ($Driver -eq 'wincore') {
        if (Get-NetTCPConnection -LocalPort 4723 -State Listen -ErrorAction SilentlyContinue) { throw 'Port 4723 is already owned. Refusing to reuse or stop that server.' }
        $appium = Join-Path $repo 'tools/wincore/node_modules/appium/build/lib/main.js'
        if (-not (Test-Path $appium)) { throw 'Run npm ci --prefix tools/wincore first.' }
        $env:APPIUM_HOME = Join-Path $run 'appium-home'
        $driverPath = Join-Path $repo 'tools/wincore/node_modules/appium-wincore-driver'
        & node $appium driver install --source=local $driverPath
        if ($LASTEXITCODE -ne 0) { throw 'Appium WinCore driver registration failed.' }
        $server = Start-Owned (Get-Command node).Source @(('"' + $appium + '"'),'--address','127.0.0.1','--port','4723','--base-path','/') 'appium'
        Wait-Server $server 'http://127.0.0.1:4723/status'
    }
    & dotnet test tests/TradeBlotter.Specs/TradeBlotter.Specs.csproj --configuration Release --filter 'FullyQualifiedName~TradeBlotter.Specs.Features.' --results-directory $run --logger 'trx;LogFileName=bdd.trx' --logger 'console;verbosity=normal' --blame-hang-timeout 90s --blame-hang-dump-type none
    if ($LASTEXITCODE -ne 0) { throw "BDD failed for $Driver. See $run." }
    Assert-TrxCounts -Path "$run/bdd.trx" -Name 'bdd' -Expected 10
    Write-Host "VERIFIED ${Driver}: 10/10 unchanged BDD scenarios passed."
    if ($Benchmark) {
        $benchmarkDrivers = if ($Driver -eq 'wincore') { @('flaui','wincore','ranorex-mock','ranorex') } else { @('flaui','ranorex-mock','ranorex') }
        & "$PSScriptRoot/run-benchmarks.ps1" -Drivers $benchmarkDrivers -AllowUnavailable -Output (Join-Path $run 'benchmark')
        # This job promises a native sample for its selected driver. The allowed
        # unavailable row is Ranorex only, not a way to hide failed prerequisites.
        Assert-BenchmarkSamples -Path (Join-Path $run 'benchmark/samples.csv') -Engine $Driver -Expected 3
    }
}
finally {
    $cleanupErrors = @()
    foreach ($process in $owned) {
        try {
            if (-not $process.HasExited) {
                $process.Kill($true)
                if (-not $process.WaitForExit(5000)) { throw "Owned server PID $($process.Id) did not exit." }
            }
        } catch { $cleanupErrors += $_ }
        finally { $process.Dispose() }
    }
    $remaining = @(Get-Process -Name TradeBlotter.Sut -ErrorAction SilentlyContinue)
    if ($remaining.Count -ne 0) { $cleanupErrors += "SUT processes remain after tests: $($remaining.Id -join ', ')" }
    $env:TRADEBLOTTER_DRIVER = $oldDriver
    $env:APPIUM_HOME = $oldHome
    $env:TRADEBLOTTER_DIAGNOSTICS_DIRECTORY = $oldDiagnostics
    Pop-Location
    if ($cleanupErrors.Count) { throw ($cleanupErrors -join [Environment]::NewLine) }
    Write-Host 'Owned automation server stopped.'
}
