function Get-IntuneFinding {
    <#
    .SYNOPSIS
    Audit Intune managed devices against a baseline (OS version, encryption, check-in age).
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path, [datetime]$AsOf = (Get-Date))
    $d = Read-JsonData $Path
    $b = $d.baseline
    foreach ($dev in $d.devices) {
        $enc = $dev.IsEncrypted
        if (-not $enc) {
            New-Finding Intune INT-NO-ENCRYPTION High $dev.DeviceName "Disk is not encrypted ($($dev.UserPrincipalName))." 'Push the BitLocker or FileVault policy and confirm the recovery key escrowed to Entra ID.'
        }
        if ($dev.ComplianceState -ne 'compliant') {
            New-Finding Intune INT-NONCOMPLIANT Medium $dev.DeviceName "Compliance state is $($dev.ComplianceState)." 'Open the device compliance blade, fix the failing setting, then sync the device.'
        }
        $min = $b.MinOsVersion.($dev.OperatingSystem)
        if ($min -and ([version]$dev.OsVersion -lt [version]$min)) {
            New-Finding Intune INT-OS-OLD Medium $dev.DeviceName "$($dev.OperatingSystem) $($dev.OsVersion) is below the baseline $min." 'Assign the feature or quality update ring and check it applies.'
        }
        $age = Get-AgeDays $dev.LastSyncDateTime $AsOf
        if ($age -gt $b.MaxCheckinDays) {
            New-Finding Intune INT-STALE-CHECKIN Medium $dev.DeviceName "No check-in for $age days." 'Contact the owner; retire the device if it is lost.'
        }
    }
    foreach ($grp in ($d.devices | Group-Object SerialNumber | Where-Object { $_.Count -gt 1 })) {
        New-Finding Intune INT-DUPLICATE Low $grp.Name "$($grp.Count) records share one serial number." 'Delete the older records; duplicates skew compliance counts.'
    }
}
