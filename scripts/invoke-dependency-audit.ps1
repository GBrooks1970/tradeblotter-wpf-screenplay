[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('npm', 'nuget')][string] $Stack,
    [string] $EvidenceRoot = '',
    [string] $PolicyPath = '',
    [switch] $SkipRestore
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoPath = Split-Path $PSScriptRoot -Parent
Import-Module (Join-Path $PSScriptRoot 'DependencyAudit.psm1') -Force

if ([string]::IsNullOrWhiteSpace($EvidenceRoot)) {
    $EvidenceRoot = Join-Path $repoPath "TestResults/dependency-audit/$Stack"
} elseif (-not [IO.Path]::IsPathRooted($EvidenceRoot)) {
    $EvidenceRoot = Join-Path $repoPath $EvidenceRoot
}
$EvidenceRoot = [IO.Path]::GetFullPath($EvidenceRoot)

if ([string]::IsNullOrWhiteSpace($PolicyPath)) {
    $PolicyPath = Join-Path $repoPath '.github/dependency-audit-policy.json'
} elseif (-not [IO.Path]::IsPathRooted($PolicyPath)) {
    $PolicyPath = Join-Path $repoPath $PolicyPath
}
$PolicyPath = [IO.Path]::GetFullPath($PolicyPath)

New-Item -ItemType Directory -Path $EvidenceRoot -Force | Out-Null
$nativeReport = Join-Path $EvidenceRoot 'dependency-audit-native.json'
$stderrReport = Join-Path $EvidenceRoot 'dependency-audit-stderr.txt'
$summaryPath = Join-Path $EvidenceRoot 'dependency-audit-summary.json'

$tool = if ($Stack -eq 'npm') { 'npm-audit' } else { 'nuget-audit' }
$nativeExitCode = 127
$stderrLines = [Collections.Generic.List[string]]::new()

