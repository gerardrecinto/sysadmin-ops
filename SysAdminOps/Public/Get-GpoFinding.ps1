function Get-GpoFinding {
    <#
    .SYNOPSIS
    Audit Group Policy Objects from an export (name, links, enabled sides, setting count).
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path, [datetime]$AsOf = (Get-Date), [string]$DomainRoot = 'DC=corp,DC=example,DC=com')
    $gpos = Read-JsonData $Path
    foreach ($g in $gpos) {
        $links = @($g.Links)
        if ($links.Count -eq 0) {
            New-Finding GPO GPO-UNLINKED Low $g.Name 'Not linked anywhere.' 'Back it up, then delete it.'
            continue
        }
        if (@($links | Where-Object { $_.Enabled }).Count -eq 0) {
            New-Finding GPO GPO-LINKS-DISABLED Low $g.Name 'Every link is disabled.' 'Re-enable the link or delete the GPO.'
        }
        if ($g.SettingCount -eq 0) {
            New-Finding GPO GPO-EMPTY Low $g.Name 'Linked but has no settings.' 'Delete it; empty GPOs still cost time at logon.'
        }
        if (-not $g.ComputerSettingsEnabled -and -not $g.UserSettingsEnabled) {
            New-Finding GPO GPO-ALL-DISABLED Low $g.Name 'Computer and user sides are both disabled.' 'Delete it or enable the side it was meant for.'
        }
        foreach ($l in $links) {
            if ($l.Enforced -and $l.Target -eq $DomainRoot) {
                New-Finding GPO GPO-ENFORCED-ROOT Medium $g.Name 'Enforced link at the domain root overrides every lower policy.' 'Drop Enforced, or link lower and document why.'
            }
        }
        if ($g.SettingCount -gt 0 -and $g.ComputerSettingsEnabled -and $g.UserSettingsEnabled -and $g.UserSettingCount -eq 0) {
            New-Finding GPO GPO-SPLIT Info $g.Name 'Only computer settings are in use but the user side is enabled.' 'Disable the user side to speed up logon.'
        }
    }
}
