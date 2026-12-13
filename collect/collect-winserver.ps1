<# Take a snapshot of this Windows server for Get-WindowsServerFinding. Run it on each server, or through Invoke-Command, then merge into winserver.json. #>
param([string]$OutFile = ".\$env:COMPUTERNAME.json")
Import-Module (Join-Path $PSScriptRoot '..\SysAdminOps\SysAdminOps.psd1') -Force
Get-LocalServerSnapshot | ConvertTo-Json -Depth 4 | Set-Content $OutFile -Encoding utf8
