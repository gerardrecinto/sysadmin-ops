# Exchange Online and Microsoft 365 runbook

Connect with `Connect-ExchangeOnline` and `Connect-MgGraph`, then run `collect/collect-exo.ps1`. For EXO-FORWARD-EXTERNAL and EXO-RULE-EXTERNAL run a message trace for the last 10 days, remove the forward, reset the password and revoke sessions. Reclaim licenses from the Microsoft 365 admin center or with `Set-MgUserLicense`. Convert a leaver's mailbox with `Set-Mailbox -Type Shared` before removing the license.
