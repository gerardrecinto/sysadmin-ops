BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    Import-Module (Join-Path $root 'SysAdminOps/SysAdminOps.psd1') -Force
    $script:data = Join-Path $root 'data/sample'
    $script:asOf = [datetime]'2026-12-01'
    $script:root = $root
}

Describe 'Active Directory' {
    BeforeAll { $script:ad = Get-AdFinding -Path (Join-Path $data 'ad.json') -AsOf $asOf }
    It 'flags a non-approved Domain Admin but not Administrator' {
        $x = $ad | Where-Object Rule -eq 'AD-PRIV-MEMBER'
        $x.Target | Should -Be 'jlavoie'
    }
    It 'flags a disabled account left in a privileged group' { ($ad | Where-Object Rule -eq 'AD-PRIV-DISABLED').Target | Should -Be 'kpapadopoulos' }
    It 'rates a service account with a non-expiring password lower than a person' {
        ($ad | Where-Object { $_.Rule -eq 'AD-PWD-NEVER-EXPIRES' -and $_.Target -eq 'svc-backup' }).Severity | Should -Be 'Low'
        ($ad | Where-Object { $_.Rule -eq 'AD-PWD-NEVER-EXPIRES' -and $_.Target -eq 'oldcontractor' }).Severity | Should -Be 'Medium'
    }
    It 'finds the multisite problems: no DC, isolated site, unmapped subnet, slow link' {
        ($ad | Where-Object Rule -eq 'AD-SITE-NO-DC').Target | Should -Be 'Austin'
        ($ad | Where-Object Rule -eq 'AD-SITE-ISOLATED').Target | Should -Be 'Lab'
        ($ad | Where-Object Rule -eq 'AD-SUBNET-UNMAPPED').Target | Should -Be '10.50.1.0/24'
        ($ad | Where-Object Rule -eq 'AD-REPL-SLOW').Target | Should -Be 'MTL-AUS'
    }
    It 'does not flag subnets that sit inside a site subnet' {
        $ad.Target | Should -Not -Contain '10.10.5.0/24'
    }
    It 'detects overlapping site subnets' {
        $tmp = Join-Path $TestDrive 'ad.json'
        '{"users":[],"computers":[],"sites":[{"Name":"A","Subnets":["10.1.0.0/16"],"DomainControllers":["x"]},{"Name":"B","Subnets":["10.1.5.0/24"],"DomainControllers":["y"]}],"siteLinks":[{"Name":"AB","Sites":["A","B"],"Cost":1,"ReplicationIntervalMinutes":15}],"observedSubnets":[]}' | Set-Content $tmp
        (Get-AdFinding -Path $tmp -AsOf $asOf | Where-Object Rule -eq 'AD-SUBNET-OVERLAP').Count | Should -Be 1
    }
    It 'fails with a clear message when the data file is missing' {
        { Get-AdFinding -Path (Join-Path $TestDrive 'nope.json') } | Should -Throw '*collect/*'
    }
}

Describe 'CIDR helper' {
    It 'matches addresses inside and outside a prefix' {
        InModuleScope SysAdminOps {
            Test-IpInCidr -Cidr '10.20.0.0/16' -Ip '10.20.8.1' | Should -BeTrue
            Test-IpInCidr -Cidr '10.20.0.0/16' -Ip '10.21.0.1' | Should -BeFalse
            Test-IpInCidr -Cidr '192.168.1.128/25' -Ip '192.168.1.200' | Should -BeTrue
            Test-IpInCidr -Cidr '192.168.1.128/25' -Ip '192.168.1.20' | Should -BeFalse
        }
    }
}

Describe 'Group Policy' {
    BeforeAll { $script:g = Get-GpoFinding -Path (Join-Path $data 'gpo.json') -DomainRoot 'DC=corp,DC=example,DC=com' }
    It 'finds unlinked, empty, disabled-link and enforced-root policies' {
        ($g | Where-Object Rule -eq 'GPO-UNLINKED').Target | Should -Be 'Old Printer Mapping'
        ($g | Where-Object Rule -eq 'GPO-EMPTY').Target | Should -Be 'Test Policy'
        ($g | Where-Object Rule -eq 'GPO-LINKS-DISABLED').Target | Should -Be 'Retired Wallpaper'
        ($g | Where-Object Rule -eq 'GPO-ENFORCED-ROOT').Target | Should -Be 'Block USB Storage'
    }
    It 'suggests disabling the unused user side' { ($g | Where-Object Rule -eq 'GPO-SPLIT').Target | Should -Be 'Workstation Baseline' }
}

