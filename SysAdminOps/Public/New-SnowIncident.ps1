function New-SnowIncident {
    <#
    .SYNOPSIS
    Open or update a ServiceNow incident for a finding, one per rule and target.
    .DESCRIPTION
    Uses the Table API. A correlation_id built from rule and target means a finding that is still
    open adds a work note to the same incident instead of creating a second one.
    Without -Instance it only returns the payload (dry run).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]$Finding,
        [string]$Instance,
        [pscredential]$Credential,
        [string]$AssignmentGroup = 'Systems Administration'
    )
    process {
        $key = "$($Finding.Rule)|$($Finding.Target)"
        $sha = [System.Security.Cryptography.SHA1]::Create()
        $corr = 'sysadmin-ops-' + (([System.BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($key)))) -replace '-', '').Substring(0, 16).ToLower()
        $level = switch ($Finding.Severity) { 'High' { 2 } 'Medium' { 3 } default { 3 } }
        $body = [ordered]@{
            short_description = "[$($Finding.System)] $($Finding.Rule): $($Finding.Target)"
            description       = "$($Finding.Detail)`n`nFix: $($Finding.Fix)"
            category          = 'inquiry'
            impact            = $level
            urgency           = $level
            assignment_group  = $AssignmentGroup
            correlation_id    = $corr
        }
        if (-not $Instance) { return [pscustomobject]@{ Action = 'DryRun'; Body = $body } }
        $base = "https://$Instance.service-now.com/api/now/table/incident"
        $existing = Invoke-RestMethod -Method Get -Uri "${base}?sysparm_query=correlation_id=$corr^active=true&sysparm_limit=1" -Credential $Credential -Authentication Basic -Headers @{ Accept = 'application/json' }
        if (@($existing.result).Count -gt 0) {
            $id = $existing.result[0].sys_id
            $note = @{ work_notes = "Still open at $(Get-Date -Format s). $($Finding.Detail)" } | ConvertTo-Json
            $null = Invoke-RestMethod -Method Patch -Uri "$base/$id" -Body $note -ContentType 'application/json' -Credential $Credential -Authentication Basic
            return [pscustomobject]@{ Action = 'Updated'; SysId = $id; Body = $body }
        }
        $r = Invoke-RestMethod -Method Post -Uri $base -Body ($body | ConvertTo-Json) -ContentType 'application/json' -Credential $Credential -Authentication Basic
        [pscustomobject]@{ Action = 'Created'; SysId = $r.result.sys_id; Body = $body }
    }
}
