#!/usr/bin/env bash
# Linux baseline audit. Prints RULE|target|detail lines.
# Usage: baseline.sh [--root DIR] [--name HOST]
#   --root DIR  read DIR/etc/... instead of /etc (for fixtures and mounted images; skips disk and update checks)
set -u
ROOT=""; NAME="$(hostname -s 2>/dev/null || echo host)"
while [ $# -gt 0 ]; do case "$1" in --root) ROOT="$2"; shift 2;; --name) NAME="$2"; shift 2;; *) echo "unknown option: $1" >&2; exit 2;; esac; done
E="$ROOT/etc"
sshd="$E/ssh/sshd_config"
if [ -f "$sshd" ]; then
  grep -Eiq '^[[:space:]]*PermitRootLogin[[:space:]]+yes' "$sshd" && echo "LNX-SSH-ROOT|$NAME|PermitRootLogin yes in /etc/ssh/sshd_config"
  grep -Eiq '^[[:space:]]*PasswordAuthentication[[:space:]]+yes' "$sshd" && echo "LNX-SSH-PASSWORD|$NAME|PasswordAuthentication yes in /etc/ssh/sshd_config"
fi
for f in "$E/sudoers" "$E"/sudoers.d/*; do
  [ -f "$f" ] || continue
  grep -Eq '^[^#]*NOPASSWD:[[:space:]]*ALL' "$f" && echo "LNX-SUDO-NOPASSWD|$NAME|NOPASSWD:ALL in ${f#"$ROOT"}"
done
if [ -f "$E/passwd" ]; then
  awk -F: -v n="$NAME" '$3 == 0 && $1 != "root" { print "LNX-UID0|" n "|" $1 " has UID 0" }' "$E/passwd"
fi
if [ -z "$ROOT" ]; then
  df -P -x tmpfs -x devtmpfs 2>/dev/null | awk -v n="$NAME" 'NR>1 { sub(/%/, "", $5); if ($5+0 >= 85) print "LNX-DISK|" n "|" $6 " is " $5 "% full" }'
  if [ -d /etc/apt ] && ! dpkg -s unattended-upgrades >/dev/null 2>&1; then echo "LNX-NO-UPDATES|$NAME|unattended-upgrades is not installed"; fi
fi
exit 0
