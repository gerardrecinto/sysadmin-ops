function Get-WindowsServerFinding {
    <#
    .SYNOPSIS
    Check Windows Server 2016/2019 snapshots against a baseline (patches, services, disk, support status).
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path, [datetime]$AsOf = (Get-Date))
    $d = Read-JsonData $Path
    foreach ($s in $d.servers) {
        $missing = @($d.requiredKbs | Where-Object { $_ -notin @($s.HotFixes) })
        if ($missing.Count -gt 0) {
            New-Finding WinServer WS-MISSING-KB High $s.Name "Missing: $($missing -join ', ')." 'Approve in WSUS or Windows Update for Business, patch in the next window, reboot.'
        }
        foreach ($svc in $s.Services) {
            if ($svc.StartType -eq 'Automatic' -and $svc.Status -ne 'Running') {
                New-Finding WinServer WS-SERVICE-STOPPED Medium "$($s.Name)/$($svc.Name)" "Automatic service is $($svc.Status)." 'Start it and read the System log for why it stopped.'
            }
        }
        if ($s.FreeDiskPct -lt 15) {
            New-Finding WinServer WS-DISK-LOW Medium $s.Name "System volume $($s.FreeDiskPct)% free." 'Clear the component store with DISM, move logs, or grow the disk.'
        }
        if ($s.LastBootDays -gt 60) {
            New-Finding WinServer WS-UPTIME-LONG Low $s.Name "Up $($s.LastBootDays) days, so patches probably wait for a reboot." 'Reboot in the next window.'
        }
        if ($s.OsVersion -notmatch '2016|2019|2022|2025') {
            New-Finding WinServer WS-OS-EOL High $s.Name "$($s.OsVersion) is out of support." 'Migrate the roles to a supported release.'
        }
        if ($s.Defender -ne 'Running') {
            New-Finding WinServer WS-DEFENDER-OFF High $s.Name "Defender service is $($s.Defender)." 'Start it; if another AV is installed, confirm it reports healthy.'
        }
    }
}

function Get-LocalServerSnapshot {
    <#
    .SYNOPSIS
    Take a snapshot of this Windows host in the same shape the audit reads.
    #>
    [CmdletBinding()]
    param()
    if (-not $IsWindows) { throw 'Get-LocalServerSnapshot runs on Windows only.' }
    $os = Get-CimInstance Win32_OperatingSystem
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'"
    $def = Get-Service -Name WinDefend -ErrorAction SilentlyContinue
    [pscustomobject]@{
        Name         = $env:COMPUTERNAME
        OsVersion    = $os.Caption
        HotFixes     = @(Get-HotFix | Select-Object -ExpandProperty HotFixID)
        LastBootDays = [int]((Get-Date) - $os.LastBootUpTime).TotalDays
        FreeDiskPct  = [math]::Round(100 * $disk.FreeSpace / $disk.Size, 1)
        Defender     = if ($def) { "$($def.Status)" } else { 'NotInstalled' }
        Services     = @(Get-Service | Where-Object StartType -eq 'Automatic' | ForEach-Object { [pscustomobject]@{ Name = $_.Name; StartType = "$($_.StartType)"; Status = "$($_.Status)" } })
    }
}
