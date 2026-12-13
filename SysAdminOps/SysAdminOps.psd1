@{
    RootModule        = 'SysAdminOps.psm1'
    ModuleVersion     = '0.1.0'
    GUID              = 'b3f1c0de-5a4e-4c1d-9a55-0d1f5d7a2c11'
    Author            = 'Gerard Recinto'
    Description       = 'Audit Windows, Linux and cloud admin data and turn findings into reports, metrics and ServiceNow incidents.'
    PowerShellVersion = '7.2'
    FunctionsToExport = @(
        'Get-AdFinding','Get-GpoFinding','Get-ExoFinding','Get-IntuneFinding','Get-VmwareFinding',
        'Get-WindowsServerFinding','Get-LocalServerSnapshot','Get-NetworkFinding','Test-TcpPort',
        'Get-NetworkerFinding','Read-SqlCheckOutput','Read-LinuxCheckOutput',
        'New-SnowIncident','Export-AuditReport','Invoke-SysAdminAudit'
    )
}
