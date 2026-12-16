# Pure, fail-closed dependency audit evaluator for npm and NuGet (TB-MAINT-01).
# Parses native JSON reports, validates .github/dependency-audit-policy.json, classifies findings
# against blockAtOrAbove, and writes dependency-audit-summary.json when -SummaryPath is supplied.
# Tests: scripts/tests/Test-DependencyAudit.ps1, run in verify-ci.ps1 right after Test-TrxEvidence.ps1.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:SeverityRanks = @{
    info     = 0
    low      = 1
    moderate = 2
    medium   = 2
    high     = 3
    critical = 4
    unknown  = 5
}

function Get-OptionalProperty {
    param(
        [AllowNull()][object] $Object,
        [Parameter(Mandatory)][string] $Name
    )
    if ($null -eq $Object) { return $null }
    $prop = $Object.PSObject.Properties[$Name]
    if ($null -eq $prop) { return $null }
    if ($prop.Value -is [System.Collections.IEnumerable] -and $prop.Value -isnot [string]) {
        return ,$prop.Value
    }
    return $prop.Value
}

function Get-ExactPolicyDate {
    param(
        [Parameter(Mandatory)][object] $Record,
        [Parameter(Mandatory)][string] $Field,
        [Parameter(Mandatory)][int] $Index
    )
    $raw = Get-OptionalProperty -Object $Record -Name $Field
    $value = if ($null -eq $raw) { '' } else { [string]$raw }
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "Exception $Index must define $Field"
    }
    $parsed = [datetime]::MinValue
    if (-not [datetime]::TryParseExact(
        $value,
        'yyyy-MM-dd',
        [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::AssumeUniversal,
        [ref]$parsed
    )) {
        throw "Exception $Index has invalid $Field '$value'; expected yyyy-MM-dd"
    }
    return $parsed.Date
}

function Add-AuditFinding {
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][Collections.Generic.List[object]] $Target,
        [Parameter(Mandatory)][string] $Id,
        [Parameter(Mandatory)][string] $Package,
        [string] $InstalledVersion = '',
        [string] $Severity = 'unknown',
        [string] $AdvisoryUrl = ''
    )
    $normalisedSeverity = if ([string]::IsNullOrWhiteSpace($Severity)) { 'unknown' } else { $Severity.ToLowerInvariant() }
    if (-not $script:SeverityRanks.ContainsKey($normalisedSeverity)) {
        $normalisedSeverity = 'unknown'
    }
    $key = "$($Id.ToLowerInvariant())|$($Package.ToLowerInvariant())"
    foreach ($existing in $Target) {
        if ($existing.key -eq $key) { return }
    }
    $Target.Add([pscustomobject]@{
        key              = $key
        id               = $Id
        package          = $Package
        installedVersion = $InstalledVersion
        severity         = $normalisedSeverity
        advisoryUrl      = $AdvisoryUrl
    })
}

function Convert-NpmAuditReport {
    param([Parameter(Mandatory)][object] $Document)
    $version = Get-OptionalProperty -Object $Document -Name 'auditReportVersion'
    $vulnerabilities = Get-OptionalProperty -Object $Document -Name 'vulnerabilities'
    if ($null -eq $version -or $null -eq $vulnerabilities) {
        throw 'npm audit output does not contain the expected auditReportVersion/vulnerabilities schema'
    }
    $result = [Collections.Generic.List[object]]::new()
    foreach ($property in $vulnerabilities.PSObject.Properties) {
        $vuln = $property.Value
        $viaRaw = Get-OptionalProperty -Object $vuln -Name 'via'
        $viaEntries = if ($null -eq $viaRaw) { @() } else { @($viaRaw) }
        $range = [string](Get-OptionalProperty -Object $vuln -Name 'range')
        $fallbackSeverity = [string](Get-OptionalProperty -Object $vuln -Name 'severity')
        foreach ($via in $viaEntries) {
            if ($null -eq $via -or $via -is [string]) { continue }
            $url = [string](Get-OptionalProperty -Object $via -Name 'url')
            $source = [string](Get-OptionalProperty -Object $via -Name 'source')
            $id = if ($url -match '/(GHSA-[^/?#]+)$') { $Matches[1] } elseif (-not [string]::IsNullOrWhiteSpace($source)) { "npm-$source" } else { 'npm-audit-unknown' }
            $sev = [string](Get-OptionalProperty -Object $via -Name 'severity')
            if ([string]::IsNullOrWhiteSpace($sev)) { $sev = $fallbackSeverity }
            Add-AuditFinding -Target $result -Id $id -Package ([string]$property.Name) -InstalledVersion $range -Severity $sev -AdvisoryUrl $url
        }
    }
    return $result
}

