# Negative controls for scripts/DependencyAudit.psm1 (TB-MAINT-01).
# Feeds synthetic npm/NuGet JSON reports and policy fixtures to Test-DependencyAuditReport,
# verifying fail-closed behaviour on High/Critical advisories, malformed/empty outputs,
# tool outages, expired exceptions and unmatched active exceptions. Exits 1 on any mismatch.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'DependencyAudit.psm1') -Force

$work = Join-Path ([IO.Path]::GetTempPath()) "dep-audit-$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Path $work | Out-Null
$results = [System.Collections.Generic.List[object]]::new()
$asOf = [datetime]::SpecifyKind([datetime]'2026-12-16T00:00:00Z', [DateTimeKind]::Utc)

function New-Fixture([string] $Name, [object] $Content) {
    $path = Join-Path $work $Name
    if ($null -ne $Content) { [IO.File]::WriteAllText($path, [string]$Content) }
    return $path
}

function Test-Case([string] $Label, [scriptblock] $Assert) {
    $ok = $false
    $detail = '(passed)'
    try {
        $reason = & $Assert
        if ([string]::IsNullOrEmpty($reason)) { $ok = $true }
        else { $detail = $reason }
    } catch {
        $detail = $_.Exception.Message
    }
    $results.Add([pscustomobject]@{ Case = $Label; Ok = $ok; Got = $detail })
}

