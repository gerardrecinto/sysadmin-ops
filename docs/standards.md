# System standards

Short rules the audits enforce. Change a number here and in the matching function parameter together.

| Area | Standard | Enforced by |
|---|---|---|
| Accounts | Disable after 90 days without logon, delete 30 days later. Service accounts are gMSAs or named `svc-*` and reviewed twice a year. | AD-STALE-USER, AD-PWD-NEVER-EXPIRES |
| Privileged groups | Named list with an owner and a review date. Nobody else in Domain, Enterprise or Schema Admins. | AD-PRIV-MEMBER |
| AD sites | Every subnet in a site, every site in a site link, replication interval 180 minutes or less, a DC or a cached-membership plan in every site. | AD-SUBNET-*, AD-SITE-*, AD-REPL-SLOW |
| Group Policy | Linked, not empty, no enforced links at the domain root. One owner per GPO. | GPO-* |
| Mail | No external forwarding without a ticket. Shared mailboxes under 50 GB hold no license. Licenses reclaimed within 30 days of leaving. | EXO-* |
| Devices | Encrypted, compliant, on the current OS floor, checked in within 14 days. | INT-* |
| Servers | Required patches within one window, reboot inside 60 days, 15% free on the system volume, supported OS, Defender running. | WS-* |
| Virtual | Snapshots deleted within 3 days. Datastores above 25% free. Tools current. | VM-*, DS-*, HOST-* |
| SQL Server | Full backup weekly, log backup under 24 hours for FULL recovery, fixed-size growth, no orphaned users. | SQL-* |
| Backup | Every server in a protection group, a backup in the last 26 hours, a full in the last 8 days. | BAK-* |
| Linux | Key-only ssh, no root login, no passwordless sudo, one UID 0. | LNX-* |
| Tickets | Findings open one incident per rule and target. Closing the cause closes the incident. | New-SnowIncident |