function Convert-NuGetAuditReport {
    param([Parameter(Mandatory)][object] $Document)
    $version = Get-OptionalProperty -Object $Document -Name 'version'
    $projects = Get-OptionalProperty -Object $Document -Name 'projects'
    if ($null -eq $version -or $null -eq $projects) {
        throw 'NuGet audit output does not contain the expected version/projects schema'
    }
    $projectList = @($projects)
    if ($projectList.Count -eq 0) {
        throw 'NuGet audit output contains no audited projects'
    }
    $result = [Collections.Generic.List[object]]::new()
    foreach ($project in $projectList) {
        $fwRaw = Get-OptionalProperty -Object $project -Name 'frameworks'
        $frameworks = if ($null -eq $fwRaw) { @() } else { @($fwRaw) }
        foreach ($framework in $frameworks) {
            if ($null -eq $framework) { continue }
            foreach ($collectionName in @('topLevelPackages', 'transitivePackages')) {
                $pkgRaw = Get-OptionalProperty -Object $framework -Name $collectionName
                $packages = if ($null -eq $pkgRaw) { @() } else { @($pkgRaw) }
                foreach ($package in $packages) {
                    if ($null -eq $package) { continue }
                    $vulnRaw = Get-OptionalProperty -Object $package -Name 'vulnerabilities'
                    $vulns = if ($null -eq $vulnRaw) { @() } else { @($vulnRaw) }
                    foreach ($vulnerability in $vulns) {
                        if ($null -eq $vulnerability) { continue }
                        $url = [string](Get-OptionalProperty -Object $vulnerability -Name 'advisoryurl')
                        $id = if ($url -match '/(GHSA-[^/?#]+)$') { $Matches[1] } else { $url }
                        if ([string]::IsNullOrWhiteSpace($id)) { $id = 'nuget-audit-unknown' }
                        $pkgId = [string](Get-OptionalProperty -Object $package -Name 'id')
                        $resolvedVersion = [string](Get-OptionalProperty -Object $package -Name 'resolvedVersion')
                        $sev = [string](Get-OptionalProperty -Object $vulnerability -Name 'severity')
                        Add-AuditFinding -Target $result -Id $id -Package $pkgId -InstalledVersion $resolvedVersion -Severity $sev -AdvisoryUrl $url
                    }
                }
            }
        }
    }
    return $result
}

