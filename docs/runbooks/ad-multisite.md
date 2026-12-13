# Active Directory and multisite runbook

Run `collect/collect-ad.ps1` on a domain-joined host. Fix order: AD-SITE-ISOLATED (DCs cannot replicate), AD-SUBNET-OVERLAP, AD-SUBNET-UNMAPPED, then accounts. Check replication with `repadmin /replsummary` and `dcdiag /test:replications`. After a subnet change, `nltest /dsgetsite` on a client shows its site.
