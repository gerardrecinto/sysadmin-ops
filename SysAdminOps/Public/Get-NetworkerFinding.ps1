function Get-NetworkerFinding {
    <#
    .SYNOPSIS
    Check backup coverage from a savesets CSV: client, saveset, savetime, level, sizeBytes.
    .DESCRIPTION
    The CSV comes from an mminfo report with those fields. No NetWorker server is needed to run the audit.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string[]]$ExpectedClients,
        [datetime]$AsOf = (Get-Date),
        [int]$MaxHoursSinceBackup = 26,
        [int]$MaxDaysSinceFull = 8
    )
    if (-not (Test-Path $Path)) { throw "Savesets file not found: $Path" }
    $rows = Import-Csv $Path | ForEach-Object {
        [pscustomobject]@{ Client = $_.client; Saveset = $_.saveset; Time = [datetime]$_.savetime; Level = $_.level; Size = [int64]$_.sizeBytes }
    }
    foreach ($c in $ExpectedClients) {
        $mine = @($rows | Where-Object Client -eq $c | Sort-Object Time)
        if ($mine.Count -eq 0) {
            New-Finding Backup BAK-NO-SAVESET High $c 'No saveset in the report window.' 'Check the client is in a protection group and that the nsrexecd service is running on it.'
            continue
        }
        $last = $mine[-1]
        $hrs = [int][math]::Floor(($AsOf - $last.Time).TotalHours)
        if ($hrs -gt $MaxHoursSinceBackup) {
            New-Finding Backup BAK-STALE High $c "Last backup $hrs hours ago ($($last.Saveset))." 'Read the savegrp log for the failure, fix, and run the group by hand.'
        }
        $full = @($mine | Where-Object Level -eq 'full' | Sort-Object Time)
        if ($full.Count -eq 0 -or ($AsOf - $full[-1].Time).TotalDays -gt $MaxDaysSinceFull) {
            New-Finding Backup BAK-NO-RECENT-FULL Medium $c "No full backup in the last $MaxDaysSinceFull days." 'Force a full on the next run; incrementals without a recent full lengthen restores.'
        }
        foreach ($ss in ($mine | Group-Object Saveset)) {
            $sizes = @($ss.Group | Sort-Object Time | Select-Object -ExpandProperty Size)
            if ($sizes.Count -ge 4) {
                $prev = @($sizes[0..($sizes.Count - 2)] | Sort-Object)
                $median = $prev[[int][math]::Floor($prev.Count / 2)]
                if ($median -gt 0 -and $sizes[-1] -lt 0.5 * $median) {
                    New-Finding Backup BAK-SIZE-DROP Medium "$c $($ss.Name)" "Latest saveset is $([math]::Round(100 * $sizes[-1] / $median))% of the median." 'A shrinking backup often means files were skipped; check for open-file errors.'
                }
            }
        }
    }
}
