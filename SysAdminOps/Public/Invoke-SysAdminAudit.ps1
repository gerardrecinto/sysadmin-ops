function Invoke-SysAdminAudit {
    <#
    .SYNOPSIS
    Run every audit against a data folder and write the report.
    .EXAMPLE
    Invoke-SysAdminAudit -DataPath ./data/sample -OutDir ./out -AsOf 2026-12-01
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$DataPath,
        [Parameter(Mandatory)][string]$OutDir,
        [datetime]$AsOf = (Get-Date),
        [string[]]$InternalDomains = @('example.com'),
        [switch]$Live
    )
    $p = { param($n) Join-Path $DataPath $n }
    $all = [System.Collections.Generic.List[object]]::new()
    $run = { param($name, $block) $r = @(& $block); Write-Host ("{0,-10} {1,3} findings" -f $name, $r.Count); foreach ($x in $r) { $all.Add($x) } }
    & $run 'AD'        { Get-AdFinding -Path (& $p 'ad.json') -AsOf $AsOf }
    & $run 'GPO'       { Get-GpoFinding -Path (& $p 'gpo.json') -AsOf $AsOf }
    & $run 'EXO'       { Get-ExoFinding -Path (& $p 'exo.json') -AsOf $AsOf -InternalDomains $InternalDomains }
    & $run 'Intune'    { Get-IntuneFinding -Path (& $p 'intune.json') -AsOf $AsOf }
    & $run 'VMware'    { Get-VmwareFinding -Path (& $p 'vmware.json') -AsOf $AsOf }
    & $run 'WinServer' { Get-WindowsServerFinding -Path (& $p 'winserver.json') -AsOf $AsOf }
    & $run 'Network'   { Get-NetworkFinding -Path (& $p 'network.json') -Live:$Live }
    & $run 'Backup'    { Get-NetworkerFinding -Path (& $p 'savesets.csv') -ExpectedClients (Read-JsonData (& $p 'backup-clients.json')) -AsOf $AsOf }
    foreach ($pair in @(@('sql.txt', 'SQL', ${function:Read-SqlCheckOutput}), @('linux.txt', 'Linux', ${function:Read-LinuxCheckOutput}))) {
        $file = & $p $pair[0]
        if (Test-Path $file) { & $run $pair[1] { Get-Content $file | & $pair[2] } }
    }
    Export-AuditReport -Findings $all -OutDir $OutDir -AsOf $AsOf | Out-Null
    Write-Host ("Total      {0,3} findings -> {1}" -f $all.Count, $OutDir)
    $all
}
