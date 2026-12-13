function Get-VmwareFinding {
    <#
    .SYNOPSIS
    Audit a vSphere inventory export: snapshots, tools, datastore space, hosts.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path, [datetime]$AsOf = (Get-Date), [int]$SnapshotDays = 3)
    $d = Read-JsonData $Path
    foreach ($vm in $d.vms) {
        foreach ($s in $vm.Snapshots) {
            $age = Get-AgeDays $s.Created $AsOf
            if ($age -gt $SnapshotDays) {
                $sev = if ($age -gt 14) { 'High' } else { 'Medium' }
                New-Finding VMware VM-OLD-SNAPSHOT $sev $vm.Name "Snapshot '$($s.Name)' is $age days old and $($s.SizeGB) GB." 'Consolidate it. Long snapshot chains slow the disk and can fill the datastore.'
            }
        }
        if ($vm.PowerState -eq 'PoweredOn' -and $vm.ToolsStatus -ne 'toolsOk') {
            New-Finding VMware VM-TOOLS Low $vm.Name "VMware Tools status is $($vm.ToolsStatus)." 'Install or restart VMware Tools so quiesced backups and graceful shutdown work.'
        }
        if ($vm.HardwareVersion -lt 13) {
            New-Finding VMware VM-OLD-HW Low $vm.Name "Virtual hardware version $($vm.HardwareVersion)." 'Schedule an upgrade after tools are current.'
        }
    }
    foreach ($ds in $d.datastores) {
        $freePct = 100 * $ds.FreeGB / $ds.CapacityGB
        if ($freePct -lt 15) {
            New-Finding VMware DS-LOW-SPACE High $ds.Name ("{0:N0}% free." -f $freePct) 'Expand, or Storage vMotion the largest VMs. VMs pause when a thin datastore fills.'
        }
        elseif ($freePct -lt 25) {
            New-Finding VMware DS-LOW-SPACE Medium $ds.Name ("{0:N0}% free." -f $freePct) 'Plan an expansion this quarter.'
        }
        if ($ds.ProvisionedGB / $ds.CapacityGB -gt 2) {
            New-Finding VMware DS-OVERCOMMIT Medium $ds.Name ("Provisioned {0:N1}x capacity." -f ($ds.ProvisionedGB / $ds.CapacityGB)) 'Thin disks can grow past capacity; set an alarm at 80% used.'
        }
    }
    foreach ($h in $d.hosts) {
        if ($h.ConnectionState -ne 'Connected') {
            New-Finding VMware HOST-DOWN High $h.Name "Host state is $($h.ConnectionState)." 'Check iDRAC or iLO and the management network; HA should have restarted its VMs.'
        }
        elseif ($h.MemUsagePct -gt 85) {
            New-Finding VMware HOST-MEM-HIGH Medium $h.Name "Memory at $($h.MemUsagePct)%." 'Rebalance with DRS or add a host before ballooning starts.'
        }
    }
}
