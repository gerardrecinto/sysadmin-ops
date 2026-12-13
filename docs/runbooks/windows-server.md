# Windows Server 2016/2019 runbook

Run `collect/collect-winserver.ps1` on each server. Missing KB: approve in WSUS, patch, reboot. Stopped automatic service: start it and read the System log. Low disk: `Dism /Online /Cleanup-Image /StartComponentCleanup`, then move logs.
