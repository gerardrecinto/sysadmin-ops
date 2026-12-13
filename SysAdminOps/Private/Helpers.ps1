function New-Finding {
    param(
        [Parameter(Mandatory)][string]$System,
        [Parameter(Mandatory)][string]$Rule,
        [Parameter(Mandatory)][ValidateSet('High', 'Medium', 'Low', 'Info')][string]$Severity,
        [Parameter(Mandatory)][string]$Target,
        [Parameter(Mandatory)][string]$Detail,
        [Parameter(Mandatory)][string]$Fix
    )
    [pscustomobject]@{ System = $System; Rule = $Rule; Severity = $Severity; Target = $Target; Detail = $Detail; Fix = $Fix }
}

function Get-AgeDays {
    param($Date, [datetime]$AsOf)
    if ($null -eq $Date -or "$Date" -eq '') { return [int]::MaxValue }
    [int][math]::Floor(($AsOf - [datetime]$Date).TotalDays)
}

function ConvertTo-IpUInt32 {
    param([string]$Ip)
    $b = ([System.Net.IPAddress]::Parse($Ip)).GetAddressBytes()
    [uint32]([uint32]$b[0] * 16777216 + [uint32]$b[1] * 65536 + [uint32]$b[2] * 256 + [uint32]$b[3])
}

function Test-IpInCidr {
    param([Parameter(Mandatory)][string]$Cidr, [Parameter(Mandatory)][string]$Ip)
    $net, $len = $Cidr.Split('/')
    $len = [int]$len
    $mask = if ($len -eq 0) { [uint64]0 } else { ([uint64]4294967295 -shl (32 - $len)) -band [uint64]4294967295 }
    (([uint64](ConvertTo-IpUInt32 $net)) -band $mask) -eq (([uint64](ConvertTo-IpUInt32 $Ip)) -band $mask)
}

function Test-CidrOverlap {
    param([string]$A, [string]$B)
    (Test-IpInCidr -Cidr $A -Ip ($B.Split('/')[0])) -or (Test-IpInCidr -Cidr $B -Ip ($A.Split('/')[0]))
}

function Read-JsonData {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path $Path)) { throw "Data file not found: $Path. Run the matching script in collect/ or point -DataPath at data/sample." }
    Get-Content -Raw -Path $Path | ConvertFrom-Json
}
