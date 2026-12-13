# Linux runbook

Run `linux/baseline.sh` on the host or with `--root` on a mounted image. Apply sshd changes with `sshd -t && systemctl reload sshd` and keep a second session open. Replace NOPASSWD:ALL with a command list in /etc/sudoers.d/.
