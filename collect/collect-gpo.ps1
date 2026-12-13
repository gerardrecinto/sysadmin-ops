#Requires -Modules GroupPolicy
<# Export GPO inventory for Get-GpoFinding. Syntax-checked in CI, not run against a live domain by the author. #>
param([string]$OutFile = './gpo.json')
Get-GPO -All | ForEach-Object {
    $xml = [xml](Get-GPOReport -Guid $_.Id -ReportType Xml)
    $links = @($xml.GPO.LinksTo | Where-Object { $_ } | ForEach-Object { [pscustomobject]@{ Target = $_.SOMPath; Enforced = ($_.NoOverride -eq 'true'); Enabled = ($_.Enabled -eq 'true') } })
    $cs = @($xml.GPO.Computer.ExtensionData).Count; $us = @($xml.GPO.User.ExtensionData).Count
    [pscustomobject]@{ Name = $_.DisplayName; Links = $links
        ComputerSettingsEnabled = ($_.GpoStatus -in 'AllSettingsEnabled', 'UserSettingsDisabled')
        UserSettingsEnabled = ($_.GpoStatus -in 'AllSettingsEnabled', 'ComputerSettingsDisabled')
        SettingCount = $cs + $us; UserSettingCount = $us }
} | ConvertTo-Json -Depth 5 | Set-Content $OutFile -Encoding utf8
