# Roadmap

Phases for adopting this in a real environment, with how to tell each one worked.

| Phase | Work | Done when |
|---|---|---|
| 1. Baseline, week 1 | Run the collectors in read-only mode, publish the first report, agree which rules are standards and which are noise. | One signed-off rule list and an owner per system. |
| 2. Quick wins, weeks 2 to 4 | Reclaim licenses, remove external forwards, delete old snapshots, fix unmapped subnets, patch the missing KBs. | High findings under 10. License spend down by the reclaimed seats. |
| 3. Automate, month 2 | Schedule the audit nightly, load `sysadmin.prom` into the monitoring stack, open ServiceNow incidents from High findings. | A High finding becomes a ticket within a day, with no duplicates. |
| 4. Standards, month 3 | Turn the standards table into policy: GPOs, Intune baselines, SQL maintenance plans, backup groups. | Rule hit counts fall each month with no new exceptions. |
| 5. Extend | Add on-premises Exchange, a live NetWorker query, certificate expiry, print and DHCP failover checks. | Each addition has a test and a runbook before it ships. |

Risks: audits read only, but collectors need service accounts. Give them read roles and store the secret in the vault, not in a script.
