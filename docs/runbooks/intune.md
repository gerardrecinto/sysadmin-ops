# Intune runbook

Run `collect/collect-intune.ps1` after `Connect-MgGraph`. Encryption: confirm the BitLocker or FileVault policy is assigned to the group, then sync the device. Stale check-in: contact the owner before retiring. Duplicates come from re-enrolment; delete the older record.
