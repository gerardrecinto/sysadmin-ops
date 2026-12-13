function Test-TcpPort {
    <#
    .SYNOPSIS
    Open a TCP connection with a timeout. Returns $true or $false.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$HostName, [Parameter(Mandatory)][int]$Port, [int]$TimeoutMs = 1500)
    $c = [System.Net.Sockets.TcpClient]::new()
    try {
        $t = $c.ConnectAsync($HostName, $Port)
        ($t.Wait($TimeoutMs)) -and $c.Connected
    }
    catch { $false }
    finally { $c.Dispose() }
}

function Get-NetworkFinding {
    <#
    .SYNOPSIS
    Check DHCP scope use from an export and, with -Live, DNS names and TCP ports on the hosts listed in the file.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path, [switch]$Live)
    $d = Read-JsonData $Path
    foreach ($s in $d.dhcpScopes) {
        $pct = 100 * $s.InUse / $s.Total
        if ($pct -ge 90) {
            New-Finding Network NET-DHCP-EXHAUSTED Medium "$($s.Scope) ($($s.Subnet))" ("{0:N0}% of {1} leases in use." -f $pct, $s.Total) 'Widen the scope, shorten the lease time on guest VLANs, or split the subnet.'
        }
    }
    if (-not $Live) { return }
    foreach ($c in $d.checks) {
        try { $null = [System.Net.Dns]::GetHostAddresses($c.Host) }
        catch {
            New-Finding Network NET-DNS-FAIL High $c.Host 'Name does not resolve.' 'Check the DNS record, the zone on the secondary servers, and the client DNS suffix list.'
            continue
        }
        if ($c.Required -and -not (Test-TcpPort -HostName $c.Host -Port $c.Port)) {
            New-Finding Network NET-PORT-CLOSED High "$($c.Host):$($c.Port)" "$($c.Name) is not reachable." 'Check the service, the host firewall, then the network ACL on the path.'
        }
    }
}