Push-Location $repoPath
try {
    if ($Stack -eq 'npm') {
        $stdoutLines = @()
        $tempErr = Join-Path $EvidenceRoot 'npm-stderr.tmp'
        try {
            $stdoutLines = @(& npm audit --package-lock-only --json --prefix tools/winappdriver 2> $tempErr)
            $nativeExitCode = $LASTEXITCODE
        } catch {
            $stderrLines.Add($_.Exception.Message)
        } finally {
            if (Test-Path -LiteralPath $tempErr) {
                foreach ($line in Get-Content -LiteralPath $tempErr -Encoding UTF8) { $stderrLines.Add($line) }
                Remove-Item -LiteralPath $tempErr -Force -ErrorAction SilentlyContinue
            }
        }
        $nativeText = $stdoutLines -join [Environment]::NewLine
        [IO.File]::WriteAllText($nativeReport, $nativeText + [Environment]::NewLine)
    } else {
        $projects = @(
            'src/TradeBlotter.Sut/TradeBlotter.Sut.csproj',
            'probes/TradeBlotter.Probe/TradeBlotter.Probe.csproj',
            'src/TradeBlotter.Framework/TradeBlotter.Framework.csproj',
            'src/TradeBlotter.Screenplay/TradeBlotter.Screenplay.csproj',
            'tests/TradeBlotter.Framework.Tests/TradeBlotter.Framework.Tests.csproj',
            'tests/TradeBlotter.Screenplay.Tests/TradeBlotter.Screenplay.Tests.csproj',
            'tests/TradeBlotter.Specs/TradeBlotter.Specs.csproj',
            'src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj',
            'tools/TradeBlotter.Benchmarks/TradeBlotter.Benchmarks.csproj',
            'tests/TradeBlotter.Benchmarks.Tests/TradeBlotter.Benchmarks.Tests.csproj'
        )
        $combinedProjects = [Collections.Generic.List[object]]::new()
        $failedProject = $false
        $nativeExitCode = 0
        $tempErr = Join-Path $EvidenceRoot 'nuget-stderr.tmp'
        try {
            foreach ($project in $projects) {
                if (-not $SkipRestore) {
                    $null = & dotnet restore $project --verbosity quiet 2> $tempErr
                    $restoreExit = $LASTEXITCODE
                    if (Test-Path -LiteralPath $tempErr) {
                        foreach ($line in Get-Content -LiteralPath $tempErr -Encoding UTF8) { $stderrLines.Add("[$project restore] $line") }
                        Remove-Item -LiteralPath $tempErr -Force -ErrorAction SilentlyContinue
                    }
                    if ($restoreExit -ne 0) {
                        $stderrLines.Add("[$project] dotnet restore failed with exit $restoreExit")
                        $nativeExitCode = $restoreExit
                        $failedProject = $true
                        break
                    }
                }
                $projectStdout = @(& dotnet list $project package --vulnerable --include-transitive --format json 2> $tempErr)
                $listExit = $LASTEXITCODE
                if (Test-Path -LiteralPath $tempErr) {
                    foreach ($line in Get-Content -LiteralPath $tempErr -Encoding UTF8) { $stderrLines.Add("[$project list] $line") }
                    Remove-Item -LiteralPath $tempErr -Force -ErrorAction SilentlyContinue
                }
                if ($listExit -ne 0) {
                    $stderrLines.Add("[$project] dotnet list failed with exit $listExit")
                    $nativeExitCode = $listExit
                    $failedProject = $true
                    [IO.File]::WriteAllText($nativeReport, ($projectStdout -join [Environment]::NewLine) + [Environment]::NewLine)
                    break
                }
                $projectRaw = $projectStdout -join [Environment]::NewLine
                try {
                    $doc = $projectRaw | ConvertFrom-Json
                    if ($null -eq $doc.PSObject.Properties['projects'] -or @($doc.projects).Count -eq 0) {
                        throw "[$project] dotnet list JSON lacked projects array"
                    }
                    foreach ($entry in @($doc.projects)) {
                        $combinedProjects.Add($entry)
                    }
                } catch {
                    $stderrLines.Add("[$project] $($_.Exception.Message)")
                    $nativeExitCode = 1
                    $failedProject = $true
                    [IO.File]::WriteAllText($nativeReport, $projectRaw + [Environment]::NewLine)
                    break
                }
            }
            if (-not $failedProject) {
                $merged = [ordered]@{
                    version    = 1
                    parameters = '--vulnerable --include-transitive'
                    projects   = @($combinedProjects)
                }
                [IO.File]::WriteAllText($nativeReport, ($merged | ConvertTo-Json -Depth 10) + [Environment]::NewLine)
            }
        } finally {
            Remove-Item -LiteralPath $tempErr -Force -ErrorAction SilentlyContinue
        }
    }
} finally {
    Pop-Location
}

if ($stderrLines.Count -eq 0) {
    $stderrLines.Add('(no stderr output)')
}
[IO.File]::WriteAllText($stderrReport, ($stderrLines -join [Environment]::NewLine) + [Environment]::NewLine)

$summary = Test-DependencyAuditReport `
    -Stack $Stack `
    -Tool $tool `
    -NativeReport $nativeReport `
    -NativeExitCode $nativeExitCode `
    -PolicyPath $PolicyPath `
    -SummaryPath $summaryPath

Write-Host "Dependency audit: stack=$($summary.stack) tool=$($summary.tool) status=$($summary.status) findings=$($summary.findingCount) blocking=$($summary.blockingFindingCount) unexcepted=$($summary.unexceptedFindingCount)"
if ($summary.toolError) {
    Write-Host "  Tool error: $($summary.toolError)"
}
foreach ($errorMessage in @($summary.policyErrors)) {
    Write-Host "  Policy error: $errorMessage"
}
foreach ($finding in @($summary.findings)) {
    Write-Host "  Finding: $($finding.id) $($finding.package) $($finding.installedVersion) [$($finding.severity)]"
}

if ($summary.status -eq 'fail') {
    exit 1
}
exit 0