Describe 'Exchange Online and licensing' {
    BeforeAll { $script:e = Get-ExoFinding -Path (Join-Path $data 'exo.json') -AsOf $asOf }
    It 'flags external forwards by address and by inbox rule, not internal ones' {
        ($e | Where-Object Rule -eq 'EXO-FORWARD-EXTERNAL').Target | Should -Be 'sales-lead@example.com'
        ($e | Where-Object Rule -eq 'EXO-RULE-EXTERNAL').Target | Should -Be 'rchen@example.com'
        ($e | Where-Object { $_.Rule -like 'EXO-*FORWARD*' -or $_.Rule -eq 'EXO-RULE-EXTERNAL' }).Target | Should -Not -Contain 'onleave@example.com'
    }
    It 'reports E3 seats over what was bought as High' {
        $x = $e | Where-Object Rule -eq 'EXO-LICENSE-SHORT'
        $x.Target | Should -Be 'ENTERPRISEPACK'; $x.Severity | Should -Be 'High'
    }
    It 'finds paid licenses that can be reclaimed' {
        ($e | Where-Object Rule -eq 'EXO-DISABLED-LICENSED').Target | Should -Be 'former.employee@example.com'
        ($e | Where-Object Rule -eq 'EXO-SHARED-LICENSED').Target | Should -Be 'support@example.com'
    }
    It 'warns near the send quota' { ($e | Where-Object Rule -eq 'EXO-QUOTA-NEAR').Target | Should -Be 'mtremblay@example.com' }
}

Describe 'Intune' {
    BeforeAll { $script:i = Get-IntuneFinding -Path (Join-Path $data 'intune.json') -AsOf $asOf }
    It 'compares versions numerically, not as text' {
        ($i | Where-Object Rule -eq 'INT-OS-OLD').Target | Should -Contain 'LT-MTREMBLAY'
        ($i | Where-Object Rule -eq 'INT-OS-OLD').Target | Should -Not -Contain 'LT-JLAVOIE'
    }
    It 'flags the unencrypted laptop as High' { ($i | Where-Object Rule -eq 'INT-NO-ENCRYPTION').Severity | Should -Be 'High' }
    It 'finds the duplicate record by serial number' { ($i | Where-Object Rule -eq 'INT-DUPLICATE').Target | Should -Be 'C02XYZ' }
}

Describe 'VMware' {
    BeforeAll { $script:v = Get-VmwareFinding -Path (Join-Path $data 'vmware.json') -AsOf $asOf }
    It 'rates a 21 day snapshot High and ignores a 2 day one' {
        $s = $v | Where-Object Rule -eq 'VM-OLD-SNAPSHOT'
        $s.Count | Should -Be 1; $s.Target | Should -Be 'sql-prod-01'; $s.Severity | Should -Be 'High'
    }
    It 'flags a datastore under 15 percent free and one under 25 percent' {
        ($v | Where-Object Rule -eq 'DS-LOW-SPACE' | Sort-Object Target).Severity | Should -Be @('High', 'Medium')
    }
    It 'flags a host that stopped responding' { ($v | Where-Object Rule -eq 'HOST-DOWN').Target | Should -Be 'esx-mtl-03' }
}

Describe 'Windows Server' {
    BeforeAll { $script:w = Get-WindowsServerFinding -Path (Join-Path $data 'winserver.json') -AsOf $asOf }
    It 'finds missing patches per server' { ($w | Where-Object Rule -eq 'WS-MISSING-KB').Target | Should -Be @('FS-02', 'FS-OLD-01') }
    It 'finds an automatic service that is stopped' { ($w | Where-Object Rule -eq 'WS-SERVICE-STOPPED').Target | Should -Be 'FS-02/VSS' }
    It 'flags Windows Server 2012 R2 as unsupported' { ($w | Where-Object Rule -eq 'WS-OS-EOL').Target | Should -Be 'FS-OLD-01' }
    It 'snapshots the local host on Windows' -Skip:(-not $IsWindows) {
        $s = Get-LocalServerSnapshot
        $s.Name | Should -Not -BeNullOrEmpty
        $s.FreeDiskPct | Should -BeGreaterThan 0
        @($s.Services).Count | Should -BeGreaterThan 5
    }
}

Describe 'Network' {
    It 'Test-TcpPort sees an open and a closed port' {
        $l = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0); $l.Start()
        try {
            $port = $l.LocalEndpoint.Port
            Test-TcpPort -HostName 127.0.0.1 -Port $port | Should -BeTrue
        } finally { $l.Stop() }
        Test-TcpPort -HostName 127.0.0.1 -Port $port -TimeoutMs 500 | Should -BeFalse
    }
    It 'finds DHCP scopes at 90 percent or more' { (Get-NetworkFinding -Path (Join-Path $data 'network.json')).Target | Should -Be @('Montreal-Wired (10.10.5.0/24)', 'Montreal-Guest (10.10.9.0/24)') }
    It 'live mode reports a name that does not resolve' {
        $f = Get-NetworkFinding -Path (Join-Path $data 'network.json') -Live
        ($f | Where-Object Rule -eq 'NET-DNS-FAIL').Target | Should -Be 'no-such-host.invalid'
    }
}

Describe 'NetWorker savesets' {
    BeforeAll {
        $script:b = Get-NetworkerFinding -Path (Join-Path $data 'savesets.csv') -ExpectedClients (Get-Content -Raw (Join-Path $data 'backup-clients.json') | ConvertFrom-Json) -AsOf $asOf
    }
    It 'reports a client with no saveset' { ($b | Where-Object Rule -eq 'BAK-NO-SAVESET').Target | Should -Be 'build-agent-07' }
    It 'reports a stale backup' { ($b | Where-Object Rule -eq 'BAK-STALE').Target | Should -Be 'fs-02' }
    It 'reports a saveset that shrank to a tenth of normal' { ($b | Where-Object Rule -eq 'BAK-SIZE-DROP').Target | Should -Be 'sql-prod-01 D:\data' }
}

