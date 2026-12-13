# sysadmin-ops

**Live demo: https://gerardrecinto.github.io/sysadmin-ops/**

Audit a Windows and Linux estate from exported data and get a report, Prometheus metrics and ServiceNow incidents. It covers Active Directory (multisite), Group Policy, Exchange Online and Microsoft 365 E3 licensing, Intune, VMware, Windows Server, SQL Server, NetWorker backups and Linux. PowerShell 7, T-SQL and Bash. No domain, tenant or vCenter needed to try it.

## Run it

```bash
git clone https://github.com/gerardrecinto/sysadmin-ops && cd sysadmin-ops
pwsh -c "Import-Module ./SysAdminOps/SysAdminOps.psd1; Invoke-SysAdminAudit -DataPath ./data/sample -OutDir ./out -AsOf 2026-12-01"
pwsh -c "Invoke-Pester ./tests"
```

Output, from a real run on the sample data:

```
AD          11 findings
GPO          5 findings
EXO          9 findings
Intune       7 findings
VMware       7 findings
WinServer    8 findings
Network      2 findings
Backup       3 findings
SQL          7 findings
Linux        6 findings
Total       65 findings -> ./out
```

`out/` gets `report.md`, `findings.json` and `sysadmin.prom` (drop it in the windows_exporter or node_exporter textfile directory).

## What it checks

| Area | Rules | Notes |
|---|---|---|
| Active Directory | stale and privileged accounts, never-expiring passwords, old OS, sites with no DC, isolated sites, unmapped and overlapping subnets, slow site links | multisite layout is checked with CIDR math |
| Group Policy | unlinked, empty, disabled-link, enforced at domain root | |
| Exchange Online, M365 E3 | external forwards and inbox rules, quota, license reclaim, seats over purchase | Exchange Server 2016/2019 on premises is not covered |
| Intune | encryption, compliance, OS floor, stale check-in, duplicates | versions compared as versions |
| VMware | old snapshots, tools, datastore space and overcommit, host state | |
| Windows Server | missing patches, stopped services, disk, end of support, Defender | `Get-LocalServerSnapshot` reads a live host |
| SQL Server | no full backup, no log backup, orphaned users, failed Agent jobs, fragmentation, percent growth | `sql/*.sql`, run by `scripts/run-sql-checks.sh` |
| Network | DHCP scope use, DNS and TCP checks | |
| Backup (NetWorker) | missing, stale, shrinking savesets | CSV of `mminfo` output with client, saveset, savetime, level, sizeBytes |
| Linux | sshd, sudoers, UID 0, disk, updates | `linux/baseline.sh [--root DIR]` |
| ServiceNow | one incident per rule and target; a repeat adds a work note | `New-SnowIncident`, dry run without `-Instance` |

Every finding carries the fix. Runbooks are in [docs/runbooks](docs/runbooks), the standards in [docs/standards.md](docs/standards.md), the project plan in [docs/roadmap.md](docs/roadmap.md).

## Use it on real systems

Run the matching script in `collect/` where the cmdlets exist, then point `-DataPath` at the folder:

```powershell
./collect/collect-ad.ps1 -OutFile ./data/ad.json      # RSAT on a domain-joined host
./collect/collect-exo.ps1                             # after Connect-ExchangeOnline and Connect-MgGraph
```

## What is verified

| State | What |
|---|---|
| Ran | 44 Pester tests on Ubuntu, macOS and Windows Server 2022 in GitHub Actions. The six SQL checks against SQL Server 2022 in a container. `baseline.sh` on a fixture root and on the runner. Local snapshot on Windows. TCP checks against a real listener. |
| Tested on fixtures or mocks | The AD, GPO, Exchange Online, Intune, VMware, NetWorker and ServiceNow logic. Sample data is hand-written to the shape of the real cmdlet output. |
| Not run | The `collect/` scripts against a live domain, tenant or vCenter (they are syntax-checked in CI). A NetWorker server and a ServiceNow instance. Exchange Server on premises. |

MIT licensed.
