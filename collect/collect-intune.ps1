#Requires -Modules Microsoft.Graph.DeviceManagement
<# Export managed devices for Get-IntuneFinding. Connect-MgGraph -Scopes DeviceManagementManagedDevices.Read.All first.
   Syntax-checked in CI, not run against a live tenant by the author. #>
param([string]$OutFile = './intune.json', [int]$MaxCheckinDays = 14)
$devices = Get-MgDeviceManagementManagedDevice -All | ForEach-Object {
    [pscustomobject]@{ DeviceName = $_.DeviceName; SerialNumber = $_.SerialNumber; OperatingSystem = $_.OperatingSystem; OsVersion = $_.OsVersion
        ComplianceState = "$($_.ComplianceState)"; IsEncrypted = [bool]$_.IsEncrypted; LastSyncDateTime = $_.LastSyncDateTime; UserPrincipalName = $_.UserPrincipalName } }
[pscustomobject]@{ baseline = [pscustomobject]@{ MinOsVersion = [pscustomobject]@{ Windows = '10.0.22631'; iOS = '18.1'; macOS = '15.0' }; MaxCheckinDays = $MaxCheckinDays }; devices = $devices } |
    ConvertTo-Json -Depth 5 | Set-Content $OutFile -Encoding utf8
