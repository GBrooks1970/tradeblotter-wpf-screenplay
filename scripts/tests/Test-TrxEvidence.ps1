# Negative controls for scripts/TrxEvidence.psm1 (TB-CAND-01).
# Feeds each evidence check missing, empty and malformed input, and expects a failure that names
# the suite and the cause. A good file must pass. Exits 1 on any mismatch. No module dependency.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'TrxEvidence.psm1') -Force

$work = Join-Path ([IO.Path]::GetTempPath()) "trx-evidence-$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Path $work | Out-Null
$results = [System.Collections.Generic.List[object]]::new()

function Test-Case([string] $Label, [scriptblock] $Action, [string] $ExpectedError) {
    $message = $null
    try { & $Action } catch { $message = $_.Exception.Message }
    $ok = if ($ExpectedError) { $null -ne $message -and $message -match $ExpectedError } else { $null -eq $message }
    $results.Add([pscustomobject]@{ Case = $Label; Ok = $ok; Got = if ($message) { $message } else { '(passed)' } })
}
function New-Evidence([string] $Name, [object] $Content) {
    $path = Join-Path $work $Name
    if ($null -ne $Content) { [IO.File]::WriteAllText($path, [string]$Content) }
    return $path
}

try {
    $good = '<TestRun><ResultSummary outcome="Completed"><Counters total="10" executed="10" passed="10" failed="0" /></ResultSummary></TestRun>'
    $namespaced = '<?xml version="1.0" encoding="utf-8"?><TestRun id="x" xmlns="http://microsoft.com/schemas/VisualStudio/TeamTest/2010"><ResultSummary outcome="Completed"><Counters total="10" executed="10" passed="10" failed="0" error="0" /></ResultSummary></TestRun>'
    $trxCases = @(
        @{ Label = 'TRX: good file passes';            Content = $good;                                          Error = $null }
        @{ Label = 'TRX: missing file';                Content = $null;                                          Error = '^suite-x: TRX file not found \(' }
        @{ Label = 'TRX: empty file';                  Content = '';                                             Error = '^suite-x: TRX file is empty \(' }
        @{ Label = 'TRX: malformed XML';               Content = '<TestRun><ResultSummary>';                     Error = '^suite-x: TRX file is not valid XML \(' }
        @{ Label = 'TRX: no Counters element';         Content = '<TestRun><ResultSummary outcome="Completed" /></TestRun>'; Error = '^suite-x: expected one TestRun/ResultSummary/Counters element, found 0 \(' }
        @{ Label = 'TRX: two Counters elements';       Content = '<TestRun><ResultSummary><Counters total="10" executed="10" passed="10" /><Counters total="10" executed="10" passed="10" /></ResultSummary></TestRun>'; Error = '^suite-x: expected one TestRun/ResultSummary/Counters element, found 2 \(' }
        @{ Label = 'TRX: Counters without counts';     Content = '<TestRun><ResultSummary><Counters /></ResultSummary></TestRun>'; Error = "^suite-x: Counters attribute 'total' is missing or not a whole number \(" }
        @{ Label = 'TRX: non-numeric count';           Content = ($good -replace 'total="10"', 'total="ten"');   Error = "^suite-x: Counters attribute 'total' is missing or not a whole number \(" }
        @{ Label = 'TRX: wrong count';                 Content = ($good -replace '"10"', '"9"');                 Error = '^suite-x: expected 10 executed and passed; got total=9 executed=9 passed=9 \(' }
        # dotnet test writes TRX in the TeamTest namespace; the check must read it the same way.
        @{ Label = 'TRX: namespaced file passes';      Content = $namespaced;                                    Error = $null }
        @{ Label = 'TRX: namespaced with 2 failures';  Content = ($namespaced -replace 'passed="10"', 'passed="8"'); Error = '^suite-x: expected 10 executed and passed; got total=10 executed=10 passed=8 \(' }
    )
    $i = 0
    foreach ($case in $trxCases) {
        $path = New-Evidence "case$((++$i)).trx" $case.Content
        Test-Case $case.Label { Assert-TrxCounts -Path $path -Name 'suite-x' -Expected 10 }.GetNewClosure() $case.Error
    }

    # The header Reports.CsvText writes.
    $header = 'engine,mode,status,iteration,phase,started_utc,pid,startup_ms,lookup_mean_ms,sut_working_set_mib,detail'
    $row = 'flaui,Native,PASS,{0},measured,2026-12-13T00:00:00.0000000+00:00,1234,812.4,21.7,58.3,'
    $csvCases = @(
        @{ Label = 'samples: three measured PASS rows pass'; Content = ($header, ($row -f 1), ($row -f 2), ($row -f 3)) -join "`n"; Error = $null }
        @{ Label = 'samples: missing file';                  Content = $null;  Error = '^flaui benchmark: samples\.csv not found \(' }
        @{ Label = 'samples: empty file';                    Content = '';     Error = '^flaui benchmark: samples\.csv is empty \(' }
        @{ Label = 'samples: header only';                   Content = $header; Error = '^flaui benchmark: expected 3 measured PASS samples, found 0 \(' }
        @{ Label = 'samples: two rows';                      Content = ($header, ($row -f 1), ($row -f 2)) -join "`n"; Error = '^flaui benchmark: expected 3 measured PASS samples, found 2 \(' }
        @{ Label = 'samples: missing status column';         Content = ('engine,mode,iteration,phase', 'flaui,Native,1,measured') -join "`n"; Error = "^flaui benchmark: samples\.csv lacks column 'status' \(" }
        @{ Label = 'samples: flaui UNAVAILABLE rejected';    Content = ($header, 'flaui,Native,UNAVAILABLE,0,measured,2026-12-16T00:00:00.0000000+00:00,,,,unavailable', 'ranorex-mock,Mock,MOCK,1,measured,2026-12-16T00:00:00.0000000+00:00,,,,', 'ranorex,Native,UNAVAILABLE,0,measured,2026-12-16T00:00:00.0000000+00:00,,,,') -join "`n"; Error = '^flaui benchmark: expected 3 measured PASS samples, found 0 \(' }
    )
    foreach ($case in $csvCases) {
        $path = New-Evidence "case$((++$i)).csv" $case.Content
        Test-Case $case.Label { Assert-BenchmarkSamples -Path $path -Engine 'flaui' -Expected 3 }.GetNewClosure() $case.Error
    }
}
finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

foreach ($r in $results) {
    $mark = if ($r.Ok) { 'ok  ' } else { 'FAIL' }
    Write-Host ("{0} {1}" -f $mark, $r.Case)
    if (-not $r.Ok) { Write-Host "     got: $($r.Got)" }
}
$failed = @($results | Where-Object { -not $_.Ok }).Count
Write-Host ("TRX evidence tests: {0} passed, {1} failed, {2} total." -f ($results.Count - $failed), $failed, $results.Count)
if ($failed) { exit 1 }
exit 0
