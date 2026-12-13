function Get-AdFinding {
    <#
    .SYNOPSIS
    Audit Active Directory hygiene and multisite layout from an exported snapshot.
    .DESCRIPTION
    Reads the JSON written by collect/collect-ad.ps1: users, computers, groups, sites,
    site links and subnets seen on the network. Pure function, no domain access needed.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [datetime]$AsOf = (Get-Date),
        [string[]]$ApprovedAdmins = @('Administrator'),
        [int]$StaleUserDays = 90,
        [int]$StaleComputerDays = 60,
        [int]$MaxReplicationMinutes = 180
    )
    $d = Read-JsonData $Path
    $priv = @('Domain Admins', 'Enterprise Admins', 'Schema Admins')

    foreach ($u in $d.users) {
        $age = Get-AgeDays $u.LastLogonDate $AsOf
        $service = $u.SamAccountName -like 'svc-*'
        if ($u.Enabled -and $age -gt $StaleUserDays) {
            New-Finding AD AD-STALE-USER Medium $u.SamAccountName "Enabled, last logon $age days ago." 'Disable, move to a quarantine OU, delete after 30 more days if nobody objects.'
        }
        if ($u.Enabled -and $u.PasswordNeverExpires) {
            $sev = if ($service) { 'Low' } else { 'Medium' }
            New-Finding AD AD-PWD-NEVER-EXPIRES $sev $u.SamAccountName 'Password never expires.' $(if ($service) { 'Move to a group managed service account (gMSA).' } else { 'Clear the flag and let the domain password policy apply.' })
        }
        foreach ($g in $u.MemberOf) {
            if ($g -in $priv) {
                if (-not $u.Enabled) {
                    New-Finding AD AD-PRIV-DISABLED Medium $u.SamAccountName "Disabled account still in $g." "Remove from $g."
                }
                elseif ($u.SamAccountName -notin $ApprovedAdmins) {
                    New-Finding AD AD-PRIV-MEMBER High $u.SamAccountName "Member of $g and not on the approved list." "Remove from $g, or add to the approved list with an owner and a review date."
                }
            }
        }
    }

    foreach ($c in $d.computers) {
        $age = Get-AgeDays $c.LastLogonDate $AsOf
        if ($c.Enabled -and $age -gt $StaleComputerDays) {
            New-Finding AD AD-STALE-COMPUTER Low $c.Name "Enabled, no logon for $age days." 'Disable the computer object; delete after 30 days.'
        }
        if ($c.OperatingSystem -match '2008|2003|2012( R2)?$|Windows 7|Windows XP') {
            New-Finding AD AD-OLD-OS High $c.Name "Runs $($c.OperatingSystem), out of vendor support." 'Upgrade or isolate on its own VLAN with a firewall rule set.'
        }
    }

    $siteCidrs = foreach ($s in $d.sites) { foreach ($n in $s.Subnets) { [pscustomobject]@{ Site = $s.Name; Cidr = $n } } }
    foreach ($s in $d.sites) {
        if (@($s.Subnets).Count -gt 0 -and @($s.DomainControllers).Count -eq 0) {
            New-Finding AD AD-SITE-NO-DC Medium $s.Name 'Site has subnets but no domain controller, so clients authenticate across the WAN.' 'Add a DC or a read-only DC, or enable Universal Group Membership Caching for the site.'
        }
        $linked = @($d.siteLinks | Where-Object { $s.Name -in $_.Sites }).Count
        if ($linked -eq 0) {
            New-Finding AD AD-SITE-ISOLATED High $s.Name 'Site is in no site link, so its DCs cannot replicate.' 'Add the site to a site link with a cost that matches the real WAN path.'
        }
    }
    foreach ($ip in $d.observedSubnets) {
        $hit = $siteCidrs | Where-Object { Test-IpInCidr -Cidr $_.Cidr -Ip ($ip.Split('/')[0]) }
        if (-not $hit) {
            New-Finding AD AD-SUBNET-UNMAPPED Medium $ip 'Clients seen in this subnet are not in any AD site, so they pick a DC at random.' 'Create the subnet in AD Sites and Services and assign it to the nearest site.'
        }
    }
    foreach ($l in $d.siteLinks) {
        if ($l.ReplicationIntervalMinutes -gt $MaxReplicationMinutes) {
            New-Finding AD AD-REPL-SLOW Medium $l.Name "Replication interval is $($l.ReplicationIntervalMinutes) minutes." "Lower the interval to $MaxReplicationMinutes minutes or less."
        }
    }
    for ($i = 0; $i -lt @($siteCidrs).Count; $i++) {
        for ($j = $i + 1; $j -lt @($siteCidrs).Count; $j++) {
            $a = @($siteCidrs)[$i]; $b = @($siteCidrs)[$j]
            if ($a.Site -ne $b.Site -and (Test-CidrOverlap $a.Cidr $b.Cidr)) {
                New-Finding AD AD-SUBNET-OVERLAP High "$($a.Cidr) / $($b.Cidr)" "Subnets assigned to $($a.Site) and $($b.Site) overlap." 'Remove or narrow one of them.'
            }
        }
    }
}