function Test-DependencyAuditReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateSet('npm', 'nuget')][string] $Stack,
        [Parameter(Mandatory)][ValidateSet('npm-audit', 'nuget-audit')][string] $Tool,
        [Parameter(Mandatory)][string] $NativeReport,
        [Parameter(Mandatory)][int] $NativeExitCode,
        [Parameter(Mandatory)][string] $PolicyPath,
        [string] $SummaryPath = '',
        [datetime] $AsOfDate = (Get-Date).ToUniversalTime()
    )

    $PolicyPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($PolicyPath)
    $NativeReport = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($NativeReport)
    if (-not [string]::IsNullOrWhiteSpace($SummaryPath)) {
        $SummaryPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SummaryPath)
    }

    $policyErrors = [Collections.Generic.List[string]]::new()
    $activeExceptions = [Collections.Generic.List[object]]::new()
    $findings = [Collections.Generic.List[object]]::new()
    $toolStatus = 'success'
    $parseError = $null
    $threshold = 'unknown'
    $classificationThreshold = $null

    try {
        if (-not (Test-Path -LiteralPath $PolicyPath -PathType Leaf)) {
            throw "Dependency audit policy file not found ($PolicyPath)"
        }
        $policyRaw = [IO.File]::ReadAllText($PolicyPath)
        if ([string]::IsNullOrWhiteSpace($policyRaw)) {
            throw "Dependency audit policy file is empty ($PolicyPath)"
        }
        $policy = $policyRaw | ConvertFrom-Json
        $schemaVersion = Get-OptionalProperty -Object $policy -Name 'schemaVersion'
        if ($schemaVersion -ne 1) {
            throw "Unsupported dependency-audit policy schemaVersion '$schemaVersion'"
        }
        $rawThreshold = Get-OptionalProperty -Object $policy -Name 'blockAtOrAbove'
        $threshold = if ($null -eq $rawThreshold) { '' } else { ([string]$rawThreshold).ToLowerInvariant() }
        if (-not $script:SeverityRanks.ContainsKey($threshold)) {
            throw "Unsupported blockAtOrAbove severity '$threshold'"
        }
        $maxDaysRaw = Get-OptionalProperty -Object $policy -Name 'maximumExceptionDays'
        $maxDays = 0
        if ($null -eq $maxDaysRaw -or -not [int]::TryParse([string]$maxDaysRaw, [ref]$maxDays) -or $maxDays -lt 1) {
            throw 'maximumExceptionDays must be a positive integer'
        }

        $exceptionsProp = Get-OptionalProperty -Object $policy -Name 'exceptions'
        if ($null -eq $exceptionsProp) {
            throw 'Policy must define exceptions array'
        }
        $exceptionIndex = 0
        foreach ($exception in @($exceptionsProp)) {
            $exceptionIndex += 1
            try {
                foreach ($field in @('kind', 'stack', 'owner', 'reason', 'approvedBy')) {
                    $val = [string](Get-OptionalProperty -Object $exception -Name $field)
                    if ([string]::IsNullOrWhiteSpace($val)) {
                        throw "Exception $exceptionIndex must define $field"
                    }
                }
                $exStack = [string](Get-OptionalProperty -Object $exception -Name 'stack')
                if ($exStack -notin @('npm', 'nuget')) {
                    throw "Exception $exceptionIndex has unsupported stack '$exStack'"
                }
                $exKind = [string](Get-OptionalProperty -Object $exception -Name 'kind')
                if ($exKind -notin @('vulnerability', 'outage')) {
                    throw "Exception $exceptionIndex has unsupported kind '$exKind'"
                }
                if ($exKind -eq 'vulnerability') {
                    foreach ($field in @('id', 'package')) {
                        $val = [string](Get-OptionalProperty -Object $exception -Name $field)
                        if ([string]::IsNullOrWhiteSpace($val)) {
                            throw "Vulnerability exception $exceptionIndex must define $field"
                        }
                    }
                }
                if ($exKind -eq 'outage') {
                    $exTool = [string](Get-OptionalProperty -Object $exception -Name 'tool')
                    if ([string]::IsNullOrWhiteSpace($exTool)) {
                        throw "Outage exception $exceptionIndex must define tool"
                    }
                    if ($exTool -notin @('npm-audit', 'nuget-audit')) {
                        throw "Outage exception $exceptionIndex has unsupported tool '$exTool'"
                    }
                }

                $introducedOn = Get-ExactPolicyDate -Record $exception -Field 'introducedOn' -Index $exceptionIndex
                $expiresOn = Get-ExactPolicyDate -Record $exception -Field 'expiresOn' -Index $exceptionIndex
                $duration = ($expiresOn - $introducedOn).Days + 1
                if ($duration -lt 1 -or $duration -gt $maxDays) {
                    throw "Exception $exceptionIndex spans $duration days; maximum is $maxDays"
                }
                if ($introducedOn -gt $AsOfDate.Date) {
                    throw "Exception $exceptionIndex begins in the future on $(Get-OptionalProperty -Object $exception -Name 'introducedOn')"
                }
                if ($expiresOn -lt $AsOfDate.Date) {
                    throw "Exception $exceptionIndex expired on $(Get-OptionalProperty -Object $exception -Name 'expiresOn')"
                }
                $activeExceptions.Add($exception)
            } catch {
                $policyErrors.Add($_.Exception.Message)
            }
        }
    } catch {
        $policyErrors.Add($_.Exception.Message)
        $threshold = 'unknown'
        # Fail closed when policy cannot be read: every reported finding counts as blocking.
        $classificationThreshold = 'info'
    }
    if (-not $classificationThreshold) {
        $classificationThreshold = $threshold
    }

    try {
        if (-not (Test-Path -LiteralPath $NativeReport -PathType Leaf)) {
            throw "${Stack}: native audit report not found ($NativeReport)"
        }
        $rawReport = [IO.File]::ReadAllText($NativeReport)
        if ([string]::IsNullOrWhiteSpace($rawReport)) {
            throw "${Stack}: native audit report is empty ($NativeReport)"
        }
        $document = $rawReport | ConvertFrom-Json
        $parsedFindings = switch ($Tool) {
            'npm-audit'   { Convert-NpmAuditReport -Document $document }
            'nuget-audit' { Convert-NuGetAuditReport -Document $document }
        }
        foreach ($finding in @($parsedFindings)) {
            $findings.Add($finding)
        }
        if ($NativeExitCode -ne 0 -and $findings.Count -eq 0) {
            throw "${Stack}: $Tool exited $NativeExitCode without reporting a vulnerability"
        }
    } catch {
        $toolStatus = 'outage'
        $parseError = $_.Exception.Message
    }

    foreach ($exception in @($activeExceptions | Where-Object { [string](Get-OptionalProperty -Object $_ -Name 'stack') -eq $Stack })) {
        $exKind = [string](Get-OptionalProperty -Object $exception -Name 'kind')
        if ($exKind -eq 'vulnerability') {
            $exId = [string](Get-OptionalProperty -Object $exception -Name 'id')
            $exPkg = [string](Get-OptionalProperty -Object $exception -Name 'package')
            $matchingFinding = $findings | Where-Object {
                $exId.Equals($_.id, [StringComparison]::OrdinalIgnoreCase) -and
                $exPkg.Equals($_.package, [StringComparison]::OrdinalIgnoreCase)
            } | Select-Object -First 1
            if (-not $matchingFinding) {
                $policyErrors.Add("Active vulnerability exception '$exId' no longer matches a reported finding")
            }
        } else {
            $exTool = [string](Get-OptionalProperty -Object $exception -Name 'tool')
            if ($exTool -ne $Tool -or $toolStatus -ne 'outage') {
                $policyErrors.Add("Active outage exception '$exTool' does not match the current audit outage")
            }
        }
    }

    $blockingFindings = [Collections.Generic.List[object]]::new()
    $exceptedFindings = [Collections.Generic.List[object]]::new()
    $unexceptedFindings = [Collections.Generic.List[object]]::new()
    $appliedExceptions = [Collections.Generic.List[object]]::new()

    if ($toolStatus -eq 'success') {
        foreach ($finding in $findings) {
            if ($script:SeverityRanks[$finding.severity] -lt $script:SeverityRanks[$classificationThreshold]) {
                continue
            }
            $blockingFindings.Add($finding)
            $matched = $activeExceptions | Where-Object {
                [string](Get-OptionalProperty -Object $_ -Name 'kind') -eq 'vulnerability' -and
                [string](Get-OptionalProperty -Object $_ -Name 'stack') -eq $Stack -and
                ([string](Get-OptionalProperty -Object $_ -Name 'id')).Equals($finding.id, [StringComparison]::OrdinalIgnoreCase) -and
                ([string](Get-OptionalProperty -Object $_ -Name 'package')).Equals($finding.package, [StringComparison]::OrdinalIgnoreCase)
            } | Select-Object -First 1
            if ($matched) {
                $exceptedFindings.Add($finding)
                $appliedExceptions.Add($matched)
            } else {
                $unexceptedFindings.Add($finding)
            }
        }
    }

    if ($toolStatus -eq 'outage' -and $policyErrors.Count -eq 0) {
        $outageException = $activeExceptions | Where-Object {
            [string](Get-OptionalProperty -Object $_ -Name 'kind') -eq 'outage' -and
            [string](Get-OptionalProperty -Object $_ -Name 'stack') -eq $Stack -and
            [string](Get-OptionalProperty -Object $_ -Name 'tool') -eq $Tool
        } | Select-Object -First 1
        if ($outageException) {
            $appliedExceptions.Add($outageException)
        }
    }

    $status = 'pass'
    if ($policyErrors.Count -gt 0 -or $unexceptedFindings.Count -gt 0) {
        $status = 'fail'
    } elseif ($toolStatus -eq 'outage' -and $appliedExceptions.Count -eq 0) {
        $status = 'fail'
    } elseif ($appliedExceptions.Count -gt 0) {
        $status = 'excepted'
    }

    $normalisedApplied = @(foreach ($ex in $appliedExceptions) {
        [ordered]@{
            kind         = [string](Get-OptionalProperty -Object $ex -Name 'kind')
            stack        = [string](Get-OptionalProperty -Object $ex -Name 'stack')
            id           = [string](Get-OptionalProperty -Object $ex -Name 'id')
            package      = [string](Get-OptionalProperty -Object $ex -Name 'package')
            tool         = [string](Get-OptionalProperty -Object $ex -Name 'tool')
            owner        = [string](Get-OptionalProperty -Object $ex -Name 'owner')
            reason       = [string](Get-OptionalProperty -Object $ex -Name 'reason')
            approvedBy   = [string](Get-OptionalProperty -Object $ex -Name 'approvedBy')
            introducedOn = [string](Get-OptionalProperty -Object $ex -Name 'introducedOn')
            expiresOn    = [string](Get-OptionalProperty -Object $ex -Name 'expiresOn')
        }
    })

    $summary = [pscustomobject][ordered]@{
        schemaVersion          = 1
        generatedAt            = $AsOfDate.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
        stack                  = $Stack
        tool                   = $Tool
        status                 = $status
        toolStatus             = $toolStatus
        nativeExitCode         = $NativeExitCode
        threshold              = $threshold
        findingCount           = $findings.Count
        blockingFindingCount   = $blockingFindings.Count
        exceptedFindingCount   = $exceptedFindings.Count
        unexceptedFindingCount = $unexceptedFindings.Count
        findings               = @($findings | Select-Object id, package, installedVersion, severity, advisoryUrl)
        appliedExceptions      = $normalisedApplied
        policyErrors           = @($policyErrors)
        toolError              = $parseError
    }

    if (-not [string]::IsNullOrWhiteSpace($SummaryPath)) {
        $summaryDir = Split-Path -Parent $SummaryPath
        if (-not [string]::IsNullOrWhiteSpace($summaryDir)) {
            New-Item -ItemType Directory -Path $summaryDir -Force | Out-Null
        }
        [IO.File]::WriteAllText($SummaryPath, ($summary | ConvertTo-Json -Depth 8) + [Environment]::NewLine)
    }

    return $summary
}

Export-ModuleMember -Function Test-DependencyAuditReport
