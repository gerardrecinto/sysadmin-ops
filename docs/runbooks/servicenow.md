# ServiceNow runbook

Call `New-SnowIncident -Instance <name> -Credential <cred>` for each High finding. It looks up an active incident by correlation_id first, so a finding that stays open adds a work note instead of a second ticket. Without -Instance it prints the payload. Use an integration user with the itil role.
