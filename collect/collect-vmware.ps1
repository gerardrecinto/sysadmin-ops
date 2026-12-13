#Requires -Modules VMware.PowerCLI
<# Export a vSphere inventory for Get-VmwareFinding. Connect-VIServer first. Syntax-checked in CI, not run against a live vCenter by the author. #>
param([string]$OutFile = './vmware.json')
$vms = Get-VM | ForEach-Object {
    [pscustomobject]@{ Name = $_.Name; PowerState = "$($_.PowerState)"; ToolsStatus = "$($_.ExtensionData.Guest.ToolsStatus)"
        HardwareVersion = [int]($_.HardwareVersion -replace '\D')
        Snapshots = @(Get-Snapshot -VM $_ | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Created = $_.Created; SizeGB = [math]::Round($_.SizeGB, 1) } }) } }
$ds = Get-Datastore | ForEach-Object { [pscustomobject]@{ Name = $_.Name; CapacityGB = [math]::Round($_.CapacityGB); FreeGB = [math]::Round($_.FreeSpaceGB)
        ProvisionedGB = [math]::Round(($_.ExtensionData.Summary.Capacity - $_.ExtensionData.Summary.FreeSpace + $_.ExtensionData.Summary.Uncommitted) / 1GB) } }
$hosts = Get-VMHost | ForEach-Object { [pscustomobject]@{ Name = $_.Name; ConnectionState = "$($_.ConnectionState)"
        CpuUsagePct = [math]::Round(100 * $_.CpuUsageMhz / $_.CpuTotalMhz); MemUsagePct = [math]::Round(100 * $_.MemoryUsageGB / $_.MemoryTotalGB) } }
[pscustomobject]@{ vms = $vms; datastores = $ds; hosts = $hosts } | ConvertTo-Json -Depth 5 | Set-Content $OutFile -Encoding utf8
