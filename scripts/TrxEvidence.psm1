# Shared evidence checks for scripts/verify-ci.ps1 and scripts/run-bdd.ps1 (TB-CAND-01).
# Each check fails with "<suite>: <cause> (<path>)" so a broken gate names what went wrong.
# Tests: scripts/tests/Test-TrxEvidence.ps1, run first by verify-ci.ps1.
# A module does not inherit the caller's strict mode or error preference, so set both here.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-TrxCounts {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string] $Path,
        [Parameter(Mandatory)][string] $Name,
        [Parameter(Mandatory)][int] $Expected
    )
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "${Name}: TRX file not found ($Path)" }
    $text = [IO.File]::ReadAllText($Path)
    if ([string]::IsNullOrWhiteSpace($text)) { throw "${Name}: TRX file is empty ($Path)" }
    $trx = [xml]::new()
    try { $trx.LoadXml($text) }
    catch { throw "${Name}: TRX file is not valid XML ($Path): $($_.Exception.InnerException.Message ?? $_.Exception.Message)" }

    # The TRX namespace varies by writer; match on local names.
    $counters = @($trx.SelectNodes("/*[local-name()='TestRun']/*[local-name()='ResultSummary']/*[local-name()='Counters']"))
    if ($counters.Count -ne 1) {
        throw "${Name}: expected one TestRun/ResultSummary/Counters element, found $($counters.Count) ($Path)"
    }
    $values = @{}
    foreach ($attribute in 'total', 'executed', 'passed') {
        $raw = $counters[0].GetAttribute($attribute)
        $number = 0
        if ([string]::IsNullOrEmpty($raw) -or -not [int]::TryParse($raw, [ref] $number) -or $number -lt 0) {
            throw "${Name}: Counters attribute '$attribute' is missing or not a whole number ($Path)"
        }
        $values[$attribute] = $number
    }
    if ($values.total -ne $Expected -or $values.executed -ne $Expected -or $values.passed -ne $Expected) {
        throw "${Name}: expected $Expected executed and passed; got total=$($values.total) executed=$($values.executed) passed=$($values.passed) ($Path)"
    }
}

function Assert-BenchmarkSamples {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string] $Path,
        [Parameter(Mandatory)][string] $Engine,
        [int] $Expected = 3
    )
    $name = "$Engine benchmark"
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "${name}: samples.csv not found ($Path)" }
    $text = [IO.File]::ReadAllText($Path)
    if ([string]::IsNullOrWhiteSpace($text)) { throw "${name}: samples.csv is empty ($Path)" }
    $header = @(($text -split "\r?\n", 2)[0].Split(',') | ForEach-Object { $_.Trim('"', ' ') })
    foreach ($column in 'engine', 'phase', 'status') {
        if ($header -notcontains $column) { throw "${name}: samples.csv lacks column '$column' ($Path)" }
    }
    $samples = @(Import-Csv -LiteralPath $Path)
    $measured = @($samples | Where-Object { $_.engine -eq $Engine -and $_.phase -eq 'measured' -and $_.status -eq 'PASS' }).Count
    if ($measured -ne $Expected) {
        throw "${name}: expected $Expected measured PASS samples, found $measured ($Path)"
    }
}

Export-ModuleMember -Function Assert-TrxCounts, Assert-BenchmarkSamples