try {
    $cleanPolicy = New-Fixture 'policy-clean.json' '{"schemaVersion":1,"blockAtOrAbove":"high","maximumExceptionDays":14,"exceptions":[]}'
    $cleanNpm = New-Fixture 'npm-clean.json' '{"auditReportVersion":2,"vulnerabilities":{}}'
    $highNpm = New-Fixture 'npm-high.json' '{"auditReportVersion":2,"vulnerabilities":{"ws":{"name":"ws","severity":"high","range":"8.0.0 - 8.22.2","via":[{"source":1,"name":"ws","severity":"high","url":"https://github.com/advisories/GHSA-37g9-w4hg-h9qr"}]}}}'
    $criticalNpm = New-Fixture 'npm-critical.json' '{"auditReportVersion":2,"vulnerabilities":{"shell-quote":{"name":"shell-quote","severity":"critical","range":"1.8.4 - 1.10.0","via":[{"source":2,"name":"shell-quote","severity":"critical","url":"https://github.com/advisories/GHSA-pqg4-j6r4-53mv"}]}}}'
    $moderateNpm = New-Fixture 'npm-moderate.json' '{"auditReportVersion":2,"vulnerabilities":{"glob":{"name":"glob","severity":"moderate","range":"<=14.0.5","via":[{"source":3,"name":"glob","severity":"moderate","url":"https://github.com/advisories/GHSA-3g3m-2fjr-6pw4"}]}}}'
    $malformedJson = New-Fixture 'malformed.json' '{not-json'
    $emptyFile = New-Fixture 'empty.json' ''
    $missingFile = Join-Path $work 'does-not-exist.json'

    $cleanNuget = New-Fixture 'nuget-clean.json' '{"version":1,"projects":[{"path":"a.csproj","frameworks":[{"framework":"net9.0-windows7.0"}]}]}'
    $highNuget = New-Fixture 'nuget-high.json' '{"version":1,"projects":[{"path":"a.csproj","frameworks":[{"framework":"net9.0-windows7.0","transitivePackages":[{"id":"System.Text.Json","resolvedVersion":"10.0.11","vulnerabilities":[{"severity":"High","advisoryurl":"https://github.com/advisories/GHSA-jhxf-6qff-p2jg"}]}]}]}]}'
    $emptyProjectsNuget = New-Fixture 'nuget-empty-projects.json' '{"version":1,"projects":[]}'

    $activeExceptionPolicy = New-Fixture 'policy-active.json' '{"schemaVersion":1,"blockAtOrAbove":"high","maximumExceptionDays":14,"exceptions":[{"kind":"vulnerability","stack":"npm","id":"GHSA-37g9-w4hg-h9qr","package":"ws","owner":"Gary Brooks","reason":"Temporary pin wait","approvedBy":"Gary Brooks","introducedOn":"2026-12-10","expiresOn":"2026-12-20"}]}'
    $expiredExceptionPolicy = New-Fixture 'policy-expired.json' '{"schemaVersion":1,"blockAtOrAbove":"high","maximumExceptionDays":14,"exceptions":[{"kind":"vulnerability","stack":"npm","id":"GHSA-37g9-w4hg-h9qr","package":"ws","owner":"Gary Brooks","reason":"Expired waiver","approvedBy":"Gary Brooks","introducedOn":"2026-12-01","expiresOn":"2026-12-10"}]}'
    $tooLongExceptionPolicy = New-Fixture 'policy-toolong.json' '{"schemaVersion":1,"blockAtOrAbove":"high","maximumExceptionDays":14,"exceptions":[{"kind":"vulnerability","stack":"npm","id":"GHSA-37g9-w4hg-h9qr","package":"ws","owner":"Gary Brooks","reason":"Too long","approvedBy":"Gary Brooks","introducedOn":"2026-12-10","expiresOn":"2026-12-30"}]}'

    Test-Case 'npm: clean report passes' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $cleanNpm -NativeExitCode 0 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'pass' -or $s.findingCount -ne 0) { "expected pass/0, got $($s.status)/$($s.findingCount)" }
    }
    Test-Case 'npm: high advisory fails' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $highNpm -NativeExitCode 1 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or $s.unexceptedFindingCount -ne 1) { "expected fail/1, got $($s.status)/$($s.unexceptedFindingCount)" }
    }
    Test-Case 'npm: critical advisory fails' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $criticalNpm -NativeExitCode 1 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or $s.unexceptedFindingCount -ne 1) { "expected fail/1, got $($s.status)/$($s.unexceptedFindingCount)" }
    }
    Test-Case 'npm: moderate advisory below high threshold passes' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $moderateNpm -NativeExitCode 1 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'pass' -or $s.findingCount -ne 1 -or $s.blockingFindingCount -ne 0) { "expected pass/1/0, got $($s.status)/$($s.findingCount)/$($s.blockingFindingCount)" }
    }
    Test-Case 'npm: non-zero exit with zero findings fails as outage' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $cleanNpm -NativeExitCode 1 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or $s.toolStatus -ne 'outage') { "expected fail/outage, got $($s.status)/$($s.toolStatus)" }
    }
    Test-Case 'npm: malformed JSON fails closed' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $malformedJson -NativeExitCode 0 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or $s.toolStatus -ne 'outage') { "expected fail/outage, got $($s.status)/$($s.toolStatus)" }
    }
    Test-Case 'npm: empty report fails closed' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $emptyFile -NativeExitCode 1 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or $s.toolStatus -ne 'outage' -or $s.toolError -notmatch 'empty') { "expected fail/outage/empty, got $($s.status)/$($s.toolStatus)/$($s.toolError)" }
    }
    Test-Case 'npm: missing report fails closed' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $missingFile -NativeExitCode 1 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or $s.toolStatus -ne 'outage' -or $s.toolError -notmatch 'not found') { "expected fail/outage/not found, got $($s.status)/$($s.toolStatus)/$($s.toolError)" }
    }
    Test-Case 'nuget: clean report passes' {
        $s = Test-DependencyAuditReport -Stack nuget -Tool nuget-audit -NativeReport $cleanNuget -NativeExitCode 0 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'pass' -or $s.findingCount -ne 0) { "expected pass/0, got $($s.status)/$($s.findingCount)" }
    }
    Test-Case 'nuget: high transitive advisory fails' {
        $s = Test-DependencyAuditReport -Stack nuget -Tool nuget-audit -NativeReport $highNuget -NativeExitCode 0 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or $s.unexceptedFindingCount -ne 1) { "expected fail/1, got $($s.status)/$($s.unexceptedFindingCount)" }
    }
    Test-Case 'nuget: empty projects array fails closed' {
        $s = Test-DependencyAuditReport -Stack nuget -Tool nuget-audit -NativeReport $emptyProjectsNuget -NativeExitCode 0 -PolicyPath $cleanPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or $s.toolStatus -ne 'outage') { "expected fail/outage, got $($s.status)/$($s.toolStatus)" }
    }
    Test-Case 'policy: valid active exception marks blocking finding excepted' {
        $summaryOut = Join-Path $work 'summary-excepted.json'
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $highNpm -NativeExitCode 1 -PolicyPath $activeExceptionPolicy -SummaryPath $summaryOut -AsOfDate $asOf
        if ($s.status -ne 'excepted' -or $s.exceptedFindingCount -ne 1 -or $s.unexceptedFindingCount -ne 0 -or -not (Test-Path -LiteralPath $summaryOut)) { "expected excepted/1/0 + file, got $($s.status)/$($s.exceptedFindingCount)/$($s.unexceptedFindingCount)" }
    }
    Test-Case 'policy: expired exception fails' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $highNpm -NativeExitCode 1 -PolicyPath $expiredExceptionPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or (@($s.policyErrors) -join ' ') -notmatch 'expired on') { "expected fail + expired on, got $($s.status) / $(@($s.policyErrors) -join '; ')" }
    }
    Test-Case 'policy: exception exceeding maximumExceptionDays fails' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $highNpm -NativeExitCode 1 -PolicyPath $tooLongExceptionPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or (@($s.policyErrors) -join ' ') -notmatch 'maximum is 14') { "expected fail + maximum is 14, got $($s.status) / $(@($s.policyErrors) -join '; ')" }
    }
    Test-Case 'policy: unmatched active exception fails' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $cleanNpm -NativeExitCode 0 -PolicyPath $activeExceptionPolicy -AsOfDate $asOf
        if ($s.status -ne 'fail' -or (@($s.policyErrors) -join ' ') -notmatch 'no longer matches') { "expected fail + no longer matches, got $($s.status) / $(@($s.policyErrors) -join '; ')" }
    }
    Test-Case 'policy: missing policy file fails closed' {
        $s = Test-DependencyAuditReport -Stack npm -Tool npm-audit -NativeReport $cleanNpm -NativeExitCode 0 -PolicyPath $missingFile -AsOfDate $asOf
        if ($s.status -ne 'fail' -or @($s.policyErrors).Count -lt 1) { "expected fail + policyErrors, got $($s.status)" }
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
Write-Host ("Dependency audit tests: {0} passed, {1} failed, {2} total." -f ($results.Count - $failed), $failed, $results.Count)
if ($failed) { exit 1 }
exit 0