Describe 'SQL and Linux output readers' {
    It 'parses RULE|target|detail lines and ignores noise' {
        $f = 'SQL-ORPHAN-USER|Ledger.ghost|no login', '(1 rows affected)', '' | Read-SqlCheckOutput
        @($f).Count | Should -Be 1; $f.Severity | Should -Be 'Medium'
    }
    It 'maps Linux rules' { ('LNX-UID0|web|x has UID 0' | Read-LinuxCheckOutput).Severity | Should -Be 'High' }
}

Describe 'Linux baseline script' -Skip:($IsWindows) {
    It 'reads a fixture root and prints the four faults' {
        $out = & bash (Join-Path $root 'linux/baseline.sh') --root (Join-Path $root 'tests/fixtures/linux-root') --name web-01
        $out | Should -Contain 'LNX-SSH-ROOT|web-01|PermitRootLogin yes in /etc/ssh/sshd_config'
        $out | Should -Contain 'LNX-UID0|web-01|toor has UID 0'
        @($out).Count | Should -Be 4
    }
    It 'prints nothing for a clean root' {
        $d = Join-Path $TestDrive 'clean/etc/ssh'; New-Item -ItemType Directory -Force $d | Out-Null
        'PermitRootLogin no' | Set-Content (Join-Path $d 'sshd_config')
        @(& bash (Join-Path $root 'linux/baseline.sh') --root (Join-Path $TestDrive 'clean')).Count | Should -Be 0
    }
}

Describe 'ServiceNow' {
    BeforeAll { $script:finding = [pscustomobject]@{ System = 'AD'; Rule = 'AD-PRIV-MEMBER'; Severity = 'High'; Target = 'jlavoie'; Detail = 'in Domain Admins'; Fix = 'remove' } }
    It 'builds a payload without calling anything when no instance is given' {
        $r = New-SnowIncident -Finding $finding
        $r.Action | Should -Be 'DryRun'
        $r.Body.impact | Should -Be 2
        $r.Body.correlation_id | Should -Match '^sysadmin-ops-[0-9a-f]{16}$'
    }
    It 'uses the same correlation id for the same rule and target' {
        (New-SnowIncident -Finding $finding).Body.correlation_id | Should -Be (New-SnowIncident -Finding $finding).Body.correlation_id
    }
    It 'creates an incident when none is open' {
        Mock -ModuleName SysAdminOps Invoke-RestMethod { if ($Method -eq 'Get') { [pscustomobject]@{ result = @() } } else { [pscustomobject]@{ result = [pscustomobject]@{ sys_id = 'abc' } } } }
        $cred = [pscredential]::new('u', (ConvertTo-SecureString 'p' -AsPlainText -Force))
        (New-SnowIncident -Finding $finding -Instance dev1 -Credential $cred).Action | Should -Be 'Created'
    }
    It 'adds a work note instead of a second incident when one is open' {
        Mock -ModuleName SysAdminOps Invoke-RestMethod { if ($Method -eq 'Get') { [pscustomobject]@{ result = @([pscustomobject]@{ sys_id = 'xyz' }) } } else { $null } }
        $cred = [pscredential]::new('u', (ConvertTo-SecureString 'p' -AsPlainText -Force))
        $r = New-SnowIncident -Finding $finding -Instance dev1 -Credential $cred
        $r.Action | Should -Be 'Updated'; $r.SysId | Should -Be 'xyz'
        Should -Invoke -ModuleName SysAdminOps Invoke-RestMethod -ParameterFilter { $Method -eq 'Patch' } -Times 1
        Should -Invoke -ModuleName SysAdminOps Invoke-RestMethod -ParameterFilter { $Method -eq 'Post' } -Times 0
    }
}

Describe 'End to end' {
    It 'runs every audit and writes JSON, Markdown and Prometheus files' {
        $out = Join-Path $TestDrive 'out'
        $all = Invoke-SysAdminAudit -DataPath $data -OutDir $out -AsOf $asOf 6>$null
        $all.Count | Should -BeGreaterThan 50
        Test-Path (Join-Path $out 'findings.json') | Should -BeTrue
        (Get-Content -Raw (Join-Path $out 'report.md')) | Should -Match '\| AD \|'
        (Get-Content (Join-Path $out 'sysadmin.prom')) | Should -Contain 'sysadmin_findings{system="AD",severity="High"} 3'
    }
}

Describe 'Collectors' {
    It '<_> parses without syntax errors' -ForEach (Get-ChildItem (Join-Path (Split-Path $PSScriptRoot -Parent) 'collect') -Filter *.ps1 | ForEach-Object FullName) {
        $errs = $null; [void][System.Management.Automation.Language.Parser]::ParseFile($_, [ref]$null, [ref]$errs)
        $errs | Should -BeNullOrEmpty
    }
}
