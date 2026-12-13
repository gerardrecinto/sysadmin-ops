function Export-AuditReport {
    <#
    .SYNOPSIS
    Write findings as JSON, Markdown and a Prometheus textfile (node or windows exporter textfile collector).
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Findings, [Parameter(Mandatory)][string]$OutDir, [datetime]$AsOf = (Get-Date))
    $null = New-Item -ItemType Directory -Force -Path $OutDir
    $f = @($Findings)
    $order = @{ High = 0; Medium = 1; Low = 2; Info = 3 }
    $f = @($f | Sort-Object { $order[$_.Severity] }, System, Rule, Target)
    ConvertTo-Json -InputObject $f -Depth 4 | Set-Content -Path (Join-Path $OutDir 'findings.json') -Encoding utf8

    $md = [System.Collections.Generic.List[string]]::new()
    $md.Add("# Audit report, $($AsOf.ToString('yyyy-MM-dd'))"); $md.Add('')
    $md.Add('| System | High | Medium | Low | Info |'); $md.Add('|---|---:|---:|---:|---:|')
    foreach ($g in ($f | Group-Object System | Sort-Object Name)) {
        $c = { param($s) @($g.Group | Where-Object Severity -eq $s).Count }
        $md.Add("| $($g.Name) | $(& $c 'High') | $(& $c 'Medium') | $(& $c 'Low') | $(& $c 'Info') |")
    }
    $md.Add('')
    foreach ($sev in 'High', 'Medium', 'Low', 'Info') {
        $rows = @($f | Where-Object Severity -eq $sev)
        if ($rows.Count -eq 0) { continue }
        $md.Add("## $sev ($($rows.Count))"); $md.Add('')
        foreach ($r in $rows) { $md.Add("- **$($r.Rule)** $($r.Target): $($r.Detail) Fix: $($r.Fix)") }
        $md.Add('')
    }
    $md | Set-Content -Path (Join-Path $OutDir 'report.md') -Encoding utf8

    $prom = [System.Collections.Generic.List[string]]::new()
    $prom.Add('# HELP sysadmin_findings Open audit findings by system and severity.')
    $prom.Add('# TYPE sysadmin_findings gauge')
    foreach ($g in ($f | Group-Object System, Severity)) {
        $sys, $sev = $g.Group[0].System, $g.Group[0].Severity
        $prom.Add("sysadmin_findings{system=`"$sys`",severity=`"$sev`"} $($g.Count)")
    }
    $prom.Add('# TYPE sysadmin_audit_timestamp_seconds gauge')
    $prom.Add("sysadmin_audit_timestamp_seconds $([DateTimeOffset]::new($AsOf).ToUnixTimeSeconds())")
    $prom | Set-Content -Path (Join-Path $OutDir 'sysadmin.prom') -Encoding utf8
    Get-ChildItem $OutDir
}
