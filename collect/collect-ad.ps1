#Requires -Modules ActiveDirectory
<# Export a snapshot of the domain in the shape Get-AdFinding reads. Run on a domain-joined host with RSAT.
   Not run against a live domain by the author; it is syntax-checked in CI. #>
param([string]$OutFile = './ad.json', [string[]]$ObservedSubnets = @())
$users = Get-ADUser -Filter * -Properties LastLogonDate, PasswordNeverExpires, MemberOf | ForEach-Object {
    [pscustomobject]@{ SamAccountName = $_.SamAccountName; Enabled = $_.Enabled; LastLogonDate = $_.LastLogonDate; PasswordNeverExpires = $_.PasswordNeverExpires
        MemberOf = @($_.MemberOf | ForEach-Object { ($_ -split ',')[0] -replace '^CN=' }) } }
$computers = Get-ADComputer -Filter * -Properties OperatingSystem, LastLogonDate | Select-Object Name, OperatingSystem, Enabled, LastLogonDate
$subnets = Get-ADReplicationSubnet -Filter *
$dcs = Get-ADDomainController -Filter *
$sites = Get-ADReplicationSite -Filter * | ForEach-Object {
    $n = $_.Name
    [pscustomobject]@{ Name = $n
        Subnets = @($subnets | Where-Object { ($_.Site -split ',')[0] -eq "CN=$n" } | ForEach-Object Name)
        DomainControllers = @($dcs | Where-Object Site -eq $n | ForEach-Object Name) } }
$links = Get-ADReplicationSiteLink -Filter * | ForEach-Object {
    [pscustomobject]@{ Name = $_.Name; Sites = @($_.SitesIncluded | ForEach-Object { ($_ -split ',')[0] -replace '^CN=' }); Cost = $_.Cost; ReplicationIntervalMinutes = $_.ReplicationFrequencyInMinutes } }
[pscustomobject]@{ users = $users; computers = $computers; sites = $sites; siteLinks = $links; observedSubnets = $ObservedSubnets } | ConvertTo-Json -Depth 5 | Set-Content $OutFile -Encoding utf8
