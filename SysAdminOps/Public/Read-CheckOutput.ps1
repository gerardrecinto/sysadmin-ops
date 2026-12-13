function Read-SqlCheckOutput {
    <#
    .SYNOPSIS
    Turn the 'RULE|target|detail' lines printed by sql/*.sql into findings.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory, ValueFromPipeline)][AllowEmptyString()][string[]]$Line)
    begin { $map = @{
            'SQL-NO-FULL-BACKUP' = @('High', 'Take a full backup now, then schedule it. Without one there is nothing to restore from.')
            'SQL-NO-LOG-BACKUP'  = @('High', 'Schedule log backups, or switch to SIMPLE recovery if point-in-time restore is not needed. Otherwise the log grows until the disk fills.')
            'SQL-ORPHAN-USER'    = @('Medium', 'Re-map with ALTER USER ... WITH LOGIN = ..., or drop the user.')
            'SQL-JOB-FAILED'     = @('Medium', 'Open the job history, fix the step, and run it again.')
            'SQL-FRAGMENTED'     = @('Low', 'REORGANIZE between 5% and 30%, REBUILD above 30%, in the maintenance window.')
            'SQL-PCT-GROWTH'     = @('Low', 'Set a fixed growth size in MB so a large file does not grow in huge, slow steps.')
        } }
    process {
        foreach ($l in $Line) {
            $p = $l.Trim() -split '\|', 3
            if ($p.Count -eq 3 -and $map.ContainsKey($p[0])) {
                New-Finding SQL $p[0] $map[$p[0]][0] $p[1] $p[2] $map[$p[0]][1]
            }
        }
    }
}

function Read-LinuxCheckOutput {
    <#
    .SYNOPSIS
    Turn the 'RULE|target|detail' lines printed by linux/baseline.sh into findings.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory, ValueFromPipeline)][AllowEmptyString()][string[]]$Line)
    begin { $map = @{
            'LNX-SSH-ROOT'     = @('High', 'Set PermitRootLogin no in sshd_config and reload sshd.')
            'LNX-SSH-PASSWORD' = @('Medium', 'Set PasswordAuthentication no and use keys; reload sshd.')
            'LNX-SUDO-NOPASSWD' = @('Medium', 'Replace NOPASSWD with a command allow-list in /etc/sudoers.d/.')
            'LNX-UID0'         = @('High', 'Only root should have UID 0. Lock or delete the other account.')
            'LNX-DISK'         = @('Medium', 'Find the largest directories with du, rotate logs, then grow the volume.')
            'LNX-NO-UPDATES'   = @('Low', 'Enable unattended security updates (unattended-upgrades or dnf-automatic).')
        } }
    process {
        foreach ($l in $Line) {
            $p = $l.Trim() -split '\|', 3
            if ($p.Count -eq 3 -and $map.ContainsKey($p[0])) {
                New-Finding Linux $p[0] $map[$p[0]][0] $p[1] $p[2] $map[$p[0]][1]
            }
        }
    }
}
